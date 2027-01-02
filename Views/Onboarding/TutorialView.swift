import SwiftUI

/// Onboarding choices are deliberately separate from the saved stage progression.
struct TutorialView: View {
    let onComplete: (PracticeScenario?) -> Void
    @State private var currentStep = 0

    private let steps = [
        TutorialStep(icon: "hand.tap.fill", title: "温度を操作する",
                     description: "粒子が見えている場所をタップすると設定温度が50 K上がります。−10 K、+10 Kや温度ゲージでも調整でき、一時停止で観察できます。"),
        TutorialStep(icon: "thermometer.medium", title: "変化を比べて考える",
                     description: "同じ質量のモデルで温度を変え、粒子の速さや分布を比べましょう。0 Kで止まるのは古典模型の表現で、実物には量子的なゼロ点運動が残り得ます。"),
        TutorialStep(icon: "flask.fill", title: "模型と実物を区別する",
                     description: "画面の速度は実測の分子速度ではなく、相は物質と圧力にも依存します。はじめは自由実験で予想、観察、考察を体験できます。自由実験は記録・ステージ解放に影響しません。")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("FUTTO はじめの一歩")
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 8)
                    Text("\(currentStep + 1) / \(steps.count)")
                        .font(.subheadline.monospacedDigit())
                        .accessibilityIdentifier("tutorial.progress")
                }
                .foregroundStyle(.secondary)
                ProgressView(value: Double(currentStep + 1), total: Double(steps.count))
                    .tint(.cyan)

                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: steps[currentStep].icon)
                        .font(.system(size: 54))
                        .foregroundStyle(.cyan)
                        .accessibilityHidden(true)
                    Text(steps[currentStep].title)
                        .font(.largeTitle.bold())
                        .accessibilityIdentifier("tutorial.title")
                    Text(steps[currentStep].description)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))

                if currentStep == steps.count - 1 {
                    Text("まずは温度と速さの関係（3〜5分）")
                        .font(.headline)
                    Text("300 Kと1200 Kを同じ条件で観察しよう。授業ガイドで予想から始めます。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button { onComplete(.speed) } label: {
                        Label("自由実験から試す", systemImage: "flask")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("tutorial.sample")
                    Button { onComplete(nil) } label: {
                        Text("マップへ進む").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("tutorial.map")
                } else {
                    Button { currentStep += 1 } label: {
                        Text("次へ").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("tutorial.next")
                }
                if currentStep > 0 {
                    Button { currentStep -= 1 } label: {
                        Label("戻る", systemImage: "chevron.left").frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("tutorial.back")
                }
            }
            .padding(24)
            .frame(maxWidth: 580)
            .frame(maxWidth: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled()
    }
}

private struct TutorialStep {
    let icon: String
    let title: String
    let description: String
}

#Preview {
    TutorialView { _ in }
}
