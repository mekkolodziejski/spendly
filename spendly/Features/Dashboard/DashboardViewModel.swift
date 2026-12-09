import Foundation
import Observation

/// Holds dashboard navigation state (selected month offset).
@Observable
final class DashboardViewModel {
    /// 0 = current period, -1 = previous period, and so on.
    var monthOffset: Int = 0

    var canGoForward: Bool { monthOffset < 0 }

    func goBackward() {
        monthOffset -= 1
    }

    func goForward() {
        guard canGoForward else { return }
        monthOffset += 1
    }

    func period(startDay: Int, referenceDate: Date = Date.now, calendar: Calendar = .current) -> MonthPeriod {
        let reference = calendar.date(byAdding: .month, value: monthOffset, to: referenceDate) ?? referenceDate
        return MonthPeriod(referenceDate: reference, startDay: startDay)
    }
}