import SwiftUI

/// 物理シミュレーション画面
struct SimulationView: View {
    
    @Environment(AppState.self) private var appState
    @Environment(\.scenePhase) private var scenePhase
    
    /// ステージ情報
    let stage: TemperatureStage
    @State private var showStageInfo = false
    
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
                MolecularCanvas(universe: universe, paused: scenePhase != .active)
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
                        Button { showStageInfo = true } label: {
                            Label("温度の解説", systemImage: "info.circle")
                                .foregroundStyle(.white)
                        }
                        .accessibilityLabel("ステージの温度解説")
                    }
                    .padding()
                    
                    Spacer()
                    
                    HStack {
                        Text("開始 " + ModelTemperature.formatted(Double(stage.temperature)) + " K")
                        Spacer()
                        Button("−10 K") { universe.cool(by: 10) }
                        Button("+10 K") { universe.heat(by: 10) }
                        Button("戻す") { universe.setTemperature(stage.temperature) }
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .padding(.horizontal)
                    .foregroundStyle(.white)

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
                if scenePhase == .active { universe.start() }
            }
            .alert(stage.name, isPresented: $showStageInfo) {
                Button("閉じる", role: .cancel) {}
            } message: {
                Text(stage.scientificFact + "\n温度の目安・相は条件によります。")
            }
            .onDisappear { universe.stop() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { universe.start() } else { universe.stop() }
            }
        }
    }
}
