import CoreMotion
import GameCore
import SwiftUI
import UIKit

enum ScenarioCardArtwork {
    static let aspectRatio: CGFloat = 2.0 / 3.0

    static func image(for id: String) -> UIImage? {
        return UIImage(named: "card-\(id).png")
    }

    static func back(for kind: CardKind) -> UIImage? {
        let name = switch kind {
        case .consensus: "card-back-consensus.png"
        case .makeACase: "card-back-make-a-case.png"
        }
        return UIImage(named: name)
    }
}

struct ScenarioCardBack: View {
    let image: UIImage

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .clipShape(ScenarioCardOutline())
    }
}

struct ScenarioCardFront: View {
    let image: UIImage
    let reflection: CGFloat
    var tilt: CGFloat = 0
    var intensity: Double = 0.52

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    let rim = RoundedRectangle(cornerRadius: width * 0.07)
                    let foil = LinearGradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: Color(red: 0.66, green: 0.49, blue: 1), location: 0.28),
                        .init(color: Color(red: 0.42, green: 0.91, blue: 1), location: 0.47),
                        .init(color: .white, location: 0.54),
                        .init(color: Color(red: 1, green: 0.82, blue: 0.44), location: 0.65),
                        .init(color: Color(red: 1, green: 0.55, blue: 0.75), location: 0.77),
                        .init(color: .clear, location: 1)
                    ], startPoint: UnitPoint(x: reflection - 0.26, y: 0.29 - tilt * 0.22),
                       endPoint: UnitPoint(x: reflection + 0.26, y: 0.67 - tilt * 0.22))

                    ZStack {
                        rim.fill(foil)
                            .padding(width * 0.042)
                            .opacity(intensity * 0.36)
                            .blendMode(.softLight)
                        rim.strokeBorder(foil, lineWidth: width * 0.034)
                            .padding(width * 0.047)
                            .opacity(intensity * 0.78)
                            .blendMode(.screen)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .clipShape(ScenarioCardOutline())
            .compositingGroup()
    }
}

private struct ScenarioCardOutline: Shape {
    func path(in rect: CGRect) -> Path {
        return RoundedRectangle(cornerRadius: rect.width * 0.034, style: .continuous).path(in: rect)
    }
}

struct RestingScenarioCard: View {
    let image: UIImage
    let label: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var motion = ScenarioCardMotion()

    var body: some View {
        let tilt = motion.tilt
        let tracksMotion = !reduceMotion && scenePhase == .active
        ScenarioCardFront(image: image, reflection: 0.34 + tilt.x * 0.49, tilt: tilt.y)
            .rotation3DEffect(.degrees(tilt.y * 11), axis: (x: 1, y: 0, z: 0), perspective: 0.55)
            .rotation3DEffect(.degrees(tilt.x * 13), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
            .shadow(color: .black.opacity(0.24), radius: 14, y: 8)
            .accessibilityLabel(label)
            .accessibilityIdentifier("original-card-artwork")
            .onChange(of: tracksMotion, initial: true) { _, active in
                if active { motion.start() } else { motion.stop() }
            }
            .onDisappear { motion.stop() }
    }
}

@MainActor
private final class ScenarioCardMotion: ObservableObject {
    @Published private(set) var tilt = CGPoint.zero
    private let manager = CMMotionManager()
    private var reference: CMRotationMatrix?
    private var orientation = UIInterfaceOrientation.unknown

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let attitude = motion?.attitude.rotationMatrix else { return }
            self?.updateTilt(attitude)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        reference = nil
        tilt = .zero
    }

    private func updateTilt(_ attitude: CMRotationMatrix) {
        guard manager.isDeviceMotionActive else { return }
        let currentOrientation = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?.effectiveGeometry.interfaceOrientation ?? .portrait
        guard let reference, currentOrientation == orientation else {
            reference = attitude
            orientation = currentOrientation
            tilt = .zero
            return
        }

        let target = ScenarioCardTilt.target(attitude: attitude, neutral: reference, orientation: orientation)
        tilt = CGPoint(x: tilt.x + (target.x - tilt.x) * 0.22, y: tilt.y + (target.y - tilt.y) * 0.22)
    }
}

enum ScenarioCardTilt {
    static func target(attitude: CMRotationMatrix, neutral: CMRotationMatrix, orientation: UIInterfaceOrientation) -> CGPoint {
        let normal = SIMD3(attitude.m31, attitude.m32, attitude.m33)
        let horizontal = component(of: normal, along: SIMD3(neutral.m11, neutral.m12, neutral.m13))
        let vertical = component(of: normal, along: SIMD3(neutral.m21, neutral.m22, neutral.m23))
        switch orientation {
        case .landscapeLeft: return CGPoint(x: vertical, y: -horizontal)
        case .landscapeRight: return CGPoint(x: -vertical, y: horizontal)
        case .portraitUpsideDown: return CGPoint(x: -horizontal, y: -vertical)
        default: return CGPoint(x: horizontal, y: vertical)
        }
    }

    private static func component(of normal: SIMD3<Double>, along axis: SIMD3<Double>) -> CGFloat {
        let projection = normal.x * axis.x + normal.y * axis.y + normal.z * axis.z
        return CGFloat(min(1, max(-1, projection / 0.25)))
    }
}
