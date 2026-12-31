import Foundation
import Observation
import simd

/// 宇宙（シミュレーション空間）の統合管理クラス
/// 全粒子の状態と温度を一元管理し、物理シミュレーションを駆動
@Observable
final class UniverseManager {
    
    // MARK: - Properties
    
    /// 全粒子の配列
    var particles: [ParticleState]
    
    /// 現在の温度(ケルビン)
    private(set) var temperature: Float {
        didSet {
            // 温度変更時に粒子の速度を更新
            if temperature != oldValue {
                adjustVelocitiesToTemperature()
                
                guard isRunning else { return }
                // 環境音を更新
                AudioEngine.shared.updateAmbient(temperature: temperature)
                
                // 沸騰音の制御
                if temperature >= 373.15 && oldValue < 373.15 {
                    AudioEngine.shared.startBoiling()
                } else if temperature < 373.15 && oldValue >= 373.15 {
                    AudioEngine.shared.stopBoiling()
                }
            }
        }
    }
    
    /// Maximum configured model temperature since this experiment started.
    private(set) var peakTemperature: Float

    /// シミュレーション空間のサイズ
    var bounds: SIMD2<Float>
    
    /// 現在の相状態
    var currentPhase: PhaseState {
        PhysicsEngine.detectPhase(temperature: temperature)
    }
    
    /// 粒子数
    var particleCount: Int { particles.count }
    
    /// 全粒子の平均速度
    var averageSpeed: Float {
        guard !particles.isEmpty else { return 0 }
        let totalSpeed = particles.reduce(Float(0)) { $0 + $1.speed }
        return totalSpeed / Float(particles.count)
    }
    
    /// 全粒子の運動エネルギーの合計
    var totalKineticEnergy: Float {
        particles.reduce(Float(0)) { $0 + $1.kineticEnergy }
    }
    
    // MARK: - Private Properties
    
    private var lastUpdateTime: TimeInterval = 0
    private var isRunning = false
    private(set) var motionEnabled = true
    private let experimentStart = ProcessInfo.processInfo.systemUptime
    private var temperatureTrace: TemperatureTrace
    
    /// ハプティックフィードバックエンジン
    let hapticEngine = HapticEngine()
    
    /// モーション管理（重力制御）
    let motionManager = MotionManager()
    
    // MARK: - Initialization
    
    /// 初期化
    /// - Parameters:
    ///   - particleCount: 粒子数
    ///   - bounds: シミュレーション空間のサイズ
    ///   - temperature: 初期温度（ケルビン）
    init(particleCount: Int = 100, bounds: CGSize, temperature: Float = 300) {
        self.bounds = SIMD2(Float(bounds.width), Float(bounds.height))
        let initialTemperature = temperature.isFinite ? min(max(temperature, 0), ModelTemperature.maximum) : 0
        self.temperature = initialTemperature
        self.peakTemperature = initialTemperature
        self.temperatureTrace = TemperatureTrace(initialTemperature: Double(initialTemperature))
        self.particles = []
        
        // 粒子を初期配置
        setupParticles(count: particleCount)
    }
    
    // MARK: - Setup
    
    /// 粒子を格子状に配置
    private func setupParticles(count: Int) {
        particles = []
        
        guard count > 0 else { return }
        let count = min(count, 200)
        let cols = max(1, Int(sqrt(Float(count))))
        let rows = (count + cols - 1) / cols
        
        let spacing = SIMD2(
            bounds.x / Float(cols + 1),
            bounds.y / Float(rows + 1)
        )
        
        let radius: Float = min(spacing.x, spacing.y) * 0.3
        
        for i in 0..<count {
            let col = i % cols
            let row = i / cols
            
            let position = SIMD2(
                spacing.x * Float(col + 1),
                spacing.y * Float(row + 1)
            )
            
            // 温度に基づくランダムな速度
            let velocity = PhysicsEngine.randomVelocity(
                forTemperature: temperature
            )
            
            let particle = ParticleState(
                position: position,
                velocity: velocity,
                radius: radius
            )
            
            particles.append(particle)
        }
    }
    
    // MARK: - Update Loop
    
