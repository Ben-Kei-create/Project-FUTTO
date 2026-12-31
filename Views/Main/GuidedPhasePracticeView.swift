import SwiftUI

struct GuidedPhasePracticeView: View {
    @Binding var guide: GuidedPhasePractice
    let universe: UniverseManager
    let applyReflection: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("3〜5分の授業実験").font(.title2.bold())
                        .accessibilityIdentifier("guide.phase")
                    Text("純水の標準気圧付近を参考に、融点より低い・融点と沸点の間・沸点より高い設定温度の画面演出を比べます。")
                    if guide.prediction == nil {
                        Text("① 予想：温度だけで、どんな物質の相も決められる？")
                            .font(.headline)
                        Button("決められる") { guide.predict(temperatureAlone: true) }.buttonStyle(.bordered)
                        Button("物質や圧力の条件も必要") { guide.predict(temperatureAlone: false) }.buttonStyle(.bordered)
                    } else if let index = guide.nextIndex {
                        Text("② 観察 \(index + 1) / 3").font(.headline)
                        let reference = GuidedPhasePractice.referenceTemperatures[index]
                        Text("設定： " + ModelTemperature.formatted(Double(reference)) + " K")
                            .font(.title3.bold())
                        Text("現在：" + ModelTemperature.formatted(Double(universe.temperature)) + " K、傾き " +
                             (universe.motionEnabled ? "ON" : "OFF"))
                        Button("この条件をセットして観察") {
                            universe.setMotionEnabled(false)
                            universe.setTemperature(reference)
                            guide.prepare()
                            dismiss()
                        }.buttonStyle(.borderedProminent)
                        Button("観察した画面の表示ラベルを記録") {
                            guide.capture(temperature: universe.temperature, motionEnabled: universe.motionEnabled,
                                          displayedPhase: universe.currentPhase)
                        }
                        .buttonStyle(.bordered)
                        .disabled(!guide.canCapture(temperature: universe.temperature, motionEnabled: universe.motionEnabled,
                                                    displayedPhase: universe.currentPhase))
                        Text("条件をセットし、実験画面の動きと相にちなんだラベルを観察したら、授業ガイドを再び開いて記録してください。")
                            .font(.caption)
                    } else {
                        Text("③ 比較と考察").font(.headline)
                        ForEach(guide.observations.indices, id: \.self) { index in
                            HStack {
                                Text(ModelTemperature.formatted(Double(GuidedPhasePractice.referenceTemperatures[index])) + " K")
                                Spacer()
                                Text(guide.observations[index].rawValue).fontWeight(.semibold)
                            }
                            .padding(10)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                        }
                        Text(guide.prediction == false ? "予想のとおり、条件が必要です。" : "温度だけではすべての物質の相は決まりません。")
                            .font(.headline)
                        Text("約1気圧の純水を参考にした場合、融点は約273.15 K、沸点は約373.15 Kです。境界では平衡で相が共存し得ます。この画面は水の相変化・潜熱を計算せず、温度に対応する演出ラベルだけを切り替えています。")
                        Text("実際の相は物質・圧力に依存します。粒子の位置・動き・色だけで実物の相を判断できません。")
                            .font(.subheadline)
                        TextField("表示と実物の相はどう違う？", text: $guide.reflection, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: guide.reflection) { _, value in
                                if value.count > 90 { guide.reflection = String(value.prefix(90)) }
                            }
                        TextField("圧力や別の物質について次に調べたい疑問は？", text: $guide.question, axis: .vertical)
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
                    if guide.prediction != nil {
                        Button("最初からやり直す") { guide = GuidedPhasePractice() }.buttonStyle(.bordered)
                    }
                    Text("自由実験なので履歴・進捗には保存されません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("相変化の授業ガイド")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("guide.close") } }
        }
    }
}
