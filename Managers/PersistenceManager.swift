import Foundation
import SwiftUI

/// Preserves legacy progress keys and stores the last 100 valid experiments.
final class PersistenceManager {
    static let shared = PersistenceManager()
    private let defaults: UserDefaults
    private let recordKey = "experimentRecords.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var highestTemp: Double {
        let value = defaults.double(forKey: "highestTemp")
        return ModelTemperature.isValid(value) ? value : 0
    }

    var unlockedStageIndex: Int {
        min(max(0, defaults.integer(forKey: "unlockedStageIndex")), 99)
    }

    var records: [ExperimentRecord] {
        guard let data = defaults.data(forKey: recordKey),
              let decoded = try? JSONDecoder().decode([ExperimentRecord].self, from: data) else { return [] }
        return ExperimentRecord.sanitized(decoded)
    }

    @discardableResult
    func saveResult(_ record: ExperimentRecord, lastStageID: Int) -> Bool {
        guard record.isValid, (0..<100).contains(lastStageID),
              record.stageID <= lastStageID, record.stageID <= unlockedStageIndex,
              !records.contains(where: { $0.id == record.id }),
              let encoded = try? JSONEncoder().encode(ExperimentRecord.sanitized(records + [record])) else { return false }
        defaults.set(encoded, forKey: recordKey)
        defaults.set(max(highestTemp, record.knownMaximum), forKey: "highestTemp")
        defaults.set(min(lastStageID, max(unlockedStageIndex, record.stageID + 1)), forKey: "unlockedStageIndex")
        return true
    }

    /// Editing history must not change progression or the lifetime highest setting.
    @discardableResult
    func updateObservationNote(id: UUID, note: String?) -> Bool {
        var current = records
        guard let index = current.firstIndex(where: { $0.id == id }) else { return false }
        current[index] = current[index].replacingObservationNote(note)
        return writeHistory(current)
    }

    @discardableResult
    func deleteRecord(id: UUID) -> Bool {
        let current = records
        guard current.contains(where: { $0.id == id }) else { return false }
        return writeHistory(current.filter { $0.id != id })
    }

    private func writeHistory(_ records: [ExperimentRecord]) -> Bool {
        guard records.allSatisfy({ $0.isValid }),
              let encoded = try? JSONEncoder().encode(ExperimentRecord.sanitized(records)) else { return false }
        defaults.set(encoded, forKey: recordKey)
        return true
    }

    func resetProgress() {
        defaults.removeObject(forKey: "highestTemp")
        defaults.removeObject(forKey: "unlockedStageIndex")
        defaults.removeObject(forKey: recordKey)
    }

    func isLocked(stageIndex: Int) -> Bool {
        !(0..<100).contains(stageIndex) || stageIndex > unlockedStageIndex
    }
}
