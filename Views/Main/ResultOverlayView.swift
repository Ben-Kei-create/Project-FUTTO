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
                Text(String(format: "%.1f K", appState.lastReachedTemp))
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
            
            // 結果を保存
            PersistenceManager.shared.saveResult(temp: appState.lastReachedTemp)
        }
    }
}

#Preview {
    ResultOverlayView()
        .environment(AppState())
}
