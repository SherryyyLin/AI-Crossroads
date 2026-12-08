import SwiftUI
import UIKit

struct CardRevealMotion {
    static let duration: TimeInterval = 1.22
    let elapsed: TimeInterval

    private var progress: Double { return min(1, max(0, elapsed / Self.duration)) }
    private var flip: Double { return eased((progress - 0.24) / 0.40) }

    var showsFront: Bool { return flip >= 0.5 }
    var rotation: Double { return (flip - (showsFront ? 1 : 0)) * 180 }
    var docking: CGFloat { return CGFloat(eased((progress - 0.64) / 0.36)) }

    func frame(expanded: CGRect, resting: CGRect) -> CGRect {
        if docking >= 1 { return resting }
        let enlargement = CGFloat(0.60 + 0.40 * eased(progress / 0.24))
        let width = interpolate(expanded.width * enlargement, resting.width)
        let height = interpolate(expanded.height * enlargement, resting.height)
        return CGRect(x: interpolate(expanded.midX, resting.midX) - width / 2,
                      y: interpolate(expanded.midY, resting.midY) - height / 2,
                      width: width, height: height)
    }

    private func interpolate(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
        return start + (end - start) * docking
    }

    private func eased(_ value: Double) -> Double {
        let fraction = min(1, max(0, value))
        return fraction * fraction * (3 - 2 * fraction)
    }
}

struct CardRevealView: View {
    let front: UIImage
    let back: UIImage
    let tableFrame: CGRect?
    let onFinish: () -> Void
    @State private var startedAt = Date()

    var body: some View {
        GeometryReader { geometry in
            let width = max(1, min(320, geometry.size.width * 0.86, geometry.size.height * 0.9 * ScenarioCardArtwork.aspectRatio))
            let height = width / ScenarioCardArtwork.aspectRatio
            let expanded = CGRect(x: (geometry.size.width - width) / 2, y: (geometry.size.height - height) / 2,
                                  width: width, height: height)
            let origin = geometry.frame(in: .global).origin
            let landing = tableFrame?.offsetBy(dx: -origin.x, dy: -origin.y)
            let resting = landing ?? expanded.insetBy(dx: width * 0.16, dy: height * 0.16)
            TimelineView(.animation) { timeline in
                let motion = CardRevealMotion(elapsed: timeline.date.timeIntervalSince(startedAt))
                let frame = motion.frame(expanded: expanded, resting: resting)
                Group {
                    if motion.showsFront { ScenarioCardFront(image: front, reflection: 0.34, intensity: 0.18) }
                    else { ScenarioCardBack(image: back) }
                }
                .frame(width: width, height: height)
                .rotation3DEffect(.degrees(motion.rotation), axis: (x: 0, y: 1, z: 0))
                .scaleEffect(x: frame.width / width, y: frame.height / height)
                .shadow(color: .black.opacity(0.16), radius: 8, y: 5)
                .opacity(landing == nil ? 1 - Double(motion.docking) : 1)
                .offset(x: frame.midX - expanded.midX, y: frame.midY - expanded.midY)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .background(GameTheme.paper.opacity(1 - Double(motion.docking)).ignoresSafeArea())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
        .task {
            startedAt = Date()
            do {
                try await Task.sleep(for: .seconds(CardRevealMotion.duration + 0.04))
                onFinish()
            } catch {
                print("😡 ERROR: \(error.localizedDescription) revealing the card")
            }
        }
    }
}
