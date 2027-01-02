import SwiftUI

struct GalleryView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private let spacing: CGFloat = 12
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: spacing), count: 2)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            bottomBar
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            if model.player.album != nil {
                PanelButton(title: "Player", symbol: "hifispeaker.fill", action: model.showPlayer)
            }
            Spacer()
            PanelButton(title: "Settings", symbol: "gearshape", action: model.goToSettings)
        }
        .padding([.horizontal, .bottom], PanelLayout.padding)
    }

    @ViewBuilder
    private var content: some View {
        if !model.albums.isEmpty {
            ScrollView {
                LazyVGrid(columns: columns, spacing: spacing) {
                    ForEach(model.albums) { album in
                        AlbumCard(album: album)
                            .onTapGesture {
                                model.openAlbum(album)
                                dismiss()
                            }
                    }
                }
                .padding([.horizontal, .top], PanelLayout.padding)
                .padding(.bottom, PanelLayout.buttonBarHeight)
            }
            .scrollIndicators(.never)
        } else if model.loadingAlbums {
            ProgressView("Loading albums…")
                .controlSize(.small)
        } else if let error = model.albumsError {
            VStack(spacing: 8) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 24))
                    .foregroundStyle(.secondary)
                Text(error)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                Button("Retry", action: model.loadAlbums)
                    .controlSize(.small)
            }
            .padding(.horizontal, PanelLayout.padding)
        } else {
            Text("No albums found")
                .foregroundStyle(.secondary)
        }
    }
}

private struct AlbumCard: View {
    let album: Album

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ArtworkView(album: album, size: 300)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
            Text(album.name ?? "Untitled")
                .font(.system(size: 11, weight: .medium))
            Text(album.artist ?? "")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
