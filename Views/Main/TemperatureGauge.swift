import SwiftUI

/// 美しい細線の温度計UI
/// 温度に応じて色が変化し、相状態を表示
struct TemperatureGauge: View {
    
    @Bindable var universe: UniverseManager
    @AppStorage("showCelsius") private var showCelsius = false
    
    /// 温度調整用のドラッグ状態
    @State private var isDragging = false
    
    /// 最大表示温度
    private let maxDisplayTemp = ModelTemperature.sliderMaximum
    
    /// 温度の正規化値（0-1）
    private var normalizedTemperature: CGFloat {
        CGFloat(max(0, min(universe.temperature / maxDisplayTemp, 1.0)))
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // 温度表示
            temperatureLabel
            
            // ゲージ本体
            gaugeBar
            
            if universe.temperature > maxDisplayTemp {
                Text("ゲージ上限 15,000 K。操作すると範囲内に戻ります。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            // 相状態表示
            phaseLabel
            
            // シュール解説
            surrealDescription
            Text("2D演出モデル・水の融点／沸点は標準気圧付近の参考。物質と圧力により相は変化します。傾きは操作用、温度は外部指定です。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
        )
    }
    
    // MARK: - Subviews
    
    /// 温度ラベル
    private var temperatureLabel: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(formattedTemperature)
                .font(.system(size: 36, weight: .ultraLight, design: .monospaced))
                .minimumScaleFactor(0.45)
                .lineLimit(1)
                .foregroundStyle(temperatureColor)
            
            Text(showCelsius ? "°C" : "K")
                .font(.system(size: 18, weight: .light))
                .foregroundStyle(.secondary)
            Button(showCelsius ? "Kで表示" : "°Cで表示") { showCelsius.toggle() }
                .buttonStyle(.bordered)
                .font(.caption)
        }
        .contentTransition(.numericText())
        .animation(.spring(duration: 0.3), value: universe.temperature)
    }
    
    /// ゲージバー
    private var gaugeBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // 背景
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 8)
                
                // 温度バー
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: gradientColors,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geometry.size.width * normalizedTemperature, height: 8)
                
                // インジケーター
                Circle()
                    .fill(temperatureColor)
                    .frame(width: 16, height: 16)
                    .shadow(color: temperatureColor.opacity(0.5), radius: 4)
                    .offset(x: geometry.size.width * normalizedTemperature - 8)
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        isDragging = true
                        guard geometry.size.width > 0 else { return }
                        let ratio = max(0, min(1, value.location.x / geometry.size.width))
                        universe.setTemperature(Float(ratio) * maxDisplayTemp)
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
        }
        .frame(height: 28)
        .accessibilityLabel("設定温度")
        .accessibilityValue(ModelTemperature.formatted(Double(universe.temperature)) + " K")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: universe.heat(by: 10)
            case .decrement: universe.cool(by: 10)
            @unknown default: break
            }
        }
    }
    
    /// 相状態ラベル
    private var phaseLabel: some View {
        HStack {
            Text(universe.currentPhase.rawValue)
                .font(.headline)
                .foregroundStyle(phaseColor)
            
            Spacer()
            
            // 粒子の平均速度
            Text("画面の平均速度 \(String(format: "%.1f", universe.averageSpeed)) pt/s")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    /// シュールな解説文
    private var surrealDescription: some View {
        Text(universe.currentPhase.surrealDescription)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
    }
    
    // MARK: - Computed Properties
    
    /// フォーマットされた温度文字列
    private var formattedTemperature: String {
        showCelsius ? ModelTemperature.formattedCelsius(Double(universe.temperature)) : ModelTemperature.formatted(Double(universe.temperature))
    }
    
    /// 温度に応じた色
    private var temperatureColor: Color {
        let phase = universe.currentPhase
        return Color(
            red: Double(phase.color.red),
            green: Double(phase.color.green),
            blue: Double(phase.color.blue)
        )
    }
    
    /// 相状態の色
    private var phaseColor: Color {
        temperatureColor
    }
    
    /// グラデーションカラー
    private var gradientColors: [Color] {
        [
            Color(red: 0.3, green: 0.3, blue: 0.5),  // 絶対零度（青紫）
            Color(red: 0.4, green: 0.6, blue: 0.9),  // 固体（青）
            Color(red: 0.2, green: 0.7, blue: 0.9),  // 液体（シアン）
            Color(red: 0.9, green: 0.7, blue: 0.3),  // 気体（オレンジ）
            Color(red: 1.0, green: 0.3, blue: 0.6),  // プラズマ（ピンク）
        ]
    }
}

// MARK: - Quick Control Buttons

/// 温度クイックコントロールボタン
struct TemperatureQuickControls: View {
    @Bindable var universe: UniverseManager
    
    var body: some View {
        HStack(spacing: 12) {
            quickButton(label: "0K", temperature: 0, icon: "snowflake")
            quickButton(label: "273.15K", temperature: 273.15, icon: "drop.fill")
            quickButton(label: "373.15K", temperature: 373.15, icon: "cloud.fill")
            quickButton(label: "10000K", temperature: 10000, icon: "sun.max.fill")
        }
    }
    
    private func quickButton(label: String, temperature: Float, icon: String) -> some View {
        Button {
            withAnimation(.spring(duration: 0.5)) {
                universe.setTemperature(temperature)
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(label)
                    .font(.caption2)
            }
            .frame(minWidth: 60)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(universe.temperature == temperature ? Color.accentColor.opacity(0.3) : Color.gray.opacity(0.2))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack {
        Spacer()
        TemperatureGauge(universe: UniverseManager(
            particleCount: 50,
            bounds: CGSize(width: 400, height: 600),
            temperature: 300
        ))
        TemperatureQuickControls(universe: UniverseManager(
            particleCount: 50,
            bounds: CGSize(width: 400, height: 600),
            temperature: 300
        ))
    }
    .padding()
    .background(Color.black)
}
