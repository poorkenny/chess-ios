import SwiftUI

/// Central place for the app's cartoon visual language: colors, gradients,
/// fonts and corner radii. Keeping it here makes the look consistent and easy
/// to tweak.
enum Theme {

    // Backgrounds
    static let backgroundTop = Color(red: 0.62, green: 0.84, blue: 0.99)   // sky blue
    static let backgroundBottom = Color(red: 0.85, green: 0.93, blue: 1.0) // pale blue

    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [backgroundTop, backgroundBottom],
                       startPoint: .top, endPoint: .bottom)
    }

    // Board squares
    static let lightSquare = Color(red: 1.0, green: 0.95, blue: 0.78)   // butter
    static let darkSquare  = Color(red: 0.55, green: 0.78, blue: 0.55)  // grass green
    static let boardBorder = Color(red: 0.40, green: 0.27, blue: 0.16)  // chocolate

    // Highlights
    static let selection   = Color(red: 1.0, green: 0.82, blue: 0.34)   // honey
    static let lastMove    = Color(red: 1.0, green: 0.92, blue: 0.55).opacity(0.7)
    static let moveDot      = Color(red: 0.20, green: 0.45, blue: 0.30).opacity(0.55)
    static let captureRing  = Color(red: 0.92, green: 0.35, blue: 0.35)
    static let checkGlow    = Color(red: 1.0, green: 0.36, blue: 0.40)

    // Pieces
    static let whitePieceFill   = Color(red: 1.0, green: 0.98, blue: 0.92)
    static let whitePieceStroke = Color(red: 0.78, green: 0.66, blue: 0.45)
    static let whitePieceShade  = Color(red: 0.93, green: 0.86, blue: 0.70)
    static let blackPieceFill   = Color(red: 0.30, green: 0.33, blue: 0.42)
    static let blackPieceStroke = Color(red: 0.16, green: 0.18, blue: 0.24)
    static let blackPieceShade  = Color(red: 0.22, green: 0.25, blue: 0.32)

    static let face = Color(red: 0.15, green: 0.15, blue: 0.2)

    // Accent buttons
    static let accent      = Color(red: 1.0, green: 0.58, blue: 0.30)   // orange
    static let accentDeep  = Color(red: 0.96, green: 0.42, blue: 0.22)
    static let cardFill    = Color.white.opacity(0.85)

    static let cornerLarge: CGFloat = 28
    static let cornerMedium: CGFloat = 18
}

extension View {
    /// Soft cartoon drop shadow used throughout the app.
    func cartoonShadow(radius: CGFloat = 6, y: CGFloat = 4) -> some View {
        shadow(color: .black.opacity(0.18), radius: radius, x: 0, y: y)
    }
}
