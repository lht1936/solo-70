import SwiftUI

struct MenuBarView: View {
    @ObservedObject var scanner: GitScanner
    @State private var hoveredRepoID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            if scanner.rootDirectory.isEmpty {
                emptySetupView
            } else if scanner.repos.isEmpty && !scanner.isScanning {
                emptyScanView
            } else {
                repoList
            }
            Divider()
            footer
        }
        .frame(width: 380, height: 480)
        .onAppear {
            if !scanner.rootDirectory.isEmpty && scanner.repos.isEmpty {
                Task { await scanner.scan() }
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Git Repos")
                .font(.headline)
            Spacer()
            if scanner.isScanning {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button {
                    Task { await scanner.scan() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .help("Refresh")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var emptySetupView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No root directory set")
                .font(.headline)
            Text("Open Settings to choose a root directory")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyScanView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No git repositories found")
                .font(.headline)
            Text("Check your root directory path")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var repoList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                if !scanner.reposWithIssues.isEmpty {
                    sectionHeader("Needs Attention", count: scanner.reposWithIssues.count, color: .red)
                    ForEach(scanner.reposWithIssues) { repo in
                        RepoRowView(repo: repo, isHovered: hoveredRepoID == repo.id)
                            .onHover { isHovered in
                                hoveredRepoID = isHovered ? repo.id : nil
                            }
                    }
                }

                if scanner.showCleanRepos && !scanner.cleanRepos.isEmpty {
                    sectionHeader("Clean", count: scanner.cleanRepos.count, color: .green)
                    ForEach(scanner.cleanRepos) { repo in
                        RepoRowView(repo: repo, isHovered: hoveredRepoID == repo.id)
                            .onHover { isHovered in
                                hoveredRepoID = isHovered ? repo.id : nil
                            }
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
    }

    private func sectionHeader(_ title: String, count: Int, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Text("(\(count))")
                .font(.caption)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    private var footer: some View {
        HStack {
            if let date = scanner.lastScanDate {
                Text(date, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Text("\(scanner.repos.count) repos")
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Button {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } label: {
                Image(systemName: "gearshape")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}
