import SwiftUI

enum PanelLayout {
    static let size: CGFloat = 300
    static let padding: CGFloat = 14
    static let buttonSize: CGFloat = 32
    static let buttonBarHeight = padding * 2 + buttonSize
    static let barHeight: CGFloat = 3
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            switch model.page {
            case .gallery: GalleryView()
            case .player: PlayerView()
            case .settings: SettingsView()
            }
        }
        .frame(width: PanelLayout.size, height: PanelLayout.size)
        .onAppear { model.panelDidOpen() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            model.panelDidOpen()
        }
    }
}

struct PanelButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.body.weight(.medium))
                .frame(width: PanelLayout.buttonSize, height: PanelLayout.buttonSize)
                .contentShape(Circle())
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .help(title)
    }
}

extension View {
    func playerOverlay() -> some View {
        glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct ArtworkView: View {
    @Environment(AppModel.self) private var model
    let album: Album?
    let size: Int
    @State private var image: NSImage?

    private var artworkID: String? { album.map { $0.coverArt ?? $0.id } }

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.secondary.opacity(0.12)
                Image(systemName: "music.note")
                    .font(.system(size: 24))
                    .foregroundStyle(.secondary)
            }
        }
        .task(id: artworkID) {
            guard let artworkID else {
                image = nil
                return
            }
            let client = model.client
            let loaded = await ArtworkLoader.image(
                key: "\(client.credentials.serverURL)|\(artworkID)|\(size)",
                url: client.coverArtURL(id: artworkID, size: size)
            )
            if !Task.isCancelled { image = loaded }
        }
    }
}
