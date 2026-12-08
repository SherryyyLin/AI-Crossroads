import RealityKit
import SwiftUI
import UIKit
import simd

struct DiceThrowMotion {
    static let duration = 1.04
    static let edge: Float = 0.042
    static let bevel: Float = 0.004

    struct Pose {
        let center: SIMD3<Float>
        let orientation: simd_quatf
    }

    let value: Int
    let index: Int
    let count: Int
    let eventID: Int

    func pose(at elapsed: TimeInterval) -> Pose {
        let fraction = Float(min(max(elapsed / Self.duration, 0), 1))
        let time = index == 0 ? fraction : fraction - 0.075 * sin(.pi * fraction)
        let direction: Float = index == 0 ? -1 : 1
        let variation = Float(eventID % 5) * 0.035
        let remaining = pow(1 - time, 1.8)
        let axis = simd_normalize(SIMD3<Float>(1, direction * (0.25 + variation), direction * 0.62))
        let turn = simd_quatf(angle: -2 * .pi * (1.55 + variation) * remaining, axis: axis)
        let spin = simd_quatf(angle: direction * (0.28 + variation + 1.4 * remaining), axis: [0, 1, 0])
        let orientation = spin * turn * Self.faceUp(value)

        let endX: Float = count == 1 ? 0 : direction * 0.048
        let startX = endX + direction * (count == 1 ? 0.075 : 0.036)
        let endZ = direction * 0.009
        let center = SIMD3<Float>(
            endX + (startX - endX) * remaining,
            Self.supportRadius(orientation) + height(at: time),
            endZ - 0.063 * remaining
        )
        return Pose(center: center, orientation: orientation)
    }

    private func height(at time: Float) -> Float {
        if time < 0.39 {
            let flight = time / 0.39
            return (1 - flight) * (0.018 + 0.19 * flight)
        }
        if time < 0.68 {
            let bounce = (time - 0.39) / 0.29
            return 4 * 0.019 * bounce * (1 - bounce)
        }
        if time < 0.83 {
            let bounce = (time - 0.68) / 0.15
            return 4 * 0.0045 * bounce * (1 - bounce)
        }
        return 0
    }

    static func supportRadius(_ orientation: simd_quatf) -> Float {
        let down = orientation.inverse.act([0, -1, 0])
        let innerHalf = edge / 2 - bevel
        return innerHalf * (abs(down.x) + abs(down.y) + abs(down.z)) + bevel
    }

    static func faceUp(_ value: Int) -> simd_quatf {
        switch value {
        case 2: simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
        case 3: simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        case 4: simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        case 5: simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        case 6: simd_quatf(angle: .pi, axis: [1, 0, 0])
        default: simd_quatf(angle: 0, axis: [0, 1, 0])
        }
    }
}

struct DiceThrowScene: UIViewRepresentable {
    let roll: TableDiceRoll
    let elapsed: TimeInterval

    func makeCoordinator() -> Coordinator { return Coordinator(roll: roll) }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.isUserInteractionEnabled = false
        view.environment.background = .color(Coordinator.felt)
        view.scene.addAnchor(context.coordinator.tray)
        context.coordinator.update(elapsed: elapsed)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        context.coordinator.update(elapsed: elapsed)
    }

    @MainActor final class Coordinator {
        static let felt = UIColor(red: 0.16, green: 0.08, blue: 0.09, alpha: 1)
        private static let pips = [[4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]]

        let tray = AnchorEntity(world: [0, 0, 0])
        private let models: [ModelEntity]
        private let motions: [DiceThrowMotion]

        static let redDie = UIColor(red: 0.74, green: 0.18, blue: 0.13, alpha: 1)
        static let greenDie = UIColor(red: 0.12, green: 0.44, blue: 0.31, alpha: 1)
        static let pipCream = UIColor(red: 1, green: 0.95, blue: 0.85, alpha: 1)

        init(roll: TableDiceRoll) {
            // The physical game uses one red and one green die: a two-dice roll shows both;
            // a consequence roll shows only the red (positive) or the green (negative) die.
            let colors: [UIColor] = switch roll.judgment {
            case .positive: [Self.redDie]
            case .negative: [Self.greenDie]
            case nil: [Self.redDie, Self.greenDie]
            }
            let prototypes = colors.map { Self.makeDie(bodyColor: $0, pipColor: Self.pipCream) }
            models = roll.dice.indices.map { prototypes[$0 % prototypes.count].clone(recursive: true) }
            motions = roll.dice.enumerated().map { index, value in
                DiceThrowMotion(value: value, index: index, count: roll.dice.count, eventID: roll.id)
            }
            models.forEach { tray.addChild($0) }

            let floor = ModelEntity(mesh: .generatePlane(width: 1, depth: 1),
                                    materials: [SimpleMaterial(color: Self.felt, roughness: 0.95, isMetallic: false)])
            tray.addChild(floor)

            let camera = PerspectiveCamera()
            // Square tray: a wider vertical field of view keeps both settled dice comfortably inside the frame.
            camera.camera.fieldOfViewInDegrees = 40
            camera.camera.near = 0.015
            camera.look(at: [0, 0.036, -0.018], from: [0, 0.242, 0.218], relativeTo: nil)
            tray.addChild(camera)

            let key = DirectionalLight()
            key.light.intensity = 1900
            if #available(iOS 18, *) {
                key.shadow = .init(shadowProjection: .automatic(maximumDistance: 0.9), depthBias: 1)
            } else {
                key.shadow = .init(maximumDistance: 0.9, depthBias: 1)
            }
            key.look(at: .zero, from: [-0.25, 0.42, 0.18], relativeTo: nil)
            tray.addChild(key)

            let fill = DirectionalLight()
            fill.light.intensity = 520
            fill.look(at: .zero, from: [0.24, 0.19, -0.12], relativeTo: nil)
            tray.addChild(fill)
        }

        func update(elapsed: TimeInterval) {
            for (model, motion) in zip(models, motions) {
                let pose = motion.pose(at: elapsed)
                model.position = pose.center
                model.orientation = pose.orientation
            }
        }

        private static func makeDie(bodyColor: UIColor, pipColor: UIColor) -> ModelEntity {
            let die = ModelEntity(mesh: .generateBox(size: DiceThrowMotion.edge, cornerRadius: DiceThrowMotion.bevel),
                                  materials: [SimpleMaterial(color: bodyColor, roughness: 0.44, isMetallic: false)])
            let dotMesh = MeshResource.generateSphere(radius: 1)
            let dotMaterial = SimpleMaterial(color: pipColor, roughness: 0.64, isMetallic: false)
            for (face, pattern) in pips.enumerated() {
                let outward = DiceThrowMotion.faceUp(face + 1).inverse
                for position in pattern {
                    let dot = ModelEntity(mesh: dotMesh, materials: [dotMaterial])
                    let point = SIMD3<Float>(Float(position % 3 - 1) * 0.010, DiceThrowMotion.edge / 2,
                                             Float(position / 3 - 1) * 0.010)
                    dot.position = outward.act(point)
                    dot.orientation = outward
                    dot.scale = [0.0032, 0.00055, 0.0032]
                    die.addChild(dot)
                }
            }
            return die
        }
    }
}
