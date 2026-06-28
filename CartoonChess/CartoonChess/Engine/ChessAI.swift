import Foundation

/// Difficulty presets that control the bot's search depth and how much
/// randomness/blundering it allows.
enum Difficulty: String, CaseIterable, Identifiable {
    case easy
    case standard
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy:     return "Easy"
        case .standard: return "Standard"
        case .hard:     return "Hard"
        }
    }

    /// Cartoon-friendly label.
    var emoji: String {
        switch self {
        case .easy:     return "🐣"
        case .standard: return "🐱"
        case .hard:     return "🦊"
        }
    }

    var searchDepth: Int {
        switch self {
        case .easy:     return 2
        case .standard: return 3
        case .hard:     return 4
        }
    }

    /// Probability the bot picks a random (non-optimal) move, to feel beatable.
    var randomness: Double {
        switch self {
        case .easy:     return 0.35
        case .standard: return 0.10
        case .hard:     return 0.0
        }
    }
}

/// The chess bot. Uses negamax with alpha-beta pruning and a positional
/// evaluation based on material plus piece-square tables.
struct ChessAI {
    let difficulty: Difficulty

    /// Picks the best move for the side to move. Runs synchronously; callers
    /// should invoke this off the main thread.
    func bestMove(for board: Board) -> Move? {
        let moves = ChessEngine.legalMoves(for: board)
        guard !moves.isEmpty else { return nil }

        // Inject beatability: sometimes play a random legal move.
        if difficulty.randomness > 0, Double.random(in: 0...1) < difficulty.randomness {
            return moves.randomElement()
        }

        let color = board.sideToMove
        var bestScore = Int.min + 1
        var bestMoves: [Move] = []
        var alpha = Int.min + 1
        let beta = Int.max - 1

        let ordered = orderedMoves(moves, board: board)
        for move in ordered {
            var copy = board
            copy.apply(move)
            let score = -negamax(board: copy,
                                 depth: difficulty.searchDepth - 1,
                                 alpha: -beta,
                                 beta: -alpha,
                                 perspective: color.opposite)
            if score > bestScore {
                bestScore = score
                bestMoves = [move]
            } else if score == bestScore {
                bestMoves.append(move)
            }
            alpha = max(alpha, score)
        }
        return bestMoves.randomElement() ?? ordered.first
    }

    // MARK: - Search

    private func negamax(board: Board, depth: Int, alpha: Int, beta: Int, perspective: PieceColor) -> Int {
        let result = ChessEngine.result(for: board)
        switch result {
        case .checkmate(let winner):
            // Large score, adjusted by depth so faster mates are preferred.
            let mate = 100_000 + depth
            return winner == perspective ? mate : -mate
        case .stalemate, .draw:
            return 0
        case .ongoing:
            break
        }

        if depth <= 0 {
            return Evaluator.evaluate(board, for: perspective)
        }

        var alpha = alpha
        let moves = orderedMoves(ChessEngine.legalMoves(for: board), board: board)
        var best = Int.min + 1
        for move in moves {
            var copy = board
            copy.apply(move)
            let score = -negamax(board: copy,
                                 depth: depth - 1,
                                 alpha: -beta,
                                 beta: -alpha,
                                 perspective: perspective.opposite)
            best = max(best, score)
            alpha = max(alpha, score)
            if alpha >= beta { break } // prune
        }
        return best
    }

    /// Simple move ordering: captures first (MVV-LVA-ish) to improve pruning.
    private func orderedMoves(_ moves: [Move], board: Board) -> [Move] {
        moves.sorted { a, b in
            captureScore(a, board) > captureScore(b, board)
        }
    }

    private func captureScore(_ move: Move, _ board: Board) -> Int {
        guard let victim = board.piece(at: move.to) else {
            return move.promotion != nil ? 500 : 0
        }
        let attacker = board.piece(at: move.from)?.type.value ?? 0
        return victim.type.value * 10 - attacker
    }
}
