import SwiftUI

struct DetailProperty<Value: View>: View {
    @Environment(\.palette) private var palette
    let label: String
    @ViewBuilder let value: Value

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: .zero) {
            Text(label)
                .font(TypeScale.propertyLabel)
                .foregroundStyle(palette.text3)
                .frame(width: Metrics.detailLabel, alignment: .leading)
            value.font(TypeScale.property)
        }
    }
}
