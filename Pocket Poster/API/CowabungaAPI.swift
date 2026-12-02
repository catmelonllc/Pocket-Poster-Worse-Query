//
//  CowabungaAPI.swift
//  Pocket Poster
//
//  Created by lemin on 7/15/25.
//

import UIKit

enum FilterType: String, CaseIterable {
    case random = "Random"
    case newest = "Newest"
    case oldest = "Oldest"
}

private struct CAPlaygroundCatalog: Decodable {
    let baseURL: String
    let wallpapers: [CAPlaygroundWallpaper]

    enum CodingKeys: String, CodingKey {
        case baseURL = "base_url"
        case wallpapers
    }
}

private struct CAPlaygroundWallpaper: Decodable {
    let name: String
    let description: String?
    let creator: String?
    let file: String
    let preview: String
    let date: Int64?
}

class CowabungaAPI: ObservableObject {

    static let shared = CowabungaAPI()

    private let nuggetBaseURL = "https://raw.githubusercontent.com/SerStars/nugget-wallpapers/"
    private let caPlaygroundCatalogURL = URL(string: "https://raw.githubusercontent.com/CAPlayground/wallpapers/refs/heads/main/wallpapers.json")!
    var serverURL = ""
    var session = URLSession.shared

    func fetchWallpapers(type: DownloadableWallpaper.WallpaperType) async throws -> [DownloadableWallpaper] {
        if type == .template {
            return try await fetchCAPlaygroundWallpapers()
        }

        let request = URLRequest(url: .init(string: serverURL + "wallpapers-\(type.rawValue).json")!)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw APIError.connectionFailed }
        let wallpapers = try JSONDecoder().decode([DownloadableWallpaper].self, from: data)

        for wallpaper in wallpapers {
            wallpaper.type = type
        }
        return wallpapers
    }

    private func fetchCAPlaygroundWallpapers() async throws -> [DownloadableWallpaper] {
        let (data, response) = try await session.data(from: caPlaygroundCatalogURL)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw APIError.connectionFailed }

        let catalog = try JSONDecoder().decode(CAPlaygroundCatalog.self, from: data)
        return catalog.wallpapers.map { item in
            DownloadableWallpaper(
                name: item.name,
                description: item.description,
                authors: item.creator,
                preview: URL(string: item.preview, relativeTo: URL(string: catalog.baseURL))!.absoluteURL.absoluteString,
                url: URL(string: item.file, relativeTo: URL(string: catalog.baseURL))!.absoluteURL.absoluteString,
                version: "1",
                date: item.date
            )
        }
    }

    func filterWallpapers(wallpapers: [DownloadableWallpaper], filterType: FilterType) -> [DownloadableWallpaper] {
        switch filterType {
        case .random:
            return wallpapers.shuffled()
        case .newest:
            if wallpapers.allSatisfy({ $0.date != nil }) {
                return wallpapers.sorted { ($0.date ?? 0) > ($1.date ?? 0) }
            }
            return wallpapers.reversed()
        case .oldest:
            if wallpapers.allSatisfy({ $0.date != nil }) {
                return wallpapers.sorted { ($0.date ?? 0) < ($1.date ?? 0) }
            }
            return wallpapers
        }
    }

    func getCommitHash() async throws -> String {
        let request = URLRequest(url: .init(string: "https://api.github.com/repos/SerStars/nugget-wallpapers/commits/main")!)

        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw APIError.connectionFailed }
        guard let repoinfo = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else { throw APIError.repoHashError }
        guard let hash = repoinfo["sha"] as? String else { throw APIError.repoHashError }
        return hash
    }

    func getDownloadURLForWallpaper(wallpaper: DownloadableWallpaper) -> URL {
        if wallpaper.url.hasPrefix("https://") {
            return URL(string: wallpaper.url)!
        }
        return URL(string: serverURL + wallpaper.url)!
    }

    func getPreviewURLForWallpaper(wallpaper: DownloadableWallpaper) -> URL {
        if wallpaper.preview.hasPrefix("https://") {
            return URL(string: wallpaper.preview)!
        }
        return URL(string: serverURL + wallpaper.preview)!
    }

    init() {
        Task {
            do {
                let hash = try await getCommitHash()
                serverURL = nuggetBaseURL + hash + "/"
            } catch {
                await UIApplication.shared.alert(body: error.localizedDescription)
            }
        }
    }
}
