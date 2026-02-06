import SwiftUI

/// メインコンテンツビュー
/// 分子キャンバスと温度ゲージを組み合わせたUI
struct ContentView: View {
    @Environment(AppState.self) private var appState
    
    var body: some View {
        Group {
            switch appState.currentScreen {
            case .map:
                DuolingoMapView()
            case .simulation(let stage):
                SimulationView(stage: stage)
                    .transition(.opacity) // シンプルなフェード遷移
            case .result:
                ResultOverlayView()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        // アニメーション付き遷移のため
        .animation(.easeInOut, value: appState.currentScreen)
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
