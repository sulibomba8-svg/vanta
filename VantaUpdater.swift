import Foundation
import AppKit
import CryptoKit
import Security
import Darwin

struct VantaUpdateAsset: Sendable {
    let version: String
    let url: URL
    let digest: String
    let size: Int

    static var architecture: String {
        #if arch(arm64)
        return "arm64"
        #else
        return "x86_64"
        #endif
    }

    static func parse(version: String, asset: [String: Any]) throws -> VantaUpdateAsset {
        let name = "Vanta-\(version)-\(architecture).zip"
        let expected = "https://github.com/sulibomba8-svg/vanta/releases/download/v\(version)/\(name)"
        guard version.range(of: #"^\d+(?:\.\d+){1,3}$"#, options: .regularExpression) != nil,
              asset["name"] as? String == name, asset["state"] as? String == "uploaded",
              asset["browser_download_url"] as? String == expected,
              let url = URL(string: expected), let size = asset["size"] as? Int,
              (1...50_000_000).contains(size),
              let digest = asset["digest"] as? String,
              digest.range(of: #"^sha256:[a-fA-F0-9]{64}$"#, options: .regularExpression) != nil else {
            throw VantaError(message: "The official download lacks a valid checksum or is not ready. Check GitHub Releases.")
        }
        return VantaUpdateAsset(version: version, url: url, digest: String(digest.dropFirst(7)).lowercased(), size: size)
    }

    static func newer(_ candidate: String, than current: String) -> Bool {
        func parts(_ value: String) -> [Int]? {
            guard value.range(of: #"^\d+(?:\.\d+){1,3}$"#, options: .regularExpression) != nil else { return nil }
            let raw = value.split(separator: ".")
            let ints = raw.compactMap { Int($0) }
            return raw.count == ints.count ? ints : nil
        }
        guard let a = parts(candidate), let b = parts(current) else { return false }
        for i in 0..<max(a.count,b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}

// This session never uses provider credentials or accepts arbitrary redirects.
final class VantaUpdateRedirect: NSObject, URLSessionTaskDelegate {
    static func allowed(_ url: URL?) -> Bool {
        guard let url, url.scheme == "https", url.user == nil, url.password == nil,
              url.port == nil || url.port == 443, let host = url.host else { return false }
        return ["github.com","release-assets.githubusercontent.com","objects.githubusercontent.com","github-releases.githubusercontent.com"].contains(host)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(Self.allowed(request.url) ? request : nil)
    }
}

enum VantaUpdater {
    static let bundleID = "dev.vanta.native"
    static let prefix = ".vanta-update-"
    static let marker = "launch-ok"
    private static let fm = FileManager.default

    struct Prepared: Sendable {
        let root: URL
        let target: URL
        let version: String
        let previous: String
    }

    private static func error(_ message: String) -> VantaError { VantaError(message: message) }
    static func safeArchivePath(_ name: String) -> Bool {
        let parts = name.split(separator: "/", omittingEmptySubsequences: false)
        return name.hasPrefix("Vanta.app/") && name.range(of: #"^[A-Za-z0-9._/-]+$"#, options: .regularExpression) != nil &&
            !parts.contains("..") && !parts.contains(".") &&
            !parts.dropLast().contains("")
    }

    private static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: executable)
        p.arguments = arguments
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        guard p.terminationStatus == 0, data.count < 250_000 else { throw error("Update verification could not complete.") }
        return String(decoding: data, as: UTF8.self)
    }

    private static func inspectArchive(_ archive: URL) throws {
        let names = try run("/usr/bin/zipinfo", ["-1",archive.path]).split(separator: "\n").map(String.init)
        let details = try run("/usr/bin/zipinfo", ["-l",archive.path]).split(separator: "\n")
        let entries = details.filter { $0.first == "-" || $0.first == "d" || $0.first == "l" }
        guard !names.isEmpty, names.count <= 128, Set(names).count == names.count,
              names.allSatisfy(safeArchivePath), entries.count == names.count,
              names.contains("Vanta.app/Contents/Info.plist"), names.contains("Vanta.app/Contents/MacOS/Vanta") else {
            throw error("Unexpected files in update archive.")
        }
        var total = 0
        for line in entries {
            let parts = line.split(whereSeparator: { $0.isWhitespace })
            guard line.first != "l", parts.count >= 5, let count = Int(parts[3]),
                  (0...50_000_000).contains(count) else { throw error("Unsafe update archive entry.") }
            total += count
            guard total <= 100_000_000 else { throw error("Update archive is too large.") }
        }
    }

    static func verifyPackagedUpdate(_ archive: URL, version: String) throws {
        try inspectArchive(archive)
        let root = fm.temporaryDirectory.appendingPathComponent("vanta-verify-" + UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: root) }
        _ = try run("/usr/bin/ditto", ["-x","-k",archive.path,root.path])
        _ = try verify(root.appendingPathComponent("Vanta.app"), version: version)
    }

    private static func info(_ app: URL) throws -> [String:Any] {
        let data = try Data(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        guard let info = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String:Any],
              info["CFBundleIdentifier"] as? String == bundleID, info["CFBundleExecutable"] as? String == "Vanta" else {
            throw error("Update bundle identity does not match Vanta.")
        }
        return info
    }

    private static func machineMatches(_ executable: URL) throws -> Bool {
        let file = try FileHandle(forReadingFrom: executable)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: 8), data.count == 8 else { return false }
        let bytes = Array(data)
        guard Array(bytes.prefix(4)) == [0xcf,0xfa,0xed,0xfe] else { return false }
        let expected: [UInt8] = VantaUpdateAsset.architecture == "arm64" ? [12,0,0,1] : [7,0,0,1]
        return Array(bytes.suffix(4)) == expected
    }

    private static func signature(_ app: URL) throws -> String? {
        var code: SecStaticCode?
        guard SecStaticCodeCreateWithPath(app as CFURL, SecCSFlags(), &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: UInt32(kSecCSStrictValidate)), nil) == errSecSuccess else {
            throw error("The app's code signature is invalid.")
        }
        var dictionary: CFDictionary?
        guard SecCodeCopySigningInformation(code, SecCSFlags(rawValue: UInt32(kSecCSSigningInformation)), &dictionary) == errSecSuccess else {
            throw error("Could not inspect app signing identity.")
        }
        return (dictionary as? [String:Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }

    private static func verify(_ app: URL, version: String) throws -> String? {
        let meta = try info(app)
        guard meta["CFBundleShortVersionString"] as? String == version,
              try machineMatches(app.appendingPathComponent("Contents/MacOS/Vanta")) else {
            throw error("The update version or architecture does not match this Mac.")
        }
        return try signature(app)
    }

    private static func verifyPair(_ prepared: Prepared) throws {
        let old = try verify(prepared.target, version: prepared.previous)
        let new = try verify(prepared.root.appendingPathComponent("Vanta.app"), version: prepared.version)
        guard VantaUpdateAsset.newer(prepared.version, than: prepared.previous), old == nil || old == new else {
            throw error("The update would downgrade Vanta or change its signing team.")
        }
    }

    static func prepare(_ asset: VantaUpdateAsset, target: URL, previous: String) async throws -> Prepared {
        let target = target.resolvingSymlinksInPath().standardizedFileURL
        let parent = target.deletingLastPathComponent()
        guard target.pathExtension == "app", !target.path.contains("/AppTranslocation/"),
              fm.isWritableFile(atPath: parent.path), fm.isWritableFile(atPath: target.path),
              VantaUpdateAsset.newer(asset.version, than: previous) else {
            throw error("Move Vanta to a writable Applications folder before using in-app updates.")
        }
        let root = parent.appendingPathComponent(prefix + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        do {
            let prepared = Prepared(root: root, target: target, version: asset.version, previous: previous)
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 30; config.timeoutIntervalForResource = 120
            config.httpShouldSetCookies = false
            let session = URLSession(configuration: config, delegate: VantaUpdateRedirect(), delegateQueue: nil)
            defer { session.finishTasksAndInvalidate() }
            let (download, response) = try await session.download(from: asset.url)
            guard (response as? HTTPURLResponse)?.statusCode == 200, VantaUpdateRedirect.allowed(response.url),
                  let length = try fm.attributesOfItem(atPath: download.path)[.size] as? NSNumber,
                  length.intValue == asset.size else { throw error("Update download was incomplete.") }
            let archive = root.appendingPathComponent("update.zip")
            try fm.moveItem(at: download, to: archive)
            let file = try FileHandle(forReadingFrom: archive)
            var hash = SHA256()
            defer { try? file.close() }
            while let data = try file.read(upToCount: 256 * 1024), !data.isEmpty { hash.update(data: data) }
            let actual = hash.finalize().map { String(format: "%02x", $0) }.joined()
            guard actual == asset.digest else { throw error("Update checksum mismatch. The original app was not changed.") }
            try inspectArchive(archive)
            _ = try run("/usr/bin/ditto", ["-x","-k",archive.path,root.path])
            try verifyPair(prepared)
            try fm.removeItem(at: archive)
            let helper = root.appendingPathComponent("vanta-update-helper")
            try fm.copyItem(at: target.appendingPathComponent("Contents/MacOS/Vanta"), to: helper)
            return prepared
        } catch {
            try? fm.removeItem(at: root)
            throw error
        }
    }

    static func launchHelper(_ prepared: Prepared) throws {
        let p = Process()
        p.executableURL = prepared.root.appendingPathComponent("vanta-update-helper")
        p.arguments = ["--apply-vanta-update", prepared.target.path, prepared.root.path, prepared.previous,
                       prepared.version, String(ProcessInfo.processInfo.processIdentifier)]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
    }

    private static func validRoot(_ root: URL, target: URL) -> Bool {
        root.deletingLastPathComponent() == target.deletingLastPathComponent() &&
            root.lastPathComponent.hasPrefix(prefix) &&
            UUID(uuidString: String(root.lastPathComponent.dropFirst(prefix.count))) != nil &&
            root.resolvingSymlinksInPath().standardizedFileURL.path == root.standardizedFileURL.path
    }

    // Atomic swap: after success, the old signed app is still at the staged path.
    static func swap(_ a: URL, _ b: URL) throws {
        let result = a.path.withCString { x in b.path.withCString { y in
            renameatx_np(AT_FDCWD, x, AT_FDCWD, y, UInt32(RENAME_SWAP))
        } }
        guard result == 0 else { throw error("Could not replace Vanta. The original app was not changed.") }
    }

    @MainActor
    static func apply(_ args: [String]) -> Int32 {
        guard args.count == 7, let pid = Int32(args[6]), pid > 1 else { return 1 }
        let target = URL(fileURLWithPath: args[2]).standardizedFileURL
        let root = URL(fileURLWithPath: args[3]).standardizedFileURL
        let previous = args[4], version = args[5]
        guard target.pathExtension == "app", validRoot(root, target: target),
              URL(fileURLWithPath: args[0]).standardizedFileURL.path == root.appendingPathComponent("vanta-update-helper").path else { return 1 }
        let prepared = Prepared(root: root, target: target, version: version, previous: previous)
        let staged = root.appendingPathComponent("Vanta.app")
        var swapped = false
        do {
            try verifyPair(prepared)
            // Wait for the original process to exit. Never replace a running app.
            for _ in 0..<200 {
                if kill(pid, 0) != 0 && errno == ESRCH { break }
                Thread.sleep(forTimeInterval: 0.1)
            }
            guard kill(pid, 0) != 0, errno == ESRCH else { throw error("Vanta did not exit; update cancelled.") }
            try verifyPair(prepared)
            try swap(target, staged); swapped = true
            _ = try run("/usr/bin/open", ["-n",target.path,"--args","--vanta-update-ack",root.appendingPathComponent(marker).path])
            for _ in 0..<300 {
                if fm.fileExists(atPath: root.appendingPathComponent(marker).path) {
                    // The new process completed application startup.
                    try? fm.removeItem(at: root)
                    return 0
                }
                Thread.sleep(forTimeInterval: 0.1)
            }
            let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
                $0.bundleURL?.resolvingSymlinksInPath().path == target.path && !$0.isTerminated
            }
            if running {
                // Do not swap back while a new process is running; keep backup.
                try? "Startup was not confirmed; original Vanta retained in this folder.".write(to: root.appendingPathComponent("update-result.txt"), atomically: true, encoding: .utf8)
                return 1
            }
            throw error("Vanta did not confirm startup.")
        } catch {
            if swapped {
                do { try swap(target, staged) }
                catch {
                    try? "Automatic rollback failed. The original app is in Vanta.app in this folder.".write(to: root.appendingPathComponent("update-result.txt"), atomically: true, encoding: .utf8)
                    return 1
                }
            }
            try? error.localizedDescription.write(to: root.appendingPathComponent("update-result.txt"), atomically: true, encoding: .utf8)
            if kill(pid, 0) != 0, errno == ESRCH { _ = try? run("/usr/bin/open", [target.path]) }
            return 1
        }
    }

    // Only acknowledge a launch marker in a private sibling update directory.
    static func acknowledgeLaunch() {
        let args = CommandLine.arguments
        guard let idx = args.firstIndex(of: "--vanta-update-ack"), args.indices.contains(idx + 1) else { return }
        let output = URL(fileURLWithPath: args[idx+1]).standardizedFileURL
        let target = Bundle.main.bundleURL.resolvingSymlinksInPath().standardizedFileURL
        guard output.lastPathComponent == marker, validRoot(output.deletingLastPathComponent(), target: target) else { return }
        try? Data("OK".utf8).write(to: output, options: [.atomic])
    }
}
