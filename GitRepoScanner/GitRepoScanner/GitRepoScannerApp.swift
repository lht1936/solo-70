import SwiftUI

@main
struct GitRepoScannerApp: App {
    @StateObject private var scanner = GitScanner()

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

        Settings {
            SettingsView(scanner: scanner)
        }
    }
}
