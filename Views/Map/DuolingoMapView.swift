import SwiftUI

/// 温度の旅路を表すステージデータ
struct TemperatureStage: Identifiable, Equatable {
    let id: Int
    let name: String
    let temperature: Float
    let description: String
    let color: Color
    let commentary: String
    let scientificFact: String
    
    static func == (lhs: TemperatureStage, rhs: TemperatureStage) -> Bool {
        lhs.id == rhs.id
    }
}


/// Duolingo風の進捗マップビュー
/// 温度の上昇を登山に見立てたスクロールUI
struct DuolingoMapView: View {
    
    // MARK: - Properties
    
    @Environment(AppState.self) private var appState
    @State private var showSettings = false
    @State private var showRecords = false
    @State private var showPractice = false
    @State private var selectedPractice: PracticeScenario?
    @State private var showTutorial = false
    @State private var showTutorialAfterSettings = false
    @State private var tutorialPractice: PracticeScenario?
    @AppStorage("hasSeenTutorial") private var hasSeenTutorial = false
    
    // MARK: - Helper
    
    /// PhaseStateのカラータプルをSwiftUI Colorに変換
    static func color(for phase: PhaseState) -> Color {
        let c = phase.color
        return Color(red: Double(c.red), green: Double(c.green), blue: Double(c.blue))
    }
    
    /// ステージデータ定義（JSONから読み込み）
    let stages: [TemperatureStage] = StageDataLoader.loadStages()
    
    // 水色定義（ParticleStateから参照できないためここでも定義）
    static let IsWaterColor = Color(red: 0.2, green: 0.6, blue: 0.9)
    
    var body: some View {
        ZStack {
            // 背景：白
            Color.white.ignoresSafeArea()
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    // 上部の余白
                    Color.clear.frame(height: 100)
                    
                    // ステージリストを逆順（下から上へ昇るため）にして描画
                    StagePathView(stages: stages)
                        .frame(height: CGFloat(stages.count * 120))
                    
                    // 下部の余白
                    Color.clear.frame(height: 100)
                }
            }
            .environment(appState) // StagePathViewへ渡す
            VStack {
                HStack {
                    Button { showRecords = true } label: {
                        Label("実験記録", systemImage: "list.bullet.clipboard")
                            .padding(10)
                            .foregroundStyle(Color(red: 0.04, green: 0.19, blue: 0.34))
                            .background(Color.white, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.black.opacity(0.18)))
                    }
                    .accessibilityIdentifier("map.records")
                    Spacer()
                    Button { showSettings = true } label: {
                        Label("設定", systemImage: "gearshape")
                            .padding(10)
                            .foregroundStyle(Color(red: 0.04, green: 0.19, blue: 0.34))
                            .background(Color.white, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.black.opacity(0.18)))
                    }
                    .accessibilityIdentifier("map.settings")
                }
                Button { showPractice = true } label: {
                    Label("自由実験", systemImage: "flask")
                        .font(.headline)
                        .padding(12)
                        .foregroundStyle(Color(red: 0.04, green: 0.19, blue: 0.34))
                            .background(Color.white, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.black.opacity(0.18)))
                }
                .accessibilityIdentifier("map.practice")
                Spacer()
            }
            .padding()
        }
        .onAppear { if !hasSeenTutorial { showTutorial = true } }
        .sheet(isPresented: $showSettings, onDismiss: {
            appState.refreshProgress()
            if showTutorialAfterSettings || !hasSeenTutorial {
                showTutorialAfterSettings = false
                showTutorial = true
            }
        }) {
            SettingsView { showTutorialAfterSettings = true }
        }
        .sheet(isPresented: $showRecords) { ExperimentRecordsView(stages: stages) }
        .sheet(isPresented: $showPractice, onDismiss: {
            if let selectedPractice {
                appState.startPractice(selectedPractice)
                self.selectedPractice = nil
            }
        }) {
            PracticeScenarioView { selectedPractice = $0 }
        }
        .fullScreenCover(isPresented: $showTutorial, onDismiss: {
            if let scenario = tutorialPractice {
                tutorialPractice = nil
                appState.startPractice(scenario)
            }
        }) {
            TutorialView { scenario in
                tutorialPractice = scenario
                hasSeenTutorial = true
                showTutorial = false
            }
        }
    }
}

