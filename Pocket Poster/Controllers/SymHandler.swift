//
//  SymHandler.swift
//  Pocket Poster
//
//  Created by lemin on 5/31/25.
//

import Foundation

/// Small persistent diagnostic log for on-device troubleshooting.
enum DiagnosticLogStore {
    private static let key = "PocketPosterDiagnosticLogs"
    private static let lock = NSLock()
    private static let maximumEntries = 500

    static func log(_ message: String) {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        lock.lock()
        defer { lock.unlock() }
        var entries = UserDefaults.standard.stringArray(forKey: key) ?? []
        entries.append("[\(timestamp)] \(message)")
        if entries.count > maximumEntries {
            entries.removeFirst(entries.count - maximumEntries)
        }
        UserDefaults.standard.set(entries, forKey: key)
    }

    static func entries() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func clear() {
        lock.lock()
        defer { lock.unlock() }
        UserDefaults.standard.removeObject(forKey: key)
    }

    static func exportText() -> String {
        entries().joined(separator: "\n")
    }
}

class SymHandler {
    // MARK: URL Getter Operations
    static func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        return documentsDirectory
    }
    
    static func getLCDocumentsDirectory() -> URL {
        let lcPath = ProcessInfo.processInfo.environment["LC_HOME_PATH"]
        if let lcPath = lcPath {
            return URL(fileURLWithPath: "\(lcPath)/Documents")
        }
        return getDocumentsDirectory()
    }
    
    static func getPosterBoardHashURL() -> URL {
        return getLCDocumentsDirectory().appendingPathComponent("NuggetPosterBoardHash")
    }
    static func getCarPlayHashURL() -> URL {
        return getLCDocumentsDirectory().appendingPathComponent("NuggetCarPlayWallpaperHash")
    }
    
    private static func getSymlinkURL() -> URL {
        return getLCDocumentsDirectory().appendingPathComponent(".Trash", conformingTo: .symbolicLink)
    }
    
    // MARK: Symlink Creation
    static func createSymlink(to path: String) throws -> URL {
        // returns the url of the symlink
        let symURL = getSymlinkURL()
        cleanup()
        
        // create the symlink to the hashed app folder
        try FileManager.default.createSymbolicLink(at: symURL, withDestinationURL: URL(fileURLWithPath: path, isDirectory: true))
        
        return symURL
    }
    
    static func createAppSymlink(for appHash: String) throws -> URL {
        return try createSymlink(to: "/var/mobile/Containers/Data/Application/\(appHash)")
    }
    
    static func getExtensionVersion() -> String {
        if #available(iOS 17.0, *) {
            return "61"
        }
        return "59"
    }
    
    // MARK: worse_query access
    private static let worseQueryAppGroupPrefix = "group.catmelonllc.Pocket-Poster-Worse-Query"

    /// SideStore may append the signing team's identifier to custom App Group IDs.
    /// Read the signed entitlements from this app's Mach-O code signature so we use
    /// the exact identifier authorized by the installed provisioning profile.
    static func resolvedWorseQueryAppGroup() throws -> String {
        DiagnosticLogStore.log("Checking signed App Group entitlements.")
        // LiveContainer runs guest apps inside the host process. The guest
        // binary's embedded entitlements are not necessarily the entitlements
        // that the running process can actually use. Resolve from the host's
        // authorized App Groups and let containerd identify the real path.
        if ProcessInfo.processInfo.environment["LC_HOME_PATH"] != nil {
            guard let group = worse_query_resolve_app_group() else {
                DiagnosticLogStore.log("LiveContainer exposes no usable App Group entitlement to the guest process.")
                throw WorseQueryError.appGroupEntitlementMissing
            }
            DiagnosticLogStore.log("Resolved LiveContainer host App Group: \\(group).")
            return group
        }

        let entitlements = try signedEntitlements()
        guard let groups = entitlements["com.apple.security.application-groups"] as? [String],
              let group = groups.first(where: {
                  $0 == worseQueryAppGroupPrefix || $0.hasPrefix(worseQueryAppGroupPrefix + ".")
              }) else {
            DiagnosticLogStore.log("App Group entitlement missing. Entitlement keys: \(entitlements.keys.sorted().joined(separator: ", ")).")
            throw WorseQueryError.appGroupEntitlementMissing
        }
        DiagnosticLogStore.log("Found matching App Group entitlement: \(group).")

        guard FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: group
        ) != nil else {
            DiagnosticLogStore.log("App Group container unavailable for \(group).")
            throw WorseQueryError.appGroupContainerUnavailable(group)
        }

        DiagnosticLogStore.log("App Group container is available.")
        return group
    }

    /// Extract the XML entitlements blob from the running app's Mach-O signature.
    /// iOS does not expose the macOS SecTask entitlement API as a public API.
    private static func signedEntitlements() throws -> [String: Any] {
        guard let executablePath = Bundle.main.executablePath else {
            DiagnosticLogStore.log("Bundle.main.executablePath is unavailable.")
            throw WorseQueryError.signedEntitlementsUnavailable
        }

        let executable: Data
        do {
            executable = try Data(contentsOf: URL(fileURLWithPath: executablePath))
        } catch {
            DiagnosticLogStore.log("Could not read the app executable: \(error.localizedDescription)")
            throw WorseQueryError.signedEntitlementsUnavailable
        }

        DiagnosticLogStore.log("Read app executable (\(executable.count) bytes); parsing Mach-O signature.")
        // Current iOS device executables use the 64-bit little-endian Mach-O format.
        guard readUInt32LE(executable, at: 0) == 0xfeedfacf,
              let commandCount = readUInt32LE(executable, at: 16) else {
            DiagnosticLogStore.log("Executable is not a supported 64-bit little-endian Mach-O binary.")
            throw WorseQueryError.signedEntitlementsUnavailable
        }
        DiagnosticLogStore.log("Mach-O load commands: \(commandCount).")

        var commandOffset = 32
        for _ in 0..<Int(commandCount) {
            guard let command = readUInt32LE(executable, at: commandOffset),
                  let commandSize = readUInt32LE(executable, at: commandOffset + 4),
                  commandSize >= 8 else {
                throw WorseQueryError.signedEntitlementsUnavailable
            }

            if command == 0x1d { // LC_CODE_SIGNATURE
                guard let dataOffset = readUInt32LE(executable, at: commandOffset + 8),
                      let dataSize = readUInt32LE(executable, at: commandOffset + 12) else {
                    throw WorseQueryError.signedEntitlementsUnavailable
                }

                let start = Int(dataOffset)
                let end = start + Int(dataSize)
                guard start >= 0, end <= executable.count,
                      let entitlements = entitlementsBlob(
                        in: executable.subdata(in: start..<end)
                      ) else {
                    throw WorseQueryError.signedEntitlementsUnavailable
                }
                DiagnosticLogStore.log("Successfully parsed embedded code-signature entitlements.")
                return entitlements
            }

            commandOffset += Int(commandSize)
        }

        DiagnosticLogStore.log("LC_CODE_SIGNATURE was not found or its entitlements could not be parsed.")
        throw WorseQueryError.signedEntitlementsUnavailable
    }

    private static func entitlementsBlob(in signature: Data) -> [String: Any]? {
        // CSMAGIC_EMBEDDED_SIGNATURE and CSMAGIC_EMBEDDED_ENTITLEMENTS are big-endian.
        guard readUInt32BE(signature, at: 0) == 0xfade0cc0,
              let count = readUInt32BE(signature, at: 8) else {
            return nil
        }

        for index in 0..<Int(count) {
            let indexOffset = 12 + index * 8
            guard let blobOffset = readUInt32BE(signature, at: indexOffset + 4) else {
                return nil
            }

            let offset = Int(blobOffset)
            guard readUInt32BE(signature, at: offset) == 0xfade7171,
                  let blobLength = readUInt32BE(signature, at: offset + 4) else {
                continue
            }

            let plistStart = offset + 8
            let plistEnd = offset + Int(blobLength)
            guard blobLength >= 8, plistEnd <= signature.count else {
                return nil
            }

            let plistData = signature.subdata(in: plistStart..<plistEnd)
            return try? PropertyListSerialization.propertyList(
                from: plistData,
                options: [],
                format: nil
            ) as? [String: Any]
        }

        return nil
    }

    private static func readUInt32LE(_ data: Data, at offset: Int) -> UInt32? {
        guard offset >= 0, offset + 4 <= data.count else { return nil }
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }

    private static func readUInt32BE(_ data: Data, at offset: Int) -> UInt32? {
        guard offset >= 0, offset + 4 <= data.count else { return nil }
        return (UInt32(data[offset]) << 24)
            | (UInt32(data[offset + 1]) << 16)
            | (UInt32(data[offset + 2]) << 8)
            | UInt32(data[offset + 3])
    }

    static func getDescriptorsURL(appHash: String, ext: String) -> URL {
        let extVer = getExtensionVersion()
        return URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/\(appHash)/Library/Application Support/PRBPosterExtensionDataStore/\(extVer)/Extensions/\(ext)/descriptors", isDirectory: true)
    }

    enum WorseQueryError: LocalizedError {
        case signedEntitlementsUnavailable
        case appGroupEntitlementMissing
        case appGroupContainerUnavailable(String)
        case extensionDenied(Int64)
        case pathEnumerationFailed
        case noCandidateContainers
        case posterBoardNotFound

        var errorDescription: String? {
            switch self {
            case .signedEntitlementsUnavailable:
                return "Pocket Poster could not read its signed App Group entitlements from the installed app binary."
            case .appGroupEntitlementMissing:
                if ProcessInfo.processInfo.environment["LC_HOME_PATH"] != nil {
                    return "LiveContainer is not exposing an authorized App Group to Worse Poster. Re-sign or reinstall LiveContainer with SideStore or AltStore using a profile that includes an App Group entitlement, then launch Worse Poster again."
                }
                return "The installed app does not have the Pocket Poster worse_query App Group entitlement. Re-sign it with a provisioning method that preserves and provisions App Groups (for example, SideStore)."
            case .appGroupContainerUnavailable(let group):
                return "The signed App Group '\(group)' is not available to this installation. Check that the signing profile provisions this App Group."
            case .extensionDenied(let code):
                return "worse_query could not access a container (error \(code)). Check the App Group entitlement and provisioning profile."
            case .pathEnumerationFailed:
                return "pathleak could not enumerate application containers."
            case .noCandidateContainers:
                return "pathleak completed, but found no application-container paths. Check the filesystem and path-filter diagnostics."
            case .posterBoardNotFound:
                return "The PosterBoard app container was not found."
            }
        }
    }

    static func withWorseQueryAccess<T>(to targetURL: URL, operation: (URL) throws -> T) throws -> T {
        DiagnosticLogStore.log("Requesting worse_query access for: \(targetURL.path)")
        let appGroup = try resolvedWorseQueryAppGroup()
        // iOS 26.x App Group queries require the alternate container-manager flags.
        let alternateFlags = ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27
        let handle = worse_query(targetURL.path, appGroup, alternateFlags, false)
        guard handle >= 0 else {
            DiagnosticLogStore.log("worse_query access denied with result \(handle).")
            throw WorseQueryError.extensionDenied(handle)
        }
        DiagnosticLogStore.log("worse_query access granted (handle \(handle)).")
        defer { worse_query_release(handle) }
        return try operation(targetURL)
    }

    static func detectPosterBoardAppHash() throws -> String {
        DiagnosticLogStore.log("Starting PosterBoard app hash detection.")
        DiagnosticLogStore.log("Device OS: \(ProcessInfo.processInfo.operatingSystemVersionString)")
        // Validate the App Group before starting the potentially long inode scan.
        let appGroup = try resolvedWorseQueryAppGroup()
        let alternateFlags = ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27
        let files = FileManager.default
        let baselineURL = files.temporaryDirectory.appendingPathComponent(".wq-baseline-\(UUID().uuidString)")
        try "worse_query".write(to: baselineURL, atomically: true, encoding: .utf8)
        defer { try? files.removeItem(at: baselineURL) }

        var baselineInfo = stat()
        guard stat(baselineURL.path, &baselineInfo) == 0 else {
            DiagnosticLogStore.log("Could not stat the temporary baseline file.")
            throw WorseQueryError.pathEnumerationFailed
        }
        DiagnosticLogStore.log("Created baseline file; inode: \(baselineInfo.st_ino).")

        let scanStartedAt = Date()
        DiagnosticLogStore.log("Starting pathleak scan: 1...\(baselineInfo.st_ino) inode values; progress logged every 5,000,000.")
        guard let candidates = pathleak(
            "/var/mobile/Containers/Data/Application",
            baselineURL.path,
            baselineInfo.st_ino,
            { scanned, total in
                let elapsed = Date().timeIntervalSince(scanStartedAt)
                let percent = total > 0 ? (Double(scanned) / Double(total)) * 100 : 0
                let rate = elapsed > 0 ? Double(scanned) / elapsed : 0
                DiagnosticLogStore.log(
                    String(
                        format: "pathleak progress: %llu/%llu (%.1f%%), elapsed %.1fs, %.0f inode checks/sec.",
                        scanned, total, percent, elapsed, rate
                    )
                )
            },
            { message in
                DiagnosticLogStore.log("pathleak diagnostic: \(message)")
            }
        ) else {
            DiagnosticLogStore.log("pathleak returned nil after %.1fs.".replacingOccurrences(of: "%.1f", with: String(format: "%.1f", Date().timeIntervalSince(scanStartedAt))))
            throw WorseQueryError.pathEnumerationFailed
        }
        DiagnosticLogStore.log("pathleak finished in \(String(format: "%.1f", Date().timeIntervalSince(scanStartedAt)))s.")
        DiagnosticLogStore.log("pathleak returned \(candidates.count) candidate container(s).")
        guard !candidates.isEmpty else {
            DiagnosticLogStore.log("No candidate containers were found; worse_query was not called.")
            throw WorseQueryError.noCandidateContainers
        }

        var consumedAtLeastOneExtension = false
        var candidateIndex = 0
        for candidate in candidates {
            candidateIndex += 1
            let handle = worse_query(candidate, appGroup, alternateFlags, false)
            guard handle >= 0 else {
                DiagnosticLogStore.log("Candidate \(candidateIndex)/\(candidates.count): worse_query denied access (\(handle)).")
                continue
            }
            consumedAtLeastOneExtension = true

            var buffer = [CChar](repeating: 0, count: 512)
            let length = getxattr(candidate, "com.apple.containermanager.identifier", &buffer, 511, 0, 0)
            let bundleIdentifier = length > 0 ? String(cString: buffer) : ""
            worse_query_release(handle)
            DiagnosticLogStore.log("Candidate \(candidateIndex)/\(candidates.count): bundle ID = \(bundleIdentifier.isEmpty ? "<unavailable>" : bundleIdentifier).")

            if bundleIdentifier == "com.apple.PosterBoard" {
                let appHash = URL(fileURLWithPath: candidate).lastPathComponent
                DiagnosticLogStore.log("SUCCESS: PosterBoard app hash detected: \(appHash)")
                return appHash
            }
        }

        if !consumedAtLeastOneExtension {
            DiagnosticLogStore.log("No candidate container could be opened by worse_query.")
            throw WorseQueryError.extensionDenied(-1)
        }
        DiagnosticLogStore.log("Container access worked, but no com.apple.PosterBoard container was found.")
        throw WorseQueryError.posterBoardNotFound
    }

    static func cleanup() {
        // remove the symlink if it exists
        let symURL = getSymlinkURL()
        // remove existing symlink
        try? FileManager.default.removeItem(at: symURL)
    }
}
