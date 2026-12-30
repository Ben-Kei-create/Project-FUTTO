import Foundation

enum SpeedPrediction: String, Codable, CaseIterable, Identifiable {
    case same, double, quadruple
    var id: String { rawValue }
    var title: String {
        switch self {
        case .same: return "変わらない"
        case .double: return "約2倍"
        case .quadruple: return "約4倍"
        }
    }
    var explanation: String {
        switch self {
        case .same: return "熱運動の速さの目安は設定温度によって変わります。"
        case .double: return "正解。温度が4倍でも、速度の目安はルート4で2倍です。"
        case .quadruple: return "温度と速度は比例しません。速度の目安は温度の平方根に比例します。"
        }
    }
}

enum SpeedLesson {
    static let lowTemperature: Float = 300
    static let highTemperature: Float = 1200
    static let lowSpeed = PhysicsEngine.averageSpeed(forTemperature: lowTemperature)
    static let highSpeed = PhysicsEngine.averageSpeed(forTemperature: highTemperature)
    static let ratio = highSpeed / lowSpeed
    static let explanation = "同じ質量で絶対温度（K）を4倍にすると、速度の目安は平方根の関係で約2倍になります。これは画面上の目標速度（pt/s）で実測の分子速度ではありません。粒子ごとの速度や衝突中の平均速度は異なります。"
}
