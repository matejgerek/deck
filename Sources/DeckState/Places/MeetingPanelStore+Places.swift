import DeckCore
import Foundation

extension MeetingPanelStore {
    public var selectedPendingSuggestion: SuggestedTodo? {
        selectedSuggestion.flatMap { meetings.display($0) == .pending ? $0 : nil }
    }

    public func choosePlaceForSelected() {
        guard let meeting = detail?.meeting, let suggestion = selectedPendingSuggestion else { return }
        meetings.choosePlace(for: [suggestion], from: meeting)
    }

    public func choosePlaceForAll() {
        guard let detail else { return }
        meetings.choosePlace(for: detail.suggestions, from: detail.meeting)
    }
}
