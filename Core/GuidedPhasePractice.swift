import Foundation

/// A classroom exercise about the app's labels, not a material phase calculation.
struct GuidedPhasePractice {
    static let referenceTemperatures: [Float] = [260, 300, 380]
    static let referenceLabels: [PhaseState] = [.solid, .liquid, .gas]
    private(set) var prediction: Bool?
    private(set) var preparedIndex: Int?
    private(set) var observations: [PhaseState] = []
    var reflection = ""
    var question = ""

    var nextIndex: Int? {
        Self.referenceTemperatures.indices.contains(observations.count) ? observations.count : nil
    }

    mutating func predict(temperatureAlone: Bool) {
        guard prediction == nil else { return }
        prediction = temperatureAlone
    }

    mutating func prepare() {
        guard prediction != nil else { return }
        preparedIndex = nextIndex
    }

    func canCapture(temperature: Float, motionEnabled: Bool, displayedPhase: PhaseState) -> Bool {
        guard prediction != nil, let index = nextIndex, preparedIndex == index,
              !motionEnabled else { return false }
        return temperature == Self.referenceTemperatures[index] &&
               displayedPhase == Self.referenceLabels[index]
    }

    @discardableResult
    mutating func capture(temperature: Float, motionEnabled: Bool, displayedPhase: PhaseState) -> Bool {
        guard canCapture(temperature: temperature, motionEnabled: motionEnabled,
                         displayedPhase: displayedPhase) else { return false }
        observations.append(displayedPhase)
        preparedIndex = nil
        return true
    }

    var completed: Bool { prediction != nil && observations.count == Self.referenceTemperatures.count }

    var reflectionNote: String? {
        guard completed else { return nil }
        let thought = reflection.trimmingCharacters(in: .whitespacesAndNewlines)
        let next = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !thought.isEmpty, !next.isEmpty else { return nil }
        return ExperimentRecord.normalizedNote("考察：" + String(thought.prefix(90)) +
                                               "\n次の疑問：" + String(next.prefix(90)))
    }
}
