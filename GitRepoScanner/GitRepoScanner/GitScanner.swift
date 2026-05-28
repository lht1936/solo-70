import Foundation
import Combine
import AppKit

@MainActor
class GitScanner: ObservableObject {
    @Published var repos: [GitRepo] = []
    @Published var rootDirectory: String = UserDefaults.standard.string(forKey: "rootDirectory") ?? "" {
        didSet {
            UserDefaults.standard.set(rootDirectory, forKey: "rootDirectory")
        }
    }
    @Published var isScanning: Bool = false
    @Published var lastScanDate: Date?
    @Published var autoRefreshInterval: Double = UserDefaults.standard.double(forKey: "autoRefreshInterval") {
        didSet {
            UserDefaults.standard.set(autoRefreshInterval, forKey: "autoRefreshInterval")
        }
    }
    @Published var showCleanRepos: Bool = UserDefaults.standard.bool(forKey: "showCleanRepos") {
        didSet {
            UserDefaults.standard.set(showCleanRepos, forKey: "showCleanRepos")
        }
    }

    private var refreshTimer: Timer?

    var reposWithIssues: [GitRepo] {
        repos.filter { $0.hasIssues }
    }

    var cleanRepos: [GitRepo] {
        repos.filter { !$0.hasIssues }
    }

    init() {
        if autoRefreshInterval == 0 {
            autoRefreshInterval = 300
        }
    }

    func startAutoRefresh() {
        stopAutoRefresh()
        guard autoRefreshInterval > 0 else { return }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: autoRefreshInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                await self.scan()
            }
        }
    }

    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    func scan() async {
        guard !rootDirectory.isEmpty else { return }
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: rootDirectory, isDirectory: &isDir), isDir.boolValue else { return }

        isScanning = true
        defer {
            isScanning = false
            lastScanDate = Date()
        }

        let rootDir = rootDirectory
        let foundPaths = GitRepoDiscovery.findGitRepos(in: rootDir)

        let updatedRepos = await withTaskGroup(of: GitRepo?.self) { group in
            for path in foundPaths {
                group.addTask {
                    return GitRepoDiscovery.checkRepoStatus(at: path)
                }
            }

            var results: [GitRepo] = []
            for await repo in group {
                if let repo = repo {
                    results.append(repo)
                }
            }
            return results
        }

        repos = updatedRepos.sorted { lhs, rhs in
            if lhs.hasIssues != rhs.hasIssues { return lhs.hasIssues }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    static func openInFinder(path: String) {
        NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
    }

    static func openInTerminal(path: String) {
        let escaped = path.replacingOccurrences(of: "\"", with: "\\\"")
        let script = "tell application \"Terminal\"\nactivate\ndo script \"cd \\\"\(escaped)\\\"\"\nend tell"
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(nil)
        }
    }
}

enum GitRepoDiscovery {
    static func findGitRepos(in directory: String) -> [String] {
        let fm = FileManager.default
        var results: [String] = []

        guard let enumerator = fm.enumerator(
            at: URL(fileURLWithPath: directory),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsPackageDescendants]
        ) else { return results }

        let skipDirs: Set<String> = [
            "node_modules", ".Trash", ".cache", ".gradle", ".m2",
            "DerivedData", "Library", ".cargo", ".rustup",
            "venv", "__pycache__", ".venv",
            ".npm", ".nvm", ".ssh", ".config", ".local",
            ".idea", ".vscode", ".swiftpm", ".build",
            "Pods", ".dart_tool", ".pub-cache", ".next", ".nuget"
        ]

        for case let url as URL in enumerator {
            let dirName = url.lastPathComponent

            if dirName == ".git" {
                let repoPath = url.deletingLastPathComponent().path
                results.append(repoPath)
                enumerator.skipDescendants()
                continue
            }

            if dirName.hasPrefix(".") || skipDirs.contains(dirName) {
                enumerator.skipDescendants()
                continue
            }

            if url.path.contains("Library/Developer") {
                enumerator.skipDescendants()
                continue
            }
        }

        return results
    }

    static func checkRepoStatus(at path: String) -> GitRepo? {
        var repo = GitRepo(path: path)

        let branch = runGit(["rev-parse", "--abbrev-ref", "HEAD"], in: path)
        repo.currentBranch = branch ?? "detached"

        let statusOutput = runGit(["status", "--porcelain"], in: path) ?? ""
        repo.hasUncommittedChanges = !statusOutput.isEmpty
        repo.uncommittedFilesCount = statusOutput.components(separatedBy: "\n").filter { !$0.isEmpty }.count

        let unpushedOutput = runGit(["log", "@{upstream}..HEAD", "--oneline"], in: path)
        if let output = unpushedOutput, !output.isEmpty {
            repo.hasUnpushedCommits = true
            repo.unpushedCommitsCount = output.components(separatedBy: "\n").filter { !$0.isEmpty }.count
        } else {
            repo.hasUnpushedCommits = false
            repo.unpushedCommitsCount = 0
        }

        return repo
    }

    @discardableResult
    private static func runGit(_ arguments: [String], in directory: String) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = arguments
        process.currentDirectoryURL = URL(fileURLWithPath: directory)

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()

            guard process.terminationStatus == 0 else { return nil }

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }
}
