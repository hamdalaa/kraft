import Foundation

/// The folder tabs across the top of the board.
public enum BoardTab: String, CaseIterable, Sendable, Identifiable {
    case all, today, money, reminders, todo, notes, done

    public var id: String { rawValue }

    public func includes(_ sticky: Sticky, now: Date = Date(), calendar: Calendar = .current) -> Bool {
        includes(sticky) { Self.endOfToday(now, calendar) }
    }

    private func includes(_ sticky: Sticky, endOfToday: () -> Date) -> Bool {
        guard sticky.deletedAt == nil else { return false }
        if self == .done { return sticky.isFinished }
        guard !sticky.isFinished else { return false }
        switch self {
        case .all: return true
        case .today:
            guard let due = sticky.dueDate else { return false }
            return due < endOfToday()
        case .money: return sticky.kind.isMoney
        case .reminders: return sticky.kind == .reminder
        case .todo: return sticky.kind == .todo
        case .notes: return sticky.kind == .note
        case .done: return false
        }
    }

    public func filter(_ stickies: [Sticky], now: Date = Date(), calendar: Calendar = .current) -> [Sticky] {
        // Share one local midnight across dated stickies. Other tabs never need calendar work.
        lazy var cutoff = Self.endOfToday(now, calendar)
        return stickies.filter { includes($0) { cutoff } }
    }

    private static func endOfToday(_ now: Date, _ calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
    }
}
