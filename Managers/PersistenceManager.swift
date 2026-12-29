import Foundation
import SwiftUI

/// データの永続化を管理するクラス
/// 最高到達温度とステージのアンロック状況を保存
final class PersistenceManager {
    static let shared = PersistenceManager()
    
    // MARK: - Properties
    
    /// 過去の最高到達温度
    @AppStorage("highestTemp") var highestTemp: Double = 0.0
    
    /// アンロック済みの最大ステージインデックス
    /// 0: 絶対零度のみ
    /// 1: 固体まで
    /// ...
    @AppStorage("unlockedStageIndex") var unlockedStageIndex: Int = 0
    
    // MARK: - Actions
    
    /// クリアしたステージの次を開放する。温度とステージ順は別物。
    func saveResult(temp: Double, completedStage: Int) {
        guard temp.isFinite, temp >= 0, completedStage >= 0,
              completedStage <= unlockedStageIndex else { return }
        highestTemp = max(highestTemp, temp)
        let lastID = StageDataLoader.loadStages().map(\.id).max() ?? 0
        unlockedStageIndex = max(unlockedStageIndex, min(completedStage + 1, lastID))
    }

    func resetProgress() {
        highestTemp = 0
        unlockedStageIndex = 0
    }

    /// ステージがロックされているか判定
    func isLocked(stageIndex: Int) -> Bool {
        return stageIndex > unlockedStageIndex
    }
}
