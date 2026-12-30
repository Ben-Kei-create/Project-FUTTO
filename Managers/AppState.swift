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
    
    /// 直近の実験と永続化された進捗
    var lastRecord: ExperimentRecord?
    var records: [ExperimentRecord] = PersistenceManager.shared.records
    var unlockedStageIndex = PersistenceManager.shared.unlockedStageIndex
    
    // MARK: - Actions
    
    /// シミュレーションを開始する
    func startSimulation(for stage: TemperatureStage) {
        // ロックされていたら開始しない（UI側でも制御するが念のため）
        guard case .map = currentScreen, (0..<100).contains(stage.id),
              ModelTemperature.isValid(Double(stage.temperature)),
              !PersistenceManager.shared.isLocked(stageIndex: stage.id) || isDebugMode else { return }
        
        // 画面遷移
        withAnimation {
            currentScreen = .simulation(stage: stage)
        }
    }
    
    /// 実験終了（リザルトへ）
    func finishSimulation(finalTemp: Double, speedPrediction: SpeedPrediction? = nil, peakTemperature: Double? = nil, observationNote: String? = nil, temperatureTrace: TemperatureTrace? = nil) {
        guard case .simulation(let stage) = currentScreen, ModelTemperature.isValid(finalTemp) else { return }
        let record = ExperimentRecord(stageID: stage.id, initialTemperature: Double(stage.temperature), finalTemperature: finalTemp, speedPrediction: speedPrediction, peakTemperature: peakTemperature, observationNote: observationNote, temperatureTrace: temperatureTrace)
        guard record.isValid else { return }
        if !isDebugMode {
            let lastID = StageDataLoader.loadStages().map(\.id).max() ?? 0
            guard PersistenceManager.shared.saveResult(record, lastStageID: lastID) else { return }
            refreshProgress()
        }
        lastRecord = record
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
    
    func refreshProgress() {
        records = PersistenceManager.shared.records
        unlockedStageIndex = PersistenceManager.shared.unlockedStageIndex
    }
}
