import Foundation
import SwiftUI

/// Preserves legacy progress keys and stores the last 100 valid experiments.
final class PersistenceManager {
    static let shared: PersistenceManager = {
        #if DEBUG
        // A fresh, UUID-scoped simulator fixture; never change the app's usual history.
        if let raw = ProcessInfo.processInfo.environment["FUTTO_UI_HISTORY_FIXTURE"],
           let id = UUID(uuidString: raw) {
            let suite = "FUTTOUITests.history." + id.uuidString
            guard let defaults = UserDefaults(suiteName: suite) else {
                preconditionFailure("Cannot create isolated UI test storage")
            }
            let store = PersistenceManager(defaults: defaults)
            if !defaults.bool(forKey: "fixtureInitialized") {
                let first = ExperimentRecord(stageID: 0, initialTemperature: 0, finalTemperature: 300,
                    id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
                    date: Date(timeIntervalSince1970: 1_700_000_000), observationNote: "Fixture older")
                let second = ExperimentRecord(stageID: 1, initialTemperature: 0.0001, finalTemperature: 1200,
                    id: UUID(uuidString: "10000000-0000-0000-0000-000000000002")!,
                    date: Date(timeIntervalSince1970: 1_700_000_100), observationNote: "Fixture newer")
                precondition(store.saveResult(first, lastStageID: 99))
                precondition(store.saveResult(second, lastStageID: 99))
                defaults.set(true, forKey: "fixtureInitialized")
            }
            return store
        }
        #endif
        return PersistenceManager()
    }()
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
