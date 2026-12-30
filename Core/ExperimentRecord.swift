import Foundation

/// Records describe configured model temperatures, not measurements in a laboratory.
struct ExperimentRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let stageID: Int
    let date: Date
    let initialTemperature: Double
    let finalTemperature: Double
    let speedPrediction: SpeedPrediction?

    init(stageID: Int, initialTemperature: Double, finalTemperature: Double,
         id: UUID = UUID(), date: Date = Date(), speedPrediction: SpeedPrediction? = nil) {
        self.stageID = stageID
        self.initialTemperature = initialTemperature
        self.finalTemperature = finalTemperature
        self.id = id
        self.date = date
        self.speedPrediction = speedPrediction
    }

    var isValid: Bool {
        (0..<100).contains(stageID) &&
        ModelTemperature.isValid(initialTemperature) &&
        ModelTemperature.isValid(finalTemperature) &&
        date.timeIntervalSinceReferenceDate.isFinite
    }

    static func sanitized(_ records: [Self]) -> [Self] {
        var seen = Set<UUID>()
        return Array(records.filter { $0.isValid && seen.insert($0.id).inserted }
            .sorted { $0.date > $1.date }.prefix(100))
    }
}

enum ModelTemperature {
    static let maximum: Float = 1.41679e32
    static let sliderMaximum: Float = 15_000

    static func isValid(_ value: Double) -> Bool {
        value.isFinite && value >= 0 && value <= Double(maximum)
    }

    static func formatted(_ value: Double) -> String {
        if value == 0 { return "0" }
        if abs(value) < 0.01 || abs(value) >= 1e6 {
            return String(format: "%.3e", value)
        }
        return String(format: "%.2f", value)
    }
}
