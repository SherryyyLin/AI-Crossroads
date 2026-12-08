import SwiftUI
import UIKit

enum BoardPalette {
    static let orange = Color("BoardOrange")
    static let red = Color("BoardRed")
    static let coral = Color("BoardCoral")
    static let grey = Color("BoardGrey")
    static let black = Color("BoardBlack")
    static let gold = Color("BoardGold")
    static let page = Color("BoardPage")
    // Brighter on the dark game table so the words stay readable; deeper on light paper.
    static let positiveDie = Color("PositiveDie")
    static let negativeDie = Color("NegativeDie")
}


extension Font {
    static func boardDisplay(_ size: CGFloat, relativeTo style: Font.TextStyle = .body,
                             weight: Font.Weight = .heavy) -> Font {
        .system(size: UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: size), weight: weight, design: .serif)
    }

    /// The same, but sized for a chosen text size (the How to Play page lets you pick a bigger or smaller one).
    static func boardDisplay(_ size: CGFloat, relativeTo style: Font.TextStyle = .body,
                             weight: Font.Weight = .heavy, typeSize: DynamicTypeSize) -> Font {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
        return .system(size: UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: size, compatibleWith: traits),
                       weight: weight, design: .serif)
    }

    static func boardNumber(_ size: CGFloat) -> Font {
        return .system(size: size, weight: .black, design: .rounded)
    }
}

private extension Font.TextStyle {
    var uiKit: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
}

// MARK: - Turn steps (styled like the board's numbered spaces)
// Same idea as the Bingo caller's B-I-N-G-O row: one enum drives colour,
// label and order, and a ForEach lays the columns out evenly.

enum TurnStep: Int, CaseIterable, Identifiable {
    case roll = 1, move, draw, decide

    var id: Int { return rawValue }

    var title: String {
        switch self {
        case .roll: "Roll"
        case .move: "Move"
        case .draw: "Draw"
        case .decide: "Decide"
        }
    }

    var detail: String {
        switch self {
        case .roll: "Roll two dice."
        case .move: "Move forward by the total."
        case .draw: "Draw a Scenario Card and read it aloud."
        case .decide: "Judge it positive or negative, then move by the red or green dice."
        }
    }

    var color: Color {
        switch self {
        case .roll: BoardPalette.orange
        case .move: BoardPalette.red
        case .draw: BoardPalette.grey
        case .decide: BoardPalette.black
        }
    }
}

struct BoardSpace: View {
    let number: Int
    let color: Color
    var side: CGFloat = 54

    var body: some View {
        RoundedRectangle(cornerRadius: side * 0.18, style: .continuous)
            .fill(color)
            .overlay {
                Circle()
                    .fill(.white)
                    .padding(side * 0.19)
                    .overlay {
                        Text(String(format: "%02d", number))
                            .font(.boardNumber(side * 0.25))
                            .monospacedDigit()
                            .foregroundStyle(BoardPalette.black)
                    }
            }
            .frame(width: side, height: side)
    }
}

struct TurnStepsRow: View {
    var labelColor: Color = .primary
    var side: CGFloat = 54
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(TurnStep.allCases) { step in
                VStack(spacing: 9) {
                    BoardSpace(number: step.rawValue, color: step.color, side: side)
                    Text(step.title)
                        .font(.boardDisplay(17, relativeTo: .subheadline, typeSize: typeSize))
                        .foregroundStyle(labelColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Step \(step.rawValue), \(step.title): \(step.detail)")
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Quiet press feedback: scale 0.97 over a short spring (Emil Kowalski's 0.95–0.98 range), no layout shift.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(duration: 0.16, bounce: 0), value: configuration.isPressed)
    }
}

#Preview("Board style") {
    TurnStepsRow(side: 52)
        .padding()
        .background(BoardPalette.page)
}
