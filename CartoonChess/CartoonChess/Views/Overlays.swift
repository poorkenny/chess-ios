import SwiftUI

/// Modal-style card letting the player choose which piece a promoting pawn
/// becomes. Shows the four cartoon options.
struct PromotionPicker: View {
    let color: PieceColor
    let onSelect: (PieceType) -> Void
    let onCancel: () -> Void

    private let options: [PieceType] = [.queen, .rook, .bishop, .knight]

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: 16) {
                Text("Promote to…")
                    .font(.system(.title2, design: .rounded).weight(.heavy))
                    .foregroundColor(Theme.boardBorder)

                HStack(spacing: 14) {
                    ForEach(options, id: \.self) { type in
                        Button {
                            onSelect(type)
                        } label: {
                            PieceView(piece: Piece(type: type, color: color), size: 54)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerMedium)
                                        .fill(Theme.lightSquare)
                                )
                                .cartoonShadow(radius: 4, y: 2)
                        }
                    }
                }
            }
            .padding(26)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerLarge)
                    .fill(Color.white)
            )
            .cartoonShadow(radius: 16, y: 10)
            .padding(40)
        }
    }
}

/// Celebratory / commiserating overlay shown when the game ends.
struct GameOverOverlay: View {
    let result: GameResult
    let mode: GameMode
    let playerColor: PieceColor
    let onRematch: () -> Void
    let onHome: () -> Void

    @State private var appear = false

    private var didWin: Bool {
        if case .checkmate(let winner) = result { return winner == playerColor }
        return false
    }
    private var isDraw: Bool {
        switch result {
        case .stalemate, .draw: return true
        default: return false
        }
    }

    /// The winning side, if the game ended in checkmate.
    private var winner: PieceColor? {
        if case .checkmate(let w) = result { return w }
        return nil
    }

    private var title: String {
        if isDraw { return "It's a Draw!" }
        switch mode {
        case .bot:
            return didWin ? "You Win!" : "Bot Wins!"
        case .twoPlayer:
            return winner == .white ? "White Wins!" : "Black Wins!"
        }
    }
    private var emoji: String {
        if isDraw { return "🤝" }
        switch mode {
        case .bot:
            return didWin ? "🏆" : "🤖"
        case .twoPlayer:
            return "🏆"
        }
    }
    private var subtitle: String {
        if isDraw { return "A well-fought balance." }
        switch mode {
        case .bot:
            return didWin ? "Checkmate! Brilliant play." : "Checkmate. Try again?"
        case .twoPlayer:
            return "Checkmate! Great game."
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()

            VStack(spacing: 18) {
                Text(emoji)
                    .font(.system(size: 80))
                    .scaleEffect(appear ? 1 : 0.4)
                    .rotationEffect(.degrees(appear ? 0 : -20))

                Text(title)
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .foregroundColor(Theme.boardBorder)

                Text(subtitle)
                    .font(.system(.body, design: .rounded))
                    .foregroundColor(Theme.boardBorder.opacity(0.7))

                VStack(spacing: 12) {
                    BigButton(title: "Rematch", systemName: "arrow.counterclockwise") {
                        onRematch()
                    }
                    BigButton(title: "Home", systemName: "house.fill", secondary: true) {
                        onHome()
                    }
                }
                .padding(.top, 6)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerLarge)
                    .fill(Color.white)
            )
            .cartoonShadow(radius: 20, y: 12)
            .padding(36)
            .scaleEffect(appear ? 1 : 0.7)
            .opacity(appear ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { appear = true }
        }
    }
}
