import SwiftUI

/// 物理シミュレーション画面
struct SimulationView: View {
    
    @Environment(AppState.self) private var appState
    
    /// ステージ情報
    let stage: TemperatureStage
    
    /// 宇宙（シミュレーション）管理
    @State private var universe: UniverseManager
    
    init(stage: TemperatureStage) {
        self.stage = stage
        // ステージの初期温度でUniverseを生成
        _universe = State(initialValue: UniverseManager(
            particleCount: 100,
            bounds: CGSize(width: 400, height: 600),
            temperature: stage.temperature
        ))
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 分子キャンバス（全画面）
                MolecularCanvas(universe: universe)
                    .ignoresSafeArea()
                
                // UI オーバーレイ
                VStack {
                    // ヘッダー
                    HStack {
                        Button(action: {
                            // 実験終了（現在の温度を持ってリザルトへ）
                            appState.finishSimulation(finalTemp: Double(universe.temperature))
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "flag.checkered")
                                Text("実験終了")
                            }
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(20)
                        }
                        Spacer()
                    }
                    .padding()
                    
                    Spacer()
                    
                    // 温度ゲージ
                    TemperatureGauge(universe: universe)
                        .padding(.horizontal)
                    
                    // クイックコントロール
                    TemperatureQuickControls(universe: universe)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }
            }
            .onAppear {
                // 初期温度を強制設定（イニシャライザ時点でのboundsが不正確かもしれないため）
                // ただしUniverseManagerのinitで温度設定済み
            }
        }
    }
}
