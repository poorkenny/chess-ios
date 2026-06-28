import SwiftUI

/// The main playing screen: status banner, opponent's captured tray, the board,
/// the player's captured tray, and game controls. Hosts the promotion picker
/// and the game-over overlay.
struct GameView: View {
    @StateObject private var game: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("soundEnabled") private var soundEnabled: Bool = true
    @AppStorage("musicEnabled") private var musicEnabled: Bool = true

    init(mode: GameMode, playerColor: PieceColor = .white) {
        _game = StateObject(wrappedValue: GameViewModel(mode: mode, playerColor: playerColor))
    }

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 12) {
                topBar

                StatusBanner(text: game.statusText, thinking: game.isThinking)

                CapturedTray(pieces: topCaptured, label: topLabel)

                BoardView(game: game)
                    .padding(.horizontal, 8)

                CapturedTray(pieces: bottomCaptured, label: bottomLabel)

                controls
            }
            .padding(.vertical, 8)

            if let promo = game.pendingPromotion {
                PromotionPicker(color: game.promotionColor) { type in
                    game.choosePromotion(type)
                } onCancel: {
                    game.cancelPromotion()
                }
                .transition(.opacity.combined(with: .scale))
                .zIndex(2)
                .id(promo.to.algebraic)
            }

            if game.isGameOver {
                GameOverOverlay(result: game.result,
                                mode: game.mode,
                                playerColor: game.playerColor,
                                onRematch: { game.reset() },
                                onHome: { dismiss() })
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { SoundManager.shared.isEnabled = soundEnabled }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: game.pendingPromotion?.to)
        .animation(.easeInOut, value: game.isGameOver)
    }

    // MARK: - Pieces captured (top = orientation's opponent, bottom = orientation side)

    private var topCaptured: [Piece] {
        game.boardOrientation == .white ? game.capturedByBlack : game.capturedByWhite
    }
    private var bottomCaptured: [Piece] {
        game.boardOrientation == .white ? game.capturedByWhite : game.capturedByBlack
    }

    private var topLabel: String {
        switch game.mode {
        case .bot: return "Bot"
        case .twoPlayer: return game.boardOrientation == .white ? "Black" : "White"
        }
    }
    private var bottomLabel: String {
        switch game.mode {
        case .bot: return "You"
        case .twoPlayer: return game.boardOrientation == .white ? "White" : "Black"
        }
    }

    // MARK: - Subviews

    private var modeLabel: String {
        switch game.mode {
        case .bot(let diff): return "\(diff.emoji) \(diff.title)"
        case .twoPlayer: return "👥 2 Players"
        }
    }

    private var topBar: some View {
        HStack {
            CircleButton(systemName: "house.fill") { dismiss() }
            Spacer()
            Text(modeLabel)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundColor(Theme.boardBorder)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Capsule().fill(Theme.cardFill))
                .cartoonShadow(radius: 4, y: 2)
            Spacer()
            CircleButton(systemName: musicEnabled ? "music.note" : "music.note.list") {
                musicEnabled.toggle()
                SoundManager.shared.isMusicEnabled = musicEnabled
                if soundEnabled { SoundManager.shared.play(.select) }
            }
            CircleButton(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill") {
                soundEnabled.toggle()
                SoundManager.shared.isEnabled = soundEnabled
                if soundEnabled { SoundManager.shared.play(.select) }
            }
            CircleButton(systemName: "arrow.counterclockwise") { game.reset() }
        }
        .padding(.horizontal, 16)
    }

    private var controls: some View {
        HStack(spacing: 16) {
            BigButton(title: "New Game", systemName: "sparkles") {
                game.reset()
            }
            BigButton(title: "Home", systemName: "house.fill", secondary: true) {
                dismiss()
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Status banner

struct StatusBanner: View {
    let text: String
    let thinking: Bool
    @State private var bounce = false

    var body: some View {
        HStack(spacing: 10) {
            if thinking {
                ProgressView().tint(Theme.accentDeep)
            }
            Text(text)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundColor(Theme.boardBorder)
        }
        .padding(.horizontal, 22).padding(.vertical, 12)
        .background(
            Capsule().fill(Theme.cardFill)
        )
        .overlay(Capsule().stroke(Theme.accent.opacity(0.5), lineWidth: 2))
        .cartoonShadow()
        .scaleEffect(bounce ? 1.04 : 1.0)
        .onChange(of: text) { _, _ in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { bounce = true }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6).delay(0.12)) { bounce = false }
        }
    }
}

// MARK: - Captured pieces tray

struct CapturedTray: View {
    let pieces: [Piece]
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundColor(Theme.boardBorder.opacity(0.7))
                .frame(width: 36, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(pieces) { piece in
                        PieceView(piece: piece, size: 24)
                    }
                    if pieces.isEmpty {
                        Text("—")
                            .font(.system(.caption, design: .rounded))
                            .foregroundColor(Theme.boardBorder.opacity(0.4))
                    }
                }
            }

            if score != 0 {
                Text(score > 0 ? "+\(score)" : "\(score)")
                    .font(.system(.caption, design: .rounded).weight(.heavy))
                    .foregroundColor(score > 0 ? .green : .red)
            }
        }
        .frame(height: 30)
        .padding(.horizontal, 18)
    }

    private var score: Int {
        pieces.reduce(0) { $0 + $1.type.value } / 100
    }
}

// MARK: - Buttons

struct CircleButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Theme.boardBorder)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.cardFill))
                .cartoonShadow(radius: 4, y: 2)
        }
    }
}

struct BigButton: View {
    let title: String
    let systemName: String
    var secondary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemName)
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundColor(secondary ? Theme.boardBorder : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerMedium)
                        .fill(secondary
                              ? AnyShapeStyle(Theme.cardFill)
                              : AnyShapeStyle(LinearGradient(colors: [Theme.accent, Theme.accentDeep],
                                                             startPoint: .top, endPoint: .bottom)))
                )
                .cartoonShadow(radius: 6, y: 4)
        }
    }
}
