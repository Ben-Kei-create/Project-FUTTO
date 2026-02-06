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
    
    /// リザルトを保存し、アンロック判定を行う
    /// - Parameter temp: 到達した温度
    func saveResult(temp: Double) {
        // 最高温度更新
        if temp > highestTemp {
            highestTemp = temp
        }
        
        // アンロック判定
        updateUnlockStatus(temp: temp)
    }
    
    /// 温度に基づいて新しいステージをアンロックする
    private func updateUnlockStatus(temp: Double) {
        // 温度とステージインデックスの対応
        // 0: 0K (初期)
        // 1: 100K (固体) -> 0Kクリアで解放？いや、到達温度で解放の方が自然
        // 2: 273K (融点)
        // 3: 300K (液体)
        // 4: 373K (沸点)
        // 5: 500K (気体)
        // 6: 10000K (プラズマ)
        
        var newIndex = unlockedStageIndex
        
        if temp >= 50 { newIndex = max(newIndex, 1) }   // 50K超えたら固体ステージ解放
        if temp >= 200 { newIndex = max(newIndex, 2) }  // 融点手前
        if temp >= 280 { newIndex = max(newIndex, 3) }  // 液体
        if temp >= 350 { newIndex = max(newIndex, 4) }  // 沸点
        if temp >= 450 { newIndex = max(newIndex, 5) }  // 気体
        if temp >= 5000 { newIndex = max(newIndex, 6) } // プラズマ
        
        if newIndex > unlockedStageIndex {
            unlockedStageIndex = newIndex
            print("🔓 Stage unlocked: \(newIndex)")
        }
    }
    
    /// ステージがロックされているか判定
    func isLocked(stageIndex: Int) -> Bool {
        return stageIndex > unlockedStageIndex
    }
}
