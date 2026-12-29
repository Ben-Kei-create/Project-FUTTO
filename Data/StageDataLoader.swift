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
                    id: stageData.id,
                    name: stageData.name,
                    temperature: stageData.temperature,
                    description: stageData.description,
                    color: colorForPhase(stageData.phase),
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
                id: 0,
                name: "絶対零度の村",
                temperature: 0,
                description: "古典的な熱運動を止める演出",
                color: colorForPhase("absoluteZero"),
                commentary: "完全なる静寂",
                scientificFact: "絶対零度では熱励起が最低となるが、量子的なゼロ点運動は残り得ます"
            ),
            TemperatureStage(
                id: 1,
                name: "常温の世界",
                temperature: 300,
                description: "私たちが生きる温度",
                color: colorForPhase("liquid"),
                commentary: "ちょうどいい温度",
                scientificFact: "室温は約300Kです"
            ),
            TemperatureStage(
                id: 2,
                name: "沸点の峠",
                temperature: 373,
                description: "水が沸騰する温度",
                color: colorForPhase("gas"),
                commentary: "水蒸気爆発の予感",
                scientificFact: "標準気圧付近では水は約100°C(373.15K)で沸騰します"
            )
        ]
    }
}

/// JSONのルートコンテナ
private struct StageContainer: Codable {
    let stages: [StageData]
}
