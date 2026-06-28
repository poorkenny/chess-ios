import Foundation
import SwiftUI

/// Who controls the two sides.
enum GameMode: Equatable {
    /// Human vs. the AI bot.
    case bot(Difficulty)
    /// Two humans sharing the device (pass-and-play).
    case twoPlayer

    var isBot: Bool {
        if case .bot = self { return true }
        return false
    }
}

/// Observable game state that drives the UI. Owns the board, manages turns
/// (human vs. bot, or two humans), tracks selection/highlights, captured
/// pieces, game results, and triggers sound effects.
@MainActor
final class GameViewModel: ObservableObject {

    // MARK: - Published state

    @Published private(set) var board: Board = .standard()
    @Published private(set) var selectedSquare: Position?
    @Published private(set) var legalTargets: [Move] = []
    @Published private(set) var lastMove: Move?
    @Published private(set) var result: GameResult = .ongoing
    @Published private(set) var isThinking: Bool = false
    @Published private(set) var capturedByWhite: [Piece] = []
    @Published private(set) var capturedByBlack: [Piece] = []
    @Published private(set) var checkSquare: Position?

    /// Pending promotion that is waiting for the player to pick a piece.
    @Published var pendingPromotion: Move?

    // MARK: - Configuration

    let mode: GameMode
    /// The human's color in bot mode. In two-player mode this is the side shown
    /// at the bottom of the board (white).
    let playerColor: PieceColor
    private let ai: ChessAI?

    init(mode: GameMode, playerColor: PieceColor = .white) {
        self.mode = mode
        self.playerColor = mode.isBot ? playerColor : .white
        if case .bot(let difficulty) = mode {
            self.ai = ChessAI(difficulty: difficulty)
            // If the human plays black, the bot (white) moves first.
            if playerColor == .black {
                scheduleBotMove()
            }
        } else {
            self.ai = nil
        }
    }

    // MARK: - Derived

    /// Whether the current side-to-move is controlled by a human right now.
    var isHumanTurn: Bool {
        guard result == .ongoing, !isThinking else { return false }
        switch mode {
        case .bot:       return board.sideToMove == playerColor
        case .twoPlayer: return true
        }
    }

    var difficulty: Difficulty? {
        if case .bot(let d) = mode { return d }
        return nil
    }

    /// The color shown at the bottom of the board. In two-player mode the board
    /// flips so the side to move always faces up the right way.
    var boardOrientation: PieceColor {
        switch mode {
        case .bot:       return playerColor
        case .twoPlayer: return board.sideToMove
        }
    }

    /// The color of a pawn currently awaiting a promotion choice.
    var promotionColor: PieceColor { board.sideToMove }

    var statusText: String {
        switch result {
        case .checkmate(let winner):
            switch mode {
            case .bot:
                return winner == playerColor ? "You win! 🎉" : "Bot wins 🤖"
            case .twoPlayer:
                return winner == .white ? "White wins! 🎉" : "Black wins! 🎉"
            }
        case .stalemate:
            return "Stalemate 🤝"
        case .draw:
            return "Draw 🤝"
        case .ongoing:
            if isThinking { return "Bot is thinking…" }
            switch mode {
            case .bot:
                return board.sideToMove == playerColor ? "Your move" : "Bot's move"
            case .twoPlayer:
                return board.sideToMove == .white ? "White to move" : "Black to move"
            }
        }
    }

    var isGameOver: Bool { result != .ongoing }

    // MARK: - Player interaction

    /// Handles a tap on a board square.
    func tap(_ pos: Position) {
        guard isHumanTurn else { return }
        let mover = board.sideToMove

        // Selecting one of the side-to-move's own pieces.
        if let piece = board.piece(at: pos), piece.color == mover {
            select(pos)
            SoundManager.shared.play(.select)
            return
        }

        // Attempting to move to a target square.
        if let selected = selectedSquare {
            if let move = legalTargets.first(where: { $0.to == pos && $0.from == selected }) {
                // Promotion needs a choice; if multiple promo moves exist, ask.
                let promoMoves = legalTargets.filter { $0.to == pos && $0.from == selected && $0.promotion != nil }
                if !promoMoves.isEmpty {
                    pendingPromotion = promoMoves.first
                    return
                }
                perform(move)
            } else {
                clearSelection()
            }
        }
    }

