import Foundation

/// Temporary classroom workflow; no progress or history writes.
struct GuidedSpeedPractice {
    var prediction: SpeedPrediction?
    private(set) var low: SpeedSnapshot?
    private(set) var high: SpeedSnapshot?
    private(set) var lowPrepared = false
    private(set) var highPrepared = false
    var reflection = ""
    var question = ""

    mutating func prepareLow() {
        low = nil
        high = nil
        lowPrepared = true
        highPrepared = false
    }

    mutating func prepareHigh() {
        guard low != nil else { return }
        high = nil
        highPrepared = true
    }

    func canCapture(_ snapshot: SpeedSnapshot, highTemperature: Bool) -> Bool {
        guard prediction != nil, snapshot.count > 0, snapshot.omitted == 0,
              snapshot.average != nil, !snapshot.motionEnabled else { return false }
        if highTemperature {
            return highPrepared && low?.count == snapshot.count &&
                snapshot.temperature == SpeedLesson.highTemperature
        }
        return lowPrepared && snapshot.temperature == SpeedLesson.lowTemperature
    }

    @discardableResult
    mutating func capture(_ snapshot: SpeedSnapshot, highTemperature: Bool) -> Bool {
        guard canCapture(snapshot, highTemperature: highTemperature) else { return false }
        if highTemperature {
            high = snapshot
        } else {
            low = snapshot
            high = nil
            highPrepared = false
        }
        return true
    }

    var completed: Bool { prediction != nil && low != nil && high != nil }

    var reflectionNote: String? {
        guard completed else { return nil }
        let thought = reflection.trimmingCharacters(in: .whitespacesAndNewlines)
        let next = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !thought.isEmpty, !next.isEmpty else { return nil }
        return ExperimentRecord.normalizedNote("考察：" + String(thought.prefix(90)) +
                                               "\n次の疑問：" + String(next.prefix(90)))
    }
}
