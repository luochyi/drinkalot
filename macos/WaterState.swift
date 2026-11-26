import Foundation

struct WaterState {
    var total: Int
    var goal: Int
    var day: Date

    mutating func reconcile(now: Date, calendar: Calendar = .current) {
        if !calendar.isDate(day, inSameDayAs: now) {
            total = 0
            day = now
        }
    }
    mutating func add(_ amount: Int, now: Date, calendar: Calendar = .current) {
        reconcile(now: now, calendar: calendar)
        total += max(0, amount)
    }
    static func adjust(_ amount: Int, by delta: Int) -> Int {
        max(100, amount + delta)
    }
}
