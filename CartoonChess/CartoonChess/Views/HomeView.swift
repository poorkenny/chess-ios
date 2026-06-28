import SwiftUI

/// Landing screen: shows the app title, a cartoon piece parade, and lets the
/// player pick a mode (vs Bot or local 2-player), and — for bot games — their
/// color and difficulty before starting.
struct HomeView: View {
    @State private var selectedMode: ModeOption = .bot
    @State private var selectedColor: PieceColor = .white
    @State private var selectedDifficulty: Difficulty = .standard
    @State private var float = false
    @State private var showTutorial = false
    @AppStorage("soundEnabled") private var soundEnabled: Bool = true
    @AppStorage("musicEnabled") private var musicEnabled: Bool = true

    enum ModeOption: String, CaseIterable, Identifiable {
        case bot
        case twoPlayer
        var id: String { rawValue }
        var title: String { self == .bot ? "Vs Bot" : "2 Players" }
        var emoji: String { self == .bot ? "🤖" : "👥" }
        var subtitle: String { self == .bot ? "Beat the AI" : "Pass & play" }
    }

    private var gameMode: GameMode {
        switch selectedMode {
        case .bot:       return .bot(selectedDifficulty)
        case .twoPlayer: return .twoPlayer
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 28) {
                        header

                        pieceParade

                        VStack(spacing: 18) {
                            modeSection
                            if selectedMode == .bot {
                                colorSection
                                difficultySection
                            }
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.cornerLarge)
                                .fill(Theme.cardFill)
                        )
                        .cartoonShadow(radius: 10, y: 6)
                        .padding(.horizontal, 20)
                        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: selectedMode)

                        NavigationLink {
                            GameView(mode: gameMode, playerColor: selectedColor)
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 64)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerLarge)
                                        .fill(LinearGradient(colors: [Theme.accent, Theme.accentDeep],
                                                             startPoint: .top, endPoint: .bottom))
                                )
                                .cartoonShadow(radius: 10, y: 6)
                        }
                        .padding(.horizontal, 20)

                        tutorialButton
                            .padding(.horizontal, 20)
                            .padding(.bottom, 30)
                    }
                    .padding(.top, 20)
                }
            }
            .overlay(alignment: .topTrailing) { audioToggles }
            .sheet(isPresented: $showTutorial) {
                TutorialView()
            }
        }
    }

    // MARK: - Tutorial

    private var tutorialButton: some View {
        Button {
            if soundEnabled { SoundManager.shared.play(.select) }
            showTutorial = true
        } label: {
            Label("How to Play", systemImage: "book.fill")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(Theme.accentDeep)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerLarge)
                        .fill(Theme.cardFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerLarge)
                        .stroke(Theme.accentDeep, lineWidth: 3)
                )
                .cartoonShadow(radius: 8, y: 4)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 4) {
            Text("Cartoon")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .foregroundColor(Theme.accentDeep)
            Text("CHESS")
                .font(.system(size: 56, weight: .black, design: .rounded))
                .foregroundColor(Theme.boardBorder)
                .tracking(4)
            Text("Play a friendly game!")
                .font(.system(.headline, design: .rounded))
                .foregroundColor(Theme.boardBorder.opacity(0.7))
        }
    }

    private var audioToggles: some View {
        HStack(spacing: 10) {
            Button {
                musicEnabled.toggle()
                SoundManager.shared.isMusicEnabled = musicEnabled
                if soundEnabled { SoundManager.shared.play(.select) }
            } label: {
                audioIcon(musicEnabled ? "music.note" : "music.note.list", active: musicEnabled)
            }
            Button {
                soundEnabled.toggle()
                SoundManager.shared.isEnabled = soundEnabled
                if soundEnabled { SoundManager.shared.play(.select) }
            } label: {
                audioIcon(soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill", active: soundEnabled)
            }
        }
        .padding(.trailing, 20)
        .padding(.top, 8)
    }

    private func audioIcon(_ systemName: String, active: Bool) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 18, weight: .bold))
            .foregroundColor(active ? Theme.boardBorder : Theme.boardBorder.opacity(0.4))
            .frame(width: 44, height: 44)
            .background(Circle().fill(Theme.cardFill))
            .cartoonShadow(radius: 4, y: 2)
    }

    private var pieceParade: some View {
        HStack(spacing: -6) {
            ForEach(Array(PieceType.allCases.enumerated()), id: \.offset) { idx, type in
                PieceView(piece: Piece(type: type,
                                       color: idx % 2 == 0 ? .white : .black),
                          size: 50)
                    .offset(y: float ? -6 : 6)
                    .animation(.easeInOut(duration: 1.4)
                        .repeatForever(autoreverses: true)
                        .delay(Double(idx) * 0.12), value: float)
            }
        }
        .onAppear { float = true }
    }

    // MARK: - Mode selection

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Mode")
            HStack(spacing: 12) {
                ForEach(ModeOption.allCases) { mode in
                    modeChip(mode)
                }
            }
        }
    }

    private func modeChip(_ mode: ModeOption) -> some View {
        let selected = selectedMode == mode
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedMode = mode }
        } label: {
            VStack(spacing: 6) {
                Text(mode.emoji).font(.system(size: 34))
                Text(mode.title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.boardBorder)
                Text(mode.subtitle)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(Theme.boardBorder.opacity(0.6))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(chipBackground(selected))
            .overlay(chipBorder(selected))
        }
    }

    // MARK: - Color selection

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Play as")
            HStack(spacing: 12) {
                colorChip(.white, label: "White", subtitle: "Go first")
                colorChip(.black, label: "Black", subtitle: "Bot first")
            }
        }
    }

    private func colorChip(_ color: PieceColor, label: String, subtitle: String) -> some View {
        let selected = selectedColor == color
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedColor = color }
        } label: {
            VStack(spacing: 6) {
                PieceView(piece: Piece(type: .king, color: color), size: 46)
                Text(label)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.boardBorder)
                Text(subtitle)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(Theme.boardBorder.opacity(0.6))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(chipBackground(selected))
            .overlay(chipBorder(selected))
        }
    }

    // MARK: - Difficulty selection

    private var difficultySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Difficulty")
            HStack(spacing: 12) {
                ForEach(Difficulty.allCases) { diff in
                    difficultyChip(diff)
                }
            }
        }
    }

    private func difficultyChip(_ diff: Difficulty) -> some View {
        let selected = selectedDifficulty == diff
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedDifficulty = diff }
        } label: {
            VStack(spacing: 6) {
                Text(diff.emoji).font(.system(size: 34))
                Text(diff.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundColor(Theme.boardBorder)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(chipBackground(selected))
            .overlay(chipBorder(selected))
        }
    }

    // MARK: - Shared chip styling

    private func chipBackground(_ selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: Theme.cornerMedium)
            .fill(selected ? Theme.selection.opacity(0.4) : Color.white.opacity(0.5))
    }
    private func chipBorder(_ selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: Theme.cornerMedium)
            .stroke(selected ? Theme.accentDeep : Color.clear, lineWidth: 3)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(.title3, design: .rounded).weight(.heavy))
            .foregroundColor(Theme.boardBorder)
    }
}

#Preview {
    HomeView()
}
