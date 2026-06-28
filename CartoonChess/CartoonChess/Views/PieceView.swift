import SwiftUI

/// Draws a single chess piece as a cute cartoon character. Every piece is a
/// rounded body with a pair of friendly eyes and a type-specific "hat" or
/// silhouette, tinted by color. Pure vector so it scales crisply at any size.
struct PieceView: View {
    let piece: Piece
    var size: CGFloat

    private var fill: Color {
        piece.color == .white ? Theme.whitePieceFill : Theme.blackPieceFill
    }
    private var stroke: Color {
        piece.color == .white ? Theme.whitePieceStroke : Theme.blackPieceStroke
    }
    private var shade: Color {
        piece.color == .white ? Theme.whitePieceShade : Theme.blackPieceShade
    }

    var body: some View {
        ZStack {
            silhouette
                .fill(
                    LinearGradient(colors: [fill, shade],
                                   startPoint: .top, endPoint: .bottom)
                )
                .overlay(silhouette.stroke(stroke, lineWidth: size * 0.05))
                .cartoonShadow(radius: size * 0.06, y: size * 0.04)

            face
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(piece.color.rawValue) \(piece.type.rawValue)")
    }

    // MARK: - Silhouette per type

    private var silhouette: AnyShape {
        switch piece.type {
        case .pawn:   return AnyShape(PawnShape())
        case .rook:   return AnyShape(RookShape())
        case .knight: return AnyShape(KnightShape())
        case .bishop: return AnyShape(BishopShape())
        case .queen:  return AnyShape(QueenShape())
        case .king:   return AnyShape(KingShape())
        }
    }

    // MARK: - Cartoon face

    private var face: some View {
        let eyeColor = piece.color == .white ? Theme.face : Color.white
        let eyeOffsetY: CGFloat
        switch piece.type {
        case .pawn:   eyeOffsetY = -0.02
        case .knight: eyeOffsetY = -0.06
        case .bishop: eyeOffsetY =  0.02
        case .rook:   eyeOffsetY =  0.04
        case .queen:  eyeOffsetY =  0.06
        case .king:   eyeOffsetY =  0.06
        }
        let spacing = size * (piece.type == .knight ? 0.10 : 0.14)
        let eye = size * 0.07

        return HStack(spacing: spacing) {
            Circle().fill(eyeColor).frame(width: eye, height: eye)
            Circle().fill(eyeColor).frame(width: eye, height: eye)
        }
        .offset(x: piece.type == .knight ? size * 0.08 : 0,
                y: size * eyeOffsetY)
    }
}

// MARK: - Vector shapes for each piece type
//
// All shapes are drawn in a unit-ish space scaled to the provided rect. They
// are intentionally chunky and rounded to read as "cartoon" at small sizes.

struct PawnShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Head
        p.addEllipse(in: CGRect(x: w*0.30, y: h*0.12, width: w*0.40, height: w*0.40))
        // Body (rounded trapezoid)
        p.move(to: CGPoint(x: w*0.34, y: h*0.42))
        p.addQuadCurve(to: CGPoint(x: w*0.24, y: h*0.78),
                       control: CGPoint(x: w*0.20, y: h*0.58))
        p.addLine(to: CGPoint(x: w*0.76, y: h*0.78))
        p.addQuadCurve(to: CGPoint(x: w*0.66, y: h*0.42),
                       control: CGPoint(x: w*0.80, y: h*0.58))
        p.closeSubpath()
        // Base
        p.addRoundedRect(in: CGRect(x: w*0.18, y: h*0.78, width: w*0.64, height: h*0.12),
                         cornerSize: CGSize(width: h*0.05, height: h*0.05))
        return p
    }
}

struct RookShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Crenellated top
        p.move(to: CGPoint(x: w*0.26, y: h*0.16))
        p.addLine(to: CGPoint(x: w*0.26, y: h*0.30))
        p.addLine(to: CGPoint(x: w*0.40, y: h*0.30))
        p.addLine(to: CGPoint(x: w*0.40, y: h*0.20))
        p.addLine(to: CGPoint(x: w*0.60, y: h*0.20))
        p.addLine(to: CGPoint(x: w*0.60, y: h*0.30))
        p.addLine(to: CGPoint(x: w*0.74, y: h*0.30))
        p.addLine(to: CGPoint(x: w*0.74, y: h*0.16))
        p.addLine(to: CGPoint(x: w*0.66, y: h*0.16))
        p.addLine(to: CGPoint(x: w*0.66, y: h*0.22))
        p.addLine(to: CGPoint(x: w*0.55, y: h*0.22))
        p.addLine(to: CGPoint(x: w*0.55, y: h*0.16))
        p.addLine(to: CGPoint(x: w*0.45, y: h*0.16))
        p.addLine(to: CGPoint(x: w*0.45, y: h*0.22))
        p.addLine(to: CGPoint(x: w*0.34, y: h*0.22))
        p.addLine(to: CGPoint(x: w*0.34, y: h*0.16))
        p.closeSubpath()
        // Body
        p.addRoundedRect(in: CGRect(x: w*0.30, y: h*0.30, width: w*0.40, height: h*0.46),
                         cornerSize: CGSize(width: w*0.05, height: w*0.05))
        // Base
        p.addRoundedRect(in: CGRect(x: w*0.20, y: h*0.76, width: w*0.60, height: h*0.14),
                         cornerSize: CGSize(width: h*0.05, height: h*0.05))
        return p
    }
}

