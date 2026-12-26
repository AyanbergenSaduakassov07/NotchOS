import Foundation

/// Model replies per conversation, reused across refreshes until the conversation changes.
/// Locked because the walk and the totals can run on different tasks.
final class AntigravityReplyCache: @unchecked Sendable {
    struct Entry: Equatable {
        /// Step count plus last-modified time; a different stamp means the conversation changed.
        let stamp: String
        let replies: [AntigravityReply]
    }

    private let lock = NSLock()
    private var entries: [String: Entry] = [:]

    func entry(for cascadeId: String) -> Entry? {
        lock.withLock { entries[cascadeId] }
    }

    func store(_ entry: Entry, for cascadeId: String) {
        lock.withLock { entries[cascadeId] = entry }
    }

    /// Drops conversations the language server no longer lists.
    func retain(_ liveIds: Set<String>) {
        lock.withLock { entries = entries.filter { liveIds.contains($0.key) } }
    }

    func allReplies() -> [AntigravityReply] {
        lock.withLock { entries.values.flatMap(\.replies) }
    }
}
