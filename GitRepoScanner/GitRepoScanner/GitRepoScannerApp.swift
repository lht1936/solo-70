import SwiftUI

@main
struct GitRepoScannerApp: App {
    @StateObject private var scanner = GitScanner()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(scanner: scanner)
        } label: {
            if scanner.reposWithIssues.isEmpty {
                Label("Git Scanner", systemImage: "arrow.triangle.branch")
            } else {
                Label("Git Scanner", systemImage: "arrow.triangle.branch")
                    .badge(scanner.reposWithIssues.count)
            }
        }
        .menuBarExtraStyle(.window)

        Window("Git Scanner Settings", id: "settings") {
            SettingsView(scanner: scanner)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
