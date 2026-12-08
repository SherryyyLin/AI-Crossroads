import SwiftUI
import UIKit
import GameCore

/// Scaffolding for a group that is stuck: one or two questions and a few points from different groups (hints.json).
/// Plain, spoken English only.
struct DiscussionHint: Decodable {
    struct Perspective: Decodable {
        let stance: String      // "positive", "negative" or "neutral"
        let role: String        // a group, such as "Students"; may be empty when no group is needed
        let text: String        // one short point to think about
    }

    let questions: [String]
    let perspectives: [Perspective]
}

enum DiscussionHints {
    private struct File: Decodable {
        let version: Int
        let hints: [String: DiscussionHint]
    }

    static let all: [String: DiscussionHint] = {
        guard let url = Bundle.main.url(forResource: "hints", withExtension: "json") else {
            print("😡 ERROR: Could not find the file named hints.json")
            return [:]
        }
        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(File.self, from: data)
            return file.hints
        } catch {
            print("😡 ERROR: \(error.localizedDescription) reading hints.json")
            return [:]
        }
    }()
}

struct DiscussionHintButton: View {
    let card: CardReference
    @State private var showsHint = false

    var body: some View {
        if let hint = DiscussionHints.all[card.id] {
            Button { showsHint = true } label: {
                Label("Hint", systemImage: "lightbulb.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(GameTheme.card, in: Capsule())
                    .overlay { Capsule().strokeBorder(GameTheme.cardBorder) }
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .foregroundStyle(GameTheme.tint)
            .accessibilityLabel("Discussion hint")
            .accessibilityHint("Questions and different perspectives, if your group is stuck.")
            .accessibilityIdentifier("discussion-hint")
            .sheet(isPresented: $showsHint) {
                DiscussionHintSheet(hint: hint, card: card)
            }
        }
    }
}

private struct DiscussionHintSheet: View {
    let hint: DiscussionHint
    let card: CardReference
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Stuck? Pick a question, or see how different people might feel about it. There’s no single right answer.")
                        .font(.subheadline)
                        .foregroundStyle(GameTheme.secondaryText)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Questions to Discuss").font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(Array(hint.questions.enumerated()), id: \.offset) { index, question in
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(index + 1)")
                                    .font(.boardNumber(15))
                                    .foregroundStyle(GameTheme.tint)
                                Text(question)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("How Different People See It").font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(Array(hint.perspectives.enumerated()), id: \.offset) { _, perspective in
                            perspectiveRow(perspective)
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 620, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(GameTheme.paper.ignoresSafeArea())
            .navigationTitle("Hint · \(card.id)")
            .navigationBarTitleDisplayMode(.inline)
            // A solid title bar, so the text never scrolls underneath the title.
            .toolbarBackground(GameTheme.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        // iPad: the whole hint at once. iPhone: half height first, so the card stays in view.
        .presentationDetents(UIDevice.current.userInterfaceIdiom == .phone ? [.medium, .large] : [.large])
    }

    private func perspectiveRow(_ perspective: DiscussionHint.Perspective) -> some View {
        // A plain word next to each group says what the thumb means.
        let (symbol, color, stance): (String, Color, String) = switch perspective.stance {
        case "positive": ("hand.thumbsup.fill", BoardPalette.positiveDie, "likes it")
        case "negative": ("hand.thumbsdown.fill", BoardPalette.negativeDie, "worried")
        default: ("bubble.left.and.bubble.right.fill", GameTheme.secondaryText, "a middle way")
        }
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if !perspective.role.isEmpty {
                        Text(perspective.role).font(.subheadline.weight(.semibold))
                    }
                    Text(stance).font(.caption.weight(.semibold)).foregroundStyle(color)
                }
                Text(perspective.text)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GameTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
