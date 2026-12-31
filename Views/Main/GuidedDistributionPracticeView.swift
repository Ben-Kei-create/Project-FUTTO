import SwiftUI

struct GuidedDistributionPracticeView: View {
    @Binding var guide: GuidedDistributionPractice
    let universe: UniverseManager
    let applyReflection: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("3〜5分の授業実験").font(.title2.bold())
                        .accessibilityIdentifier("guide.distribution")
                    Text("温度・粒子の質量と数・傾きの条件を変えず、粒子を再配置して2回観察します。")
                    if guide.predictsIdenticalSpeeds == nil {
                        Text("① 予想：300 Kならすべての粒子の速さは同じ？").font(.headline)
                        Button("すべて同じ速さ") { guide.predict(identical: true) }.buttonStyle(.bordered)
                        Button("速さにはばらつきがある") { guide.predict(identical: false) }.buttonStyle(.bordered)
                    } else if let index = guide.nextIndex {
                        Text("② 観察 \(index + 1) / 2").font(.headline)
                        Text("設定：300 K・傾きOFF。粒子を再配置し、初期速度を乱数で作り直します。")
                        Text("現在：" + ModelTemperature.formatted(Double(universe.temperature)) + " K、傾き " + (universe.motionEnabled ? "ON" : "OFF"))
                        Button("同じ条件で粒子を再配置して観察") {
                            universe.setMotionEnabled(false)
                            universe.setTemperature(GuidedDistributionPractice.temperature)
                            universe.reset()
                            guide.prepare()
                            dismiss()
                        }.buttonStyle(.borderedProminent)
                        Button("現在の画面速度を記録") {
                            guide.capture(universe.speedSnapshot())
                        }
                        .buttonStyle(.bordered)
                        .disabled(!guide.canCapture(universe.speedSnapshot()))
                        Text("実験画面で動きの違いを観察し、ガイドを再度開いて記録します。")
                            .font(.caption)
                    } else {
                        Text("③ 同じ条件の2回を比較").font(.headline)
                        ForEach(Array(guide.observations.enumerated()), id: \.offset) { index, snapshot in
                            distributionCard(index: index, snapshot: snapshot)
                        }
                        Text(guide.predictsIdenticalSpeeds == false ? "予想のとおり、粒子の速さには分布があります。" : "同じ温度でも個々の粒子が同じ速さとは限りません。")
                            .font(.headline)
                        Text("目標速度は同じでも、乱数や衝突により瞬間の分布と平均は変わり得ます。2回の結果が似ていても矛盾しません。区間ごとの粒子数だけで個々の正確な速度は分かりません。")
                        Text("これは画面上の模型の速度です。実際の物質の分子速度分布を測定したわけではありません。")
                            .font(.subheadline)
                        TextField("同じ温度でも何が違った？", text: $guide.reflection, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: guide.reflection) { _, value in
                                if value.count > 90 { guide.reflection = String(value.prefix(90)) }
                            }
                        TextField("粒子数や観察回数について次の疑問は？", text: $guide.question, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: guide.question) { _, value in
                                if value.count > 90 { guide.question = String(value.prefix(90)) }
                            }
                        Button("考察と次の疑問を結果メモへ反映") {
                            if let note = guide.reflectionNote {
                                applyReflection(note)
                                dismiss()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(guide.reflectionNote == nil)
                    }
                    if guide.predictsIdenticalSpeeds != nil {
                        Button("最初からやり直す") { guide = GuidedDistributionPractice() }
                            .buttonStyle(.bordered)
                    }
                    Text("自由実験なので履歴・進捗には保存されません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("速度分布の授業ガイド")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("guide.close") } }
        }
    }

    private func distributionCard(index: Int, snapshot: SpeedSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("観察 \(index + 1)").font(.headline)
            Text("300 K、\(snapshot.count)粒子、傾きOFF")
            Text("目標速度：" + String(format: "%.2f", snapshot.target) + " pt/s")
            if let average = snapshot.average {
                Text("瞬間の画面平均：" + String(format: "%.2f", average) + " pt/s")
            }
            ForEach(SpeedSnapshot.labels.indices, id: \.self) { bin in
                VStack(alignment: .leading, spacing: 4) {
                    Text(SpeedSnapshot.labels[bin] + " pt/s：\(snapshot.bins[bin])粒子")
                        .font(.caption)
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.15))
                            Capsule().fill(Color.accentColor)
                                .frame(width: geometry.size.width * CGFloat(snapshot.fraction(in: bin)))
                        }
                    }
                    .frame(height: 9)
                    .accessibilityHidden(true)
                }
            }
        }
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }
}
