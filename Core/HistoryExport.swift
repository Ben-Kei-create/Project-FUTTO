import Foundation

enum HistoryExportFormat: String, CaseIterable, Identifiable {
    case csv, json
    var id: Self { self }

    var title: String {
        switch self {
        case .csv: "CSV（表計算用）"
        case .json: "JSON（記録の全項目）"
        }
    }
}

struct HistoryExportEnvelope: Codable, Equatable {
    let schemaVersion: Int
    let recordKind: String
    let temperatureUnit: String
    let dateEncoding: String
    let stageNames: [String: String]
    let records: [ExperimentRecord]
}

/// Exports a bounded snapshot without mutating progress or writing to storage.
enum HistoryExport {
    enum ExportError: Error { case invalidSnapshot }

    static let recordKind = "configured_model_not_measurement"

    static func data(_ records: [ExperimentRecord], stageNames: [Int: String],
                     format: HistoryExportFormat) throws -> Data {
        guard !records.isEmpty, records.count <= 100,
              records.allSatisfy(\.isValid),
              Set(records.map(\.id)).count == records.count else { throw ExportError.invalidSnapshot }
        switch format {
        case .json:
            let names = Dictionary(records.compactMap { record in
                stageNames[record.stageID].map { (String(record.stageID), $0) }
            }, uniquingKeysWith: { first, _ in first })
            let envelope = HistoryExportEnvelope(schemaVersion: 1, recordKind: recordKind, temperatureUnit: "K",
                dateEncoding: "secondsSince2001-01-01T00:00:00Z", stageNames: names, records: records)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            // Default reference-date encoding preserves existing Date precision.
            return try encoder.encode(envelope)
        case .csv:
            let header = ["record_kind", "record_id", "stage_id", "stage_number", "stage_name",
                          "date_utc", "initial_configured_K", "final_configured_K", "peak_configured_K",
                          "speed_prediction", "observation_note", "trace_sample_count", "trace_truncated"]
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            let rows: [[String]] = records.map { record in
                let peak = record.peakTemperature.map { String($0) } ?? ""
                let traceCount = record.temperatureTrace.map { String($0.samples.count) } ?? ""
                let truncated = record.temperatureTrace.map { String($0.truncated) } ?? ""
                return [recordKind, record.id.uuidString, String(record.stageID), String(record.stageID + 1),
                        safeSpreadsheetText(stageNames[record.stageID] ?? ""), formatter.string(from: record.date),
                        String(record.initialTemperature), String(record.finalTemperature),
                        peak, record.speedPrediction?.rawValue ?? "", safeSpreadsheetText(record.observationNote ?? ""),
                        traceCount, truncated]
            }
            let csv = ([header] + rows).map { $0.map(quoted).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
            return Data(csv.utf8)
        }
    }

    /// CSV quotes delimiters/newlines; a leading apostrophe prevents spreadsheet formula execution.
    /// JSON retains the original, unmodified note.
    private static func safeSpreadsheetText(_ value: String) -> String {
        let candidate = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let unsafePrefix = candidate.first.map { "=+-@".contains($0) } ?? false
        let controlPrefix = value.first.map { $0 == "\t" || $0 == "\r" || $0 == "\n" } ?? false
        return unsafePrefix || controlPrefix ? "'" + value : value
    }

    private static func quoted(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
