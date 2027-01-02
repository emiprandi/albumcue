import SwiftUI

struct PlayerView: View {
    @Environment(AppModel.self) private var model
    @State private var isHovering = false

    private var player: PlayerController { model.player }

    var body: some View {
        // Artwork: click plays/pauses, horizontal swipe skips tracks.
        ArtworkView(album: player.album, size: 600)
            .frame(width: PanelLayout.size, height: PanelLayout.size)
            .clipped()
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onEnded { handleDrag($0.translation) })
            .overlay { statusOverlay }
            .overlay {
                // Only an indicator: clicks pass through to the artwork, which toggles playback.
                if !player.tracks.isEmpty && player.errorMessage == nil {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 24))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 60, height: 60)
                        .glassEffect(.regular, in: Circle())
                        .opacity(isHovering ? 1 : 0)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topLeading) {
                PanelButton(title: "Back to albums", symbol: "chevron.left", action: model.goToGallery)
                    .padding(PanelLayout.padding)
                    .opacity(isHovering ? 1 : 0)
                    .allowsHitTesting(isHovering)
            }
            .overlay(alignment: .bottom) {
                info
                    .padding(.horizontal, PanelLayout.padding)
                    .padding(.bottom, PanelLayout.barHeight + PanelLayout.padding)
                    .opacity(isHovering ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .bottom) {
                if !player.tracks.isEmpty { ProgressBar(player: player) }
            }
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.15)) { isHovering = hovering }
            }
    }

    private func handleDrag(_ drag: CGSize) {
        guard !player.tracks.isEmpty else { return }
        if abs(drag.width) < 5 && abs(drag.height) < 5 {
            player.togglePlayPause()
        } else if abs(drag.width) >= 26 && abs(drag.width) > abs(drag.height) {
            if drag.width > 0 { player.previous() } else { player.next() }
        }
    }

    @ViewBuilder
    private var statusOverlay: some View {
        if let error = player.errorMessage {
            Text(error)
                .font(.system(size: 12))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 22)
                .padding(.vertical, 8)
                .playerOverlay()
                .padding(PanelLayout.padding)
        } else if player.tracks.isEmpty {
            VStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text("Loading tracks…").font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .playerOverlay()
        }
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(player.currentTrack?.title ?? player.album?.name ?? "")
                .font(.headline)
                .lineLimit(3)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .playerOverlay()
    }

    private var subtitle: String {
        [player.currentTrack?.artist ?? player.album?.artist,
         player.currentTrack?.album ?? player.album?.name]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
    }
}

/// A separate view so the half-second progress updates redraw only the bar.
private struct ProgressBar: View {
    let player: PlayerController

    private var fraction: Double {
        player.duration > 0 ? min(1, player.currentTime / player.duration) : 0
    }

    var body: some View {
        Rectangle()
            .fill(.white.opacity(0.9))
            .frame(width: PanelLayout.size * fraction)
            .frame(width: PanelLayout.size, height: PanelLayout.barHeight, alignment: .leading)
            .background(.black.opacity(0.25))
            .animation(.linear(duration: 0.45), value: fraction)
            .allowsHitTesting(false)
    }
}
