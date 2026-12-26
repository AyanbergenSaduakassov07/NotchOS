import Foundation

/// One model reply recorded by the Antigravity language server in conversation history.
struct AntigravityReply: Equatable {
    let messageId: String?
    /// Opaque placeholder id as stored in the history (mapped to a public id by the caller).
    let modelPlaceholder: String
    let inputTokens: Int
    let outputTokens: Int
    let cacheReadTokens: Int
    let timestamp: Date
}

extension UsageTotals {
    mutating func add(input: Int, output: Int, cost: Double?) {
        inputTokens += input
        outputTokens += output
        if let cost { costUSD += cost } else { hasUnpricedModel = true }
    }
}

/// Folds replies into today / week / 5-hour session totals, overall and per model.
struct AntigravityUsageAccumulator {
    static let weekSeconds: TimeInterval = 7 * 86_400
    static let sessionSeconds: TimeInterval = 5 * 3_600

    struct Window: Equatable {
        var today = UsageTotals()
        var week = UsageTotals()
        var session = UsageTotals()
    }

    private(set) var overall = Window()
    private(set) var perModel: [String: Window] = [:]

    let now: Date
    let weekStart: Date
    let sessionStart: Date
    private let calendar: Calendar
    private let price: (_ model: String, _ input: Int, _ output: Int, _ cacheRead: Int) -> Double?
    private var seenMessageIds = Set<String>()

    init(
        now: Date,
        calendar: Calendar = .current,
        price: @escaping (_ model: String, _ input: Int, _ output: Int, _ cacheRead: Int) -> Double?
    ) {
        self.now = now
        self.weekStart = now.addingTimeInterval(-Self.weekSeconds)
        self.sessionStart = now.addingTimeInterval(-Self.sessionSeconds)
        self.calendar = calendar
        self.price = price
    }

    /// Records one reply under its public model id. Replies outside the week, without tokens,
    /// or already seen (same message id) are ignored.
    mutating func record(_ reply: AntigravityReply, model: String) {
        guard reply.timestamp >= weekStart, reply.inputTokens + reply.outputTokens > 0 else { return }
        if let id = reply.messageId, !seenMessageIds.insert(id).inserted { return }

        let cacheRead = min(reply.inputTokens, reply.cacheReadTokens)
        let cost = price(model, reply.inputTokens, reply.outputTokens, cacheRead)
        let isToday = calendar.isDate(reply.timestamp, inSameDayAs: now)
        let isSession = reply.timestamp >= sessionStart

        Self.add(reply, cost: cost, today: isToday, session: isSession, to: &overall)
        var modelWindow = perModel[model] ?? Window()
        Self.add(reply, cost: cost, today: isToday, session: isSession, to: &modelWindow)
        perModel[model] = modelWindow
    }

    /// Per-model rows, busiest model (this week) first; ties sort by name for a stable order.
    func modelRows() -> [ModelTokenUsage] {
        perModel
            .map { ModelTokenUsage(model: $0.key, today: $0.value.today, week: $0.value.week) }
            .sorted { lhs, rhs in
                if lhs.week.totalTokens != rhs.week.totalTokens { return lhs.week.totalTokens > rhs.week.totalTokens }
                return lhs.model < rhs.model
            }
    }

    private static func add(
        _ reply: AntigravityReply, cost: Double?, today: Bool, session: Bool, to window: inout Window
    ) {
        window.week.add(input: reply.inputTokens, output: reply.outputTokens, cost: cost)
        if today { window.today.add(input: reply.inputTokens, output: reply.outputTokens, cost: cost) }
        if session { window.session.add(input: reply.inputTokens, output: reply.outputTokens, cost: cost) }
    }
}