    func select(_ pos: Position) {
        selectedSquare = pos
        legalTargets = ChessEngine.legalMoves(from: pos, board: board)
    }

    func clearSelection() {
        selectedSquare = nil
        legalTargets = []
    }

    /// Completes a pending promotion with the chosen piece type.
    func choosePromotion(_ type: PieceType) {
        guard var move = pendingPromotion else { return }
        move.promotion = type
        pendingPromotion = nil
        perform(move)
    }

    func cancelPromotion() {
        pendingPromotion = nil
        clearSelection()
    }

    // MARK: - Move execution

    private func perform(_ move: Move) {
        commit(move)
        clearSelection()

        if result == .ongoing, mode.isBot, board.sideToMove != playerColor {
            scheduleBotMove()
        }
    }

    /// Applies a move, records captures, updates result, and plays the matching
    /// sound. Shared by human and bot moves.
    private func commit(_ move: Move) {
        recordCapture(for: move)
        let wasCapture = isCapture(move)
        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) {
            board.apply(move)
        }
        lastMove = move
        updateAfterMove(justPlayed: move, wasCapture: wasCapture)
    }

    private func isCapture(_ move: Move) -> Bool {
        move.isEnPassant || board.piece(at: move.to) != nil
    }

    private func recordCapture(for move: Move) {
        var captured: Piece?
        if move.isEnPassant {
            let dir = board.sideToMove == .white ? 1 : -1
            captured = board.piece(at: move.to.offset(by: 0, -dir))
        } else {
            captured = board.piece(at: move.to)
        }
        guard let captured else { return }
        if captured.color == .black {
            capturedByWhite.append(captured)
        } else {
            capturedByBlack.append(captured)
        }
    }

    private func updateAfterMove(justPlayed move: Move, wasCapture: Bool) {
        result = ChessEngine.result(for: board)
        let inCheck = ChessEngine.isKingInCheck(color: board.sideToMove, board: board)

        // Highlight the king if it's in check or mated.
        if result == .ongoing, inCheck {
            checkSquare = board.kingPosition(of: board.sideToMove)
        } else if case .checkmate = result {
            checkSquare = board.kingPosition(of: board.sideToMove)
        } else {
            checkSquare = nil
        }

        playSound(move: move, wasCapture: wasCapture, inCheck: inCheck)
    }

    private func playSound(move: Move, wasCapture: Bool, inCheck: Bool) {
        switch result {
        case .checkmate(let winner):
            if case .bot = mode {
                SoundManager.shared.play(winner == playerColor ? .win : .lose)
            } else {
                SoundManager.shared.play(.win)
            }
            return
        case .stalemate, .draw:
            SoundManager.shared.play(.draw)
            return
        case .ongoing:
            break
        }

        if inCheck {
            SoundManager.shared.play(.check)
        } else if move.isCastle {
            SoundManager.shared.play(.castle)
        } else if move.promotion != nil {
            SoundManager.shared.play(.promote)
        } else if wasCapture {
            SoundManager.shared.play(.capture)
        } else {
            SoundManager.shared.play(.move)
        }
    }

    // MARK: - Bot

    private func scheduleBotMove() {
        guard let ai else { return }
        isThinking = true
        let snapshot = board
        Task.detached(priority: .userInitiated) {
            // Small artificial delay so the "thinking" state is visible.
            let start = Date()
            let move = ai.bestMove(for: snapshot)
            let elapsed = Date().timeIntervalSince(start)
            if elapsed < 0.4 {
                try? await Task.sleep(nanoseconds: UInt64((0.4 - elapsed) * 1_000_000_000))
            }
            await self.applyBotMove(move)
        }
    }

    private func applyBotMove(_ move: Move?) {
        isThinking = false
        guard let move else {
            result = ChessEngine.result(for: board)
            return
        }
        commit(move)
    }

    // MARK: - Controls

    func reset() {
        board = .standard()
        selectedSquare = nil
        legalTargets = []
        lastMove = nil
        result = .ongoing
        isThinking = false
        capturedByWhite = []
        capturedByBlack = []
        checkSquare = nil
        pendingPromotion = nil
        if mode.isBot, playerColor == .black {
            scheduleBotMove()
        }
    }
}
