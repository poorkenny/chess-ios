import Foundation

/// The two sides in a game of chess.
enum PieceColor: String, Codable {
    case white
    case black

    var opposite: PieceColor { self == .white ? .black : .white }
}

/// The kinds of chess pieces.
enum PieceType: String, Codable, CaseIterable {
    case pawn
    case knight
    case bishop
    case rook
    case queen
    case king

    /// Base material value used by the AI evaluator.
    var value: Int {
        switch self {
        case .pawn:   return 100
        case .knight: return 320
        case .bishop: return 330
        case .rook:   return 500
        case .queen:  return 900
        case .king:   return 20000
        }
    }
}

/// A single chess piece living on the board.
struct Piece: Equatable, Codable, Identifiable {
    let id: UUID
    var type: PieceType
    var color: PieceColor

    init(id: UUID = UUID(), type: PieceType, color: PieceColor) {
        self.id = id
        self.type = type
        self.color = color
    }
}

/// A board coordinate. `file` is the column (0...7 == a...h),
/// `rank` is the row (0...7 == rank 1...8).
struct Position: Equatable, Hashable, Codable {
    var file: Int
    var rank: Int

    init(file: Int, rank: Int) {
        self.file = file
        self.rank = rank
    }

    var isValid: Bool {
        file >= 0 && file < 8 && rank >= 0 && rank < 8
    }

    func offset(by df: Int, _ dr: Int) -> Position {
        Position(file: file + df, rank: rank + dr)
    }

    /// Algebraic coordinate, e.g. "e4".
    var algebraic: String {
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        guard isValid else { return "??" }
        return "\(files[file])\(rank + 1)"
    }
}

/// A move from one square to another, optionally carrying special flags.
struct Move: Equatable, Codable {
    var from: Position
    var to: Position
    var promotion: PieceType?
    var isEnPassant: Bool
    var isCastle: Bool

    init(from: Position,
         to: Position,
         promotion: PieceType? = nil,
         isEnPassant: Bool = false,
         isCastle: Bool = false) {
        self.from = from
        self.to = to
        self.promotion = promotion
        self.isEnPassant = isEnPassant
        self.isCastle = isCastle
    }
}

/// High level outcome of the game.
enum GameResult: Equatable {
    case ongoing
    case checkmate(winner: PieceColor)
    case stalemate
    case draw
}
