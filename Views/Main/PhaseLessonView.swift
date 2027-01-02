import SwiftUI

struct PhaseLessonView: View {
    @State private var arrangement = ParticleArrangement.solid
    @State private var responses: [Int: Int] = [:]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("粒子の並び方と相の変化").font(.title2.bold())
                    Text("同じ12個の粒子を描く模式図です。大きさ・距離・密度の実測値ではなく、固体・液体・気体の特徴を比較するための図です。")
                    Picker("相を選ぶ", selection: $arrangement) {
                        ForEach(ParticleArrangement.allCases) { phase in
                            Text(phase.title).tag(phase)
                        }
                    }
                    .pickerStyle(.segmented)
                    arrangementDiagram
                    Text(arrangement.explanation)
                    plasmaCard
                    VStack(alignment: .leading, spacing: 8) {
                        Text("相が変化するとき").font(.headline)
                        Text("一定圧力で純物質の固体と液体が平衡にあるとき、熱を加えて融けている間は融点付近に保たれます。相の変化に必要なエネルギーを潜熱といいます。")
                        Text("固体から気体へ直接変わる昇華や、気体から固体へ直接変わる変化もあります。")
                        Text("相は温度だけでなく、物質と圧力にも依存します。")
                        Text("プラズマは電離した粒子を含む状態で、自由電子とイオンが電磁場と相互作用します。")
                        Text("自由実験は温度を外部から直接設定する2D演出です。相転移・潜熱・電離の計算はしていません。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    Text("確認問題").font(.title3.bold())
                    ForEach(PhaseQuestion.all) { question in
                        questionCard(question)
                    }
                    if responses.count == PhaseQuestion.all.count {
                        let correct = PhaseQuestion.all.filter { item in
                            responses[item.id].map { item.isCorrect($0) } ?? false
                        }.count
                        Text("正解：\(correct) / \(PhaseQuestion.all.count)").font(.headline)
                        Button("もう一度挑戦") { responses.removeAll() }.buttonStyle(.bordered)
                    }
                    Text("回答はこの教材を開いている間だけ保持されます。ステージの解放・実験記録には影響しません。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle("相の学習")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() }.accessibilityIdentifier("phase.lesson.close") } }
        }
    }

    private var arrangementDiagram: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.secondary, lineWidth: 2)
                ForEach(arrangement.positions.indices, id: \.self) { index in
                    let point = arrangement.positions[index]
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 15, height: 15)
                        .position(x: CGFloat(point.x) * geometry.size.width,
                                  y: CGFloat(point.y) * geometry.size.height)
                }
            }
        }
        .frame(height: 150)
        .accessibilityLabel(arrangement.title + "の粒子模式図")
        .accessibilityValue(arrangement.explanation)
    }

    private var plasmaCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("プラズマ：電離した粒子").font(.headline)
                .accessibilityIdentifier("phase.plasma.heading")
            Text("原子から電子が離れると、正イオンと自由電子が生じます。電離が一部だけの場合は中性の原子も残ります。")
            GeometryReader { geometry in
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.secondary, lineWidth: 1)
                    ForEach(PlasmaSchematic.marks.indices, id: \.self) { index in
                        let mark = PlasmaSchematic.marks[index]
                        plasmaGlyph(mark.symbol)
                            .position(x: CGFloat(mark.position.x) * geometry.size.width,
                                      y: CGFloat(mark.position.y) * geometry.size.height)
                    }
                }
            }
            .frame(height: 164)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("部分的に電離した気体の模式図")
            .accessibilityValue("中性の原子4個、正イオン4個、自由電子4個。全体の正味電荷は0の例。")
            ForEach(PlasmaSymbol.allCases) { symbol in
                HStack {
                    plasmaGlyph(symbol).accessibilityHidden(true)
                    Text(symbol.title + " " + String(PlasmaSchematic.count(symbol)) + "個")
                    Spacer(minLength: 0)
                }
            }
            Text("電荷の合計：+4 − 4 = 0（電気素量を1とした例）")
                .font(.subheadline.bold())
                .accessibilityIdentifier("phase.plasma.balance")
            Text("全体としてほぼ中性でも、荷電粒子は電磁場と相互作用します。この図の数・大きさ・間隔・電離割合は例示であり、実測値ではありません。実験画面は電離や電磁場の効果を計算していません。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func plasmaGlyph(_ symbol: PlasmaSymbol) -> some View {
        let tint: Color = symbol == .ion ? .orange : symbol == .electron ? .cyan : .secondary
        return Text(symbol.glyph)
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundStyle(.primary)
            .frame(width: 26, height: 26)
            .background(tint.opacity(0.18), in: Circle())
            .overlay(Circle().strokeBorder(tint, lineWidth: 1.5))
    }

    private func questionCard(_ question: PhaseQuestion) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(question.prompt).font(.headline)
            ForEach(question.choices.indices, id: \.self) { index in
                Button {
                    if responses[question.id] == nil { responses[question.id] = index }
                } label: {
                    HStack {
                        Text(question.choices[index])
                            .multilineTextAlignment(.leading)
                        Spacer()
                        if responses[question.id] == index {
                            Image(systemName: question.isCorrect(index) ? "checkmark.circle" : "xmark.circle")
                        }
                    }.padding(10)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .disabled(responses[question.id] != nil)
                .accessibilityAddTraits(responses[question.id] == index ? .isSelected : [])
            }
            if let response = responses[question.id] {
                Text(question.isCorrect(response) ? "正解" : "正解：" + question.choices[question.answer])
                    .font(.headline)
                Text(question.explanation).font(.subheadline)
            }
        }
        .padding(.vertical, 6)
    }
}
