import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    @State private var draft = Credentials()
    @State private var saving = false
    @State private var saveError: String?
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    field("Server URL") {
                        TextField("http://localhost:4747", text: $draft.serverURL)
                    }
                    field("Username") {
                        TextField("username", text: $draft.username)
                    }
                    field("Password") {
                        SecureField("password", text: $draft.password)
                    }
                    if let saveError { errorText(saveError) }

                    Divider().padding(.vertical, 2)

                    Toggle("Launch at login", isOn: $launchAtLogin)
                        .font(.system(size: 12))
                        .onChange(of: launchAtLogin) { _, enabled in updateLaunchAtLogin(enabled) }
                    if let launchAtLoginError { errorText(launchAtLoginError) }
                    Text("Launch at login requires the app to be in /Applications.")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)

                    Divider().padding(.vertical, 2)

                    Button("Quit AlbumCue") { NSApplication.shared.terminate(nil) }
                        .buttonStyle(.plain)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .padding([.horizontal, .bottom], PanelLayout.padding)
                .padding(.top, 6)
            }
            .scrollIndicators(.never)
        }
        .onAppear { draft = model.credentials }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            if model.credentials.isConfigured {
                PanelButton(title: "Back to albums", symbol: "chevron.left", action: model.goToGallery)
            }
            Spacer()
            Button(action: save) {
                HStack(spacing: 5) {
                    if saving { ProgressView().controlSize(.mini) }
                    Text(saving ? "Saving…" : "Save")
                }
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(saving || !draft.isConfigured)
            .help("Save & Connect")
        }
        .padding([.horizontal, .top], PanelLayout.padding)
        .padding(.bottom, 6)
    }

    private func field(_ label: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
            content()
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
        }
    }

    private func errorText(_ message: String) -> some View {
        Text(message)
            .font(.system(size: 11))
            .foregroundStyle(.red)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func save() {
        var settings = draft
        settings.serverURL = settings.serverURL.trimmed
        settings.username = settings.username.trimmed
        saving = true
        saveError = nil
        Task {
            do {
                try await SubsonicClient(credentials: settings).ping()
                try model.applySettings(settings)
            } catch {
                saveError = error.localizedDescription
            }
            saving = false
        }
    }

    private func updateLaunchAtLogin(_ enabled: Bool) {
        // Also skips the change triggered by reverting the toggle below.
        guard enabled != (SMAppService.mainApp.status == .enabled) else { return }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
