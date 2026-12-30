import Foundation

/// Elapsed time and configured model temperature, not a sensor measurement.
struct TemperatureSample: Codable, Equatable {
    let seconds: Double
    let kelvin: Double
}

struct TemperatureTrace: Codable, Equatable {
    static let limit = 120
    private(set) var samples: [TemperatureSample]
    private(set) var truncated = false

    init(initialTemperature: Double) {
        samples = [.init(seconds: 0, kelvin: initialTemperature)]
    }

    mutating func append(seconds: Double, kelvin: Double) {
        guard seconds.isFinite, seconds >= 0, ModelTemperature.isValid(kelvin),
              let last = samples.last, seconds >= last.seconds else { return }
        let sample = TemperatureSample(seconds: seconds, kelvin: kelvin)
        if sample == last { return }
        if samples.count >= Self.limit {
            // Preserve initial and newest settings. Do not infer omitted intermediate data.
            samples.remove(at: 1)
            truncated = true
        }
        samples.append(sample)
    }

    func isValid(initial: Double, final: Double, peak: Double?) -> Bool {
        guard !samples.isEmpty, samples.count <= Self.limit,
              samples.first?.seconds == 0, samples.first?.kelvin == initial,
              samples.last?.kelvin == final else { return false }
        var previous = 0.0
        for sample in samples {
            guard sample.seconds.isFinite, sample.seconds >= previous,
                  ModelTemperature.isValid(sample.kelvin),
                  peak.map({ sample.kelvin <= $0 }) ?? true else { return false }
            previous = sample.seconds
        }
        return true
    }
}
