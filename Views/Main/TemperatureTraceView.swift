import SwiftUI

struct TemperatureTraceView: View {
    let trace: TemperatureTrace

    private var maxTemperature: Double { max(1, trace.samples.map(\.kelvin).max() ?? 0) }
    private var duration: Double { trace.samples.last?.seconds ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("設定温度の推移").font(.headline)
            Text("最高表示値：" + ModelTemperature.formatted(maxTemperature) + " K")
                .font(.caption)
            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.secondary.opacity(0.1))
                    Path { path in
                        guard let first = trace.samples.first else { return }
                        var old = point(first, size: geo.size)
                        path.move(to: old)
                        for (index, sample) in trace.samples.dropFirst().enumerated() {
                            let next = point(sample, size: geo.size)
                            if trace.truncated && index == 0 {
                                // Missing setting changes: do not connect the initial sample to the recent samples.
                                path.move(to: next)
                            } else {
                                path.addLine(to: CGPoint(x: next.x, y: old.y))
                                path.addLine(to: next)
                            }
                            old = next
                        }
                    }
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                }
            }
            .frame(height: 120)
            .accessibilityLabel("設定温度の推移グラフ")
            .accessibilityValue("開始 " + ModelTemperature.formatted(trace.samples.first?.kelvin ?? 0) +
                                " K、終了 " + ModelTemperature.formatted(trace.samples.last?.kelvin ?? 0) + " K")
            Text("0 K ｜ 経過 " + String(format: "%.1f", duration) + " 秒")
                .font(.caption)
            if trace.truncated {
                Text("記録上限：開始時と最近119点を表示。途中の一部は欠けています。")
                    .font(.caption)
            }
            Text("温度の操作値を記録したものです。経過時間には一時停止中も含み、実測の加熱曲線ではありません。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func point(_ sample: TemperatureSample, size: CGSize) -> CGPoint {
        let x = duration > 0 ? sample.seconds / duration : 0
        let y = sample.kelvin / maxTemperature
        return CGPoint(x: CGFloat(x) * size.width, y: CGFloat(1 - y) * size.height)
    }
}
