import SwiftUI

struct ExperimentRecordsView: View {
    let stages: [TemperatureStage]
    let records: [ExperimentRecord]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("画面で設定した温度の記録です。物理実験の測定結果ではありません。新しい順に最大100件。")
                        .font(.caption)
                }
                if records.isEmpty {
                    ContentUnavailableView("まだ記録がありません", systemImage: "list.bullet.clipboard",
                                           description: Text("ステージで実験を終了すると記録されます。"))
                } else {
                    ForEach(records) { record in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(stages.first(where: { $0.id == record.stageID })?.name ?? "ステージ \(record.stageID + 1)")
                                .font(.headline)
                            Text(ModelTemperature.formatted(record.initialTemperature) + " → " + ModelTemperature.formatted(record.finalTemperature) + " K")
                                .font(.subheadline)
                            if let prediction = record.speedPrediction {
                                Text("予想： " + prediction.title + " ／ モデルの比較：約2倍")
                                    .font(.caption)
                            }
                            Text(record.date, format: .dateTime.year().month().day().hour().minute())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("実験記録")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完了") { dismiss() } } }
        }
    }
}
