import SwiftUI

struct GuidedSpeedPracticeView: View {
    @Binding var guide: GuidedSpeedPractice
    let universe: UniverseManager
    let applyReflection: (SpeedPrediction, String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("3〜5分の授業実験").font(.title2.bold())
                        .accessibilityIdentifier("guide.speed")
                    Text("同じ質量・同じ粒子数で、傾きをOFFにして300 Kと1200 Kを比較します。")
                    if guide.prediction == nil {
                        Text("① 予想：目標速度は何倍？").font(.headline)
                        ForEach(SpeedPrediction.allCases) { option in
                            Button(option.title) { guide.prediction = option }
                                .buttonStyle(.bordered)
                                .accessibilityIdentifier("speed.predict." + option.rawValue)
                        }
                    } else if guide.low == nil {
                        Text("② 300 Kを観察する").font(.headline)
                        conditionsCard
                        Button("300 Kの条件をセットして観察") {
                            universe.setMotionEnabled(false)
                            universe.setTemperature(SpeedLesson.lowTemperature)
                            universe.reset()
                            guide.prepareLow()
                            dismiss()
                        }.buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("speed.prepare.low")
                        Button("現在の300 Kの速さを記録") {
                            guide.capture(universe.speedSnapshot(), highTemperature: false)
                        }
                        .buttonStyle(.bordered)
                        .disabled(!guide.canCapture(universe.speedSnapshot(), highTemperature: false))
                        .accessibilityIdentifier("speed.capture.low")
                        Text("条件をセットして実験画面で動きを観察し、授業ガイドをもう一度開いて記録しましょう。")
                            .font(.caption)
                    } else if guide.high == nil {
                        Text("③ 1200 Kを観察する").font(.headline)
                        conditionsCard
                        Button("1200 Kの条件をセットして観察") {
                            universe.setMotionEnabled(false)
                            universe.setTemperature(SpeedLesson.highTemperature)
                            guide.prepareHigh()
                            dismiss()
                        }.buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("speed.prepare.high")
                        Button("現在の1200 Kの速さを記録") {
                            guide.capture(universe.speedSnapshot(), highTemperature: true)
                        }
                        .buttonStyle(.bordered)
                        .disabled(!guide.canCapture(universe.speedSnapshot(), highTemperature: true))
                        .accessibilityIdentifier("speed.capture.high")
                        Text("粒子数・傾き・設定温度が条件と一致すると記録できます。")
                            .font(.caption)
                    } else if let low = guide.low, let high = guide.high, let prediction = guide.prediction {
                        Text("④ 結果と考察").font(.headline)
                            .accessibilityIdentifier("speed.comparison")
                        observationCard(low)
                        observationCard(high)
                        Text("あなたの予想：" + prediction.title)
                        Text(prediction.explanation).font(.headline)
                        Text(SpeedLesson.explanation)
                        Text("瞬間の画面平均は目標と同じとは限りません。分布にはばらつきがあり、模型の観察は実物の分子速度の測定ではありません。")
                            .font(.subheadline)
                        TextField("比べて何が分かった？", text: $guide.reflection, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: guide.reflection) { _, value in
                                if value.count > 90 { guide.reflection = String(value.prefix(90)) }
                            }
                        TextField("次にどんな条件・疑問を調べたい？", text: $guide.question, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: guide.question) { _, value in
                                if value.count > 90 { guide.question = String(value.prefix(90)) }
                            }
                        Button("考察と次の疑問を結果メモへ反映") {
                            if let note = guide.reflectionNote {
                                applyReflection(prediction, note)
                                dismiss()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(guide.reflectionNote == nil)
                    }
                    if guide.prediction != nil {
                        Button("最初からやり直す") { guide = GuidedSpeedPractice() }
                            .buttonStyle(.bordered)
                    }
                    Text("自由実験なので履歴・進捗には保存されません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("授業ガイド")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("guide.close") } }
        }
    }

    private var conditionsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("現在の設定：" + ModelTemperature.formatted(Double(universe.temperature)) + " K")
            Text("傾き：" + (universe.motionEnabled ? "ON" : "OFF"))
            Text("粒子数：\(universe.particleCount)")
        }
        .font(.subheadline)
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private func observationCard(_ snapshot: SpeedSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(ModelTemperature.formatted(Double(snapshot.temperature)) + " K").font(.headline)
            Text("目標速度：" + String(format: "%.2f", snapshot.target) + " pt/s")
            if let average = snapshot.average {
                Text("瞬間の画面平均：" + String(format: "%.2f", average) + " pt/s")
            }
            Text("粒子数：\(snapshot.count)、傾きOFF")
            Text("速さの分布（0–<10、10–<20、20–<40、40–<80、80以上 pt/s）：")
                .font(.caption)
            Text(snapshot.bins.map(String.init).joined(separator: " / ") + " 粒子")
                .font(.caption.monospacedDigit())
        }
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }
}
