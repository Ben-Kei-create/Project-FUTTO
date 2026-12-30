import Foundation

/// A snapshot of screen-space particles. These values are not physical measurements.
struct SpeedSnapshot: Equatable, Identifiable {
    let id: UUID
    let temperature: Float
    let motionEnabled: Bool
    let count: Int
    let omitted: Int
    let average: Double?
    let target: Float
    let bins: [Int]

    static let labels = ["0–<10", "10–<20", "20–<40", "40–<80", "80以上"]

    init(temperature: Float, motionEnabled: Bool, speeds: [Float], id: UUID = UUID()) {
        self.id = id
        self.temperature = temperature
        self.motionEnabled = motionEnabled
        let valid = speeds.filter { $0.isFinite && $0 >= 0 }
        count = valid.count
        omitted = speeds.count - valid.count
        average = valid.isEmpty ? nil : valid.reduce(0.0) { $0 + Double($1) } / Double(valid.count)
        target = PhysicsEngine.averageSpeed(forTemperature: temperature)
        var histogram = Array(repeating: 0, count: Self.labels.count)
        for speed in valid {
            let index: Int
            switch speed {
            case ..<10: index = 0
            case ..<20: index = 1
            case ..<40: index = 2
            case ..<80: index = 3
            default: index = 4
            }
            histogram[index] += 1
        }
        bins = histogram
    }

    func fraction(in index: Int) -> Double {
        guard bins.indices.contains(index), count > 0 else { return 0 }
        return Double(bins[index]) / Double(count)
    }
}
