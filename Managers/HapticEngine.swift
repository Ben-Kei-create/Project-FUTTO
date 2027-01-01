import CoreHaptics
import Foundation

/// CoreHapticsによる触覚フィードバックエンジン
/// 相状態ごとに異なる振動波形で「温度を指で感じる」体験を提供
final class HapticEngine {
    
    // MARK: - Properties
    
    /// CoreHaptics エンジン
    private var engine: CHHapticEngine?
    private var feedbackLimiter = FeedbackRateLimiter(minimumInterval: 0.5)
    
    /// エンジンが使用可能か
    var isAvailable: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }
    
    // MARK: - Initialization
    
    init() {}

    func start() {
        guard HapticPreference.enabled() else { stop(); return }
        if let engine {
            try? engine.start()
        } else {
            prepareHaptics()
        }
    }
    
    // MARK: - Setup
    
    /// CoreHapticsの初期化
    private func prepareHaptics() {
        guard isAvailable else {
            print("⚠️ Haptics not supported on this device")
            return
        }
        
        do {
            engine = try CHHapticEngine()
            try engine?.start()
            
            // バックグラウンド復帰時の自動再起動設定
            engine?.resetHandler = { [weak self] in
                guard HapticPreference.enabled() else { return }
                print("🔄 Haptic engine reset")
                do {
                    try self?.engine?.start()
                } catch {
                    print("❌ Failed to restart engine: \(error)")
                }
            }
            
            // 停止時のハンドラ
            engine?.stoppedHandler = { reason in
                print("⏸️ Haptic engine stopped: \(reason)")
            }
            
            print("✅ Haptic engine initialized")
        } catch {
            print("❌ Failed to initialize haptic engine: \(error)")
        }
    }
    
    // MARK: - Haptic Patterns by Phase
    
    /// 固体衝突時の触覚（カツッ - 硬質な短パルス）
    /// 非弾性的で機械的な印象
    func playSolidCollision(intensity: Float = 0.8) {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9) // 鋭い
                ],
                relativeTime: 0
            )
        ]
        playPattern(events: events)
    }
    
    /// 液体衝突時の触覚（ヌルッ - 緩やかな波形）
    /// 粘性を感じさせる滑らかな減衰
    func playLiquidCollision(intensity: Float = 0.5) {
        let events = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3) // 丸い
                ],
                relativeTime: 0,
                duration: 0.15 // 長めの持続
            )
        ]
        playPattern(events: events)
    }
    
    /// 気体衝突時の触覚（パシッ - 鋭いインパクト）
    /// 高速衝突の瞬発性を表現
    func playGasCollision(intensity: Float = 1.0) {
        let events = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0) // 最大鋭度
                ],
                relativeTime: 0
            ),
            // 小さな余韻
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity * 0.3),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                ],
                relativeTime: 0.05
            )
        ]
        playPattern(events: events)
    }
    
    /// プラズマ発光時の触覚（ジリジリ - 不規則な電撃パターン）
    /// 電離状態の不安定さを表現
    func playPlasmaEffect() {
        var events: [CHHapticEvent] = []
        
        // 0.3秒間にランダムな短パルスを連打
        for i in 0..<6 {
            let time = TimeInterval(i) * 0.05 + Double.random(in: 0...0.02)
            let intensity = Float.random(in: 0.4...0.9)
            
            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
                    ],
                    relativeTime: time
                )
            )
        }
        
        playPattern(events: events)
    }
    
    /// タップ加熱時の温度上昇フィードバック（ジュワーッ）
    /// 温度が上がる感覚を持続的な振動で表現
    func playHeatFeedback(temperature: Float) {
        // 温度に応じた強度（300K基準で正規化）
        guard temperature.isFinite, temperature >= 0 else { return }
        let normalizedTemp = min(temperature / 300.0, 3.0)
        let intensity = min(Float(0.3 + normalizedTemp * 0.3), 1.0)
        let duration = 0.2 + Double(normalizedTemp) * 0.1
        
        let events = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0,
                duration: duration
            )
        ]
        
        playPattern(events: events)
    }
    
    /// 壁衝突時の触覚（ドンッ - 境界への衝突）
    func playWallCollision(velocity: Float, phase: PhaseState) {
        // 速度に応じた強度
        let intensity = min(velocity / 100.0, 1.0)
        
        switch phase {
        case .absoluteZero:
            // 絶対零度では振動なし
            break
        case .solid:
            playSolidCollision(intensity: intensity * 0.6)
        case .liquid:
            playLiquidCollision(intensity: intensity * 0.5)
        case .gas:
            playGasCollision(intensity: intensity * 0.8)
        case .plasma:
            // プラズマは壁衝突でもプラズマらしく
            playPlasmaEffect()
        }
    }
    
    // MARK: - Pattern Playback
    
    /// ハプティックパターンを再生
    private func playPattern(events: [CHHapticEvent]) {
        guard HapticPreference.enabled(), isAvailable, let engine = engine,
              feedbackLimiter.allow(at: ProcessInfo.processInfo.systemUptime) else { return }
        
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("❌ Failed to play haptic pattern: \(error)")
        }
    }
    
    // MARK: - Lifecycle
    
    /// エンジンを停止
    func stop() {
        // ResetHandler is non-optional. Disable restarts before stopping.
        engine?.resetHandler = {}
        engine?.stop()
        engine = nil
        feedbackLimiter.reset()
    }
    
    deinit {
        stop()
    }
}

// MARK: - Convenience Methods

extension HapticEngine {
    /// 相状態に基づいた粒子衝突フィードバック
    func playParticleCollision(for phase: PhaseState, velocity: Float = 0) {
        let intensity = min(0.3 + velocity / 200.0, 1.0)
        
        switch phase {
        case .absoluteZero:
            break // 衝突なし
        case .solid:
            playSolidCollision(intensity: intensity)
        case .liquid:
            playLiquidCollision(intensity: intensity)
        case .gas:
            playGasCollision(intensity: intensity)
        case .plasma:
            playPlasmaEffect()
        }
    }
}
