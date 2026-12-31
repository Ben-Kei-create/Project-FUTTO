import Foundation
import simd

/// 物理エンジン - 弾性衝突と運動の計算を担当
/// 壁および粒子同士の完全弾性衝突アルゴリズムを実装
final class PhysicsEngine {
    
    // MARK: - Constants
    
    /// シミュレーション用の温度スケーリング係数
    /// 300K（常温）で適度な速度になるよう調整
    static let temperatureScale: Float = 0.5
    
    // MARK: - Wall Collision (壁との衝突)
    
    /// 壁との衝突を処理
    /// - Parameters:
    ///   - particle: 処理対象の粒子
    ///   - bounds: 境界のサイズ
    /// - Returns: 衝突後の粒子状態
    static func handleWallCollision(
        particle: inout ParticleState,
        bounds: SIMD2<Float>,
        currentTime: TimeInterval,
        playsSound: Bool = true
    ) -> Bool {
        guard particle.radius.isFinite, particle.radius >= 0,
              bounds.x.isFinite, bounds.y.isFinite, bounds.x > 0, bounds.y > 0,
              particle.position.x.isFinite, particle.position.y.isFinite,
              particle.velocity.x.isFinite, particle.velocity.y.isFinite else { return false }

        // Clamp the center into the available screen region first. Only a velocity
        // pointing out of the container is a wall impact. A resize or positional
        // correction alone must not create a new impact.
        func contain(_ position: Float, _ velocity: Float, length: Float) -> (Float, Float, Bool) {
            let radius = particle.radius
            if length <= 2 * radius { return (length / 2, 0, false) }
            if position < radius { return (radius, abs(velocity), velocity < 0) }
            if position > length - radius { return (length - radius, -abs(velocity), velocity > 0) }
            return (position, velocity, false)
        }
        let x = contain(particle.position.x, particle.velocity.x, length: bounds.x)
        let y = contain(particle.position.y, particle.velocity.y, length: bounds.y)
        particle.position = SIMD2(x.0, y.0)
        particle.velocity = SIMD2(x.1, y.1)

        let didCollide = x.2 || y.2
        if didCollide {
            particle.lastCollisionTime = currentTime
            if playsSound { AudioEngine.shared.playCollision(velocity: particle.speed) }
        }
        return didCollide
    }

    // MARK: - Particle-Particle Collision

    /// Resolve geometric overlap even if the particles are separating.
    /// A true return value means an approaching-pair impulse occurred, not merely
    /// that their displayed circles overlapped.
    static func handleParticleCollision(
        _ p1: inout ParticleState,
        _ p2: inout ParticleState,
        currentTime: TimeInterval,
        playsSound: Bool = true
    ) -> Bool {
        guard p1.radius.isFinite, p2.radius.isFinite, p1.radius > 0, p2.radius > 0,
              p1.mass.isFinite, p2.mass.isFinite, p1.mass > 0, p2.mass > 0,
              p1.velocity.x.isFinite, p1.velocity.y.isFinite,
              p2.velocity.x.isFinite, p2.velocity.y.isFinite else { return false }
        let totalMass = p1.mass + p2.mass
        guard totalMass.isFinite, totalMass > 0 else { return false }
        let delta = p2.position - p1.position
        let distanceSquared = delta.lengthSquared
        let minDistance = p1.radius + p2.radius
        guard distanceSquared.isFinite, minDistance.isFinite,
              distanceSquared < minDistance * minDistance else { return false }

        let distance = sqrt(distanceSquared)
        // Coincident centers have no physically defined contact normal.
        // Choose a deterministic direction for visual separation only.
        let distinctCenters = distance > 0.0001
        let normal = distinctCenters ? delta / distance : SIMD2<Float>(1, 0)
        let overlap = minDistance - distance + 0.1
        p1.position -= normal * (overlap * (p2.mass / totalMass))
        p2.position += normal * (overlap * (p1.mass / totalMass))

        let relativeVelocity = p1.velocity - p2.velocity
        let normalVelocity = simd_dot(relativeVelocity, normal)
        guard distinctCenters, normalVelocity.isFinite, normalVelocity > 0 else { return false }

        // Elastic impulse in the display model, independent of the overlap repair.
        p1.velocity -= (normalVelocity * (2 * (p2.mass / totalMass))) * normal
        p2.velocity += (normalVelocity * (2 * (p1.mass / totalMass))) * normal
        p1.lastCollisionTime = currentTime
        p2.lastCollisionTime = currentTime
        if playsSound { AudioEngine.shared.playCollision(velocity: simd_length(relativeVelocity)) }
        return true
    }

