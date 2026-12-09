import Foundation

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    func daysBefore(_ count: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -count, to: self) ?? self
    }
}