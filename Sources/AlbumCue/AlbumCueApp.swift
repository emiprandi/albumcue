import SwiftUI

@main
struct AlbumCueApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            RootView()
                .environment(model)
        } label: {
            MenuBarLabel(player: model.player)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MenuBarLabel: View {
    let player: PlayerController

    var body: some View {
        if let title = player.currentTrack?.title?.trimmed, !title.isEmpty {
            Text(verbatim: title.count > 30 ? title.prefix(29) + "…" : title)
        } else {
            Image(systemName: "star.fill")
                .font(.system(size: 19, weight: .medium))
        }
    }
}
