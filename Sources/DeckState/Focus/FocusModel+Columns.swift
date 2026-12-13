import Foundation
import Observation

extension FocusModel {
    public static let columns: [FocusArea] = [.meetings, .today, .schedule]

    public func setSelectable(_ area: FocusArea, _ hasRows: @escaping @MainActor () -> Bool) {
        selectable[area] = hasRows
    }

    public func hasRows(_ area: FocusArea) -> Bool {
        selectable[area]?() ?? true
    }

    public func cycleColumn(by offset: Int) {
        let columns = Self.columns
        let start = columns.firstIndex(of: area) ?? 1
        let step = offset < 0 ? -1 : 1
        for distance in 1..<columns.count {
            let candidate = columns[(start + step * distance + columns.count) % columns.count]
            if hasRows(candidate) {
                area = candidate
                return
            }
        }
    }

    public func stepColumn(by offset: Int) {
        let columns = Self.columns
        let start = columns.firstIndex(of: area) ?? 1
        let step = offset < 0 ? -1 : 1
        var index = start + step
        while columns.indices.contains(index) {
            if hasRows(columns[index]) {
                area = columns[index]
                return
            }
            index += step
        }
    }

    public func settle() {
        guard Self.columns.contains(area), !hasRows(area) else { return }
        let columns = Self.columns
        let start = columns.firstIndex(of: area) ?? 1
        let nearest = columns.indices
            .filter { $0 != start && hasRows(columns[$0]) }
            .min { abs($0 - start) == abs($1 - start) ? columns[$0] == .today : abs($0 - start) < abs($1 - start) }
        area = nearest.map { columns[$0] } ?? .today
    }

    func watchSelectable() {
        let rows = Observations { [weak self] in Self.columns.map { self?.hasRows($0) ?? true } }
        Task { [weak self] in
            for await _ in rows {
                self?.settle()
            }
        }
    }
}
