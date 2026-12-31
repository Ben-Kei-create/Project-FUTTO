import Foundation

/// Two finite screen-speed observations under the same model settings.
struct GuidedDistributionPractice {
    static let temperature: Float = 300
    private(set) var predictsIdenticalSpeeds: Bool?
    private(set) var preparedIndex: Int?
    private(set) var observations: [SpeedSnapshot] = []
    var reflection = ""
    var question = ""

    var nextIndex: Int? { observations.count < 2 ? observations.count : nil }

    mutating func predict(identical: Bool) {
        guard predictsIdenticalSpeeds == nil else { return }
        predictsIdenticalSpeeds = identical
    }

    mutating func prepare() {
        guard predictsIdenticalSpeeds != nil else { return }
        preparedIndex = nextIndex
    }

    func canCapture(_ snapshot: SpeedSnapshot) -> Bool {
        guard predictsIdenticalSpeeds != nil, let nextIndex, preparedIndex == nextIndex,
              snapshot.temperature == Self.temperature, !snapshot.motionEnabled,
              snapshot.count > 0, snapshot.omitted == 0, snapshot.average != nil,
              !observations.contains(where: { $0.id == snapshot.id }) else { return false }
        return observations.first.map { $0.count == snapshot.count } ?? true
    }

    @discardableResult
    mutating func capture(_ snapshot: SpeedSnapshot) -> Bool {
        guard canCapture(snapshot) else { return false }
        observations.append(snapshot)
        preparedIndex = nil
        return true
    }

    var completed: Bool { predictsIdenticalSpeeds != nil && observations.count == 2 }

    var reflectionNote: String? {
        guard completed else { return nil }
        let thought = reflection.trimmingCharacters(in: .whitespacesAndNewlines)
        let next = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !thought.isEmpty, !next.isEmpty else { return nil }
        return ExperimentRecord.normalizedNote("考察：" + String(thought.prefix(90)) +
                                               "\n次の疑問：" + String(next.prefix(90)))
    }
}
