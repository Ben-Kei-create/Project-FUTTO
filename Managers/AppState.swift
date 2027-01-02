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
    private(set) var activePractice: PracticeScenario?
    var records: [ExperimentRecord] = PersistenceManager.shared.records
    var unlockedStageIndex = PersistenceManager.shared.unlockedStageIndex
    
    // MARK: - Actions
    
    /// シミュレーションを開始する
    func startSimulation(for stage: TemperatureStage) {
        // ロックされていたら開始しない（UI側でも制御するが念のため）
        guard case .map = currentScreen, (0..<100).contains(stage.id),
              ModelTemperature.isValid(Double(stage.temperature)),
              !PersistenceManager.shared.isLocked(stageIndex: stage.id) || isDebugMode else { return }
        
        activePractice = nil
        // 画面遷移
        withAnimation {
            currentScreen = .simulation(stage: stage)
        }
    }
    
    /// Practice is intentionally separate from progression and history.
    func startPractice(_ scenario: PracticeScenario) {
        guard case .map = currentScreen else { return }
        activePractice = scenario
        let stage = TemperatureStage(id: scenario.anchorID, name: scenario.title,
                                     temperature: scenario.startingTemperature,
                                     description: scenario.instruction, color: .cyan,
                                     commentary: scenario.instruction, scientificFact: scenario.limitation)
        withAnimation { currentScreen = .simulation(stage: stage) }
    }

    /// 実験終了（リザルトへ）
    func finishSimulation(finalTemp: Double, speedPrediction: SpeedPrediction? = nil, peakTemperature: Double? = nil, observationNote: String? = nil, temperatureTrace: TemperatureTrace? = nil) {
        guard case .simulation(let stage) = currentScreen, ModelTemperature.isValid(finalTemp) else { return }
        let record = ExperimentRecord(stageID: stage.id, initialTemperature: Double(stage.temperature), finalTemperature: finalTemp, speedPrediction: speedPrediction, peakTemperature: peakTemperature, observationNote: observationNote, temperatureTrace: temperatureTrace)
        guard record.isValid else { return }
        if !isDebugMode && activePractice == nil {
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
    
    /// Display only verified locally saved results, never transient free practice.
    var hasSavedNormalResult: Bool {
        guard activePractice == nil, !isDebugMode, let lastRecord else { return false }
        return records.contains(where: { $0.id == lastRecord.id })
    }

    var nextStageAfterResult: TemperatureStage? {
        guard case .result = currentScreen, let record = lastRecord else { return nil }
        let stages = StageDataLoader.loadStages()
        guard let next = StageContinuation.nextID(after: record, saved: hasSavedNormalResult,
            practice: activePractice != nil, unlockedThrough: PersistenceManager.shared.unlockedStageIndex,
            bundledIDs: Set(stages.map(\.id))) else { return nil }
        return stages.first(where: { $0.id == next && ModelTemperature.isValid(Double($0.temperature)) })
    }

    /// The prior experiment was already saved at finish. Starting another does not write history.
    func startNextStage() {
        guard let stage = nextStageAfterResult else { return }
        activePractice = nil
        withAnimation { currentScreen = .simulation(stage: stage) }
    }

    /// マップに戻る
    func backToMap() {
        withAnimation {
            currentScreen = .map
            activePractice = nil
        }
    }
    
    /// デバッグモード（全ステージ解放など）
    var isDebugMode: Bool = false
    
    @discardableResult
    func editRecordNote(id: UUID, note: String?) -> Bool {
        guard PersistenceManager.shared.updateObservationNote(id: id, note: note) else { return false }
        refreshProgress()
        if lastRecord?.id == id { lastRecord = records.first(where: { $0.id == id }) }
        return true
    }

    @discardableResult
    func deleteRecord(id: UUID) -> Bool {
        guard PersistenceManager.shared.deleteRecord(id: id) else { return false }
        refreshProgress()
        if lastRecord?.id == id { lastRecord = nil }
        return true
    }

    func refreshProgress() {
        records = PersistenceManager.shared.records
        unlockedStageIndex = PersistenceManager.shared.unlockedStageIndex
    }
}
