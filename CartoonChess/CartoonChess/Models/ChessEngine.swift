import Foundation

/// Stateless engine that knows the rules of chess: pseudo-legal move
/// generation, attack detection, legality filtering (king safety), making
/// moves, and detecting checkmate / stalemate / draws.
enum ChessEngine {

    // MARK: - Public API

    /// All fully legal moves for the side to move on the given board.
    static func legalMoves(for board: Board) -> [Move] {
        legalMoves(for: board, color: board.sideToMove)
    }

    static func legalMoves(for board: Board, color: PieceColor) -> [Move] {
        var moves: [Move] = []
        for (piece, pos) in board.allPieces(of: color) {
            moves.append(contentsOf: pseudoLegalMoves(for: piece, at: pos, board: board))
        }
        // Filter out moves that leave own king in check.
        return moves.filter { move in
            var copy = board
            copy.apply(move)
            return !isKingInCheck(color: color, board: copy)
        }
    }

    /// Legal moves originating from a specific square (used by the UI).
    static func legalMoves(from pos: Position, board: Board) -> [Move] {
        guard let piece = board.piece(at: pos), piece.color == board.sideToMove else {
            return []
        }
        let pseudo = pseudoLegalMoves(for: piece, at: pos, board: board)
        return pseudo.filter { move in
            var copy = board
            copy.apply(move)
            return !isKingInCheck(color: piece.color, board: copy)
        }
    }

    static func isKingInCheck(color: PieceColor, board: Board) -> Bool {
        guard let kingPos = board.kingPosition(of: color) else { return false }
        return isSquareAttacked(kingPos, by: color.opposite, board: board)
    }

    /// Outcome of the position for the side to move.
    static func result(for board: Board) -> GameResult {
        let moves = legalMoves(for: board)
        if moves.isEmpty {
            if isKingInCheck(color: board.sideToMove, board: board) {
                return .checkmate(winner: board.sideToMove.opposite)
            } else {
                return .stalemate
            }
        }
        if board.halfmoveClock >= 100 { return .draw }
        if hasInsufficientMaterial(board) { return .draw }
        return .ongoing
    }

    // MARK: - Attack detection

    /// Is `target` attacked by any piece of `attacker` color?
    static func isSquareAttacked(_ target: Position, by attacker: PieceColor, board: Board) -> Bool {
        // Pawn attacks.
        let pawnDir = attacker == .white ? 1 : -1
        for df in [-1, 1] {
            let from = target.offset(by: df, -pawnDir)
            if let p = board.piece(at: from), p.color == attacker, p.type == .pawn {
                return true
            }
        }

        // Knight attacks.
        for (df, dr) in knightOffsets {
            let from = target.offset(by: df, dr)
            if let p = board.piece(at: from), p.color == attacker, p.type == .knight {
                return true
            }
        }

        // King adjacency.
        for dr in -1...1 {
            for df in -1...1 where !(df == 0 && dr == 0) {
                let from = target.offset(by: df, dr)
                if let p = board.piece(at: from), p.color == attacker, p.type == .king {
                    return true
                }
            }
        }

        // Sliding: bishop/queen on diagonals.
        if slidingAttack(target, by: attacker, board: board,
                         directions: bishopDirections, types: [.bishop, .queen]) {
            return true
        }
        // Sliding: rook/queen on files/ranks.
        if slidingAttack(target, by: attacker, board: board,
                         directions: rookDirections, types: [.rook, .queen]) {
            return true
        }
        return false
    }

    private static func slidingAttack(_ target: Position,
                                      by attacker: PieceColor,
                                      board: Board,
                                      directions: [(Int, Int)],
                                      types: Set<PieceType>) -> Bool {
        for (df, dr) in directions {
            var cur = target.offset(by: df, dr)
            while cur.isValid {
                if let p = board.piece(at: cur) {
                    if p.color == attacker && types.contains(p.type) {
                        return true
                    }
                    break // blocked
                }
                cur = cur.offset(by: df, dr)
            }
        }
        return false
    }

    // MARK: - Pseudo-legal move generation

