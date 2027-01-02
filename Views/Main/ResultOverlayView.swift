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
            
            ScrollView {
            VStack(spacing: 20) {
                Spacer()
                
                if appState.activePractice != nil {
                    Text("自由実験の結果（保存されません）")
                        .accessibilityIdentifier("result.practiceBanner")
                        .font(.headline)
                        .padding(.horizontal)
                } else if appState.hasSavedNormalResult, let record = appState.lastRecord {
                    VStack(spacing: 6) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill").accessibilityHidden(true)
                            Text("実験記録を保存しました")
                                .accessibilityIdentifier("result.saved")
                        }
                        .font(.headline)
                        Text("ステージ \(record.stageID + 1) の実験を終了しました。設定温度の高さや確認問題の正誤は解放条件ではありません。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal)
                }
                // 到達温度
                Text(ModelTemperature.formatted(appState.lastReachedTemp) + " K")
                    .font(.system(size: 60, weight: .thin, design: .serif))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .padding(.horizontal)

                if let record = appState.lastRecord {
                    Text("設定温度： " + ModelTemperature.formatted(record.initialTemperature) + " → " + ModelTemperature.formatted(record.finalTemperature) + " K")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    if let peak = record.peakTemperature {
                        Text("最高設定温度： " + ModelTemperature.formatted(peak) + " K")
                            .font(.caption)
                    }
                    if let trace = record.temperatureTrace {
                        TemperatureTraceView(trace: trace).padding(.horizontal)
                    }
                    if let note = record.observationNote {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("観察メモ").font(.headline)
                            Text(note).font(.body)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                    }
                    if let prediction = record.speedPrediction {
                        Text("予想： " + prediction.title + " ／ モデルの比較：約2倍")
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                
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
                
                if let next = appState.nextStageAfterResult {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("次の実験").font(.headline)
                        Text(next.name).font(.title3.bold())
                            .accessibilityIdentifier("result.nextStageName")
                        Text("開始設定温度：" + ModelTemperature.formatted(Double(next.temperature)) + " K")
                            .font(.caption)
                        Text("次のステージは解放済みです。設定温度と粒子の見え方の違いを観察しましょう。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button("次のステージへ") { appState.startNextStage() }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("result.nextStage")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal)
                } else if appState.hasSavedNormalResult, appState.lastRecord?.stageID == 99 {
                    Text("最後のステージの実験を終了しました。")
                        .font(.headline)
                }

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
                .accessibilityIdentifier("result.back")
                .padding(.bottom, 60)
            }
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