    /// フレーム更新
    /// - Parameter currentTime: 現在時刻
    func update(currentTime: TimeInterval) {
        guard isRunning, currentTime.isFinite else { return }
        // 初回呼び出し時の初期化
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        
        // デルタタイム計算（最大値で制限してスパイク防止）
        let deltaTime = max(0, min(currentTime - lastUpdateTime, 1.0 / 30.0))
        lastUpdateTime = currentTime
        
        // 絶対零度なら動かさない
        guard temperature > 0.5, deltaTime > 0, bounds.x.isFinite, bounds.y.isFinite, bounds.x > 0, bounds.y > 0 else { return }
        
        let dt = Float(deltaTime)
        
        // 1. 重力加速度を適用（相状態に応じた影響度）
        let gravity: SIMD2<Float> = motionEnabled ? motionManager.gravityAcceleration(for: currentPhase) : .zero
        for i in particles.indices {
            particles[i].velocity += gravity * dt
        }
        
        // 2. 位置更新（速度積分）
        for i in particles.indices {
            particles[i].position += particles[i].velocity * dt
        }
        
        // 3. 壁との衝突判定
        for i in particles.indices {
            let didCollide = PhysicsEngine.handleWallCollision(
                particle: &particles[i],
                bounds: bounds,
                currentTime: currentTime
            )
            
            if didCollide {
                // 壁衝突時は「びっくり」状態に
                particles[i].emotionState = .surprised
                
                // ハプティックフィードバック
                hapticEngine.playWallCollision(
                    velocity: particles[i].speed,
                    phase: currentPhase
                )
            }
        }
        
        // 3. 粒子同士の衝突判定（O(n²)、将来的には空間分割で最適化）
        // NOTE: Swiftのinout aliasing制約を回避するため一時変数を使用
        for i in 0..<particles.count {
            for j in (i + 1)..<particles.count {
                // 一時変数にコピー
                var p1 = particles[i]
                var p2 = particles[j]
                
                let didCollide = PhysicsEngine.handleParticleCollision(
                    &p1,
                    &p2,
                    currentTime: currentTime
                )
                
                // 書き戻し
                particles[i] = p1
                particles[j] = p2
                
                if didCollide {
                    particles[i].emotionState = .surprised
                    particles[j].emotionState = .surprised
                    
                    // ハプティックフィードバック（速度の大きい方を使用）
                    let maxSpeed = max(p1.speed, p2.speed)
                    hapticEngine.playParticleCollision(
                        for: currentPhase,
                        velocity: maxSpeed
                    )
                }
            }
        }
        
        // Pair separation may push a particle beyond a wall. Recontain it in
        // this frame without replaying collision sounds for the correction.
        for i in particles.indices {
            _ = PhysicsEngine.handleWallCollision(particle: &particles[i], bounds: bounds,
                                                   currentTime: currentTime, playsSound: false)
        }

        // 4. 感情状態のリセット（衝突から一定時間後）
        for i in particles.indices {
            if currentTime - particles[i].lastCollisionTime > 0.2 {
                particles[i].emotionState = emotionForTemperature(temperature)
            }
        }
    }
    
    // MARK: - Temperature Control
    
    /// 温度変更時に全粒子の速度を調整
    private func adjustVelocitiesToTemperature() {
        let currentAvgSpeed = averageSpeed
        let targetAvgSpeed = PhysicsEngine.averageSpeed(forTemperature: temperature)
        
        guard currentAvgSpeed > 0.001 else {
            // 停止状態からの再起動
            for i in particles.indices {
                particles[i].velocity = PhysicsEngine.randomVelocity(
                    forTemperature: temperature
                )
            }
            return
        }
        
        // 速度をスケーリング
        let scale = targetAvgSpeed / currentAvgSpeed
        for i in particles.indices {
            particles[i].velocity *= scale
        }
    }
    
    /// 加熱（タップ時に呼び出し）
    func heat(by delta: Float) {
        setTemperature(temperature + delta)
    }
    
    /// 冷却
    func cool(by delta: Float) {
        setTemperature(temperature - delta)
    }
    
    /// 温度を直接設定
    func setTemperature(_ newTemperature: Float) {
        guard newTemperature.isFinite else { return }
        let bounded = min(max(0, newTemperature), ModelTemperature.maximum)
        guard bounded != temperature else { return }
        temperature = bounded
        peakTemperature = max(peakTemperature, temperature)
        temperatureTrace.append(seconds: ProcessInfo.processInfo.systemUptime - experimentStart, kelvin: Double(temperature))
    }
    
    func completedTemperatureTrace() -> TemperatureTrace {
        var copy = temperatureTrace
        copy.append(seconds: ProcessInfo.processInfo.systemUptime - experimentStart, kelvin: Double(temperature))
        return copy
    }

    /// Disables only additional tilt acceleration, not the existing velocities.
    func setMotionEnabled(_ enabled: Bool) {
        guard motionEnabled != enabled else { return }
        motionEnabled = enabled
        if enabled && isRunning { motionManager.start() } else { motionManager.stop() }
    }

    func speedSnapshot() -> SpeedSnapshot {
        SpeedSnapshot(temperature: temperature, motionEnabled: motionEnabled, speeds: particles.map(\.speed))
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        lastUpdateTime = 0
        if motionEnabled { motionManager.start() }
        hapticEngine.start()
        AudioEngine.shared.updateAmbient(temperature: temperature)
        if temperature >= 373.15 { AudioEngine.shared.startBoiling() }
    }

    func stop() {
        isRunning = false
        lastUpdateTime = 0
        motionManager.stop()
        hapticEngine.stop()
        AudioEngine.shared.stopAllSounds()
    }

    // MARK: - Helpers
    
    /// 温度に応じた基本感情を返す
    private func emotionForTemperature(_ temp: Float) -> EmotionState {
        switch temp {
        case ..<50: return .neutral
        case 50..<500: return .neutral
        case 500..<5000: return .excited
        default: return .panicked
        }
    }
    
    /// リセット
    func reset(particleCount: Int? = nil) {
        let count = particleCount ?? self.particleCount
        setupParticles(count: count)
    }
}
