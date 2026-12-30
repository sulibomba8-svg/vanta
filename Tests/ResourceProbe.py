"""Measure CPU time and peak RSS outside the latency gate on a graphical Mac."""
import json
import os
import platform
import statistics
import sys
import time

def run(binary, flag):
    start = time.monotonic()
    pid = os.posix_spawn(binary, [binary, flag], os.environ,
                         file_actions=[(os.POSIX_SPAWN_OPEN, 1, os.devnull, os.O_WRONLY, 0)])
    _, status, usage = os.wait4(pid, 0)
    elapsed = time.monotonic() - start
    if status:
        raise RuntimeError(f"{flag} failed, status {status}")
    cpu = usage.ru_utime + usage.ru_stime
    return dict(seconds=elapsed, cpu_seconds=cpu, mean_cpu_percent=100*cpu/elapsed,
                peak_mb=usage.ru_maxrss / 1_000_000)

if __name__ == "__main__":
    if sys.platform != "darwin" or len(sys.argv) != 3:
        sys.exit("On macOS pass baseline and candidate executable paths")
    paths = dict(zip(("baseline", "candidate"), map(os.path.abspath, sys.argv[1:])))
    report = {"system": platform.mac_ver()[0], "arch": platform.machine()}
    for test in ("startup", "layout"):
        samples = report[test] = {key: [] for key in paths}
        for i in range(5):
            for key in (list(paths) if i % 2 == 0 else list(reversed(paths))):
                samples[key].append(run(paths[key], "--"+test+"-test"))
        for key, rows in samples.items():
            print(test, key, {k:round(statistics.median(r[k] for r in rows),3) for k in rows[0]}, file=sys.stderr)
    print(json.dumps(report, indent=2))