    static func pseudoLegalMoves(for piece: Piece, at pos: Position, board: Board) -> [Move] {
        switch piece.type {
        case .pawn:   return pawnMoves(piece, pos, board)
        case .knight: return stepMoves(piece, pos, board, offsets: knightOffsets)
        case .king:   return kingMoves(piece, pos, board)
        case .bishop: return slideMoves(piece, pos, board, directions: bishopDirections)
        case .rook:   return slideMoves(piece, pos, board, directions: rookDirections)
        case .queen:  return slideMoves(piece, pos, board, directions: bishopDirections + rookDirections)
        }
    }

    private static func pawnMoves(_ piece: Piece, _ pos: Position, _ board: Board) -> [Move] {
        var moves: [Move] = []
        let dir = piece.color == .white ? 1 : -1
        let startRank = piece.color == .white ? 1 : 6
        let promoRank = piece.color == .white ? 7 : 0

        // Forward one.
        let one = pos.offset(by: 0, dir)
        if one.isValid && board.piece(at: one) == nil {
            appendPawnMove(&moves, from: pos, to: one, promoRank: promoRank)
            // Forward two from start.
            let two = pos.offset(by: 0, dir * 2)
            if pos.rank == startRank && board.piece(at: two) == nil {
                moves.append(Move(from: pos, to: two))
            }
        }

        // Captures (incl. en passant).
        for df in [-1, 1] {
            let cap = pos.offset(by: df, dir)
            guard cap.isValid else { continue }
            if let target = board.piece(at: cap), target.color != piece.color {
                appendPawnMove(&moves, from: pos, to: cap, promoRank: promoRank)
            } else if let ep = board.enPassantTarget, ep == cap {
                moves.append(Move(from: pos, to: cap, isEnPassant: true))
            }
        }
        return moves
    }

    private static func appendPawnMove(_ moves: inout [Move], from: Position, to: Position, promoRank: Int) {
        if to.rank == promoRank {
            for promo in [PieceType.queen, .rook, .bishop, .knight] {
                moves.append(Move(from: from, to: to, promotion: promo))
            }
        } else {
            moves.append(Move(from: from, to: to))
        }
    }

    private static func stepMoves(_ piece: Piece, _ pos: Position, _ board: Board, offsets: [(Int, Int)]) -> [Move] {
        var moves: [Move] = []
        for (df, dr) in offsets {
            let to = pos.offset(by: df, dr)
            guard to.isValid else { continue }
            if let target = board.piece(at: to) {
                if target.color != piece.color { moves.append(Move(from: pos, to: to)) }
            } else {
                moves.append(Move(from: pos, to: to))
            }
        }
        return moves
    }

    private static func slideMoves(_ piece: Piece, _ pos: Position, _ board: Board, directions: [(Int, Int)]) -> [Move] {
        var moves: [Move] = []
        for (df, dr) in directions {
            var cur = pos.offset(by: df, dr)
            while cur.isValid {
                if let target = board.piece(at: cur) {
                    if target.color != piece.color { moves.append(Move(from: pos, to: cur)) }
                    break
                }
                moves.append(Move(from: pos, to: cur))
                cur = cur.offset(by: df, dr)
            }
        }
        return moves
    }

    private static func kingMoves(_ piece: Piece, _ pos: Position, _ board: Board) -> [Move] {
        var moves = stepMoves(piece, pos, board, offsets: kingOffsets)

        // Castling.
        let color = piece.color
        let rank = color == .white ? 0 : 7
        guard pos == Position(file: 4, rank: rank) else { return moves }
        // Can't castle out of check.
        if isSquareAttacked(pos, by: color.opposite, board: board) { return moves }

        let kingside = color == .white ? board.whiteCanCastleKingside : board.blackCanCastleKingside
        let queenside = color == .white ? board.whiteCanCastleQueenside : board.blackCanCastleQueenside

        if kingside {
            let f5 = Position(file: 5, rank: rank)
            let f6 = Position(file: 6, rank: rank)
            if board.piece(at: f5) == nil, board.piece(at: f6) == nil,
               !isSquareAttacked(f5, by: color.opposite, board: board),
               !isSquareAttacked(f6, by: color.opposite, board: board),
               board.piece(at: Position(file: 7, rank: rank))?.type == .rook {
                moves.append(Move(from: pos, to: f6, isCastle: true))
            }
        }
        if queenside {
            let f3 = Position(file: 3, rank: rank)
            let f2 = Position(file: 2, rank: rank)
            let f1 = Position(file: 1, rank: rank)
            if board.piece(at: f3) == nil, board.piece(at: f2) == nil, board.piece(at: f1) == nil,
               !isSquareAttacked(f3, by: color.opposite, board: board),
               !isSquareAttacked(f2, by: color.opposite, board: board),
               board.piece(at: Position(file: 0, rank: rank))?.type == .rook {
                moves.append(Move(from: pos, to: f2, isCastle: true))
            }
        }
        return moves
    }

