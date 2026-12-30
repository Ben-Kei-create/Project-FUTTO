import SwiftUI

struct SpeedDistributionView: View {
    let current: SpeedSnapshot
    let previous: SpeedSnapshot?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("すべての粒子が同じ速さではない")
                        .font(.title2.bold())
                    Text("粒子の画面上の速さ（pt/s）を5区間に分け、各区間の粒子の割合を示します。幅は粒子数ではなく割合（0〜100%）です。")
                    snapshotCard("今回の観察", snapshot: current)
                    if let previous {
                        snapshotCard("前回の観察", snapshot: previous)
                    } else {
                        Text("温度や傾き条件を変えてもう一度開くと、同じ実験中の前回の観察と比較できます。")
                            .font(.subheadline)
                    }
                    Text("設定温度から求める目標速度と、ある瞬間の実際の画面速度は異なり得ます。衝突・傾き操作・乱数の影響を含む2D演出モデルであり、実物の速度分布の測定ではありません。傾きを切っても、それまでの粒子速度は残ります。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("速度分布")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } } }
        }
    }

    private func snapshotCard(_ title: String, snapshot: SpeedSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            Text("設定温度：" + ModelTemperature.formatted(Double(snapshot.temperature)) + " K")
            Text("傾き操作：" + (snapshot.motionEnabled ? "ON" : "OFF"))
            Text("対象：\(snapshot.count)粒子、除外：\(snapshot.omitted)粒子")
            if let average = snapshot.average {
                Text("画面の平均速度：" + String(format: "%.2f", average) + " pt/s")
            } else {
                Text("平均速度：対象なし")
            }
            Text("目標速度の目安：" + String(format: "%.2f", snapshot.target) + " pt/s")
                .font(.subheadline)
            ForEach(SpeedSnapshot.labels.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 4) {
                    Text(SpeedSnapshot.labels[index] + " pt/s：\(snapshot.bins[index])粒子（" +
                         String(format: "%.0f", snapshot.fraction(in: index) * 100) + "%）")
                        .font(.caption)
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.15))
                            Capsule().fill(Color.accentColor)
                                .frame(width: geometry.size.width * CGFloat(snapshot.fraction(in: index)))
                        }
                    }
                    .frame(height: 10)
                    .accessibilityHidden(true)
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}
