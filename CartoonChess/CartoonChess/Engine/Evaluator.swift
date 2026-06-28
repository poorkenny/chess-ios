import Foundation

/// Static board evaluation: material balance plus piece-square tables that
/// encourage sensible development and king safety. Positive scores favour the
/// requested perspective color.
enum Evaluator {

    static func evaluate(_ board: Board, for perspective: PieceColor) -> Int {
        var score = 0
        for rank in 0..<8 {
            for file in 0..<8 {
                guard let piece = board.piece(at: Position(file: file, rank: rank)) else { continue }
                let material = piece.type.value
                let positional = pieceSquareValue(piece, file: file, rank: rank)
                let sign = piece.color == perspective ? 1 : -1
                score += sign * (material + positional)
            }
        }
        return score
    }

    /// Returns the positional bonus for a piece on a given square, oriented for
    /// its own color (black tables are mirrored vertically).
    private static func pieceSquareValue(_ piece: Piece, file: Int, rank: Int) -> Int {
        let table: [Int]
        switch piece.type {
        case .pawn:   table = pawnTable
        case .knight: table = knightTable
        case .bishop: table = bishopTable
        case .rook:   table = rookTable
        case .queen:  table = queenTable
        case .king:   table = kingTable
        }
        // Tables are written from white's perspective with index 0 == a1.
        let effectiveRank = piece.color == .white ? rank : 7 - rank
        return table[effectiveRank * 8 + file]
    }

    // MARK: - Piece-square tables (white perspective, a1 = index 0)

    private static let pawnTable: [Int] = [
         0,  0,  0,  0,  0,  0,  0,  0,
         5, 10, 10,-20,-20, 10, 10,  5,
         5, -5,-10,  0,  0,-10, -5,  5,
         0,  0,  0, 20, 20,  0,  0,  0,
         5,  5, 10, 25, 25, 10,  5,  5,
        10, 10, 20, 30, 30, 20, 10, 10,
        50, 50, 50, 50, 50, 50, 50, 50,
         0,  0,  0,  0,  0,  0,  0,  0
    ]

    private static let knightTable: [Int] = [
        -50,-40,-30,-30,-30,-30,-40,-50,
        -40,-20,  0,  5,  5,  0,-20,-40,
        -30,  5, 10, 15, 15, 10,  5,-30,
        -30,  0, 15, 20, 20, 15,  0,-30,
        -30,  5, 15, 20, 20, 15,  5,-30,
        -30,  0, 10, 15, 15, 10,  0,-30,
        -40,-20,  0,  0,  0,  0,-20,-40,
        -50,-40,-30,-30,-30,-30,-40,-50
    ]

    private static let bishopTable: [Int] = [
        -20,-10,-10,-10,-10,-10,-10,-20,
        -10,  5,  0,  0,  0,  0,  5,-10,
        -10, 10, 10, 10, 10, 10, 10,-10,
        -10,  0, 10, 10, 10, 10,  0,-10,
        -10,  5,  5, 10, 10,  5,  5,-10,
        -10,  0,  5, 10, 10,  5,  0,-10,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -20,-10,-10,-10,-10,-10,-10,-20
    ]

    private static let rookTable: [Int] = [
         0,  0,  0,  5,  5,  0,  0,  0,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
        -5,  0,  0,  0,  0,  0,  0, -5,
         5, 10, 10, 10, 10, 10, 10,  5,
         0,  0,  0,  0,  0,  0,  0,  0
    ]

    private static let queenTable: [Int] = [
        -20,-10,-10, -5, -5,-10,-10,-20,
        -10,  0,  5,  0,  0,  0,  0,-10,
        -10,  5,  5,  5,  5,  5,  0,-10,
          0,  0,  5,  5,  5,  5,  0, -5,
         -5,  0,  5,  5,  5,  5,  0, -5,
        -10,  0,  5,  5,  5,  5,  0,-10,
        -10,  0,  0,  0,  0,  0,  0,-10,
        -20,-10,-10, -5, -5,-10,-10,-20
    ]

    private static let kingTable: [Int] = [
         20, 30, 10,  0,  0, 10, 30, 20,
         20, 20,  0,  0,  0,  0, 20, 20,
        -10,-20,-20,-20,-20,-20,-20,-10,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30
    ]
}
