import SwiftUI
import GameCore
import ImageIO
import UIKit


struct RulesView: View {
    @Environment(\.dynamicTypeSize) private var systemSize
    @AppStorage("rules.textSize") private var chosenStep = -1 // -1: follow the device's text size
    @State private var pinchStartStep: Int?

    // From small to very large. The page reflows at every step, so nothing gets cut off.
    private static let sizes: [DynamicTypeSize] = [.small, .medium, .large, .xLarge, .xxLarge, .xxxLarge,
                                                   .accessibility1, .accessibility2, .accessibility3]

    private var step: Int {
        if Self.sizes.indices.contains(chosenStep) { return chosenStep }
        return Self.sizes.lastIndex { $0 <= systemSize } ?? 0
    }

    var body: some View {
        ScrollView { RulesGuide() }
            .dynamicTypeSize(Self.sizes[step])
            .simultaneousGesture(pinch)
            .environment(\.colorScheme, .light)
            .background(GuidePalette.paper.ignoresSafeArea())
            .accessibilityIdentifier("how-to-play-scroll")
            .navigationTitle("How to Play")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(GuidePalette.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button("Smaller Text", systemImage: "minus") { setStep(step - 1) }
                        .disabled(step == 0)
                        .accessibilityIdentifier("rules-text-smaller")
                    Button("Larger Text", systemImage: "plus") { setStep(step + 1) }
                        .disabled(step == Self.sizes.count - 1)
                        .accessibilityIdentifier("rules-text-larger")
                }
            }
    }

    // Pinch out for bigger words, pinch in for smaller ones: each 25% of pinch is one size step.
    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStartStep ?? step
                pinchStartStep = start
                let steps = Int((log(value.magnification) / log(1.25)).rounded(.towardZero))
                setStep(start + steps)
            }
            .onEnded { _ in pinchStartStep = nil }
    }

    private func setStep(_ newStep: Int) {
        let clamped = min(max(newStep, 0), Self.sizes.count - 1)
        guard clamped != step else { return }
        withAnimation(.snappy) { chosenStep = clamped }
    }
}

