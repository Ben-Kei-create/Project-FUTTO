import SwiftUI

/// 設定画面
struct SettingsView: View {
    var onTutorialRequested: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var soundEnabled = AudioEngine.shared.isEnabled
    @State private var showResetAlert = false
    @AppStorage(HapticPreference.key) private var hapticsEnabled = true
    
    var body: some View {
        NavigationStack {
            List {
                // 音声設定
                Section("音声") {
                    Toggle("効果音", isOn: $soundEnabled)
                        .onChange(of: soundEnabled) { _, newValue in
                            AudioEngine.shared.isEnabled = newValue
                            UserDefaults.standard.set(newValue, forKey: "soundEnabled")
                        }
                    
                    HStack {
                        Text("音量")
                        Spacer()
                        Text("\(Int(AudioEngine.shared.volume * 100))%")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("触覚") {
                    Toggle("粒子の振動演出", isOn: $hapticsEnabled)
                        .accessibilityIdentifier("settings.haptics")
                    Text("振動は状態や衝突を示す演出で、温度・分子の実測ではありません。授業中など必要ない場合はOFFにできます。効果音とは別の設定です。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // データ管理
                Section("データ") {
                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("進捗をリセット")
                        }
                    }
                    
                    Button {
                        onTutorialRequested()
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "questionmark.circle")
                            Text("チュートリアルを再表示")
                        }
                    }
                    .accessibilityIdentifier("settings.tutorial")
                }
                
                // アプリ情報
                Section("情報") {
                    HStack {
                        Text("バージョン")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("ステージ数")
                        Spacer()
                        Text("100")
                            .foregroundColor(.secondary)
                    }
                }
                
                // クレジット
                Section("クレジット") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("FUTTO - 分子の旅")
                            .font(.headline)
                        Text("温度と分子運動を学ぶ物理シミュレーション")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        dismiss()
                    }
                }
            }
            .alert("進捗をリセット", isPresented: $showResetAlert) {
                Button("キャンセル", role: .cancel) {}
                Button("リセット", role: .destructive) {
                    PersistenceManager.shared.resetProgress()
                }
            } message: {
                Text("全てのステージの進捗と実験記録が削除されます。この操作は取り消せません。")
            }
        }
    }
}

#Preview {
    SettingsView()
}
