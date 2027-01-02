import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    enum Page { case gallery, player, settings }

    private(set) var page: Page = .gallery
    private(set) var albums: [Album] = []
    private(set) var loadingAlbums = false
    private(set) var albumsError: String?
    private(set) var credentials = Credentials.load()
    let player = PlayerController()
    @ObservationIgnored private var libraryTask: Task<Void, Never>?

    var client: SubsonicClient { SubsonicClient(credentials: credentials) }

    init() {
        if credentials.isConfigured { loadAlbums() }
        else { page = .settings }
    }

    func applySettings(_ settings: Credentials) throws {
        try settings.save()
        credentials = settings
        player.stopAndClear()
        albums = []
        page = .gallery
        loadAlbums()
    }

    func loadAlbums() {
        libraryTask?.cancel()
        loadingAlbums = true
        albumsError = nil
        libraryTask = Task { [client] in
            do {
                let fetched = try await client.fetchAlbums()
                guard !Task.isCancelled else { return }
                albums = fetched
            } catch {
                guard !Task.isCancelled else { return }
                albumsError = error.localizedDescription
            }
            loadingAlbums = false
        }
    }

    func openAlbum(_ album: Album) {
        player.open(album, using: client)
        page = .player
    }

    func goToGallery() {
        if player.tracks.isEmpty { player.stopAndClear() }
        page = .gallery
    }

    func goToSettings() { page = .settings }
    func showPlayer() { page = .player }

    func panelDidOpen() {
        if !player.tracks.isEmpty { page = .player }
    }
}
