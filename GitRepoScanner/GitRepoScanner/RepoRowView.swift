import SwiftUI

struct RepoRowView: View {
    let repo: GitRepo
    let isHovered: Bool

    var body: some View {
        HStack(spacing: 10) {
            statusIcon

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(repo.name)
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.medium)
                        .lineLimit(1)
                    branchTag
                }

                HStack(spacing: 8) {
                    if repo.hasUncommittedChanges {
                        changesBadge
                    }
                    if repo.hasUnpushedCommits {
                        unpushedBadge
                    }
                    if !repo.hasIssues {
                        Text("Clean")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                }
            }

            Spacer()

            if isHovered {
                hoverActions
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.accentColor.opacity(0.1) : Color.clear)
        )
    }

    private var statusIcon: some View {
        Group {
            if repo.hasUncommittedChanges && repo.hasUnpushedCommits {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            } else if repo.hasUncommittedChanges {
                Image(systemName: "pencil.circle.fill")
                    .foregroundStyle(.orange)
            } else if repo.hasUnpushedCommits {
                Image(systemName: "arrow.up.circle.fill")
                    .foregroundStyle(.yellow)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .font(.title3)
    }

    private var branchTag: some View {
        HStack(spacing: 3) {
            Image(systemName: "arrow.triangle.branch")
                .font(.caption2)
            Text(repo.currentBranch)
                .font(.caption2)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 5)
        .padding(.vertical, 1)
        .background(Color.secondary.opacity(0.1))
        .clipShape(Capsule())
    }

    private var changesBadge: some View {
        HStack(spacing: 2) {
            Image(systemName: "pencil")
                .font(.caption2)
            Text("\(repo.uncommittedFilesCount) changed")
                .font(.caption2)
        }
        .foregroundStyle(.orange)
    }

    private var unpushedBadge: some View {
        HStack(spacing: 2) {
            Image(systemName: "arrow.up")
                .font(.caption2)
            Text("\(repo.unpushedCommitsCount) unpushed")
                .font(.caption2)
        }
        .foregroundStyle(.yellow)
    }

    private var hoverActions: some View {
        HStack(spacing: 4) {
            Button {
                GitScanner.openInFinder(path: repo.path)
            } label: {
                Image(systemName: "folder")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .help("Open in Finder")

            Button {
                GitScanner.openInTerminal(path: repo.path)
            } label: {
                Image(systemName: "terminal")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .help("Open in Terminal")
        }
        .foregroundStyle(.secondary)
    }
}