/// The rules themselves. Short bullet points, with the key words in colour:
/// brick red for the main ideas, red for positive, green for negative (as on the dice), bright red for FINISH.
private struct RulesGuide: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsFlow = false

    private static let flowImage = illustration(at: Bundle.main.url(forResource: "guide-paper-flow", withExtension: "png"))
    private static let flowAspect: CGFloat = 1561.0 / 778.0
    private static let flowPicture = Bundle.main.path(forResource: "guide-paper-flow", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
    private static let consensusImage = illustration(at: Bundle.main.url(forResource: "card-back-consensus", withExtension: "png"))
    private static let caseImage = illustration(at: Bundle.main.url(forResource: "card-back-make-a-case", withExtension: "png"))

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            flowFigure
            turnSection
            setupSection
            section("Challenge", icon: "bubble.left.and.bubble.right.fill", background: GuidePalette.rose) {
                // Wording from the AI Crossroads Quick Start Guide, one idea per line.
                bullets([
                    "**Any player** may challenge the active player’s interpretation.",
                    "They propose an **alternative judgment** and explain their reasoning.",
                    "The **group votes**.",
                    "If the challenge is **accepted**, use the **challenger’s outcome** to determine movement.",
                ])
            }
            section("Debate Space", icon: "person.2.wave.2.fill", background: GuidePalette.sky) {
                // Wording from the AI Crossroads Quick Start Guide, one idea per line.
                bullets([
                    "If **two players land on the same space**, a Debate is triggered.",
                    "Draw a **Make-a-Case Card**.",
                    "The two players argue **opposing positions** on the scenario.",
                    "After hearing both sides, the **rest of the group votes** for the more convincing argument.",
                    "The winner moves **3 spaces forward**.",
                ])
            }
            section("Finish", icon: "flag.checkered", background: GuidePalette.honey) {
                styled("Reach or pass [!FINISH] to [!win immediately].")
            }
            DisclosureGroup {
                bullets([
                    "Who is **affected** by this use of AI?",
                    "Who **benefits**? Who might be **harmed** or disadvantaged?",
                    "Would your judgment change in a **different context** or with new information?",
                ])
                .padding(.top, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text("Things to Consider While You Play")
                    .font(.boardDisplay(17, relativeTo: .headline, typeSize: typeSize))
            }
            .tint(GuidePalette.accent)
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(GuidePalette.ivory, in: RoundedRectangle(cornerRadius: 16))
        }
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(GuidePalette.ink)
        .frame(maxWidth: 640)
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .fullScreenCover(isPresented: $showsFlow) {
            if let image = Self.flowPicture {
                FlowFigureViewer(image: image)
                    .dynamicTypeSize(.large) // the zoom buttons keep their normal size
            }
        }
    }

    // The flow chart from the paper (Fig. 1). Its labels are too small to read at phone width,
    // so it works as an overview: tap to open it full screen, then zoom in and out.
    @ViewBuilder private var flowFigure: some View {
        if let image = Self.flowImage {
            Button { showsFlow = true } label: {
                VStack(spacing: 10) {
                    image.resizable()
                        .aspectRatio(Self.flowAspect, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                    Label("Tap to enlarge", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(GuidePalette.accent)
                }
                .padding(12)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(GuidePalette.border).allowsHitTesting(false) }
                .contentShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Core gameplay flow diagram")
            .accessibilityHint("Opens the diagram full screen.")
            .accessibilityIdentifier("rules-turn-diagram")
        }
    }

    private var turnSection: some View {
        section("On Your Turn", icon: "dice.fill", background: GuidePalette.ivory) {
            TurnStepsRow(labelColor: GuidePalette.ink, side: 50)
                .padding(.vertical, 6)
            bullets([
                "**Roll two dice** and move forward by the total.",
                "**Draw a Scenario Card** and read it aloud.",
            ])
            cardRule("Consensus", art: Self.consensusImage,
                     text: "Discuss the scenario together and agree: is this use of AI [+positive] or [-negative]?")
            cardRule("Make-a-Case", art: Self.caseImage,
                     text: "The **active player** gives their reasons, then the **group votes** [+positive] or [-negative].")
            outcomes
            bullets([
                "Every judgment is [+positive] or [-negative].",
                "Move by the **dice result**.",
                "In a room, the **host records** the group’s decision.",
            ])
        }
    }

    // Two cards that always match: same structure, same width, same height.
    private var outcomes: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return layout {
            outcome("Positive", sign: "plus", die: "Red dice", move: "Move forward",
                    tint: BoardPalette.positiveDie, background: GuidePalette.rose)
            outcome("Negative", sign: "minus", die: "Green dice", move: "Move backward",
                    tint: BoardPalette.negativeDie, background: GuidePalette.sage)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var setupSection: some View {
        section("Setup", icon: "gearshape.fill", background: GuidePalette.honey) {
            bullets([
                "Choose either board for **\(RuleSet.minimumPlayers)–\(RuleSet.maximumPlayers) players**.",
                "The app puts everyone at **START**.",
                "It shuffles both card types into **one deck**.",
            ])
            rule("One Device") {
                bullets([
                    "Roll in **seat order**.",
                    "The **highest roll** starts, then play **clockwise**.",
                    "Only players **tied for first** roll again.",
                ])
            }
            rule("Nearby Room") {
                bullets([
                    "Everyone rolls **when ready**.",
                    "**Highest to lowest** sets the full turn order.",
                    "Only players **tied for a spot** roll again.",
                ])
            }
        }
    }

    private func section<Content: View>(_ title: String, icon: String, background: Color,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(title).font(.boardDisplay(22, relativeTo: .title3, typeSize: typeSize))
            } icon: {
                Image(systemName: icon).foregroundStyle(GuidePalette.accent)
            }
            .accessibilityAddTraits(.isHeader)
            content()
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: 16))
    }

    /// A small serif heading, like the section titles, with its points underneath.
    private func rule<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.boardDisplay(18, relativeTo: .headline, weight: .bold, typeSize: typeSize))
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(.top, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cardRule(_ title: String, art: Image?, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if !typeSize.isAccessibilitySize, let art {
                // A fixed frame for both card backs keeps the two text columns on the same line.
                art.resizable().scaledToFit()
                    .frame(width: 40, height: 54)
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    .accessibilityHidden(true)
            }
            rule(title) {
                styled(text)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// One idea per line, so the rules are easy to scan.
    private func bullets(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("•")
                        .fontWeight(.heavy)
                        .foregroundStyle(GuidePalette.accent)
                        .accessibilityHidden(true)
                    styled(item)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Picks out the key words in a line of rules:
    /// **main idea** (brick red), [+positive] (red), [-negative] (green), [!FINISH] (bright red). All in semibold.
    private func styled(_ source: String) -> Text {
        var text = AttributedString()
        var rest = Substring(source)
        let marks = #/\*\*(.+?)\*\*|\[([+\-!])(.+?)\]/#
        while let match = rest.firstMatch(of: marks) {
            text += AttributedString(String(rest[..<match.range.lowerBound]))
            var piece = AttributedString(String(match.output.1 ?? match.output.3 ?? ""))
            piece.swiftUI.foregroundColor = switch match.output.2 {
            case "+": BoardPalette.positiveDie
            case "-": BoardPalette.negativeDie
            case "!": GuidePalette.finish
            default: GuidePalette.accent
            }
            piece.swiftUI.font = .body.weight(.semibold) // a little heavier, not too bold
            text += piece
            rest = rest[match.range.upperBound...]
        }
        text += AttributedString(String(rest))
        return Text(text)
    }

    private func outcome(_ title: String, sign: String, die: String, move: String,
                         tint: Color, background: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: sign)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(tint, in: Circle())
            Text(title)
                .font(.boardDisplay(17, relativeTo: .headline, weight: .semibold, typeSize: typeSize))
            Text(die)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(tint)
            Text(move)
                .font(.subheadline)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(background, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(tint.opacity(0.25)) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) outcome: roll the \(die.lowercased()) and \(move.lowercased()).")
    }

    private static func illustration(at url: URL?) -> Image? {
        guard let url, let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return Image(decorative: image, scale: 1)
    }
}

/// Full-screen viewer for the paper's flow chart. It zooms like Photos: pinch in or out, double-tap,
/// or use the − and + buttons. "Whole Chart" zooms back out to the full picture.
private struct FlowFigureViewer: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss
    @State private var zoom = FlowZoom()

    var body: some View {
        NavigationStack {
            ZoomableImage(image: image, zoom: zoom)
                .accessibilityLabel("Core gameplay flow diagram")
                .overlay(alignment: .bottom) { zoomControls.padding(.bottom, 12) }
                .background(Color.white.ignoresSafeArea())
                .navigationTitle("Core Gameplay Flow")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                }
        }
        .preferredColorScheme(.light) // dark status bar on the white figure page
    }

    // Zoom out on the left, zoom in on the right, the whole chart in the middle.
    private var zoomControls: some View {
        HStack(spacing: 0) {
            zoomButton("Zoom Out", systemImage: "minus.magnifyingglass") { zoom.step(by: 1 / 1.6) }
            Divider().frame(height: 24)
            Button { zoom.showWhole() } label: {
                Label("Whole Chart", systemImage: "arrow.down.right.and.arrow.up.left")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("flow-whole-chart")
            Divider().frame(height: 24)
            zoomButton("Zoom In", systemImage: "plus.magnifyingglass") { zoom.step(by: 1.6) }
        }
        .padding(.horizontal, 4)
        .foregroundStyle(GuidePalette.accent)
        .background(.regularMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(GuidePalette.border).allowsHitTesting(false) }
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }

    private func zoomButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .frame(width: 52, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
    }
}

/// Lets the SwiftUI buttons reach the UIKit scroll view that does the zooming.
@MainActor
private final class FlowZoom {
    weak var view: ZoomingImageView?
    func step(by factor: CGFloat) { view?.zoom(by: factor) }
    func showWhole() { view?.showWhole() }
}

private struct ZoomableImage: UIViewRepresentable {
    let image: UIImage
    let zoom: FlowZoom

    func makeUIView(context: Context) -> ZoomingImageView {
        let view = ZoomingImageView(image: image)
        zoom.view = view
        return view
    }

    func updateUIView(_ view: ZoomingImageView, context: Context) {}
}

/// A UIScrollView gives the same pinch, bounce and double-tap zoom as the Photos app.
private final class ZoomingImageView: UIScrollView, UIScrollViewDelegate {
    private let imageView: UIImageView
    private var laidOutSize: CGSize = .zero

    init(image: UIImage) {
        imageView = UIImageView(image: image)
        super.init(frame: .zero)
        delegate = self
        backgroundColor = .white
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        imageView.frame = CGRect(origin: .zero, size: image.size)
        addSubview(imageView)
        contentSize = image.size
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped(_:)))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The zoom that fits the whole chart on screen. You can't zoom out further than this.
    private var wholeScale: CGFloat {
        guard let size = imageView.image?.size, size.width > 0, size.height > 0 else { return 1 }
        return min(bounds.width / size.width, bounds.height / size.height)
    }

    /// On a narrow phone the labels are too small in the whole chart, so it opens zoomed in.
    private var readableScale: CGFloat { return bounds.width < 500 ? wholeScale * 2.2 : wholeScale }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != laidOutSize, bounds.width > 0, bounds.height > 0 else { return }
        let firstLayout = laidOutSize == .zero
        let showedWhole = zoomScale <= minimumZoomScale * 1.01
        laidOutSize = bounds.size
        minimumZoomScale = wholeScale
        maximumZoomScale = wholeScale * 5
        if firstLayout {
            zoomScale = readableScale
            centerImage()
            contentOffset = CGPoint(x: -contentInset.left, y: -contentInset.top) // start of the flow, on the left
        } else {
            // After turning the device, keep the whole chart if it was showing.
            zoomScale = showedWhole ? minimumZoomScale : min(max(zoomScale, minimumZoomScale), maximumZoomScale)
            centerImage()
        }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { return imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { centerImage() }

    /// Keeps the chart in the middle of the screen when it is smaller than the screen.
    private func centerImage() {
        let x = max(0, (bounds.width - imageView.frame.width) / 2)
        let y = max(0, (bounds.height - imageView.frame.height) / 2)
        contentInset = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
    }

    /// − and + buttons: zoom around the middle of what is on screen.
    func zoom(by factor: CGFloat) {
        let scale = min(max(zoomScale * factor, minimumZoomScale), maximumZoomScale)
        zoom(toScale: scale, around: convert(CGPoint(x: bounds.midX, y: bounds.midY), to: imageView))
    }

    func showWhole() { setZoomScale(minimumZoomScale, animated: true) }

    /// Double-tap: zoom in where you tapped, or back out to the whole chart.
    @objc private func doubleTapped(_ gesture: UITapGestureRecognizer) {
        if zoomScale > minimumZoomScale * 1.05 {
            showWhole()
        } else {
            zoom(toScale: max(readableScale, wholeScale * 2.2), around: gesture.location(in: imageView))
        }
    }

    private func zoom(toScale scale: CGFloat, around point: CGPoint) {
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2,
                        width: size.width, height: size.height), animated: true)
    }
}

private enum GuidePalette {
    static let paper = Color("GuidePaper")
    static let ivory = Color("GuideIvory")
    static let ink = Color("GuideInk")
    static let accent = Color("GuideAccent")
    static let border = Color("GuideBorder")
    static let honey = Color("GuideHoney")
    static let rose = Color("GuideRose")
    static let sky = Color("GuideSky")
    static let sage = Color("GuideSage")
    static let finish = Color("GuideFinish") // the red of the board's FINISH
}
