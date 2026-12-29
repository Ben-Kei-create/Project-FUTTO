import SwiftUI

/// 実験結果表示ビュー
/// 黒背景にポエムを表示するシュールなUI
struct ResultOverlayView: View {
    @Environment(AppState.self) private var appState
    
    // アニメーション用State
    @State private var opacity: Double = 0.0
    @State private var textOffset: CGFloat = 20
    
    var body: some View {
        ZStack {
            // 背景：完全な黒
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // 到達温度
                Text(appState.lastReachedTemp < 1e6 ? String(format: "%.1f K", appState.lastReachedTemp) : String(format: "%.3e K", appState.lastReachedTemp))
                    .font(.system(size: 60, weight: .thin, design: .serif))
                    .foregroundStyle(.white)
                
                // 区切り線
                Rectangle()
                    .fill(.white.opacity(0.5))
                    .frame(width: 50, height: 1)
                
                // ポエム
                Text(ResultData.getComment(for: appState.lastReachedTemp))
                    .font(.system(size: 18, weight: .regular, design: .serif))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .lineSpacing(8)
                
                Text("温度にちなんだ比喩表現です。実際の相・現象は物質や圧力等にも依存します。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
                
                // マップへ戻るボタン
                Button(action: {
                    appState.backToMap()
                }) {
                    Text("世界へ戻る")
                        .font(.system(size: 16, weight: .light))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(30)
                }
                .padding(.bottom, 60)
            }
            .opacity(opacity)
            .offset(y: textOffset)
        }
        .onAppear {
            // ふわっと表示
            withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
                opacity = 1.0
                textOffset = 0
            }
            
            // 保存はAppStateの実験終了時に一度だけ行う
        }
    }
}

#Preview {
    ResultOverlayView()
        .environment(AppState())
}
