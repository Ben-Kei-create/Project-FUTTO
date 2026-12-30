import SwiftUI

struct SpeedLessonView: View {
    @Binding var completedPrediction: SpeedPrediction?
    let applyTemperature: (Float) -> Void
    @State private var selected: SpeedPrediction?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("温度を4倍にすると？").font(.title2.bold())
                    Text("粒子の質量を変えず、設定温度だけを300 Kから1200 Kに上げます。速度の目安はどうなると思いますか？")
                    if let prediction = completedPrediction {
                        Text("あなたの予想： " + prediction.title).font(.headline)
                        Text("モデルの比較").font(.headline)
                        comparisonRow("300 K", speed: SpeedLesson.lowSpeed)
                        comparisonRow("1200 K", speed: SpeedLesson.highSpeed)
                        Text("速度の比： " + String(format: "%.2f", SpeedLesson.ratio) + "倍")
                            .font(.title3.bold())
                        Text(prediction.explanation).font(.headline)
                        Text(SpeedLesson.explanation).font(.subheadline)
                        Text("自由実験の動きも見比べましょう。").font(.subheadline)
                        HStack {
                            Button("300 Kを試す") { applyTemperature(SpeedLesson.lowTemperature); dismiss() }
                            Button("1200 Kを試す") { applyTemperature(SpeedLesson.highTemperature); dismiss() }
                        }
                        .buttonStyle(.borderedProminent)
                        Button("もう一度予想する") {
                            completedPrediction = nil
                            selected = nil
                        }.buttonStyle(.bordered)
                    } else {
                        Text("予想を選ぶ").font(.headline)
                        ForEach(SpeedPrediction.allCases) { option in
                            Button {
                                selected = option
                            } label: {
                                HStack {
                                    Image(systemName: selected == option ? "largecircle.fill.circle" : "circle")
                                    Text(option.title)
                                    Spacer()
                                }
                                .padding(12)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selected == option ? .isSelected : [])
                        }
                        Button("比較結果を確認") { completedPrediction = selected }
                            .buttonStyle(.borderedProminent)
                            .disabled(selected == nil)
                    }
                }.padding()
            }
            .navigationTitle("予想と観察")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
        }
    }

    private func comparisonRow(_ label: String, speed: Float) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label + "： " + String(format: "%.2f", speed) + " pt/s")
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.accentColor)
                    .frame(width: geo.size.width * CGFloat(speed / SpeedLesson.highSpeed))
            }
            .frame(height: 10)
            .accessibilityHidden(true)
        }
    }
}
