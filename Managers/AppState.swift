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
    var clearedStageIds: Set<Int> = []
    
    // MARK: - Actions
    
    /// シミュレーションを開始する
    func startSimulation(for stage: TemperatureStage) {
        // ロックされていたら開始しない（UI側でも制御するが念のため）
        if PersistenceManager.shared.isLocked(stageIndex: stage.id) && !isDebugMode { return }
        
        // 画面遷移
        withAnimation {
            currentScreen = .simulation(stage: stage)
        }
    }
    
    /// 実験終了（リザルトへ）
    func finishSimulation(finalTemp: Double) {
        guard case .simulation(let stage) = currentScreen, finalTemp.isFinite, finalTemp >= 0 else { return }
        self.lastReachedTemp = finalTemp
        if !isDebugMode {
            clearedStageIds.insert(stage.id)
            PersistenceManager.shared.saveResult(temp: finalTemp, completedStage: stage.id)
        }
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
