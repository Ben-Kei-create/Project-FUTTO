import SwiftUI

struct ExperimentRecordsView: View {
    let stages: [TemperatureStage]
    let records: [ExperimentRecord]
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var firstID: UUID?
    @State private var secondID: UUID?

    private var stageNames: [Int: String] {
        Dictionary(stages.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
    }
    private var visibleRecords: [ExperimentRecord] {
        ExperimentRecord.matching(records, query: query, stageNames: stageNames)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("画面で設定した温度の記録です。物理実験の測定結果ではありません。新しい順に最大100件。")
                        .font(.caption)
                }
                if let first = records.first(where: { $0.id == firstID }),
                   let second = records.first(where: { $0.id == secondID }), first.id != second.id {
                    Section("2件の比較") {
                        comparisonCard("A", record: first)
                        comparisonCard("B", record: second)
                        Text("終了設定温度 B − A： " + ModelTemperature.formatted(second.finalTemperature - first.finalTemperature) + " K")
                            .font(.headline)
                        Text("設定温度の差を比較しています。異なるステージや粒子の動きから物質の性質を判断するものではありません。")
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
                        }
                    }
                }
            }
            .navigationTitle("実験記録")
            .searchable(text: $query, prompt: "ステージ名・番号")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完了") { dismiss() } } }
        }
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
            ForEach(record.missions ?? []) { mission in
                        Text(mission.summary).font(.caption)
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
