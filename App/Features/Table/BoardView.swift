import SwiftUI
import GameCore
import UIKit

struct BoardView: View {
    let layout: BoardLayout
    let players: [GamePlayer]
    let viewportWidth: CGFloat
    /// Shown as a small chip on the board's top-left corner.
    var title: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var zoom = BoardZoom()

    var body: some View {
        // One large picture: the title and zoom controls float on the board instead of taking their own rows.
        BoardZoomView(content: boardContent, zoom: zoom)
            .frame(width: viewportWidth, height: viewportWidth / layout.aspectRatio)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityHidden(true)
            .overlay(alignment: .topLeading) {
                if let title {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.regularMaterial, in: Capsule())
                        .padding(10)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .overlay(alignment: .bottomTrailing) { zoomControls.padding(10) }
            .frame(maxWidth: .infinity)
    }

    private var zoomControls: some View {
        HStack(spacing: 0) {
            zoomButton("Zoom Out", systemImage: "minus", step: -0.5, enabled: zoom.scale > BoardZoom.minimum)
            let percentage = Text(Double(zoom.scale), format: .percent.precision(.fractionLength(0)))
            percentage
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(GameTheme.secondaryText)
                .padding(.horizontal, 6)
                .frame(minWidth: 60)
                .accessibilityLabel("Zoom Level")
                .accessibilityValue(percentage)
            zoomButton("Zoom In", systemImage: "plus", step: 0.5, enabled: zoom.scale < BoardZoom.maximum)
        }
        .padding(.horizontal, 2)
        .background(.regularMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(GameTheme.cardBorder).allowsHitTesting(false) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Board Zoom")
    }

    private func zoomButton(_ title: String, systemImage: String, step: CGFloat, enabled: Bool) -> some View {
        Button {
            zoom.setScale(zoom.scale + step, animated: !reduceMotion)
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(enabled ? GameTheme.tint : GameTheme.secondaryText.opacity(0.4))
                .frame(minWidth: 48, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var boardContent: some View {
        GeometryReader { proxy in
            let diameter = min(max(proxy.size.width * 0.032, 15), 32)
            ZStack {
                BoardArtwork(name: layout.image)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                ForEach(players) { player in
                    if layout.anchors.indices.contains(player.position) {
                        let point = layout.anchors[player.position]
                        let neighbors = players.filter { $0.position == player.position }
                        let order = neighbors.firstIndex { $0.id == player.id } ?? 0
                        let spread = (Double(order % 4) - Double(min(neighbors.count, 4) - 1) / 2) * diameter * 0.72
                        let row = Double(order / 4) * diameter * 0.75
                        TokenBadge(token: player.token, diameter: diameter)
                            .position(
                                x: point.horizontal / layout.width * proxy.size.width + spread,
                                y: point.vertical / layout.height * proxy.size.height + row
                            )
                    }
                }
            }
            .clipped()
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: players)
    }
}

@MainActor
@Observable
private final class BoardZoom {
    static let minimum: CGFloat = 1
    static let maximum: CGFloat = 4
    private(set) var scale = BoardZoom.minimum
    @ObservationIgnored weak var scrollView: UIScrollView?
    @ObservationIgnored weak var contentView: UIView?

    func setScale(_ requestedScale: CGFloat, animated: Bool) {
        guard let scrollView, let contentView, !scrollView.bounds.isEmpty else { return }
        let target = min(max(requestedScale, Self.minimum), Self.maximum)
        let viewport = scrollView.bounds
        let board = contentView.bounds
        let center = scrollView.convert(CGPoint(x: viewport.midX, y: viewport.midY), to: contentView)
        let width = viewport.width / target
        let height = viewport.height / target
        let left = max(board.minX, min(center.x - width / 2, board.maxX - width))
        let top = max(board.minY, min(center.y - height / 2, board.maxY - height))
        scale = target
        scrollView.zoom(to: CGRect(x: left, y: top, width: width, height: height), animated: animated)
        if !animated { synchronize() }
    }

    func synchronize() {
        if let updated = scrollView?.zoomScale, updated != scale {
            scale = updated
        }
    }
}

private struct BoardZoomView<Content: View>: UIViewControllerRepresentable {
    let content: Content
    let zoom: BoardZoom

    func makeUIViewController(context: Context) -> Controller {
        return Controller(content: content, zoom: zoom)
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.hostingController.rootView = content
    }

    final class Controller: UIViewController, UIScrollViewDelegate {
        let hostingController: UIHostingController<Content>
        private let zoom: BoardZoom
        private let scrollView = UIScrollView()
        private var viewportSize = CGSize.zero

        init(content: Content, zoom: BoardZoom) {
            hostingController = UIHostingController(rootView: content)
            self.zoom = zoom
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func loadView() {
            scrollView.contentInsetAdjustmentBehavior = .never
            scrollView.minimumZoomScale = BoardZoom.minimum
            scrollView.maximumZoomScale = BoardZoom.maximum
            scrollView.bouncesZoom = false
            scrollView.showsHorizontalScrollIndicator = false
            scrollView.showsVerticalScrollIndicator = false
            scrollView.panGestureRecognizer.isEnabled = false
            scrollView.delegate = self
            view = scrollView

            hostingController.safeAreaRegions = []
            addChild(hostingController)
            hostingController.view.backgroundColor = .clear
            scrollView.addSubview(hostingController.view)
            hostingController.didMove(toParent: self)
            zoom.scrollView = scrollView
            zoom.contentView = hostingController.view
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            let size = scrollView.bounds.size
            guard size.width > 0, size.height > 0, size != viewportSize else { return }
            viewportSize = size

            scrollView.setZoomScale(scrollView.minimumZoomScale, animated: false)
            hostingController.view.frame = CGRect(origin: .zero, size: size)
            scrollView.contentSize = size
            scrollView.contentOffset = .zero
            Task { [zoom] in zoom.synchronize() }
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            return hostingController.view
        }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            let canPan = scrollView.zoomScale > scrollView.minimumZoomScale
            if scrollView.panGestureRecognizer.isEnabled != canPan {
                scrollView.panGestureRecognizer.isEnabled = canPan
            }
        }

        func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
            Task { [zoom] in zoom.synchronize() }
        }
    }
}
