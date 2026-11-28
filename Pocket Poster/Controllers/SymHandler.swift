//
//  SymHandler.swift
//  Pocket Poster
//
//  Created by lemin on 5/31/25.
//

import Foundation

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
        let entitlements = try signedEntitlements()
        guard let groups = entitlements["com.apple.security.application-groups"] as? [String],
              let group = groups.first(where: {
                  $0 == worseQueryAppGroupPrefix || $0.hasPrefix(worseQueryAppGroupPrefix + ".")
              }) else {
            throw WorseQueryError.appGroupEntitlementMissing
        }

        guard FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: group
        ) != nil else {
            throw WorseQueryError.appGroupContainerUnavailable(group)
        }

        return group
    }

    /// Extract the XML entitlements blob from the running app's Mach-O signature.
    /// iOS does not expose the macOS SecTask entitlement API as a public API.
    private static func signedEntitlements() throws -> [String: Any] {
        guard let executablePath = Bundle.main.executablePath else {
            throw WorseQueryError.signedEntitlementsUnavailable
        }

        let executable: Data
        do {
            executable = try Data(contentsOf: URL(fileURLWithPath: executablePath))
        } catch {
            throw WorseQueryError.signedEntitlementsUnavailable
        }

        // Current iOS device executables use the 64-bit little-endian Mach-O format.
        guard readUInt32LE(executable, at: 0) == 0xfeedfacf,
              let commandCount = readUInt32LE(executable, at: 16) else {
            throw WorseQueryError.signedEntitlementsUnavailable
        }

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
                return entitlements
            }

            commandOffset += Int(commandSize)
        }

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
        case posterBoardNotFound

        var errorDescription: String? {
            switch self {
            case .signedEntitlementsUnavailable:
                return "Pocket Poster could not read its signed App Group entitlements from the installed app binary."
            case .appGroupEntitlementMissing:
                return "The installed app does not have the Pocket Poster worse_query App Group entitlement. Re-sign it with a provisioning method that preserves and provisions App Groups (for example, SideStore)."
            case .appGroupContainerUnavailable(let group):
                return "The signed App Group '\(group)' is not available to this installation. Check that the signing profile provisions this App Group."
            case .extensionDenied(let code):
                return "worse_query could not access a container (error \(code)). Check the App Group entitlement and provisioning profile."
            case .pathEnumerationFailed:
                return "pathleak could not enumerate application containers."
            case .posterBoardNotFound:
                return "The PosterBoard app container was not found."
            }
        }
    }

    static func withWorseQueryAccess<T>(to targetURL: URL, operation: (URL) throws -> T) throws -> T {
        let appGroup = try resolvedWorseQueryAppGroup()
        // iOS 27.x uses the standard flags; alternate flags are only for iOS 26.x App Group paths.
        let handle = worse_query(targetURL.path, appGroup, false, false)
        guard handle >= 0 else {
            throw WorseQueryError.extensionDenied(handle)
        }
        defer { worse_query_release(handle) }
        return try operation(targetURL)
    }

    static func detectPosterBoardAppHash() throws -> String {
        let files = FileManager.default
        let baselineURL = files.temporaryDirectory.appendingPathComponent(".wq-baseline-\(UUID().uuidString)")
        try "worse_query".write(to: baselineURL, atomically: true, encoding: .utf8)
        defer { try? files.removeItem(at: baselineURL) }

        var baselineInfo = stat()
        guard stat(baselineURL.path, &baselineInfo) == 0 else {
            throw WorseQueryError.pathEnumerationFailed
        }

        guard let candidates = pathleak("/var/mobile/Containers/Data/Application", baselineInfo.st_ino) else {
            throw WorseQueryError.pathEnumerationFailed
        }

        let appGroup = try resolvedWorseQueryAppGroup()
        var consumedAtLeastOneExtension = false
        for candidate in candidates {
            let handle = worse_query(candidate, appGroup, false, false)
            guard handle >= 0 else { continue }
            consumedAtLeastOneExtension = true

            var buffer = [CChar](repeating: 0, count: 512)
            let length = getxattr(candidate, "com.apple.containermanager.identifier", &buffer, 511, 0, 0)
            let bundleIdentifier = length > 0 ? String(cString: buffer) : ""
            worse_query_release(handle)

            if bundleIdentifier == "com.apple.PosterBoard" {
                return URL(fileURLWithPath: candidate).lastPathComponent
            }
        }

        if !consumedAtLeastOneExtension {
            throw WorseQueryError.extensionDenied(-1)
        }
        throw WorseQueryError.posterBoardNotFound
    }

    static func cleanup() {
        // remove the symlink if it exists
        let symURL = getSymlinkURL()
        // remove existing symlink
        try? FileManager.default.removeItem(at: symURL)
    }
}
