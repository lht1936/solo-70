import SwiftUI

struct SettingsView: View {
    @ObservedObject var scanner: GitScanner

    var body: some View {
        Form {
            Section("Root Directory") {
                HStack {
                    TextField("Path", text: $scanner.rootDirectory)
                        .textFieldStyle(.roundedBorder)
                    Button("Browse...") {
                        let panel = NSOpenPanel()
                        panel.title = "Select Root Directory"
                        panel.canChooseFiles = false
                        panel.canChooseDirectories = true
                        panel.allowsMultipleSelection = false
                        panel.canCreateDirectories = true

                        if panel.runModal() == .OK, let url = panel.url {
                            scanner.rootDirectory = url.path
                            Task { await scanner.scan() }
                        }
                    }
                }
                Text("All git repositories under this directory will be scanned.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Auto Refresh") {
                Picker("Interval", selection: $scanner.autoRefreshInterval) {
                    Text("Disabled").tag(0.0)
                    Text("Every 1 minute").tag(60.0)
                    Text("Every 5 minutes").tag(300.0)
                    Text("Every 15 minutes").tag(900.0)
                    Text("Every 30 minutes").tag(1800.0)
                }
                .onChange(of: scanner.autoRefreshInterval) { _, newValue in
                    if newValue > 0 {
                        scanner.startAutoRefresh()
                    } else {
                        scanner.stopAutoRefresh()
                    }
                }
            }

            Section("Display") {
                Toggle("Show clean repositories", isOn: $scanner.showCleanRepos)
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 300)
    }
}
