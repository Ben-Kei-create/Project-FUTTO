import SwiftUI

/// FUTTOアプリのエントリポイント
@main
struct FUTTOApp: App {
    @State private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
        }
    }
}
