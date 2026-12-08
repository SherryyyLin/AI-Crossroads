import SwiftUI
import GameCore
import AVFoundation

/// Who is looking at the celebration decides the words and whether the device vibrates.
enum CelebrationViewer: Equatable {
    /// In a room, on the winner's own iPhone.
    case winner
    /// In a room, on another player's iPhone.
    case otherPlayer
    /// One shared device (iPad on the table): everyone is watching the same screen.
    case sharedDevice
}

/// The peak moment of the game (Peak–End rule): the winner's name, large, with confetti and haptics,
/// then a calm list of final standings and one way forward to the recap.
struct WinnerCelebrationView: View {
    let winner: GamePlayer
    let standings: [GamePlayer]
    let finish: Int
    let viewer: CelebrationViewer
    let onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var revealed = false
    @State private var spaces = 0
    @State private var trophyBounce = 0
    @State private var thud = 0
    @State private var cheer = 0
    @State private var shownStandings = 0
    @State private var audioPlayer: AVAudioPlayer?

    private var vibrates: Bool { return viewer != .otherPlayer }
    private var others: [GamePlayer] { return standings.filter { $0.id != winner.id } }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backdrop
                if !reduceMotion {
                    ConfettiView()
                        .ignoresSafeArea()
                        .accessibilityHidden(true)
                }
                ScrollView {
                    content
                        .frame(maxWidth: 560)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 32)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .foregroundStyle(.white)
        // One tap per rising note; each tap a little stronger than the last (0.5 → 1.0).
        .sensoryFeedback(trigger: thud) { _, step in
            vibrates && step > 0 ? .impact(weight: .heavy, intensity: min(1, 0.375 + 0.125 * Double(step))) : nil
        }
        .sensoryFeedback(.success, trigger: cheer)
        .task { await play() }
        .onDisappear { audioPlayer?.stop() }
        .accessibilityIdentifier("winner-celebration")
    }

    /// Plays a sound stored as a Data Set in the Assets catalog (course pattern: guard let + do/catch).
    func playSound(soundName: String) {
        if audioPlayer != nil && audioPlayer!.isPlaying {
            audioPlayer?.stop()
        }
        guard let soundFile = NSDataAsset(name: soundName) else {
            print("😡 ERROR: Could not read file named \(soundName)")
            return
        }
        do {
            // .ambient respects the Ring/Silent switch and mixes with music already playing.
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            audioPlayer = try AVAudioPlayer(data: soundFile.data)
            audioPlayer?.play()
        } catch {
            print("😡 ERROR: \(error.localizedDescription) creating AVAudioPlayer")
        }
    }

    // The original maroon game table, lit by a warm spotlight over the winner's name.
    private var backdrop: some View {
        ZStack {
            LinearGradient(colors: [Color("WinnerDark"), Color("WinnerMid"), Color("WinnerDeep")],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [BoardPalette.gold.opacity(0.42), BoardPalette.orange.opacity(0.14), .clear],
                           center: .init(x: 0.5, y: 0.3), startRadius: 0, endRadius: 420)
        }
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 0)
            ZStack {
                Circle()
                    .fill(BoardPalette.gold.opacity(0.18))
                    .frame(width: 150, height: 150)
                Image(systemName: "trophy.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: [.white, BoardPalette.gold, BoardPalette.orange],
                                                    startPoint: .top, endPoint: .bottom))
                    .symbolEffect(.bounce, value: trophyBounce)
            }
            .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text(viewer == .winner ? "YOU WIN!" : "WE HAVE A WINNER")
                    .font(.boardDisplay(20, relativeTo: .headline))
                    .tracking(3)
                    .foregroundStyle(BoardPalette.gold)
                Text(winner.displayName)
                    .font(.boardDisplay(88, relativeTo: .largeTitle))
                    .lineLimit(1)
                    .minimumScaleFactor(0.35)
                    .foregroundStyle(LinearGradient(colors: [.white, BoardPalette.gold, BoardPalette.orange],
                                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                    .scaleEffect(revealed ? 1 : 0.86)
                    .accessibilityAddTraits(.isHeader)
                HStack(spacing: 10) {
                    TokenBadge(token: winner.token, diameter: 30)
                    Text(viewer == .winner ? "You reached FINISH first." : "Reached FINISH first.")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .multilineTextAlignment(.center)
            .opacity(revealed ? 1 : 0)

            // Rolling digits, like a scoreboard flipping (contentTransition(.numericText)).
            VStack(spacing: 2) {
                Text("\(spaces)")
                    .font(.boardNumber(56))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(spaces)))
                Text("SPACES TRAVELLED")
                    .font(.caption.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Travelled \(finish) spaces")
            .opacity(revealed ? 1 : 0)

            if !others.isEmpty { standingsCard }

            Button(action: onContinue) {
                Text("See Game Recap")
                    .font(.headline)
                    .foregroundStyle(Color("WinnerDark"))
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(Color("WinnerButton"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("winner-continue")
            .opacity(revealed ? 1 : 0)
            Spacer(minLength: 0)
        }
    }

    private var standingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Final Standings")
                .font(.boardDisplay(18, relativeTo: .headline))
                .foregroundStyle(.white.opacity(0.75))
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(others.enumerated()), id: \.element.id) { index, player in
                HStack(spacing: 12) {
                    Text("\(index + 2)")
                        .font(.boardNumber(17))
                        .monospacedDigit()
                        .frame(width: 24)
                        .foregroundStyle(.white.opacity(0.6))
                    TokenBadge(token: player.token, diameter: 26)
                    Text(player.displayName).font(.headline)
                    Spacer()
                    Text(player.position == 0 ? "Start" : "Space \(player.position)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.7))
                }
                .accessibilityElement(children: .combine)
                .opacity(index < shownStandings ? 1 : 0)
                .offset(y: index < shownStandings || reduceMotion ? 0 : 8)
            }
        }
        .padding(18)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.15)) }
    }

    /// Choreography, timed to the rising fanfare (G4 C5 E5 G5 C6, one note every 0.10 s):
    /// one tap per note, each stronger than the last; the name springs in on the top note (0.40 s),
    /// then the counter rolls and a success haptic lands as the chord rings. Standings follow (60 ms stagger).
    private func play() async {
        if voiceOverEnabled {
            AccessibilityNotification.Announcement(viewer == .winner ? "You win!" : "\(winner.displayName) wins!").post()
        }
        playSound(soundName: "victory")
        if reduceMotion {
            revealed = true
            spaces = finish
            shownStandings = others.count
            if vibrates { cheer += 1 }
            return
        }
        do {
            for step in 1...4 {
                thud = step
                try await Task.sleep(for: .milliseconds(100))
            }
            thud = 5
            withAnimation(.spring(duration: 0.55, bounce: 0.35)) { revealed = true }
            trophyBounce += 1
            try await Task.sleep(for: .milliseconds(250))
            withAnimation(.smooth(duration: 0.9)) { spaces = finish }
            if vibrates { cheer += 1 }
            try await Task.sleep(for: .milliseconds(500))
            for index in others.indices {
                withAnimation(.easeOut(duration: 0.25)) { shownStandings = index + 1 }
                try await Task.sleep(for: .milliseconds(60))
            }
        } catch {
            print("😡 ERROR: \(error.localizedDescription) showing the winner")
            revealed = true
            spaces = finish
            shownStandings = others.count
        }
    }
}

