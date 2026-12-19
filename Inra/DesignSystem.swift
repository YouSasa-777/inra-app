import SwiftUI
import UIKit

extension Color {
    /// A warm red that leans toward the violet end of the icon's light.
    static let inraAccent = Color(red: 0.82, green: 0.25, blue: 0.47)
    static let inraAccentSecondary = Color(red: 0.50, green: 0.28, blue: 0.85)

    static let inraBackground = Color(uiColor: .systemGroupedBackground)
    static let inraCard = Color(uiColor: .secondarySystemGroupedBackground)
    static let inraText = Color(uiColor: .label)
    static let inraSecondaryText = Color(uiColor: .secondaryLabel)
    static let inraTertiaryText = Color(uiColor: .tertiaryLabel)
    static let inraSeparator = Color(uiColor: .separator)
}

struct InraCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.inraCard)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.045), lineWidth: 0.5)
            )
    }
}

struct InraSectionTitle: View {
    let title: String
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.inraText)
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
    }
}

struct InraMetricCell: View {
    let title: String
    let value: String
    let unit: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.inraSecondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 29, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inraText)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
            if let footnote {
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