struct KnightShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Horse head silhouette
        p.move(to: CGPoint(x: w*0.30, y: h*0.30))
        p.addQuadCurve(to: CGPoint(x: w*0.50, y: h*0.12),
                       control: CGPoint(x: w*0.34, y: h*0.16))
        p.addQuadCurve(to: CGPoint(x: w*0.74, y: h*0.34),
                       control: CGPoint(x: w*0.74, y: h*0.14))
        p.addQuadCurve(to: CGPoint(x: w*0.66, y: h*0.52),
                       control: CGPoint(x: w*0.72, y: h*0.46))
        p.addLine(to: CGPoint(x: w*0.72, y: h*0.76))
        // Base
        p.addLine(to: CGPoint(x: w*0.80, y: h*0.76))
        p.addLine(to: CGPoint(x: w*0.80, y: h*0.90))
        p.addLine(to: CGPoint(x: w*0.20, y: h*0.90))
        p.addLine(to: CGPoint(x: w*0.20, y: h*0.76))
        p.addLine(to: CGPoint(x: w*0.34, y: h*0.76))
        p.addQuadCurve(to: CGPoint(x: w*0.30, y: h*0.46),
                       control: CGPoint(x: w*0.22, y: h*0.58))
        // ear
        p.addQuadCurve(to: CGPoint(x: w*0.30, y: h*0.30),
                       control: CGPoint(x: w*0.26, y: h*0.34))
        p.closeSubpath()
        return p
    }
}

struct BishopShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Mitre (pointed hat)
        p.move(to: CGPoint(x: w*0.50, y: h*0.10))
        p.addQuadCurve(to: CGPoint(x: w*0.68, y: h*0.42),
                       control: CGPoint(x: w*0.70, y: h*0.22))
        p.addQuadCurve(to: CGPoint(x: w*0.32, y: h*0.42),
                       control: CGPoint(x: w*0.50, y: h*0.54))
        p.addQuadCurve(to: CGPoint(x: w*0.50, y: h*0.10),
                       control: CGPoint(x: w*0.30, y: h*0.22))
        p.closeSubpath()
        // Body
        p.move(to: CGPoint(x: w*0.36, y: h*0.42))
        p.addQuadCurve(to: CGPoint(x: w*0.28, y: h*0.76),
                       control: CGPoint(x: w*0.26, y: h*0.60))
        p.addLine(to: CGPoint(x: w*0.72, y: h*0.76))
        p.addQuadCurve(to: CGPoint(x: w*0.64, y: h*0.42),
                       control: CGPoint(x: w*0.74, y: h*0.60))
        p.closeSubpath()
        // Base
        p.addRoundedRect(in: CGRect(x: w*0.22, y: h*0.76, width: w*0.56, height: h*0.14),
                         cornerSize: CGSize(width: h*0.05, height: h*0.05))
        return p
    }
}

struct QueenShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Crown with points
        let crownY = h*0.30
        p.move(to: CGPoint(x: w*0.26, y: crownY))
        p.addLine(to: CGPoint(x: w*0.22, y: h*0.14))
        p.addLine(to: CGPoint(x: w*0.37, y: h*0.26))
        p.addLine(to: CGPoint(x: w*0.50, y: h*0.10))
        p.addLine(to: CGPoint(x: w*0.63, y: h*0.26))
        p.addLine(to: CGPoint(x: w*0.78, y: h*0.14))
        p.addLine(to: CGPoint(x: w*0.74, y: crownY))
        p.closeSubpath()
        // Body
        p.move(to: CGPoint(x: w*0.30, y: crownY))
        p.addQuadCurve(to: CGPoint(x: w*0.26, y: h*0.76),
                       control: CGPoint(x: w*0.22, y: h*0.56))
        p.addLine(to: CGPoint(x: w*0.74, y: h*0.76))
        p.addQuadCurve(to: CGPoint(x: w*0.70, y: crownY),
                       control: CGPoint(x: w*0.78, y: h*0.56))
        p.closeSubpath()
        // Base
        p.addRoundedRect(in: CGRect(x: w*0.20, y: h*0.76, width: w*0.60, height: h*0.14),
                         cornerSize: CGSize(width: h*0.05, height: h*0.05))
        return p
    }
}

struct KingShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // Cross on top
        p.addRoundedRect(in: CGRect(x: w*0.46, y: h*0.06, width: w*0.08, height: h*0.18),
                         cornerSize: CGSize(width: w*0.02, height: w*0.02))
        p.addRoundedRect(in: CGRect(x: w*0.40, y: h*0.11, width: w*0.20, height: h*0.07),
                         cornerSize: CGSize(width: w*0.02, height: w*0.02))
        // Crown band
        p.addRoundedRect(in: CGRect(x: w*0.28, y: h*0.26, width: w*0.44, height: h*0.12),
                         cornerSize: CGSize(width: w*0.04, height: w*0.04))
        // Body
        p.move(to: CGPoint(x: w*0.32, y: h*0.38))
        p.addQuadCurve(to: CGPoint(x: w*0.26, y: h*0.76),
                       control: CGPoint(x: w*0.20, y: h*0.56))
        p.addLine(to: CGPoint(x: w*0.74, y: h*0.76))
        p.addQuadCurve(to: CGPoint(x: w*0.68, y: h*0.38),
                       control: CGPoint(x: w*0.80, y: h*0.56))
        p.closeSubpath()
        // Base
        p.addRoundedRect(in: CGRect(x: w*0.20, y: h*0.76, width: w*0.60, height: h*0.14),
                         cornerSize: CGSize(width: h*0.05, height: h*0.05))
        return p
    }
}

#Preview {
    let pieces = PieceType.allCases
    return VStack {
        HStack {
            ForEach(pieces, id: \.self) { t in
                PieceView(piece: Piece(type: t, color: .white), size: 56)
            }
        }
        HStack {
            ForEach(pieces, id: \.self) { t in
                PieceView(piece: Piece(type: t, color: .black), size: 56)
            }
        }
    }
    .padding()
    .background(Theme.backgroundGradient)
}
