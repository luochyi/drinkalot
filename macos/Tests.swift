import Foundation

@main struct Tests {
    static func main() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = Date(timeIntervalSince1970: 1_700_000_000)
        var state = WaterState(total: 200, goal: 2000, day: today)
        state.add(100, now: today, calendar: calendar)
        precondition(state.total == 300)
        state.add(200, now: today.addingTimeInterval(86400), calendar: calendar)
        precondition(state.total == 200)
        state.reconcile(now: today.addingTimeInterval(172800), calendar: calendar)
        precondition(state.total == 0 && state.goal == 2000)
        precondition(WaterState.adjust(100, by: -100) == 100)
        precondition(WaterState.adjust(100, by: 100) == 200)
        print("饮水记录、跨日重置及数量边界测试通过")
    }
}
