import SwiftUI

struct DetailProperty<Value: View>: View {
    @Environment(\.colorScheme) private var scheme
    let label: String
    @ViewBuilder let value: Value

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: .zero) {
            Text(label)
                .font(TypeScale.propertyLabel)
                .foregroundStyle(Palette.current(scheme).text3)
                .frame(width: Metrics.detailLabel, alignment: .leading)
            value.font(TypeScale.property)
        }
    }
}
