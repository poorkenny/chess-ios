import Foundation

/// Immutable-ish snapshot of the chess board plus the metadata required to
/// generate fully legal moves (castling rights, en-passant target, side to move).
///
/// The board is stored as an 8x8 grid indexed `squares[rank][file]`.
struct Board: Equatable {

    /// `squares[rank][file]` -> optional piece.
    private(set) var squares: [[Piece?]]

    var sideToMove: PieceColor
    var enPassantTarget: Position?

    // Castling rights.
    var whiteCanCastleKingside: Bool
    var whiteCanCastleQueenside: Bool
    var blackCanCastleKingside: Bool
    var blackCanCastleQueenside: Bool

    /// Half-move clock for the fifty-move rule.
    var halfmoveClock: Int

    init() {
        squares = Array(repeating: Array(repeating: nil, count: 8), count: 8)
        sideToMove = .white
        enPassantTarget = nil
        whiteCanCastleKingside = true
        whiteCanCastleQueenside = true
        blackCanCastleKingside = true
        blackCanCastleQueenside = true
        halfmoveClock = 0
    }

    // MARK: - Square access

    func piece(at pos: Position) -> Piece? {
        guard pos.isValid else { return nil }
        return squares[pos.rank][pos.file]
    }

    mutating func setPiece(_ piece: Piece?, at pos: Position) {
        guard pos.isValid else { return }
        squares[pos.rank][pos.file] = piece
    }

    // MARK: - Initial position

    static func standard() -> Board {
        var board = Board()
        let backRank: [PieceType] = [.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook]

        for file in 0..<8 {
            board.setPiece(Piece(type: backRank[file], color: .white), at: Position(file: file, rank: 0))
            board.setPiece(Piece(type: .pawn, color: .white), at: Position(file: file, rank: 1))
            board.setPiece(Piece(type: .pawn, color: .black), at: Position(file: file, rank: 6))
            board.setPiece(Piece(type: backRank[file], color: .black), at: Position(file: file, rank: 7))
        }
        return board
    }

    // MARK: - Helpers

    func kingPosition(of color: PieceColor) -> Position? {
        for rank in 0..<8 {
            for file in 0..<8 {
                if let p = squares[rank][file], p.type == .king, p.color == color {
                    return Position(file: file, rank: rank)
                }
            }
        }
        return nil
    }

    func allPieces(of color: PieceColor) -> [(Piece, Position)] {
        var result: [(Piece, Position)] = []
        for rank in 0..<8 {
            for file in 0..<8 {
                if let p = squares[rank][file], p.color == color {
                    result.append((p, Position(file: file, rank: rank)))
                }
            }
        }
        return result
    }
}