/// Lightweight confetti in the board's colours: two bursts, then it stops (no endless loop).
struct ConfettiView: View {
    private struct Piece {
        let x: Double, delay: Double, speed: Double, sway: Double, spin: Double
        let size: CGSize, color: Color, round: Bool
    }

    private static let colors: [Color] = [BoardPalette.orange, BoardPalette.red, BoardPalette.coral,
                                          BoardPalette.gold, .white, Color("ConfettiBlue"), BoardPalette.grey]

    @State private var start = Date()
    @State private var finished = false
    @State private var pieces: [Piece] = (0..<120).map { index in
        let secondBurst = index >= 70
        return Piece(x: .random(in: 0...1),
                     delay: secondBurst ? .random(in: 1.6...2.4) : .random(in: 0...0.6),
                     speed: .random(in: 0.22...0.42),
                     sway: .random(in: 0.4...1.0),
                     spin: .random(in: 2...7) * (Bool.random() ? 1 : -1),
                     size: CGSize(width: .random(in: 6...11), height: .random(in: 9...16)),
                     color: ConfettiView.colors.randomElement() ?? .white,
                     round: index % 5 == 0)
    }

    var body: some View {
        TimelineView(.animation(paused: finished)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start)
                for piece in pieces {
                    let life = elapsed - piece.delay
                    guard life > 0 else { continue }
                    let y = -24 + life * piece.speed * size.height
                    guard y < size.height + 24 else { continue }
                    let x = piece.x * size.width + sin(life * 2.4 + piece.x * 9) * 28 * piece.sway
                    var layer = context
                    layer.translateBy(x: x, y: y)
                    layer.rotate(by: .radians(life * piece.spin))
                    layer.scaleBy(x: cos(life * piece.spin * 0.8), y: 1)
                    let rect = CGRect(x: -piece.size.width / 2, y: -piece.size.height / 2,
                                      width: piece.size.width, height: piece.size.height)
                    let shape = piece.round ? Path(ellipseIn: rect.insetBy(dx: 0, dy: rect.height * 0.2))
                                            : Path(roundedRect: rect, cornerRadius: 1.5)
                    layer.fill(shape, with: .color(piece.color))
                }
            }
        }
        .allowsHitTesting(false)
        .task {
            do {
                try await Task.sleep(for: .seconds(8))
            } catch {
                print("😡 ERROR: \(error.localizedDescription) waiting for the confetti to end")
            }
            finished = true
        }
    }
}

#Preview("Winner on their own phone") {
    WinnerCelebrationView(
        winner: GamePlayer(id: 1, name: "Qiao", token: 3, position: 68),
        standings: [GamePlayer(id: 1, name: "Qiao", token: 3, position: 68),
                    GamePlayer(id: 2, name: "Ruiqian", token: 5, position: 61),
                    GamePlayer(id: 3, name: "Sam", token: 1, position: 44),
                    GamePlayer(id: 4, name: "Alex", token: 8, position: 30)],
        finish: 68, viewer: .winner, onContinue: {})
}
