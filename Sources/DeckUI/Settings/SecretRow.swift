import DeckState
import SwiftUI

struct SecretRow: View {
    var kind: SecretKind
    var isStored: Bool
    var model: SettingsModel

    var body: some View {
        LabeledContent {
            HStack {
                SecureField(isStored ? "Saved in Keychain" : "Not set", text: draft)
                    .labelsHidden()
                    .accessibilityLabel(kind.title)
                    .frame(width: Metrics.secretField)
                    .onSubmit { model.saveDraft(for: kind) }
                Button("Save") { model.saveDraft(for: kind) }
                    .disabled((model.secretDrafts[kind] ?? "").isEmpty)
                if isStored {
                    Button("Remove") { model.remove(kind) }
                }
            }
        } label: {
            Text(kind.title)
            Text(kind.hint)
        }
    }

    private var draft: Binding<String> {
        Binding(
            get: { model.secretDrafts[kind] ?? "" },
            set: { model.secretDrafts[kind] = $0 }
        )
    }
}
