import Foundation

/// Records describe configured model temperatures, not measurements in a laboratory.
struct ExperimentRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let stageID: Int
    let date: Date
    let initialTemperature: Double
    let finalTemperature: Double
    let speedPrediction: SpeedPrediction?
    /// Nil for records created before tracking the full experiment.
    let peakTemperature: Double?
    let observationNote: String?
    let temperatureTrace: TemperatureTrace?

    init(stageID: Int, initialTemperature: Double, finalTemperature: Double,
         id: UUID = UUID(), date: Date = Date(), speedPrediction: SpeedPrediction? = nil, peakTemperature: Double? = nil, observationNote: String? = nil, temperatureTrace: TemperatureTrace? = nil) {
        self.stageID = stageID
        self.initialTemperature = initialTemperature
        self.finalTemperature = finalTemperature
        self.id = id
        self.date = date
        self.speedPrediction = speedPrediction
        self.peakTemperature = peakTemperature
        self.observationNote = Self.normalizedNote(observationNote)
        self.temperatureTrace = temperatureTrace
    }

    var isValid: Bool {
        (0..<100).contains(stageID) &&
        ModelTemperature.isValid(initialTemperature) &&
        ModelTemperature.isValid(finalTemperature) &&
        date.timeIntervalSinceReferenceDate.isFinite &&
        validPeak && (observationNote?.count ?? 0) <= Self.noteLimit &&
        (temperatureTrace?.isValid(initial: initialTemperature, final: finalTemperature, peak: peakTemperature) ?? true)
    }

    func replacingObservationNote(_ note: String?) -> Self {
        Self(stageID: stageID, initialTemperature: initialTemperature,
             finalTemperature: finalTemperature, id: id, date: date,
             speedPrediction: speedPrediction, peakTemperature: peakTemperature,
             observationNote: note, temperatureTrace: temperatureTrace)
    }

    static let noteLimit = 200

    static func normalizedNote(_ note: String?) -> String? {
        guard let note else { return nil }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(noteLimit))
    }

    private var validPeak: Bool {
        guard let peakTemperature else { return true }
        return ModelTemperature.isValid(peakTemperature) &&
            peakTemperature >= max(initialTemperature, finalTemperature)
    }

    /// A lower bound for legacy records; new records contain the tracked peak.
    var knownMaximum: Double { peakTemperature ?? max(initialTemperature, finalTemperature) }

    static func matching(_ records: [Self], query: String, stageNames: [Int: String]) -> [Self] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return records }
        return records.filter {
            (stageNames[$0.stageID] ?? "").localizedStandardContains(term) ||
                String($0.stageID + 1).localizedStandardContains(term) ||
                ($0.observationNote ?? "").localizedStandardContains(term)
        }
    }

    static func sanitized(_ records: [Self]) -> [Self] {
        var seen = Set<UUID>()
        return Array(records.filter { $0.isValid && seen.insert($0.id).inserted }
            .sorted { $0.date > $1.date }.prefix(100))
    }
}


/// Filters refer to configured final temperatures, not material phase or measured values.
enum HistoryTemperatureFilter: String, CaseIterable, Identifiable {
    case all, below300, from300, from1000
    var id: Self { self }

    var title: String {
        switch self {
        case .all: "すべて"
        case .below300: "300 K未満"
        case .from300: "300以上・1000 K未満"
        case .from1000: "1000 K以上"
        }
    }

    func includes(_ temperature: Double) -> Bool {
        switch self {
        case .all: true
        case .below300: temperature < 300
        case .from300: temperature >= 300 && temperature < 1000
        case .from1000: temperature >= 1000
        }
    }
}

enum HistoryDateFilter: String, CaseIterable, Identifiable {
    case all, today, last7, last30
    var id: Self { self }

    var title: String {
        switch self {
        case .all: "すべて"
        case .today: "今日"
        case .last7: "過去7日間"
        case .last30: "過去30日間"
        }
    }

    /// Calendar days including today; ignore future-dated records in a dated filter.
    func includes(_ date: Date, now: Date, calendar: Calendar) -> Bool {
        let days: Int
        switch self {
        case .all: return true
        case .today: days = 1
        case .last7: days = 7
        case .last30: days = 30
        }
        guard let start = calendar.date(byAdding: .day, value: 1 - days,
                                        to: calendar.startOfDay(for: now)) else { return false }
        return date >= start && date <= now
    }
}

struct HistoryFilter {
    var temperature: HistoryTemperatureFilter = .all
    var date: HistoryDateFilter = .all

    func matching(_ records: [ExperimentRecord], query: String, stageNames: [Int: String],
                  now: Date = Date(), calendar: Calendar = .current) -> [ExperimentRecord] {
        ExperimentRecord.matching(records, query: query, stageNames: stageNames).filter {
            temperature.includes($0.finalTemperature) &&
            date.includes($0.date, now: now, calendar: calendar)
        }
    }
}

/// The next normal stage must be exactly adjacent, bundled and already unlocked.
/// No progress is granted by this lookup and practice results never qualify.
enum StageContinuation {
    static func nextID(after record: ExperimentRecord, saved: Bool, practice: Bool,
                       unlockedThrough: Int, bundledIDs: Set<Int>) -> Int? {
        guard saved, !practice, record.isValid, (0..<99).contains(record.stageID),
              bundledIDs.contains(record.stageID) else { return nil }
        let next = record.stageID + 1
        return next <= unlockedThrough && bundledIDs.contains(next) ? next : nil
    }
}

enum ModelTemperature {
    static let maximum: Float = 1.41679e32
    static let sliderMaximum: Float = 15_000

    static func isValid(_ value: Double) -> Bool {
        value.isFinite && value >= 0 && value <= Double(maximum)
    }

    static func celsius(_ kelvin: Double) -> Double { kelvin - 273.15 }

    static func formattedCelsius(_ kelvin: Double) -> String {
        let value = celsius(kelvin)
        if abs(value) < 0.005 { return "0.00" }
        return formatted(value)
    }

    static func formatted(_ value: Double) -> String {
        if value == 0 { return "0" }
        if abs(value) < 0.01 || abs(value) >= 1e6 {
            return String(format: "%.3e", value)
        }
        return String(format: "%.2f", value)
    }
}
