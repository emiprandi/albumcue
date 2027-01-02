import Foundation

struct Credentials: Codable {
    var serverURL = ""
    var username = ""
    var password = ""

    var isConfigured: Bool { !serverURL.trimmed.isEmpty && !username.trimmed.isEmpty }

    private static let file = URL.applicationSupportDirectory
        .appending(path: "AlbumCue/settings.json")

    static func load() -> Credentials {
        guard let data = try? Data(contentsOf: file),
              let saved = try? JSONDecoder().decode(Self.self, from: data) else { return Credentials() }
        return saved
    }

    func save() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true,
                               attributes: [.posixPermissions: 0o700])
        try JSONEncoder().encode(self).write(to: Self.file, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: Self.file.path)
    }
}

struct Album: Decodable, Identifiable {
    let id: String
    let name: String?
    let artist: String?
    let coverArt: String?
}

struct Track: Decodable, Identifiable {
    let id: String
    let title: String?
    let album: String?
    let artist: String?
    let track: Int?
    let discNumber: Int?
    let duration: Int?
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
