import Foundation
import SwiftUI

/// JSONからロードしたステージデータ
struct StageData: Codable {
    let id: Int
    let name: String
    let temperature: Float
    let description: String
    let phase: String
    let commentary: String
    let scientificFact: String
}

/// ステージデータのローダー
final class StageDataLoader {
    
    /// JSONファイルから全ステージをロード
    static func loadStages() -> [TemperatureStage] {
        guard let url = Bundle.main.url(forResource: "stages", withExtension: "json") else {
            print("⚠️ stages.json not found")
            return fallbackStages()
        }
        
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let container = try decoder.decode(StageContainer.self, from: data)
            
            return container.stages.map { stageData in
                TemperatureStage(
                    name: stageData.name,
                    temperature: stageData.temperature,
                    description: stageData.description,
                    color: colorForPhase(stageData.phase),
                    isLocked: stageData.id != 0, // 最初のステージ以外はロック
                    commentary: stageData.commentary,
                    scientificFact: stageData.scientificFact
                )
            }
        } catch {
            print("⚠️ Failed to load stages.json: \(error)")
            return fallbackStages()
        }
    }
    
    /// フェーズ名から色を取得
    private static func colorForPhase(_ phaseName: String) -> Color {
        let phase: PhaseState
        switch phaseName {
        case "absoluteZero":
            phase = .absoluteZero
        case "solid":
            phase = .solid
        case "liquid":
            phase = .liquid
        case "gas":
            phase = .gas
        case "plasma":
            phase = .plasma
        default:
            phase = .liquid
        }
        
        let c = phase.color
        return Color(red: Double(c.red), green: Double(c.green), blue: Double(c.blue))
    }
    
    /// JSONロード失敗時のフォールバック（最小限のステージ）
    private static func fallbackStages() -> [TemperatureStage] {
        return [
            TemperatureStage(
                name: "絶対零度の村",
                temperature: 0,
                description: "全ての運動が停止する静寂の世界",
                color: colorForPhase("absoluteZero"),
                isLocked: false,
                commentary: "完全なる静寂",
                scientificFact: "絶対零度では分子運動が停止します"
            ),
            TemperatureStage(
                name: "常温の世界",
                temperature: 300,
                description: "私たちが生きる温度",
                color: colorForPhase("liquid"),
                isLocked: true,
                commentary: "ちょうどいい温度",
                scientificFact: "室温は約300Kです"
            ),
            TemperatureStage(
                name: "沸点の峠",
                temperature: 373,
                description: "水が沸騰する温度",
                color: colorForPhase("gas"),
                isLocked: true,
                commentary: "水蒸気爆発の予感",
                scientificFact: "水は100°C(373K)で沸騰します"
            )
        ]
    }
}

/// JSONのルートコンテナ
private struct StageContainer: Codable {
    let stages: [StageData]
}
