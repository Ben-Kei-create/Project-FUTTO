import SwiftUI

struct PracticeScenarioView: View {
    let select: (PracticeScenario) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("ステージの解放に関係なく試せます。目安は各3〜5分。練習結果は一時表示のみで、進捗や実験記録には保存されません。")
                        .font(.subheadline)
                }
                ForEach(PracticeScenario.allCases) { scenario in
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(scenario.title).font(.headline)
                            Text("開始温度：" + ModelTemperature.formatted(Double(scenario.startingTemperature)) + " K")
                                .font(.caption)
                            Text(scenario.instruction)
                            Text(scenario.limitation).font(.caption).foregroundStyle(.secondary)
                            Button("この練習を始める") {
                                select(scenario)
                                dismiss()
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("practice.start." + scenario.rawValue)
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle("自由実験")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
        }
    }
}
