import SwiftUI

@main
struct CartoonChessApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("musicEnabled") private var musicEnabled: Bool = true

    var body: some Scene {
        WindowGroup {
            HomeView()
                .onAppear {
                    SoundManager.shared.isMusicEnabled = musicEnabled
                    SoundManager.shared.startMusic()
                }
        }
        .onChange(of: scenePhase) { _, phase in
            // Pause music in the background, resume when active.
            switch phase {
            case .active:
                if musicEnabled { SoundManager.shared.startMusic() }
            case .background, .inactive:
                SoundManager.shared.stopMusic()
            @unknown default:
                break
            }
        }
    }
}
