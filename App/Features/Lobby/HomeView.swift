import SwiftUI
import GameCore
import UIKit

struct HomeView: View {
    private static let felt = Color(red: 0.12, green: 0.055, blue: 0.071)
    private static let orange = Color(red: 1, green: 0.43, blue: 0.08)
    private static let mutedText = GameTheme.parchment.opacity(0.78)
    private static let menuSurface = GameTheme.parchment.opacity(0.07)

    @ObservedObject var store: GameStore
    let showRules: () -> Void
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 49
    @State private var confirmsDelete = false
    /// First-time help: the "see the rules" tip stays until the rules have been opened once.
    @AppStorage("home.hasOpenedRules") private var hasOpenedRules = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tipMoving = false

    var body: some View {
        Group {
            // iPad (and a Mac running the iPad app): one full-screen picture. iPhone: the original layout.
            if UIDevice.current.userInterfaceIdiom != .phone && !prefersTextFirstLayout {
                padHome
            } else {
                phoneHome
            }
        }
        .foregroundStyle(GameTheme.parchment)
        .background(Self.felt.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .confirmationDialog("Delete saved game?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete save and backup", role: .destructive) { store.deleteLocalSave() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: iPad — the picture is the whole screen

    private var padHome: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            if landscape {
                ZStack(alignment: .topLeading) {
                    BoardArtwork(name: "home-night-table")
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .accessibilityHidden(true)
                    // Soft darkening only where text sits: the top-left corner and the bottom edge.
                    LinearGradient(colors: [Self.felt.opacity(0.75), .clear], startPoint: .topLeading, endPoint: .center)
                    LinearGradient(colors: [.clear, Self.felt.opacity(0.92)], startPoint: .init(x: 0.5, y: 0.6), endPoint: .bottom)
                    padTitle.padding(.leading, 48).padding(.top, 36)
                    padMenuBar
                        .padding(.horizontal, 48)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                .ignoresSafeArea()
            } else {
                // Portrait: the picture runs edge to edge across the top; the title and menu sit
                // on the felt below it, so nothing covers the dice or the dragon.
                VStack(alignment: .leading, spacing: 0) {
                    BoardArtwork(name: "home-night-table")
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height * 0.62)
                        .clipped()
                        .overlay { LinearGradient(colors: [.clear, Self.felt], startPoint: .init(x: 0.5, y: 0.75), endPoint: .bottom) }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 28) {
                        padTitle
                        padMenuBar
                    }
                    .padding(.horizontal, 40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
                .ignoresSafeArea(edges: .top)
            }
        }
        .overlay(alignment: .topTrailing) { rulesHeader.frame(width: 76).padding(.top, 4) }
        .overlay(alignment: .topTrailing) {
            if !hasOpenedRules { rulesTip.padding(.top, 11).padding(.trailing, 72) }
        }
    }

    private var padTitle: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("AI Crossroads")
                .font(.system(size: titleSize * 1.35, weight: .heavy, design: .serif))
                .accessibilityAddTraits(.isHeader)
            Text("Roll the dice. Make your case.")
                .font(.title2.weight(.medium))
            Label("\(RuleSet.minimumPlayers)–\(RuleSet.maximumPlayers) players", systemImage: "person.2")
                .font(.headline)
                .foregroundStyle(Self.mutedText)
        }
        .shadow(color: .black.opacity(0.5), radius: 8)
    }

