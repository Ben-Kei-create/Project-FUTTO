import Foundation

enum ExperimentMission: String, Codable, CaseIterable, Identifiable {
    case phaseBoundary, displayCeiling

    var id: String { rawValue }
    var title: String {
        switch self {
        case .phaseBoundary: return "01  境界を見つけよう"
        case .displayCeiling: return "02  速度の上限を調べよう"
        }
    }
    var task: String {
        switch self {
        case .phaseBoundary: return "AとBで温度だけを変えます。Bを選び、相にちなんだ演出区分が同じか変わるか予想しましょう。"
        case .displayCeiling: return "温度をさらに上げても、画面の目標速度は変わるのでしょうか。Bを選んで予想しましょう。"
        }
    }
    var baseline: Float { self == .phaseBoundary ? 260 : 15_000 }
    var choices: [Float] { self == .phaseBoundary ? [265, 280, 390] : [16_000, 20_000, 30_000] }
    var question: String { self == .phaseBoundary ? "演出区分はどうなる？" : "目標速度はどうなる？" }
    func answer(_ changed: Bool) -> String {
        if self == .phaseBoundary { return changed ? "変わる" : "同じ" }
        return changed ? "速くなる" : "同じ"
    }
    func changed(at temperature: Float) -> Bool {
        switch self {
        case .phaseBoundary:
            return PhysicsEngine.detectPhase(temperature: baseline) != PhysicsEngine.detectPhase(temperature: temperature)
        case .displayCeiling:
            return PhysicsEngine.averageSpeed(forTemperature: baseline) != PhysicsEngine.averageSpeed(forTemperature: temperature)
        }
    }
    var explanation: String {
        switch self {
        case .phaseBoundary:
            return "この模型は273.15 K・373.15 Kを水の標準気圧付近の参考境界として表示します。物質・圧力などにより実際の相は異なります。境界を越えても画面だけで相変化を測定したことにはなりません。"
        case .displayCeiling:
            return "画面の目標速度は15,000 Kで計算上限に達します。これは描画のための上限で、実際の分子の速さが頭打ちになるという意味ではありません。"
        }
    }
}

struct MissionResult: Codable, Equatable, Identifiable {
    let mission: ExperimentMission
    let temperature: Float
    let predictedChange: Bool

    var id: String { mission.id }
    var isValid: Bool { mission.choices.contains(temperature) }
    var observedChange: Bool { mission.changed(at: temperature) }
    var correct: Bool { predictedChange == observedChange }
    var summary: String {
        mission.title + "｜ B: " + ModelTemperature.formatted(Double(temperature)) +
            " K｜予想: " + mission.answer(predictedChange) + " / 比較: " + mission.answer(observedChange)
    }
}
