import SwiftUI

struct ObservationDisplaySettingsView: View {
    @Binding var display: ObservationDisplay
    let universe: UniverseManager
    let allowsParticleCountChange: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("観察表示") {
                    Toggle("粒子をくっきり表示", isOn: $display.clearParticles)
                        .accessibilityIdentifier("display.clear")
                    Toggle("補助グリッド", isOn: $display.grid)
                        .accessibilityIdentifier("display.grid")
                    Text("くっきり表示はぼかしや発光を控えます。グリッドは画面上の距離を見比べる補助線で、物理的な長さの単位ではありません。温度や粒子の運動は変えません。")
                        .font(.caption)
                }
                Section("表示粒子数") {
                    if allowsParticleCountChange {
                        ForEach(ObservationParticleCount.allCases) { count in
                            Button {
                                universe.reset(particleCount: count.rawValue)
                            } label: {
                                HStack {
                                    Text(count.title)
                                    Spacer()
                                    if universe.particleCount == count.rawValue {
                                        Image(systemName: "checkmark.circle.fill")
                                    }
                                }
                            }
                            .accessibilityIdentifier("display.count." + String(count.rawValue))
                        }
                        Text("粒子数を変えると再配置と初期速度の抽選を行います。実際の物質の密度の変化を表すものではありません。")
                            .font(.caption)
                    } else {
                        Text("授業ガイドでは粒子数を100個に固定します（比較条件を保つため）。")
                            .font(.caption)
                            .accessibilityIdentifier("display.fixedCount")
                    }
                }
            }
            .navigationTitle("観察表示")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("完了") { dismiss() }.accessibilityIdentifier("display.done")
            }}
        }
    }
}