    /// The menu as one row of large buttons along the bottom of the picture.
    @ViewBuilder private var padMenuBar: some View {
        if store.catalog == nil {
            Label("The board or cards couldn’t load. Try reopening the app.", systemImage: "exclamationmark.triangle")
        } else {
            HStack(spacing: 14) {
                if store.hasLocalSave {
                    Button { store.continueLocal() } label: { primaryLabel("Resume game", icon: "play.fill") }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("local-continue")
                    Menu {
                        Button("Delete saved game", systemImage: "trash", role: .destructive) { confirmsDelete = true }
                    } label: {
                        Label("Saved Game Options", systemImage: "ellipsis")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 44, minHeight: 54)
                            .contentShape(Rectangle())
                    }
                    .tint(GameTheme.parchment)
                    padLink("New game", icon: "ipad.landscape", id: "local-new", to: .localSetup)
                } else {
                    NavigationLink(value: GameStore.Route.localSetup) { primaryLabel("Play on one device", icon: "ipad.landscape") }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("local-new")
                }
                padLink("Host a room", icon: "person.2.badge.plus", id: "host-room", to: .hostSetup)
                padLink("Join a room", icon: "wifi", id: "join-room", to: .join)
            }
            .frame(maxWidth: 1000)
        }
    }

    private func padLink(_ title: String, icon: String, id: String, to route: GameStore.Route) -> some View {
        NavigationLink(value: route) {
            Label(title, systemImage: icon)
                .font(.headline)
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(GameTheme.parchment.opacity(0.2)) }
                .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: iPhone — the original layout

    private var phoneHome: some View {
        VStack(spacing: 0) {
            rulesHeader
            GeometryReader { frame in
                let wide = frame.size.width >= 600
                let fullArtworkHeight = prefersTextFirstLayout ? 0 : min(frame.size.width, wide ? 680 : 490) / 1.5

                if UIDevice.current.userInterfaceIdiom == .phone {
                    ViewThatFits(in: .vertical) {
                        homeContent(wide: wide, artworkHeight: fullArtworkHeight)
                        homeContent(wide: wide, artworkHeight: min(fullArtworkHeight, frame.size.height * 0.29))
                        homeContent(wide: wide, artworkHeight: 0)
                        scrollingHome(wide: wide, artworkHeight: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    scrollingHome(wide: wide, artworkHeight: fullArtworkHeight)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if !hasOpenedRules { rulesTip.padding(.top, 7).padding(.trailing, 72) }
        }
    }

    private func openRules() {
        hasOpenedRules = true
        showRules()
    }

    private var rulesHeader: some View {
        Button(action: openRules) {
            Label("Rules", systemImage: "book")
                .labelStyle(.iconOnly)
                .font(.title2)
                .frame(minWidth: 44, minHeight: 44)
                .background(Self.menuSurface, in: Circle())
                // A soft pulsing ring until the rules have been opened once.
                .overlay {
                    if !hasOpenedRules && !reduceMotion {
                        Circle()
                            .stroke(Self.orange, lineWidth: 2)
                            .scaleEffect(tipMoving ? 1.45 : 1)
                            .opacity(tipMoving ? 0 : 0.9)
                            .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: tipMoving)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    /// "Tap here to see the rules": an orange bubble beside the book button, nudging toward it,
    /// and tapping it opens the rules too.
    private var rulesTip: some View {
        Button(action: openRules) {
            HStack(spacing: 8) {
                Image(systemName: "book.fill")
                Text("Tap here to see the rules")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(Self.felt)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Self.orange, in: Capsule())
            // Small pointer aimed at the book button on the right.
            .overlay(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Self.orange)
                    .frame(width: 12, height: 12)
                    .rotationEffect(.degrees(45))
                    .offset(x: 5)
            }
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .offset(x: tipMoving && !reduceMotion ? 5 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: tipMoving)
        .onAppear { tipMoving = true }
        .accessibilityLabel("Tap here to see the rules")
        .accessibilityHint("Opens How to Play.")
        .accessibilityIdentifier("home-rules-tip")
    }

    private func homeContent(wide: Bool, artworkHeight: CGFloat) -> some View {
        VStack(spacing: 12) {
            cover(artworkHeight: artworkHeight)
            Group {
                if store.catalog != nil {
                    playMenu
                } else {
                    Label("The board or cards couldn’t load. Try reopening the app.", systemImage: "exclamationmark.triangle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Self.menuSurface, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .frame(maxWidth: 490)
            .padding(.horizontal, 20)
        }
        .frame(maxWidth: wide ? 680 : 490)
        .padding(.top, wide ? 20 : 8)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func scrollingHome(wide: Bool, artworkHeight: CGFloat) -> some View {
        ScrollView { homeContent(wide: wide, artworkHeight: artworkHeight) }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier("home-scroll")
    }

    private func cover(artworkHeight: CGFloat) -> some View {
        VStack(spacing: 8) {
            VStack(spacing: 8) {
                Text("AI Crossroads")
                    .font(.system(size: titleSize, weight: .heavy, design: .serif))
                    .accessibilityAddTraits(.isHeader)
                Text("Roll the dice. Make your case.")
                    .font(.title3.weight(.medium))
                Label("\(RuleSet.minimumPlayers)–\(RuleSet.maximumPlayers) players", systemImage: "person.2")
                    .font(.subheadline)
                    .foregroundStyle(Self.mutedText)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)

            if artworkHeight > 0 {
                Color.clear
                    .frame(height: artworkHeight)
                    .overlay { BoardArtwork(name: "home-night-table").scaledToFill() }
                    .clipped()
                    .mask {
                        LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.08),
                                               .init(color: .black, location: 0.87), .init(color: .clear, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var playMenu: some View {
        VStack(alignment: .leading, spacing: 16) {
            if store.hasLocalSave {
                HStack(spacing: 8) {
                    Button { store.continueLocal() } label: {
                        primaryLabel("Resume game", icon: "play.fill")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("local-continue")
                    Menu {
                        Button("Delete saved game", systemImage: "trash", role: .destructive) { confirmsDelete = true }
                    } label: {
                        Label("Saved Game Options", systemImage: "ellipsis")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .tint(GameTheme.parchment)
                }
                playLink("Play on one device", detail: "Start a new game on this device.", icon: "ipad.landscape", id: "local-new", to: .localSetup)
                .background(Self.menuSurface, in: RoundedRectangle(cornerRadius: 16))
            } else {
                NavigationLink(value: GameStore.Route.localSetup) {
                    primaryLabel("Play on one device", icon: "ipad.landscape")
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("local-new")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Nearby Play")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    playLink("Host a room", detail: "Create a game over Wi-Fi.", icon: "person.2.badge.plus", id: "host-room", to: .hostSetup)
                    Rectangle()
                        .fill(GameTheme.parchment.opacity(0.22))
                        .frame(height: 1)
                        .padding(.leading, 48)
                        .accessibilityHidden(true)
                    playLink("Join a room", detail: "Find a host on the same Wi-Fi.", icon: "wifi", id: "join-room", to: .join)
                }
                .background(Self.menuSurface, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func primaryLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .labelStyle(.titleAndIcon)
            .multilineTextAlignment(.center)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(Self.felt)
            .background(Self.orange, in: RoundedRectangle(cornerRadius: 14))
    }

    private func playLink(_ title: String, detail: String, icon: String, id: String, to route: GameStore.Route) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Self.orange)
                    .frame(minWidth: 22)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(Self.mutedText)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Self.mutedText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityHint(detail)
        .accessibilityIdentifier(id)
    }
}
