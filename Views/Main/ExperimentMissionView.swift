import SwiftUI

struct ExperimentMissionView: View {
    @Binding var completed: [MissionResult]
    let applyTemperature: (Float) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var mission: ExperimentMission?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("小さな発見を、積み重ねる。")
                        .font(.title2.bold())
                    Text("温度だけを変更し、予想→比較の順に確かめる任意のミッションです。正誤で進捗は減りません。")
                        .font(.subheadline)
                    ForEach(ExperimentMission.allCases) { item in
                        Button {
                            mission = item
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(item.title).font(.headline)
                                    Text(item.task).font(.caption)
                                }
                                Spacer()
                                Image(systemName: completed.contains(where: { $0.mission == item }) ? "checkmark.circle.fill" : "chevron.right")
                                    .accessibilityLabel(completed.contains(where: { $0.mission == item }) ? "今回比較済み" : "未比較")
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain)
                    }
                    Text("今回の比較記録 \(completed.count) / \(ExperimentMission.allCases.count)")
                        .font(.caption)
                }.padding()
            }
            .navigationTitle("実験ミッション")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
            .sheet(item: $mission) { item in
                MissionTrialView(mission: item, onFinish: { result in
                    completed.removeAll { $0.mission == result.mission }
                    completed.append(result)
                }, onApply: { temp in
                    applyTemperature(temp)
                    mission = nil
                    dismiss()
                })
            }
        }
    }
}

private struct MissionTrialView: View {
    let mission: ExperimentMission
    let onFinish: (MissionResult) -> Void
    let onApply: (Float) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var temperature: Float?
    @State private var prediction: Bool?
    @State private var result: MissionResult?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let result {
                        Text("03  観察と比較").font(.title2.bold())
                        conditionCard("A", mission.baseline)
                        conditionCard("B", result.temperature)
                        Text("予想： " + mission.answer(result.predictedChange)).font(.headline)
                        Text("比較： " + mission.answer(result.observedChange)).font(.title3.bold())
                        Text(result.correct ? "予想と一致しました。" : "発見！ 予想と違った点を確かめましょう。")
                        Text(mission.explanation).font(.subheadline)
                        Button("Bの温度を自由実験に反映") { onApply(result.temperature) }
                            .buttonStyle(.borderedProminent)
                        Button("もう一度試す") {
                            self.result = nil
                            temperature = nil
                            prediction = nil
                        }.buttonStyle(.bordered)
                    } else {
                        Text("01  条件を選ぶ").font(.title2.bold())
                        Text(mission.task)
                        Text("A: \(Int(mission.baseline)) K").font(.headline)
                        ForEach(mission.choices, id: \.self) { value in
                            Button {
                                temperature = value
                                prediction = nil
                            } label: {
                                choiceRow("B: \(Int(value)) K", selected: temperature == value)
                            }.buttonStyle(.plain)
                            .accessibilityAddTraits(temperature == value ? .isSelected : [])
                        }
                        if temperature != nil {
                            Text("02  予想する").font(.title2.bold())
                            Text(mission.question)
                            ForEach([false, true], id: \.self) { value in
                                Button { prediction = value } label: {
                                    choiceRow(mission.answer(value), selected: prediction == value)
                                }.buttonStyle(.plain)
                                .accessibilityAddTraits(prediction == value ? .isSelected : [])
                            }
                            Button("比較結果を確認") {
                                guard let temperature, let prediction else { return }
                                let value = MissionResult(mission: mission, temperature: temperature, predictedChange: prediction)
                                result = value
                                onFinish(value)
                            }.buttonStyle(.borderedProminent)
                                .disabled(prediction == nil)
                        }
                    }
                    Text("画面の設定値・演出の比較であり、物質の測定結果ではありません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle(mission.title)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("戻る") { dismiss() } } }
        }
    }

    private func choiceRow(_ text: String, selected: Bool) -> some View {
        HStack {
            Image(systemName: selected ? "largecircle.fill.circle" : "circle")
            Text(text)
            Spacer()
        }
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func conditionCard(_ label: String, _ temperature: Float) -> some View {
        let speed = PhysicsEngine.averageSpeed(forTemperature: temperature)
        let phase = PhysicsEngine.detectPhase(temperature: temperature)
        let color = phase.color
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(label)  /  \(Int(temperature)) K").font(.headline)
            Label(phase.rawValue, systemImage: "circle.fill")
                .foregroundStyle(Color(red: Double(color.red), green: Double(color.green), blue: Double(color.blue)))
            Text("画面の目標速度： " + String(format: "%.2f", speed) + " pt/s")
                .font(.caption.monospacedDigit())
            GeometryReader { geo in
                Capsule().fill(Color.accentColor)
                    .frame(width: geo.size.width * CGFloat(speed / PhysicsEngine.averageSpeed(forTemperature: 30_000)))
            }.frame(height: 10)
                .accessibilityHidden(true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
