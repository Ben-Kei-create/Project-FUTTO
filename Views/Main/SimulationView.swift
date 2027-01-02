import SwiftUI

/// 物理シミュレーション画面
struct SimulationView: View {
    
    @Environment(AppState.self) private var appState
    @Environment(\.scenePhase) private var scenePhase
    
    /// ステージ情報
    let stage: TemperatureStage
    @State private var showStageInfo = false
    @State private var showDisplaySettings = false
    @State private var observationDisplay = ObservationDisplay()
    @State private var showLesson = false
    @State private var showObservation = false
    @State private var showDistribution = false
    @State private var showPhaseLesson = false
    @State private var showGuidedSpeed = false
    @State private var showGuidedPhase = false
    @State private var showGuidedDistribution = false
    @State private var guidedDistribution = GuidedDistributionPractice()
    @State private var guidedPhase = GuidedPhasePractice()
    @State private var guidedSpeed = GuidedSpeedPractice()
    @State private var currentDistribution: SpeedSnapshot?
    @State private var previousDistribution: SpeedSnapshot?
    @State private var observationNote = ""
    @State private var paused = false
    @State private var completedPrediction: SpeedPrediction?

    private var simulationPaused: Bool { paused || showLesson || showObservation || showDistribution || showPhaseLesson || showGuidedSpeed || showGuidedPhase || showGuidedDistribution || showDisplaySettings || showStageInfo || scenePhase != .active }
    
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
                MolecularCanvas(universe: universe, paused: simulationPaused, display: observationDisplay)
                    .ignoresSafeArea()
                
                // UI オーバーレイ
                VStack {
                    // ヘッダー
                    HStack {
                        Button(action: {
                            // 実験終了（現在の温度を持ってリザルトへ）
                            appState.finishSimulation(finalTemp: Double(universe.temperature), speedPrediction: completedPrediction, peakTemperature: Double(universe.peakTemperature), observationNote: observationNote, temperatureTrace: universe.completedTemperatureTrace())
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "flag.checkered")
                                Text("実験終了")
                            }
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.black)
                            .cornerRadius(20)
                        }
                        .accessibilityIdentifier("simulation.finish")
                        Spacer()
                        Button { showDisplaySettings = true } label: {
                            Image(systemName: "eye")
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(Color.black, in: Capsule())
                        }
                        .accessibilityLabel("観察表示設定")
                        .accessibilityIdentifier("simulation.display")
                        Button { showStageInfo = true } label: {
                            Label("温度の解説", systemImage: "info.circle")
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(Color.black, in: Capsule())
                        }
                        .accessibilityLabel("ステージの温度解説")
                    }
                    .padding()
                    
                    if let scenario = appState.activePractice {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("自由実験（記録なし）").font(.caption.bold())
                                .accessibilityIdentifier("simulation.practiceBanner")
                            Text(scenario.instruction).font(.caption)
                        }
                        .padding(10)
                        .foregroundStyle(.white)
                        .background(Color.black, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ステージ \(stage.id + 1)： " + stage.name)
                                .font(.caption.bold())
                                .accessibilityIdentifier("simulation.stageTitle")
                            if !appState.isDebugMode {
                                Text("実験終了で記録・次のステージを解放。到達温度は解放条件ではありません。")
                                    .font(.caption)
                            }
                            if stage.temperature == 0 {
                                Text("0 Kは古典模型で熱運動が止まる表現です。実物では量子的なゼロ点運動が残り得ます。")
                                    .font(.caption)
                            }
                        }
                        .padding(10)
                        .foregroundStyle(.white)
                        .background(Color.black, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                    }
                    Spacer()
                    VStack(spacing: 6) {
                    HStack {
                        Button(paused ? "再開" : "一時停止", systemImage: paused ? "play.fill" : "pause.fill") { paused.toggle() }
                        Spacer()
                        if appState.activePractice == .speed {
                            Button("授業ガイド", systemImage: "lightbulb") { showGuidedSpeed = true }
                                .accessibilityIdentifier("simulation.guide")
                        } else if appState.activePractice == .phase {
                            Button("授業ガイド", systemImage: "lightbulb") { showGuidedPhase = true }
                                .accessibilityIdentifier("simulation.guide")
                        } else if appState.activePractice == .distribution {
                            Button("授業ガイド", systemImage: "lightbulb") { showGuidedDistribution = true }
                                .accessibilityIdentifier("simulation.guide")
                        } else {
                            Button("予想と観察", systemImage: "lightbulb") { showLesson = true }
                        }
                        Button("観察メモ", systemImage: "note.text") { showObservation = true }
                    }
                    .font(.subheadline)
                    .buttonStyle(.bordered)
                    .padding(.horizontal)
                    HStack {
                        Button(universe.motionEnabled ? "傾き ON" : "傾き OFF", systemImage: "gyroscope") {
                            universe.setMotionEnabled(!universe.motionEnabled)
                        }
                        Button("速度分布", systemImage: "chart.bar.xaxis") {
                            previousDistribution = currentDistribution
                            currentDistribution = universe.speedSnapshot()
                            showDistribution = true
                        }
                        Button("相の学習", systemImage: "circle.grid.3x3.fill") { showPhaseLesson = true }
                            .accessibilityIdentifier("simulation.phaseLesson")
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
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

                    HStack {
                        Text("今回の最高設定温度： " + ModelTemperature.formatted(Double(universe.peakTemperature)) + " K")
                        if observationDisplay.grid {
                            Text("グリッド ON")
                                .accessibilityIdentifier("simulation.gridStatus")
                                .foregroundStyle(Color.cyan)
                        }
                    }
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
                    .tint(Color.cyan)
                    .padding(.vertical, 8)
                    .background(Color(red: 0.035, green: 0.055, blue: 0.08), in: RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal, 8)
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
            .sheet(isPresented: $showLesson) {
                SpeedLessonView(completedPrediction: $completedPrediction) { universe.setTemperature($0) }
            }
            .sheet(isPresented: $showObservation) {
                ObservationNoteView(note: $observationNote)
            }
            .sheet(isPresented: $showDistribution) {
                if let currentDistribution {
                    SpeedDistributionView(current: currentDistribution, previous: previousDistribution)
                }
            }
            .sheet(isPresented: $showPhaseLesson) { PhaseLessonView() }
            .sheet(isPresented: $showGuidedSpeed) {
                GuidedSpeedPracticeView(guide: $guidedSpeed, universe: universe) { prediction, note in
                    completedPrediction = prediction
                    observationNote = note
                }
            }
            .sheet(isPresented: $showGuidedPhase) {
                GuidedPhasePracticeView(guide: $guidedPhase, universe: universe) { note in
                    observationNote = note
                }
            }
            .sheet(isPresented: $showGuidedDistribution) {
                GuidedDistributionPracticeView(guide: $guidedDistribution, universe: universe) { note in
                    observationNote = note
                }
            }
            .sheet(isPresented: $showDisplaySettings) {
                ObservationDisplaySettingsView(display: $observationDisplay, universe: universe,
                                               allowsParticleCountChange: appState.activePractice == nil)
            }
            .onChange(of: simulationPaused) { _, isPaused in
                if isPaused { universe.stop() } else { universe.start() }
            }
        }
    }
}
