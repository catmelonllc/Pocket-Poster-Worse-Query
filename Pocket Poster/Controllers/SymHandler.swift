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
    static let worseQueryAppGroup = "group.catmelonllc.Pocket-Poster-Worse-Query"

    static func getDescriptorsURL(appHash: String, ext: String) -> URL {
        let extVer = getExtensionVersion()
        return URL(fileURLWithPath: "/var/mobile/Containers/Data/Application/\\(appHash)/Library/Application Support/PRBPosterExtensionDataStore/\\(extVer)/Extensions/\\(ext)/descriptors", isDirectory: true)
    }

    enum WorseQueryError: LocalizedError {
        case extensionDenied(Int64)

        var errorDescription: String? {
            switch self {
            case .extensionDenied(let code):
                return "worse_query could not access the PosterBoard descriptors directory (error \\(code)). Check the App Group entitlement and target path."
            }
        }
    }

    static func withWorseQueryAccess<T>(to targetURL: URL, operation: (URL) throws -> T) throws -> T {
        // iOS 27.x uses the standard flags; alternate flags are only for iOS 26.x App Group paths.
        let handle = worse_query(targetURL.path as NSString, worseQueryAppGroup as NSString, false, false)
        guard handle >= 0 else {
            throw WorseQueryError.extensionDenied(handle)
        }
        defer { worse_query_release(handle) }
        return try operation(targetURL)
    }

    static func createDescriptorsSymlink(appHash: String, ext: String) throws -> URL {
        // Kept for the separate legacy CarPlay/symlink path. PosterBoard writes use worse_query.
        let target = getDescriptorsURL(appHash: appHash, ext: ext)
        return try createSymlink(to: target.path)
    }
    
    static func cleanup() {
        // remove the symlink if it exists
        let symURL = getSymlinkURL()
        // remove existing symlink
        try? FileManager.default.removeItem(at: symURL)
    }
}
