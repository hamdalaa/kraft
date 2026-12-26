// From the repository root, compile this file with the same optimization as a release build.
// swiftc -O -whole-module-optimization Sources/KraftCore/{BoardTab,Sticky,PaperStyle,Money}.swift scripts/bench-today.swift -o /tmp/kraft-today
// /tmp/kraft-today
import Foundation

@main enum TodayBenchmark {
    static func main() {
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Baghdad")!
        for count in [50, 500, 10_000] {
            for mixed in [true, false] {
                let notes: [Sticky] = (0..<count).map { i in
                    if mixed && i.isMultiple(of: 2) { return Sticky(kind: .note) }
                    let due = now.addingTimeInterval(i.isMultiple(of: 3) ? -28_800 : 172_800)
                    return Sticky(kind: .reminder, reminder: ReminderInfo(fireDate: due),
                                  isDone: mixed && i.isMultiple(of: 5), deletedAt: mixed && i.isMultiple(of: 7) ? now : nil)
                }
                // The original Today filter called the public single-item API once per sticky.
                let old = { notes.filter { BoardTab.today.includes($0, now: now, calendar: calendar) } }
                let batch = { BoardTab.today.filter(notes, now: now, calendar: calendar) }
                precondition(old() == batch())
                let before = median(old)
                let after = median(batch)
                print(count, mixed ? "mixed" : "reminders", String(format: "%.4f ms -> %.4f ms (%.1fx)", before, after, before / after))
            }
        }
    }

    static func median(_ filter: () -> [Sticky]) -> Double {
        var samples: [Double] = []
        for _ in 0..<9 {
            let start = DispatchTime.now().uptimeNanoseconds
            let result = filter()
            let elapsed = DispatchTime.now().uptimeNanoseconds - start
            precondition(!result.isEmpty)
            samples.append(Double(elapsed) / 1_000_000)
        }
        return samples.sorted()[4]
    }
}
