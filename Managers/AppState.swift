import SwiftUI
import Observation

/// 全体のナビゲーションとゲーム進行状況を管理するクラス
@Observable
final class AppState {
    
    // MARK: - Navigation
    
    enum Screen: Equatable {
        case map
        case simulation(stage: TemperatureStage)
        case result // リザルト画面
    }
    
    /// 現在の表示画面
    var currentScreen: Screen = .map
    
    /// 直近の到達温度（リザルト表示用）
    var lastReachedTemp: Double = 0.0
    
    // MARK: - Progression
    
    /// クリア済みのステージIDセット
    var clearedStageIds: Set<UUID> = []
    
    // MARK: - Actions
    
    /// シミュレーションを開始する
    func startSimulation(for stage: TemperatureStage) {
        // ロックされていたら開始しない（UI側でも制御するが念のため）
        if stage.isLocked && !isDebugMode { return }
        
        // 画面遷移
        withAnimation {
            currentScreen = .simulation(stage: stage)
        }
    }
    
    /// 実験終了（リザルトへ）
    func finishSimulation(finalTemp: Double) {
        self.lastReachedTemp = finalTemp
        withAnimation {
            self.currentScreen = .result
        }
    }
    
    /// マップに戻る
    func backToMap() {
        withAnimation {
            currentScreen = .map
        }
    }
    
    /// デバッグモード（全ステージ解放など）
    var isDebugMode: Bool = false
    
    // MARK: - Persistence (Future Work)
    // UserDefaultsなどへの保存は後ほど実装
}
