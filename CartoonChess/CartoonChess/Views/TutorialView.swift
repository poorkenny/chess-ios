import SwiftUI

/// A friendly, scrollable guide that teaches new players the goal of chess,
/// how each piece moves, and the special rules. It opens with a live board
/// that auto-plays a short, pre-scripted example game so beginners can see real
/// movement in action. Presented as a sheet from the home screen.
struct TutorialView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("soundEnabled") private var soundEnabled: Bool = true
    @StateObject private var demo = DemoGameController(steps: TutorialView.demoSteps)

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        goalCard

                        sectionHeader("Watch a game")
                        demoCard

                        sectionHeader("How the pieces move")
                        ForEach(Self.pieceLessons) { lesson in
                            pieceCard(lesson)
                        }

                        sectionHeader("Special moves")
                        ForEach(Self.specialRules) { rule in
                            ruleCard(rule)
                        }

                        sectionHeader("Ending the game")
                        ForEach(Self.endings) { rule in
                            ruleCard(rule)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("How to Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        if soundEnabled { SoundManager.shared.play(.select) }
                        dismiss()
                    } label: {
                        Text("Got it!")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(Theme.accentDeep)
                    }
                }
            }
        }
        .onAppear {
            demo.soundEnabled = soundEnabled
            demo.play()
        }
        .onDisappear { demo.pause() }
    }

    // MARK: - Cards

    private var goalCard: some View {
        VStack(spacing: 10) {
            Text("🏆 The Goal")
                .font(.system(.title2, design: .rounded).weight(.heavy))
                .foregroundColor(Theme.boardBorder)
            HStack(spacing: 6) {
                PieceView(piece: Piece(type: .king, color: .white), size: 52)
                PieceView(piece: Piece(type: .king, color: .black), size: 52)
            }
            Text("Trap the other player's King so it cannot escape capture. This is called checkmate — and it wins the game!")
                .font(.system(.body, design: .rounded))
                .foregroundColor(Theme.boardBorder.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(cardBackground)
        .cartoonShadow(radius: 8, y: 5)
    }

    private var demoCard: some View {
        VStack(spacing: 14) {
            DemoBoardView(board: demo.board,
                          lastMove: demo.lastMove,
                          checkSquare: demo.checkSquare)

            // Caption describing the current move.
            Text(demo.caption)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundColor(Theme.boardBorder)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerMedium)
                        .fill(Color.white.opacity(0.6))
                )

            // Playback controls.
            HStack(spacing: 14) {
                Button {
                    demo.soundEnabled = soundEnabled
                    demo.isPlaying ? demo.pause() : demo.play()
                } label: {
                    controlLabel(demo.isPlaying ? "Pause" : (demo.isFinished ? "Replay" : "Play"),
                                 system: demo.isPlaying ? "pause.fill"
                                       : (demo.isFinished ? "arrow.counterclockwise" : "play.fill"),
                                 filled: true)
                }
                Button {
                    demo.restart()
                } label: {
                    controlLabel("Restart", system: "backward.end.fill", filled: false)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
        .cartoonShadow(radius: 8, y: 5)
    }

    private func controlLabel(_ title: String, system: String, filled: Bool) -> some View {
        Label(title, systemImage: system)
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundColor(filled ? .white : Theme.accentDeep)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerMedium)
                    .fill(filled
                          ? AnyShapeStyle(LinearGradient(colors: [Theme.accent, Theme.accentDeep],
                                                         startPoint: .top, endPoint: .bottom))
                          : AnyShapeStyle(Color.white.opacity(0.6)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerMedium)
                    .stroke(filled ? Color.clear : Theme.accentDeep, lineWidth: 2.5)
            )
    }

    private func pieceCard(_ lesson: PieceLesson) -> some View {
        HStack(spacing: 14) {
            PieceView(piece: Piece(type: lesson.type, color: .white), size: 56)
                .frame(width: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.name)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.boardBorder)
                Text(lesson.detail)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(Theme.boardBorder.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(cardBackground)
        .cartoonShadow(radius: 6, y: 3)
    }

    private func ruleCard(_ rule: RuleItem) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(rule.emoji).font(.system(size: 38))
                .frame(width: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(rule.title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.boardBorder)
                Text(rule.detail)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(Theme.boardBorder.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(cardBackground)
        .cartoonShadow(radius: 6, y: 3)
    }

    // MARK: - Shared styling

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: Theme.cornerLarge)
            .fill(Theme.cardFill)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(.title3, design: .rounded).weight(.heavy))
            .foregroundColor(Theme.boardBorder)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
    }

    // MARK: - Content

    struct PieceLesson: Identifiable {
        let type: PieceType
        let name: String
        let detail: String
        var id: String { type.rawValue }
    }

    struct RuleItem: Identifiable {
        let emoji: String
        let title: String
        let detail: String
        var id: String { title }
    }

    /// One scripted move in the example game, with a teaching caption.
    struct DemoStep {
        let move: Move
        let caption: String
    }

    /// A short, pre-designed game (the classic "Scholar's Mate") that shows off
    /// pawns, a bishop, knights, the queen, a capture, check and checkmate.
    static let demoSteps: [DemoStep] = {
        func p(_ file: Int, _ rank: Int) -> Position { Position(file: file, rank: rank) }
        return [
            DemoStep(move: Move(from: p(4, 1), to: p(4, 3)),
                     caption: "♟️ Pawns march forward. White opens with the e-pawn two squares."),
            DemoStep(move: Move(from: p(4, 6), to: p(4, 4)),
                     caption: "Black mirrors the move with its own e-pawn."),
            DemoStep(move: Move(from: p(5, 0), to: p(2, 3)),
                     caption: "♝ The Bishop slides along a diagonal, aiming at the f7 pawn."),
            DemoStep(move: Move(from: p(1, 7), to: p(2, 5)),
                     caption: "♞ A Knight leaps out in its L-shape to defend the centre."),
            DemoStep(move: Move(from: p(3, 0), to: p(7, 4)),
                     caption: "♛ The Queen swings across the board — the most powerful piece!"),
            DemoStep(move: Move(from: p(6, 7), to: p(5, 5)),
                     caption: "Black develops a Knight… but misses the danger to f7."),
            DemoStep(move: Move(from: p(7, 4), to: p(5, 6)),
                     caption: "💥 Queen takes f7 — Checkmate! The King is attacked and can't escape.")
        ]
    }()

    static let pieceLessons: [PieceLesson] = [
        PieceLesson(type: .pawn, name: "Pawn",
                    detail: "Moves forward one square (or two on its first move). Captures one square diagonally forward."),
        PieceLesson(type: .knight, name: "Knight",
                    detail: "Jumps in an L-shape: two squares one way, then one square sideways. It can leap over other pieces."),
        PieceLesson(type: .bishop, name: "Bishop",
                    detail: "Slides any number of squares diagonally. Each bishop stays on one color forever."),
        PieceLesson(type: .rook, name: "Rook",
                    detail: "Slides any number of squares straight — up, down, left, or right."),
        PieceLesson(type: .queen, name: "Queen",
                    detail: "The strongest piece. Moves any number of squares in a straight line or diagonal."),
        PieceLesson(type: .king, name: "King",
                    detail: "Moves one square in any direction. Keep it safe — losing the King loses the game.")
    ]

    static let specialRules: [RuleItem] = [
        RuleItem(emoji: "🏰", title: "Castling",
                 detail: "Tuck your King to safety: move it two squares toward a Rook, and that Rook hops to the King's other side. Only if neither has moved and the path is clear."),
        RuleItem(emoji: "👻", title: "En Passant",
                 detail: "If an enemy pawn dashes two squares to land right beside yours, you may capture it as if it only moved one — but only on the very next turn."),
        RuleItem(emoji: "👑", title: "Promotion",
                 detail: "When a pawn reaches the far end of the board, it transforms into a Queen, Rook, Bishop, or Knight!")
    ]

    static let endings: [RuleItem] = [
        RuleItem(emoji: "⚠️", title: "Check",
                 detail: "When a King is under attack it is in check. You must respond immediately to get out of check."),
        RuleItem(emoji: "♚", title: "Checkmate",
                 detail: "If a King is in check and has no legal way to escape, it's checkmate. The attacker wins!"),
        RuleItem(emoji: "🤝", title: "Stalemate & Draws",
                 detail: "If a player has no legal moves but isn't in check, the game is a draw. Some other repeated or stuck positions also end in a draw.")
    ]
}

