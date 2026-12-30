#!/usr/bin/env python3
"""Compare the same three workloads on the same graphical Mac before release.

Measure sequentially, alternate version order, retain raw samples. Validation
does not rerun the benchmark; CI checks the recorded samples and source digest.
"""
import argparse
import hashlib
import json
import math
import os
import pathlib
import platform
import plistlib
import re
import statistics
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent
METRICS = ("startup", "layout", "replacement")
MIN_ROUNDS = 9
MIN_DISPATCH_RUNS = 3
MIN_IMPROVEMENT = 0.02


def sha(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


def source_digest():
    paths = sorted([p.name for p in ROOT.glob("*.swift")] +
                   ["Info.plist", "build-macos.sh", "Tests/ReleaseBenchmark.swift"])
    digest = hashlib.sha256()
    for path in paths:
        digest.update(path.encode() + b"\0" + (ROOT/path).read_bytes() + b"\0")
    return digest.hexdigest()


def version():
    return plistlib.loads((ROOT/"Info.plist").read_bytes())["CFBundleShortVersionString"]


def stats(values):
    if not values or any(not isinstance(x, (float, int)) or isinstance(x, bool) or
                         not math.isfinite(x) or x <= 0 for x in values):
        raise ValueError("Invalid latency sample")
    return {"median": statistics.median(values),
            "p95": sorted(values)[math.ceil(len(values)*.95)-1], "n": len(values)}


def validate(report, baseline, candidate, baseline_commit=None):
    if report["schema"] != 1 or report["baseline_version"] != baseline or report["candidate_version"] != candidate:
        raise ValueError("Report is for a different release pair")
    if not re.fullmatch(r"[0-9a-f]{40}",report["baseline_commit"]) or (baseline_commit is not None and report["baseline_commit"] != baseline_commit):
        raise ValueError("Report does not identify the current public commit")
    if report["candidate_source_sha256"] != source_digest():
        raise ValueError("Production source or benchmark fixture changed after measurement")
    if report["fixture_sha256"] != sha(ROOT/"Tests/ReleaseBenchmark.swift"):
        raise ValueError("Benchmark fixture changed")
    passed = True
    for metric in METRICS:
        data = report["measurements"][metric]
        before, after = data["baseline"], data["candidate"]
        expected = MIN_DISPATCH_RUNS*10 if metric == "replacement" else MIN_ROUNDS
        if len(before) != len(after) or len(before) < expected:
            raise ValueError(f"Insufficient paired samples for {metric}")
        b, a = stats(before), stats(after)
        # A small margin prevents treating timing noise as improvement.
        ok = a["median"] <= b["median"]*(1-MIN_IMPROVEMENT)
        improved = 100*(1-a["median"]/b["median"])
        print(f"{metric}: {b['median']*1000:.2f} -> {a['median']*1000:.2f} ms "
              f"({improved:+.1f}% improvement), P95 {b['p95']*1000:.2f} -> "
              f"{a['p95']*1000:.2f} ms, n={a['n']} {'PASS' if ok else 'FAIL'}")
        passed &= ok
    return passed


def timed(binary, flag):
    start = time.perf_counter()
    subprocess.run([binary, flag], check=True, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL, timeout=60)
    return time.perf_counter()-start


def dispatch(binary):
    proc = subprocess.run([binary], check=True, capture_output=True, text=True, timeout=90)
    samples = re.findall(r"^replacement (\d+) ([0-9.eE+-]+)$", proc.stdout, re.M)
    if [int(x[0]) for x in samples] != list(range(10)) or "Agent integration checks passed." not in proc.stdout:
        raise ValueError("Benchmark fixture did not complete the ten original replacement checks")
    return [float(x[1]) for x in samples]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--baseline-version", required=True)
    p.add_argument("--candidate-version", default=version())
    p.add_argument("--report", required=True, type=pathlib.Path)
    p.add_argument("--validate", action="store_true")
    p.add_argument("--allow-2-4-exception", action="store_true")
    p.add_argument("--baseline-binary")
    p.add_argument("--candidate-binary")
    p.add_argument("--baseline-dispatch")
    p.add_argument("--candidate-dispatch")
    p.add_argument("--baseline-commit")
    p.add_argument("--rounds", type=int, default=11)
    p.add_argument("--dispatch-runs", type=int, default=3)
    args = p.parse_args()
    if args.candidate_version != version():
        raise ValueError("Candidate version differs from Info.plist")
    if args.validate:
        report = json.loads(args.report.read_text())
    else:
        if platform.system() != "Darwin":
            raise ValueError("Measurement requires a graphical Mac")
        if args.rounds < MIN_ROUNDS or args.dispatch_runs < MIN_DISPATCH_RUNS:
            raise ValueError("Too few samples")
        binaries = {k: str(pathlib.Path(getattr(args,k)).resolve()) for k in
                    ("baseline_binary","candidate_binary","baseline_dispatch","candidate_dispatch")}
        if not args.baseline_commit:
            raise ValueError("Identify the baseline source commit")
        report = {"schema":1, "baseline_version":args.baseline_version,
                  "candidate_version":args.candidate_version,
                  "baseline_commit":args.baseline_commit,
                  "machine":platform.machine(), "os":platform.mac_ver()[0],
                  "candidate_source_sha256":source_digest(),
                  "fixture_sha256":sha(ROOT/"Tests/ReleaseBenchmark.swift"),
                  "binary_sha256":{k:sha(v) for k,v in binaries.items()},
                  "measurements":{m:{"baseline":[],"candidate":[]} for m in METRICS}}
        data = report["measurements"]
        # No concurrent builds; alternate order within each matched round.
        for i in range(args.rounds):
            order = ("baseline","candidate") if i % 2 == 0 else ("candidate","baseline")
            for metric,flag in (("startup","--startup-test"),("layout","--layout-test")):
                for side in order:
                    data[metric][side].append(timed(binaries[side+"_binary"], flag))
            print(f"UI round {i+1}/{args.rounds}",flush=True)
        for i in range(args.dispatch_runs):
            order = ("baseline","candidate") if i % 2 == 0 else ("candidate","baseline")
            for side in order:
                data["replacement"][side].extend(dispatch(binaries[side+"_dispatch"]))
            print(f"Dispatch round {i+1}/{args.dispatch_runs}",flush=True)
        args.report.write_text(json.dumps(report,indent=2)+"\n")
    passed = validate(report,args.baseline_version,args.candidate_version,args.baseline_commit)
    print("Release performance gate: " + ("PASS" if passed else "FAIL"))
    exception = report.get("release_exception", {})
    if not passed and args.validate and args.allow_2_4_exception and args.baseline_version == "2.3" and args.candidate_version == "2.4" and exception.get("authorized") is True and exception.get("reason"):
        print("Release 2.4 only: maintainer-authorized exception; performance gate remains failed.")
        return 0
    return 0 if passed else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as exc:
        print(f"Performance gate error: {exc}", file=sys.stderr)
        sys.exit(2)
