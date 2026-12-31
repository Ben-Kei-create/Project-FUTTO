import Foundation

/// Classroom-sized entry points, independent of progression or persisted experiments.
enum PracticeScenario: String, CaseIterable, Identifiable {
    case speed, phase, distribution
    var id: String { rawValue }

    var title: String {
        switch self {
        case .speed: return "温度と速さの関係"
        case .phase: return "水の相変化を考える"
        case .distribution: return "粒子の速さのばらつき"
        }
    }

    var startingTemperature: Float {
        switch self {
        case .speed, .distribution: return 300
        case .phase: return 260
        }
    }

    // Internal stage ID only for the transient result's existing structure.
    // Practice results never pass into PersistenceManager.
    var anchorID: Int {
        switch self {
        case .speed: return 22
        case .phase: return 16
        case .distribution: return 33
        }
    }

    var instruction: String {
        switch self {
        case .speed:
            return "授業ガイドを開こう。予想→300 Kと1200 Kの観察→考察→次に調べたい疑問の順で進めよう。"
        case .phase:
            return "授業ガイドで予想し、260 K・300 K・380 Kのモデル演出を比較して実物の相との違いを考えよう。"
        case .distribution:
            return "授業ガイドで予想し、300 K・傾きOFFの同じ条件で2回観察して、速度分布と平均を比較しよう。"
        }
    }

    var limitation: String {
        switch self {
        case .speed: return "同じ質量のモデル目標速度を比較しよう。画面速度は実測の分子速度とは異なります。"
        case .phase: return "水の標準気圧付近の値は参考です。温度だけでは物質の相は決まらず、演出は潜熱を計算しません。"
        case .distribution: return "各粒子の画面速度は異なります。分布は乱数・衝突などの影響を含む画面上の観察です。"
        }
    }
}