// MARK: - Demo playback controller

/// Drives the auto-playing example game: applies the scripted moves one by one
/// on a timer, animating the board and surfacing a teaching caption for each.
@MainActor
final class DemoGameController: ObservableObject {
    @Published private(set) var board: Board = .standard()
    @Published private(set) var lastMove: Move?
    @Published private(set) var checkSquare: Position?
    @Published private(set) var stepIndex: Int = 0
    @Published private(set) var isPlaying: Bool = false

    /// Honors the user's sound preference; set by the view before playing.
    var soundEnabled: Bool = true

    private let steps: [TutorialView.DemoStep]
    private var task: Task<Void, Never>?

    init(steps: [TutorialView.DemoStep]) {
        self.steps = steps
    }

    var isFinished: Bool { stepIndex >= steps.count }

    var caption: String {
        if stepIndex == 0 {
            return "Press Play to watch a quick example game from start to checkmate."
        }
        return steps[stepIndex - 1].caption
    }

    func play() {
        guard !isPlaying, !steps.isEmpty else { return }
        if isFinished { resetBoard() }
        isPlaying = true
        task?.cancel()
        task = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 700_000_000)
            while self.isPlaying, !self.isFinished {
                self.applyNext()
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
            self.isPlaying = false
        }
    }

    func pause() {
        isPlaying = false
        task?.cancel()
        task = nil
    }

    /// Stops playback and returns to the starting position.
    func restart() {
        pause()
        withAnimation(.easeInOut(duration: 0.4)) {
            resetBoard()
        }
    }

    private func resetBoard() {
        board = .standard()
        lastMove = nil
        checkSquare = nil
        stepIndex = 0
    }

    private func applyNext() {
        guard stepIndex < steps.count else { return }
        let step = steps[stepIndex]
        let isCapture = board.piece(at: step.move.to) != nil || step.move.isEnPassant

        withAnimation(.easeInOut(duration: 0.55)) {
            board.apply(step.move)
        }
        lastMove = step.move
        stepIndex += 1

        let inCheck = ChessEngine.isKingInCheck(color: board.sideToMove, board: board)
        checkSquare = inCheck ? board.kingPosition(of: board.sideToMove) : nil

        guard soundEnabled else { return }
        let isMate: Bool
        if case .checkmate = ChessEngine.result(for: board) { isMate = true } else { isMate = false }
        if isMate {
            SoundManager.shared.play(.win)
        } else if inCheck {
            SoundManager.shared.play(.check)
        } else if isCapture {
            SoundManager.shared.play(.capture)
        } else {
            SoundManager.shared.play(.move)
        }
    }
}

