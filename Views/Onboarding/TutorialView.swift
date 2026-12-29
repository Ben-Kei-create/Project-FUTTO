import SwiftUI

/// 初回起動時のチュートリアルビュー
struct TutorialView: View {
    @Binding var isPresented: Bool
    @State private var animatingFinger = false
    @State private var currentStep = 0
    
    let steps = [
        TutorialStep(
            icon: "hand.tap.fill",
            title: "画面をタップして加熱せよ",
            description: "画面をタップすると、模型で指定した温度が上がります。"
        ),
        TutorialStep(
            icon: "thermometer.medium",
            title: "温度を観察しよう",
            description: "温度に応じて粒子の表示速度を調節します。実測速度ではありません。"
        ),
        TutorialStep(
            icon: "drop.fill",
            title: "相転移を体験",
            description: "物質の状態をイメージした演出です。実際の相は物質と圧力にも依存します。"
        )
    ]
    
    var body: some View {
        ZStack {
            // 半透明の背景
            Color.black.opacity(0.85)
                .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // アイコン
                Image(systemName: steps[currentStep].icon)
                    .font(.system(size: 80))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .cyan, .orange, .red],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(animatingFinger ? 1.2 : 1.0)
                    .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: animatingFinger)
                
                // タイトル
                Text(steps[currentStep].title)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // 説明文
                Text(steps[currentStep].description)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                Spacer()
                
                // ページインジケーター
                HStack(spacing: 8) {
                    ForEach(0..<steps.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentStep ? Color.white : Color.white.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.bottom, 20)
                
                // ボタン
                if currentStep < steps.count - 1 {
                    Button(action: {
                        withAnimation {
                            currentStep += 1
                        }
                    }) {
                        Text("次へ")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(15)
                            .padding(.horizontal, 40)
                    }
                } else {
                    Button(action: {
                        isPresented = false
                        UserDefaults.standard.set(true, forKey: "hasSeenTutorial")
                    }) {
                        Text("始める")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.orange, .red],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(15)
                            .padding(.horizontal, 40)
                    }
                }
                
                Spacer()
            }
        }
        .onAppear {
            animatingFinger = true
        }
    }
}

/// チュートリアルステップ
struct TutorialStep {
    let icon: String
    let title: String
    let description: String
}

#Preview {
    TutorialView(isPresented: .constant(true))
}
