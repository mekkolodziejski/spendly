import SwiftUI

/// Central place for spacing, corner radii and semantic colors.
enum Theme {
    static let spacingXS: CGFloat = 4
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 12
    static let spacing: CGFloat = 16
    static let spacingL: CGFloat = 24

    static let cornerRadius: CGFloat = 16
    static let cardPadding: CGFloat = 16

    static let income = Color.green
    static let expense = Color.red
}

/// Applies the standard card appearance used across the app.
struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Theme.cardPadding)
            .background(
                .background.secondary,
                in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
            )
    }
}

extension View {
    func card() -> some View {
        modifier(CardBackground())
    }
}