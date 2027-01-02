import AppKit
import CryptoKit

/// Cover art, cached in memory and in ~/Library/Caches/AlbumCue.
@MainActor
enum ArtworkLoader {
    private static let memory: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 400
        return cache
    }()

    /// `key` identifies the artwork; the URL can't, because its auth salt changes on every request.
    static func image(key: String, url: URL?) async -> NSImage? {
        if let cached = memory.object(forKey: key as NSString) { return cached }
        guard let url, let data = await data(key: key, url: url),
              let image = NSImage(data: data) else { return nil }
        memory.setObject(image, forKey: key as NSString)
        return image
    }

    /// Detached so file access stays off the main thread.
    private static func data(key: String, url: URL) async -> Data? {
        await Task.detached {
            let directory = URL.cachesDirectory.appending(path: "AlbumCue")
            let name = SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
            let file = directory.appending(path: name)
            if let cached = try? Data(contentsOf: file) { return cached }

            // Subsonic reports errors as JSON with HTTP 200, so check the type before caching.
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  NSImage(data: data) != nil else { return nil }
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
            return data
        }.value
    }
}
