import Foundation
import Observation

/// State for the analytics screen: selected history window.
@Observable
final class AnalyticsViewModel {
    static let rangeOptions = [3, 6, 12]

    var rangeInMonths: Int = 6

    func periods(startDay: Int, referenceDate: Date = Date.now) -> [MonthPeriod] {
        MonthPeriod.series(endingAt: referenceDate, count: rangeInMonths, startDay: startDay)
    }
}