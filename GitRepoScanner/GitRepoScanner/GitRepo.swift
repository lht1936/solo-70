import Foundation

struct GitRepo: Identifiable, Hashable {
    let id: UUID
    let path: String
    let name: String
    var hasUncommittedChanges: Bool
    var hasUnpushedCommits: Bool
    var uncommittedFilesCount: Int
    var unpushedCommitsCount: Int
    var currentBranch: String

    init(path: String) {
        self.id = UUID()
        self.path = path
        self.name = URL(fileURLWithPath: path).lastPathComponent
        self.hasUncommittedChanges = false
        self.hasUnpushedCommits = false
        self.uncommittedFilesCount = 0
        self.unpushedCommitsCount = 0
        self.currentBranch = ""
    }

    var hasIssues: Bool {
        hasUncommittedChanges || hasUnpushedCommits
    }
}
