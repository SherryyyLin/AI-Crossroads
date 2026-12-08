import SwiftUI

// The app's colours live in Assets.xcassets, each with a light and a dark version.
enum GameTheme {
    static let tint = Color("BrickRed")
    static let primaryActionFill = Color("ButtonFill")
    static let paper = Color("Paper")
    static let card = Color("CardFill")
    static let secondaryText = Color("SecondaryText")
    static let cardBorder = Color("CardBorder")
    static let felt = Color("Felt")
    static let parchment = Color("Parchment")
    static let ink = Color("Ink")
}

extension View {
    func gamePrimaryButton() -> some View {
        buttonStyle(.borderedProminent).tint(GameTheme.primaryActionFill)
    }

    func gameCardSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        return self
            .background(GameTheme.card, in: shape)
            .overlay { shape.strokeBorder(GameTheme.cardBorder).allowsHitTesting(false) }
    }
}

extension EnvironmentValues {
    var prefersTextFirstLayout: Bool {
        return dynamicTypeSize.isAccessibilitySize || verticalSizeClass == .compact
    }
}

struct GamePanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.15)) }
    }
}