    // MARK: - Draw helpers

    private static func hasInsufficientMaterial(_ board: Board) -> Bool {
        var minors: [PieceType] = []
        for color in [PieceColor.white, .black] {
            for (piece, _) in board.allPieces(of: color) {
                switch piece.type {
                case .king: continue
                case .bishop, .knight: minors.append(piece.type)
                default: return false // pawn/rook/queen => sufficient
                }
            }
        }
        // K vs K, or K+minor vs K.
        return minors.count <= 1
    }

    // MARK: - Direction tables

    static let knightOffsets: [(Int, Int)] = [
        (1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)
    ]
    static let kingOffsets: [(Int, Int)] = [
        (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)
    ]
    static let bishopDirections: [(Int, Int)] = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    static let rookDirections: [(Int, Int)] = [(1, 0), (-1, 0), (0, 1), (0, -1)]
}

// MARK: - Applying moves

extension Board {

    /// Applies a move in place, updating castling rights, en-passant target,
    /// promotions, captures, and the side to move. Assumes `move` is legal.
    mutating func apply(_ move: Move) {
        guard let movingPiece = piece(at: move.from) else { return }

        let isCapture = piece(at: move.to) != nil || move.isEnPassant
        let isPawn = movingPiece.type == .pawn

        // En-passant captured pawn sits behind the destination square.
        if move.isEnPassant {
            let dir = movingPiece.color == .white ? 1 : -1
            let capturedPos = move.to.offset(by: 0, -dir)
            setPiece(nil, at: capturedPos)
        }

        // Move the piece.
        var moved = movingPiece
        if let promo = move.promotion {
            moved.type = promo
        }
        setPiece(nil, at: move.from)
        setPiece(moved, at: move.to)

        // Castling: move the rook too.
        if move.isCastle {
            let rank = movingPiece.color == .white ? 0 : 7
            if move.to.file == 6 { // kingside
                let rook = piece(at: Position(file: 7, rank: rank))
                setPiece(nil, at: Position(file: 7, rank: rank))
                setPiece(rook, at: Position(file: 5, rank: rank))
            } else if move.to.file == 2 { // queenside
                let rook = piece(at: Position(file: 0, rank: rank))
                setPiece(nil, at: Position(file: 0, rank: rank))
                setPiece(rook, at: Position(file: 3, rank: rank))
            }
        }

        // Update en-passant target (only after a double pawn push).
        if isPawn && abs(move.to.rank - move.from.rank) == 2 {
            let dir = movingPiece.color == .white ? 1 : -1
            enPassantTarget = move.from.offset(by: 0, dir)
        } else {
            enPassantTarget = nil
        }

        // Update castling rights.
        updateCastlingRights(movedPiece: movingPiece, from: move.from, to: move.to)

        // Half-move clock.
        if isPawn || isCapture {
            halfmoveClock = 0
        } else {
            halfmoveClock += 1
        }

        sideToMove = sideToMove.opposite
    }

    private mutating func updateCastlingRights(movedPiece: Piece, from: Position, to: Position) {
        if movedPiece.type == .king {
            if movedPiece.color == .white {
                whiteCanCastleKingside = false
                whiteCanCastleQueenside = false
            } else {
                blackCanCastleKingside = false
                blackCanCastleQueenside = false
            }
        }
        // Rook moved or captured: clear the matching right.
        func clearRookRight(_ pos: Position) {
            if pos == Position(file: 0, rank: 0) { whiteCanCastleQueenside = false }
            if pos == Position(file: 7, rank: 0) { whiteCanCastleKingside = false }
            if pos == Position(file: 0, rank: 7) { blackCanCastleQueenside = false }
            if pos == Position(file: 7, rank: 7) { blackCanCastleKingside = false }
        }
        clearRookRight(from)
        clearRookRight(to)
    }
}
