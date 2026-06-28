import SwiftUI

/// Renders the 8x8 board, pieces, and all interactive highlights (selection,
/// legal-move dots, last move, check glow). Orientation flips so the player's
/// pieces are always at the bottom.
struct BoardView: View {
    @ObservedObject var game: GameViewModel

    /// Ranks/files in display order based on board orientation.
    private var displayRanks: [Int] {
        game.boardOrientation == .white ? Array((0..<8).reversed()) : Array(0..<8)
    }
    private var displayFiles: [Int] {
        game.boardOrientation == .white ? Array(0..<8) : Array((0..<8).reversed())
    }

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let square = side / 8

            ZStack {
                // Board squares
                VStack(spacing: 0) {
                    ForEach(displayRanks, id: \.self) { rank in
                        HStack(spacing: 0) {
                            ForEach(displayFiles, id: \.self) { file in
                                squareView(Position(file: file, rank: rank), size: square)
                            }
                        }
                    }
                }

                // Pieces (in their own layer so animation/identity is stable)
                ForEach(allPieceEntries(), id: \.piece.id) { entry in
                    PieceView(piece: entry.piece, size: square * 0.82)
                        .position(center(of: entry.pos, square: square))
                        .transition(.scale.combined(with: .opacity))
                        .allowsHitTesting(false)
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

    // MARK: - Square

    private func squareView(_ pos: Position, size: CGFloat) -> some View {
        let isLight = (pos.file + pos.rank) % 2 == 1
        let base = isLight ? Theme.lightSquare : Theme.darkSquare
        let isSelected = game.selectedSquare == pos
        let isLastMove = game.lastMove?.from == pos || game.lastMove?.to == pos
        let target = game.legalTargets.first(where: { $0.to == pos })
        let isCheck = game.checkSquare == pos

        return ZStack {
            Rectangle().fill(base)

            if isLastMove {
                Rectangle().fill(Theme.lastMove)
            }
            if isSelected {
                Rectangle().fill(Theme.selection.opacity(0.55))
            }
            if isCheck {
                Rectangle()
                    .fill(
                        RadialGradient(colors: [Theme.checkGlow.opacity(0.85), .clear],
                                       center: .center, startRadius: 0, endRadius: size * 0.6)
                    )
            }

            // Legal move indicator
            if let target {
                if game.board.piece(at: pos) != nil || target.isEnPassant {
                    // Capture: ring around the square.
                    Circle()
                        .stroke(Theme.captureRing, lineWidth: size * 0.08)
                        .padding(size * 0.06)
                } else {
                    Circle()
                        .fill(Theme.moveDot)
                        .frame(width: size * 0.3, height: size * 0.3)
                }
            }

            // Coordinate labels on the edges.
            coordinateLabel(pos: pos, size: size, isLight: isLight)
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture { game.tap(pos) }
    }

    @ViewBuilder
    private func coordinateLabel(pos: Position, size: CGFloat, isLight: Bool) -> some View {
        let labelColor = (isLight ? Theme.darkSquare : Theme.lightSquare).opacity(0.9)
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        let bottomRank = game.boardOrientation == .white ? 0 : 7
        let leftFile = game.boardOrientation == .white ? 0 : 7

        ZStack {
            if pos.rank == bottomRank {
                Text(files[pos.file])
                    .font(.system(size: size * 0.18, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(size * 0.06)
            }
            if pos.file == leftFile {
                Text("\(pos.rank + 1)")
                    .font(.system(size: size * 0.18, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(size * 0.06)
            }
        }
    }

    // MARK: - Geometry helpers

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

    private func allPieceEntries() -> [PieceEntry] {
        var entries: [PieceEntry] = []
        for rank in 0..<8 {
            for file in 0..<8 {
                let pos = Position(file: file, rank: rank)
                if let piece = game.board.piece(at: pos) {
                    entries.append(PieceEntry(piece: piece, pos: pos))
                }
            }
        }
        return entries
    }
}
