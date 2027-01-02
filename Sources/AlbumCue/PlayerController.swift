import AVFoundation
import Combine
import Observation

@MainActor @Observable
final class PlayerController {
    private(set) var album: Album?
    private(set) var tracks: [Track] = []
    private(set) var isPlaying = false
    private(set) var currentTime = 0.0
    private(set) var duration = 0.0
    private(set) var errorMessage: String?
    private var index = 0

    @ObservationIgnored private let player = AVPlayer()
    @ObservationIgnored private var client: SubsonicClient?
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var timeObserver: Any?
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()

    var currentTrack: Track? {
        tracks.indices.contains(index) ? tracks[index] : nil
    }

    init() {
        player.actionAtItemEnd = .pause

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            MainActor.assumeIsolated { self?.updateProgress(time) }
        }

        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                let item = notification.object as? AVPlayerItem
                MainActor.assumeIsolated {
                    guard let self, let item, item === self.player.currentItem else { return }
                    // Mark the end explicitly so a click after the last track replays it.
                    self.currentTime = self.duration
                    self.next()
                }
            }
            .store(in: &cancellables)

        player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                MainActor.assumeIsolated { self?.isPlaying = status == .playing }
            }
            .store(in: &cancellables)
    }

    func open(_ album: Album, using client: SubsonicClient) {
        stopAndClear()
        self.album = album
        self.client = client
        loadTask = Task {
            do {
                let fetched = try await client.fetchTracks(albumId: album.id)
                guard !Task.isCancelled else { return }
                tracks = fetched
                if fetched.isEmpty {
                    errorMessage = "This album has no tracks."
                } else {
                    playTrack(at: 0)
                }
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = error.localizedDescription
            }
        }
    }

    func stopAndClear() {
        loadTask?.cancel()
        player.pause()
        player.replaceCurrentItem(with: nil)
        album = nil
        tracks = []
        index = 0
        currentTime = 0
        duration = 0
        errorMessage = nil
    }

    func togglePlayPause() {
        if isPlaying {
            player.pause()
        } else {
            if duration > 0 && currentTime >= duration - 0.25 { restart() }
            player.play()
        }
    }

    func next() {
        if index + 1 < tracks.count { playTrack(at: index + 1) }
    }

    func previous() {
        if currentTime <= 3 && index > 0 {
            playTrack(at: index - 1)
        } else {
            restart()
        }
    }

    private func playTrack(at newIndex: Int) {
        index = newIndex
        let track = tracks[newIndex]
        guard let url = client?.streamURL(id: track.id) else {
            errorMessage = "Invalid server URL."
            return
        }
        currentTime = 0
        duration = Double(track.duration ?? 0)
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.play()
    }

    private func restart() {
        currentTime = 0
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    private func updateProgress(_ time: CMTime) {
        guard let item = player.currentItem else { return }
        if time.isNumeric { currentTime = max(0, time.seconds) }
        if item.duration.isNumeric && item.duration.seconds > 0 { duration = item.duration.seconds }
    }
}
