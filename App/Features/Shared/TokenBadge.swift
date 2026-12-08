import SwiftUI

struct TokenBadge: View {

    let token: Int
    var diameter: CGFloat = 28

    var body: some View {
        ZStack {
            Circle().fill(color)
            Circle().strokeBorder(.white.opacity(0.95), lineWidth: 1.5)
            Text(token, format: .number)
                .font(.system(size: diameter * 0.47, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Token \(token)")
    }

    private var color: Color {
        // Tokens 1 to 10 each have a colour in Assets.xcassets, named Token1 to Token10.
        return Color("Token\(token)")
    }
}