// MARK: - Demo board (non-interactive)

/// A read-only board used inside the tutorial. Fixed to White's orientation and
/// highlights the last move and any king in check. Pieces slide between squares
/// because their identities are preserved across board updates.
struct DemoBoardView: View {
    let board: Board
    let lastMove: Move?
    let checkSquare: Position?

    private let displayRanks = Array((0..<8).reversed())
    private let displayFiles = Array(0..<8)

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let square = side / 8

            ZStack {
                VStack(spacing: 0) {
                    ForEach(displayRanks, id: \.self) { rank in
                        HStack(spacing: 0) {
                            ForEach(displayFiles, id: \.self) { file in
                                squareView(Position(file: file, rank: rank), size: square)
                            }
                        }
                    }
                }

                ForEach(pieceEntries(), id: \.piece.id) { entry in
                    PieceView(piece: entry.piece, size: square * 0.82)
                        .position(center(of: entry.pos, square: square))
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: side, height: side)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerMedium)
                    .fill(Theme.boardBorder)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerMedium))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerMedium)
                    .stroke(Theme.boardBorder, lineWidth: 6)
            )
            .cartoonShadow(radius: 12, y: 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func squareView(_ pos: Position, size: CGFloat) -> some View {
        let isLight = (pos.file + pos.rank) % 2 == 1
        let base = isLight ? Theme.lightSquare : Theme.darkSquare
        let isLastMove = lastMove?.from == pos || lastMove?.to == pos
        let isCheck = checkSquare == pos

        return ZStack {
            Rectangle().fill(base)
            if isLastMove {
                Rectangle().fill(Theme.lastMove)
            }
            if isCheck {
                Rectangle()
                    .fill(
                        RadialGradient(colors: [Theme.checkGlow.opacity(0.85), .clear],
                                       center: .center, startRadius: 0, endRadius: size * 0.6)
                    )
            }
            coordinateLabel(pos: pos, size: size, isLight: isLight)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func coordinateLabel(pos: Position, size: CGFloat, isLight: Bool) -> some View {
        let labelColor = (isLight ? Theme.darkSquare : Theme.lightSquare).opacity(0.9)
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        ZStack {
            if pos.rank == 0 {
                Text(files[pos.file])
                    .font(.system(size: size * 0.18, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(size * 0.06)
            }
            if pos.file == 0 {
                Text("\(pos.rank + 1)")
                    .font(.system(size: size * 0.18, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(size * 0.06)
            }
        }
    }

    private func center(of pos: Position, square: CGFloat) -> CGPoint {
        let col = displayFiles.firstIndex(of: pos.file) ?? pos.file
        let row = displayRanks.firstIndex(of: pos.rank) ?? pos.rank
        return CGPoint(x: (CGFloat(col) + 0.5) * square,
                       y: (CGFloat(row) + 0.5) * square)
    }

    private struct PieceEntry {
        let piece: Piece
        let pos: Position
    }

    private func pieceEntries() -> [PieceEntry] {
        var entries: [PieceEntry] = []
        for rank in 0..<8 {
            for file in 0..<8 {
                let pos = Position(file: file, rank: rank)
                if let piece = board.piece(at: pos) {
                    entries.append(PieceEntry(piece: piece, pos: pos))
                }
            }
        }
        return entries
    }
}

#Preview {
    TutorialView()
}
