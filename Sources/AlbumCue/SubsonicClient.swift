import Foundation
import CryptoKit

private enum ClientError: LocalizedError {
    case invalidURL, invalidResponse, http(Int), server(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL."
        case .invalidResponse: return "Invalid response from server."
        case .http(let code): return "Server returned HTTP \(code)."
        case .server(let code, let message): return "\(message) (code \(code))"
        }
    }
}

private struct Envelope: Decodable {
    enum CodingKeys: String, CodingKey { case response = "subsonic-response" }
    let response: Response

    struct Response: Decodable {
        struct Failure: Decodable { let code: Int; let message: String }
        struct Albums: Decodable { let album: [Album]? }
        struct Songs: Decodable { let song: [Track]? }

        let status: String
        let error: Failure?
        let albumList2: Albums?
        let album: Songs?
    }
}

struct SubsonicClient {
    let credentials: Credentials

    private func makeURL(_ endpoint: String, _ params: [String: String] = [:]) -> URL? {
        var base = credentials.serverURL.trimmed
        while base.hasSuffix("/") { base.removeLast() }
        guard var comps = URLComponents(string: "\(base)/rest/\(endpoint)") else { return nil }

        let salt = UUID().uuidString
        let token = Insecure.MD5.hash(data: Data((credentials.password + salt).utf8))
            .map { String(format: "%02x", $0) }.joined()
        var items = ["v": "1.16.1", "c": "AlbumCue", "f": "json",
                     "u": credentials.username, "s": salt, "t": token]
        items.merge(params) { existing, _ in existing }
        comps.queryItems = items.map { URLQueryItem(name: $0.key, value: $0.value) }
        return comps.url
    }

    func coverArtURL(id: String, size: Int) -> URL? {
        makeURL("getCoverArt", ["id": id, "size": String(size)])
    }

    func streamURL(id: String) -> URL? {
        makeURL("stream", ["id": id])
    }

    private func request(_ endpoint: String, _ params: [String: String] = [:]) async throws -> Envelope.Response {
        guard let url = makeURL(endpoint, params) else { throw ClientError.invalidURL }
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 30))
        guard let http = response as? HTTPURLResponse else { throw ClientError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw ClientError.http(http.statusCode) }
        let body = try JSONDecoder().decode(Envelope.self, from: data).response
        if let error = body.error { throw ClientError.server(error.code, error.message) }
        guard body.status == "ok" else { throw ClientError.invalidResponse }
        return body
    }

    func ping() async throws {
        _ = try await request("ping")
    }

    func fetchAlbums() async throws -> [Album] {
        var albums: [Album] = []
        while albums.count < 100_000 {
            try Task.checkCancellation()
            let body = try await request("getAlbumList2", [
                "type": "alphabeticalByName", "size": "500", "offset": String(albums.count)
            ])
            guard let batch = body.albumList2?.album, !batch.isEmpty else { break }
            albums += batch
        }
        return albums.sorted {
            let byArtist = ($0.artist ?? "").localizedStandardCompare($1.artist ?? "")
            if byArtist != .orderedSame { return byArtist == .orderedAscending }
            return ($0.name ?? "").localizedStandardCompare($1.name ?? "") == .orderedAscending
        }
    }

    func fetchTracks(albumId: String) async throws -> [Track] {
        let body = try await request("getAlbum", ["id": albumId])
        return (body.album?.song ?? []).sorted {
            ($0.discNumber ?? 1, $0.track ?? 0, $0.title ?? "") <
            ($1.discNumber ?? 1, $1.track ?? 0, $1.title ?? "")
        }
    }
}
