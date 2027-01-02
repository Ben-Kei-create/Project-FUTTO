import SwiftUI
import UniformTypeIdentifiers

struct ExperimentRecordsView: View {
    let stages: [TemperatureStage]
    @Environment(AppState.self) private var appState
    private var records: [ExperimentRecord] { appState.records }
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var filter = HistoryFilter()
    @State private var filterPicker: FilterPicker?

    private enum FilterPicker: String, Identifiable {
        case temperature, date
        var id: Self { self }
        var title: String {
            switch self {
            case .temperature: "終了設定温度"
            case .date: "日時"
            }
        }
    }
    @State private var firstID: UUID?
    @State private var secondID: UUID?
    @State private var traceRecord: ExperimentRecord?
    @State private var editRecord: ExperimentRecord?
    @State private var pendingDelete: ExperimentRecord?
    @State private var showDeleteConfirmation = false
    @State private var showError = false
    @State private var showExportOptions = false
    @State private var exportRecords: [ExperimentRecord] = []
    @State private var exportFormat: HistoryExportFormat = .csv
    @State private var exportDocument: HistoryExportDocument?
    @State private var showFileExporter = false
    @State private var showExportError = false

    private var stageNames: [Int: String] {
        Dictionary(stages.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
    }
    private var visibleRecords: [ExperimentRecord] {
        filter.matching(records, query: query, stageNames: stageNames)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("画面で設定した温度の記録です。物理実験の測定結果ではありません。新しい順に最大100件。")
                        .font(.caption)
                }
                Section("表示する記録") {
                    filterRow(.temperature, value: filter.temperature.title)
                    filterRow(.date, value: filter.date.title)
                    HStack {
                        Text("\(visibleRecords.count) / \(records.count)件")
                            .accessibilityIdentifier("history.filter.count")
                        Spacer()
                        if filter.temperature != .all || filter.date != .all || !query.isEmpty {
                            Button("絞り込み解除") { filter = HistoryFilter(); query = "" }
                                .accessibilityIdentifier("history.filter.clear")
                        }
                    }
                    .font(.caption)
                }
                if let first = records.first(where: { $0.id == firstID }),
                   let second = records.first(where: { $0.id == secondID }), first.id != second.id {
                    Section("2件の比較") {
                        comparisonCard("A", record: first)
                        comparisonCard("B", record: second)
                        Text("終了設定温度 B − A： " + ModelTemperature.formatted(second.finalTemperature - first.finalTemperature) + " K")
                            .font(.headline)
                        Text("設定温度の差を比較しています。絞り込み中も選択済みの記録は保持します。異なるステージや粒子の動きから物質の性質を判断するものではありません。")
                            .font(.caption)
                    }
                }
                if visibleRecords.isEmpty {
                    ContentUnavailableView(records.isEmpty ? "まだ記録がありません" : "一致する記録がありません",
                                           systemImage: "list.bullet.clipboard")
                } else {
                    Section("比較する記録を2件選択") {
                        ForEach(visibleRecords) { record in
                            Button {
                                select(record.id)
                            } label: {
                                HStack(alignment: .top) {
                                    Image(systemName: isSelected(record.id) ? "checkmark.circle.fill" : "circle")
                                    comparisonCard(selectionLabel(record.id), record: record)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected(record.id) ? .isSelected : [])
                            .accessibilityIdentifier("history.select." + record.id.uuidString)
                            HStack {
                                Button("メモを編集", systemImage: "square.and.pencil") { editRecord = record }
                                    .buttonStyle(.bordered)
                                    .accessibilityIdentifier("history.edit." + record.id.uuidString)
                                Spacer()
                                Button(role: .destructive) {
                                    pendingDelete = record
                                    showDeleteConfirmation = true
                                } label: {
                                    Label("記録を削除", systemImage: "trash")
                                }
                                .buttonStyle(.bordered)
                                .accessibilityIdentifier("history.delete." + record.id.uuidString)
                            }
                            .font(.caption)
                            if record.temperatureTrace != nil {
                                Button("設定温度の推移を見る") { traceRecord = record }
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
            .navigationTitle("実験記録")
            .sheet(isPresented: $showExportOptions, onDismiss: {
                if exportDocument != nil { showFileExporter = true }
                else { exportRecords = [] }
            }) {
                NavigationStack {
                    List {
                        Section {
                            Text("表示中の \(exportRecords.count) 件を書き出します。絞り込みを解除すると全記録を対象にできます。")
                                .accessibilityIdentifier("history.export.count")
                            Text("設定温度の記録であり実測値ではありません。観察メモや日時も含みます。保存先を自分で選んでください。")
                                .font(.caption)
                        }
                        Section("形式") {
                            ForEach(HistoryExportFormat.allCases) { format in
                                Button(format.title) { prepareExport(format) }
                                    .accessibilityIdentifier("history.export." + format.rawValue)
                            }
                            Text("CSVは一覧項目（軌跡は点数・欠けの有無のみ）、JSONは軌跡・メモの原文を含みます。CSVでは表計算の数式と解釈されないよう一部文字列の先頭にアポストロフィを付けます。")
                                .font(.caption)
                        }
                    }
                    .navigationTitle("記録を書き出す")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("キャンセル") { showExportOptions = false }
                                .accessibilityIdentifier("history.export.cancel")
                        }
                    }
                }
            }
            .fileExporter(isPresented: $showFileExporter, document: exportDocument,
                          contentType: exportFormat.contentType, defaultFilename: "FUTTO-experiments") { result in
                exportDocument = nil
                exportRecords = []
                if case .failure(let error) = result, !((error as NSError).domain == NSCocoaErrorDomain && (error as NSError).code == NSUserCancelledError) {
                    showExportError = true
                }
            }
            .alert("記録を書き出せませんでした", isPresented: $showExportError) {
                Button("閉じる", role: .cancel) {}
            }
            .sheet(item: $filterPicker) { picker in
                NavigationStack {
                    List {
                        switch picker {
                        case .temperature:
                            ForEach(HistoryTemperatureFilter.allCases) { option in
                                filterOption(title: option.title, id: "history.filter.temperature." + option.rawValue,
                                             selected: option == filter.temperature) {
                                    filter.temperature = option
                                }
                            }
                        case .date:
                            ForEach(HistoryDateFilter.allCases) { option in
                                filterOption(title: option.title, id: "history.filter.date." + option.rawValue,
                                             selected: option == filter.date) {
                                    filter.date = option
                                }
                            }
                        }
                    }
                    .navigationTitle(picker.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("キャンセル") { filterPicker = nil }
                                .accessibilityIdentifier("history.filter.cancel")
                        }
                    }
                }
            }
            .sheet(item: $traceRecord) { record in
                if let trace = record.temperatureTrace {
                    NavigationStack {
                        ScrollView { TemperatureTraceView(trace: trace).padding() }
                            .navigationTitle("設定温度の推移")
                            .toolbar { ToolbarItem(placement: .confirmationAction) {
                                Button("閉じる") { traceRecord = nil }
                            }}
                    }
                }
            }
            .sheet(item: $editRecord) { record in
                HistoryNoteEditor(note: record.observationNote ?? "") { updated in
                    appState.editRecordNote(id: record.id, note: updated)
                }
            }
            .alert("この記録を削除しますか？", isPresented: $showDeleteConfirmation, presenting: pendingDelete) { record in
                Button("キャンセル", role: .cancel) { pendingDelete = nil }
                Button("削除", role: .destructive) {
                    if appState.deleteRecord(id: record.id) {
                        if firstID == record.id { firstID = secondID; secondID = nil }
                        if secondID == record.id { secondID = nil }
                    } else { showError = true }
                    pendingDelete = nil
                }
            } message: { _ in
                Text("メモと設定温度の推移を含む、この履歴1件だけを削除します。進捗や過去の最高設定温度は変わりません。取り消しはできません。")
            }
            .alert("記録を変更できませんでした", isPresented: $showError) {
                Button("閉じる", role: .cancel) {}
            }
            .searchable(text: $query, prompt: "ステージ名・番号・メモ")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        exportDocument = nil
                        exportRecords = visibleRecords
                        showExportOptions = true
                    } label: {
                        Label("書き出す", systemImage: "square.and.arrow.up")
                    }
                    .disabled(visibleRecords.isEmpty)
                    .accessibilityIdentifier("history.export")
                }
                ToolbarItem(placement: .confirmationAction) { Button("完了") { dismiss() } }
            }
        }
    }

    private func prepareExport(_ format: HistoryExportFormat) {
        do {
            let data = try HistoryExport.data(exportRecords, stageNames: stageNames, format: format)
            exportFormat = format
            exportDocument = HistoryExportDocument(data: data)
            showExportOptions = false
        } catch {
            exportDocument = nil
            showExportOptions = false
            showExportError = true
        }
    }

    private func filterRow(_ picker: FilterPicker, value: String) -> some View {
        Button {
            filterPicker = picker
        } label: {
            HStack {
                Text(picker.title)
                Spacer()
                Text(value)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(picker.title)
        .accessibilityValue(value)
        .accessibilityIdentifier("history.filter." + picker.rawValue)
    }

    private func filterOption(title: String, id: String, selected: Bool,
                              action: @escaping () -> Void) -> some View {
        Button {
            action()
            filterPicker = nil
        } label: {
            HStack {
                Text(title)
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func isSelected(_ id: UUID) -> Bool { firstID == id || secondID == id }
    private func selectionLabel(_ id: UUID) -> String { firstID == id ? "A" : secondID == id ? "B" : "" }

    private func select(_ id: UUID) {
        if firstID == id { firstID = secondID; secondID = nil }
        else if secondID == id { secondID = nil }
        else if firstID == nil { firstID = id }
        else if secondID == nil { secondID = id }
        else { firstID = secondID; secondID = id }
    }

    private func comparisonCard(_ label: String, record: ExperimentRecord) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text((label.isEmpty ? "" : label + "： ") + (stageNames[record.stageID] ?? "ステージ \(record.stageID + 1)"))
                .font(.headline)
            Text("開始 → 終了：" + ModelTemperature.formatted(record.initialTemperature) + " → " + ModelTemperature.formatted(record.finalTemperature) + " K")
                .font(.subheadline)
            if let peak = record.peakTemperature {
                Text("最高設定温度：" + ModelTemperature.formatted(peak) + " K")
                    .font(.caption)
            } else {
                Text("最高設定温度：未記録（旧形式）").font(.caption)
            }
            if let note = record.observationNote {
                Text("観察メモ：" + note)
                    .font(.caption)
            }
            if let prediction = record.speedPrediction {
                Text("予想：" + prediction.title + " ／ モデルの比較：約2倍")
                    .font(.caption)
            }
            Text(record.date, format: .dateTime.year().month().day().hour().minute())
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