/// ベジェ曲線の道とステージノードを描画するビュー
struct StagePathView: View {
    @Environment(AppState.self) private var appState
    let stages: [TemperatureStage]
    let nodeSpacing: CGFloat = 120
    let amplitude: CGFloat = 80 // 蛇行の幅
    let frequency: CGFloat = 1.2  // 蛇行の周波数
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let centerX = width / 2
            
            ZStack {
                // 1. 点線の道を描画
                Path { path in
                    // 一番下のノードから開始
                    let startY = CGFloat(stages.count) * nodeSpacing - (nodeSpacing / 2)
                    let startX = centerX + sin(CGFloat(stages.count - 1) * frequency) * amplitude
                    
                    path.move(to: CGPoint(x: startX, y: startY))
                    
                    // 各ステージをつなぐベジェ曲線
                    for i in (0..<stages.count).reversed() {
                        let y = CGFloat(i) * nodeSpacing + (nodeSpacing / 2)
                        let x = centerX + sin(CGFloat(i) * frequency) * amplitude
                        
                        // 単純な直線ではなく、滑らかにつなぐ
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                .stroke(
                    Color.gray.opacity(0.3),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round, dash: [15, 20])
                )
                
                // 2. ステージノードを描画
                ForEach(Array(stages.enumerated()), id: \.element.id) { index, stage in
                    let y = CGFloat(index) * nodeSpacing + (nodeSpacing / 2)
                    let x = centerX + sin(CGFloat(index) * frequency) * amplitude // sin波で配置
                    
                    let locked = isLocked(stage: stage, index: index)
                    Group {
                        if locked {
                            // A locked stage is informative, not an unavailable button.
                            // Avoid SwiftUI's automatic disabled-state dimming.
                            StageNodeView(stage: stage, isLocked: true)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(stage.name + "、ロック中")
                        } else {
                            Button { appState.startSimulation(for: stage) } label: {
                                StageNodeView(stage: stage, isLocked: false)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(stage.name)
                            .accessibilityIdentifier("map.stage.\(stage.id)")
                        }
                    }
                    .position(x: x, y: y)
                }
            }
        }
    }
    
    /// ステージのロック状態を判定
    func isLocked(stage: TemperatureStage, index: Int) -> Bool {
        if appState.isDebugMode { return false }
        
        // PersistenceManagerに問い合わせ
        return stage.id > appState.unlockedStageIndex
    }
}

/// 個別のステージノードビュー
struct StageNodeView: View {
    let stage: TemperatureStage
    let isLocked: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // 外枠（クリア済みなら色付き、ロックならグレー）
                Circle()
                    .fill(isLocked ? Color(white: 0.83) : stage.color)
                    .frame(width: 80, height: 80)
                    .shadow(color: isLocked ? .clear : stage.color.opacity(0.5), radius: 10, y: 5)
                
                // 内側の装飾（立体感）
                Circle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                .white.opacity(0.6),
                                .clear
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 70, height: 70)
                    .padding(5)
                
                // アイコンまたはロックマーク
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.title)
                        .foregroundStyle(Color(white: 0.25))
                } else {
                    // 分子っぽい顔
                    HStack(spacing: 8) {
                        Circle().frame(width: 8, height: 8)
                        Circle().frame(width: 8, height: 8)
                    }
                    .foregroundColor(.white)
                    .offset(y: -5)
                    
                    // 口
                    if stage.temperature > 300 {
                        // 高温なら笑顔
                        Circle()
                            .trim(from: 0, to: 0.5)
                            .stroke(.white, lineWidth: 3)
                            .frame(width: 20, height: 10)
                            .offset(y: 5)
                    } else {
                        // 低温なら真顔
                        Rectangle()
                            .fill(.white)
                            .frame(width: 20, height: 3)
                            .offset(y: 5)
                    }
                }
            }
            // タップ時のアニメーション用
            .scaleEffect(1.0)
            
            // ステージ名ラベル（吹き出し風）
            Text(stage.name)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(isLocked ? Color(white: 0.25) : .black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.white)
                        .shadow(radius: 2)
                )

        }
    }
}

#Preview {
    DuolingoMapView()
}
