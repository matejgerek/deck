import DeckCore
import SwiftUI

struct SpendingSettingsSection: View {
    var spending: Spending?

    var body: some View {
        Section {
            if let allTime = spending?.allTime {
                row("This month", spending?.thisMonth ?? CostBreakdown())
                row("All time", allTime)
            } else {
                Text("Costs appear here after Deck transcribes a meeting").foregroundStyle(.secondary)
            }
        } header: {
            Text("Spending")
        } footer: {
            Text(CostFormat.note)
        }
    }

    private func row(_ title: String, _ cost: CostBreakdown) -> some View {
        LabeledContent {
            Text(CostFormat.amount(cost.totalUSD)).monospacedDigit()
        } label: {
            Text(title)
            Text(CostFormat.split(cost))
        }
    }
}