    // MARK: - Temperature-Based Velocity
    
    /// 温度に基づく平均速度を計算
    /// 画面上の演出用速度（pt/s）。分子の実測速度ではない。
    static func averageSpeed(forTemperature temperature: Float, mass: Float = 1.0) -> Float {
        // 絶対零度では速度ゼロ
        guard temperature.isFinite, temperature > 0, mass.isFinite, mass > 0 else { return 0 }
        
        // シミュレーション用に調整した速度計算
        // 300K（常温）で約50ピクセル/秒程度になるようスケーリング
        return sqrt(min(temperature, 15_000) / mass) * temperatureScale
    }
    
    /// 温度に基づいてランダムな速度を生成
    /// マクスウェル・ボルツマン分布の近似
    static func randomVelocity(forTemperature temperature: Float, mass: Float = 1.0) -> SIMD2<Float> {
        let avgSpeed = averageSpeed(forTemperature: temperature, mass: mass)
        
        // Box-Muller変換で正規分布を生成（マクスウェル分布の近似）
        let u1 = Float.random(in: 0.0001...1)
        let u2 = Float.random(in: 0...1)
        let magnitude = (avgSpeed / sqrt(Float.pi / 2)) * sqrt(-2.0 * log(u1))
        let angle = 2.0 * Float.pi * u2
        
        return SIMD2(magnitude * cos(angle), magnitude * sin(angle))
    }
    
    // MARK: - Phase Detection (相状態判定)
    
    /// 水の標準気圧付近を参考にした画面演出区分。高温域は任意の演出であり、相判定ではない。
    static func detectPhase(temperature: Float) -> PhaseState {
        switch temperature {
        case ..<1:
            return .absoluteZero
        case 1..<273.15:
            return .solid
        case 273.15..<373.15:
            return .liquid
        case 373.15..<10000:
            return .gas
        default:
            return .plasma
        }
    }
}

/// 物質の相状態
enum PhaseState: String, CaseIterable {
    case absoluteZero = "極低温演出"
    case solid = "固体風"
    case liquid = "液体風"
    case gas = "気体風"
    case plasma = "高温・プラズマ風"
    
    /// 相状態に応じた色
    var color: (red: Float, green: Float, blue: Float) {
        switch self {
        case .absoluteZero: return (0.3, 0.3, 0.5)   // 冷たい青紫
        case .solid:        return (0.4, 0.6, 0.9)   // 青
        case .liquid:       return (0.2, 0.7, 0.9)   // シアン
        case .gas:          return (0.9, 0.7, 0.3)   // オレンジ
        case .plasma:       return (1.0, 0.3, 0.6)   // ピンク（発光）
        }
    }
    
    /// シュールな説明文
    var surrealDescription: String {
        switch self {
        case .absoluteZero:
            return "古典模型では熱運動が静まる領域。量子的なゼロ点運動は残り得ます。"
        case .solid:
            return "粒子たちは互いに腕を組み、「動くな」と念じながらガタガタ震えている。"
        case .liquid:
            return "粒子たちは手を放し、ドロドロと隣人の上を滑る。「おっと」が口癖。"
        case .gas:
            return "粒子たちは猛烈なスピードで直進し、壁に激突するたびに「痛い」と赤くなる。"
        case .plasma:
            return "高温の演出。プラズマは自由電子とイオンを含む状態で、原子核の崩壊を意味しません。"
        }
    }
}
