import SwiftUI

/// 物理シミュレーション画面
struct SimulationView: View {
    
    @Environment(AppState.self) private var appState
    @Environment(\.scenePhase) private var scenePhase
    
    /// ステージ情報
    let stage: TemperatureStage
    @State private var showStageInfo = false
    @State private var showLesson = false
    @State private var showMissions = false
    @State private var missionResults: [MissionResult] = []
    @State private var showObservation = false
    @State private var observationNote = ""
    @State private var paused = false
    @State private var completedPrediction: SpeedPrediction?

    private var simulationPaused: Bool { paused || showMissions || showLesson || showObservation || showStageInfo || scenePhase != .active }
    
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
                MolecularCanvas(universe: universe, paused: simulationPaused)
                    .ignoresSafeArea()
                
                // UI オーバーレイ
                VStack {
                    // ヘッダー
                    HStack {
                        Button(action: {
                            // 実験終了（現在の温度を持ってリザルトへ）
                            appState.finishSimulation(finalTemp: Double(universe.temperature), speedPrediction: completedPrediction, peakTemperature: Double(universe.peakTemperature), observationNote: observationNote, missions: missionResults)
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
                    
                    Button("実験ミッション", systemImage: "flask") { showMissions = true }
                        .buttonStyle(.borderedProminent)
                        .padding(.horizontal)
                    HStack {
                        Button(paused ? "再開" : "一時停止", systemImage: paused ? "play.fill" : "pause.fill") { paused.toggle() }
                        Spacer()
                        Button("予想と観察", systemImage: "lightbulb") { showLesson = true }
                        Button("観察メモ", systemImage: "note.text") { showObservation = true }
                    }
                    .font(.subheadline)
                    .buttonStyle(.bordered)
                    .padding(.horizontal)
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

                    Text("今回の最高設定温度： " + ModelTemperature.formatted(Double(universe.peakTemperature)) + " K")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(.horizontal)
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
                if !simulationPaused { universe.start() }
            }
            .alert(stage.name, isPresented: $showStageInfo) {
                Button("閉じる", role: .cancel) {}
            } message: {
                Text(stage.scientificFact + "\n温度の目安・相は条件によります。")
            }
            .onDisappear { universe.stop() }
            .sheet(isPresented: $showMissions) {
                ExperimentMissionView(completed: $missionResults) { universe.setTemperature($0) }
            }
            .sheet(isPresented: $showLesson) {
                SpeedLessonView(completedPrediction: $completedPrediction) { universe.setTemperature($0) }
            }
            .sheet(isPresented: $showObservation) {
                ObservationNoteView(note: $observationNote)
            }
            .onChange(of: simulationPaused) { _, isPaused in
                if isPaused { universe.stop() } else { universe.start() }
            }
        }
    }
}
