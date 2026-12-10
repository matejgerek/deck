import Foundation

extension FocusModel {
    public static let columns: [FocusArea] = [.meetings, .today, .schedule]

    public func cycleColumn(by offset: Int) {
        let columns = Self.columns
        let index = columns.firstIndex(of: area) ?? 1
        area = columns[(index + offset % columns.count + columns.count) % columns.count]
    }

    public func stepColumn(by offset: Int) {
        let columns = Self.columns
        let index = columns.firstIndex(of: area) ?? 1
        area = columns[max(0, min(columns.count - 1, index + offset))]
    }
}
