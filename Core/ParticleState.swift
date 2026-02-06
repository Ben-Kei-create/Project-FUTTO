import Foundation
import simd

/// 粒子の状態を表す構造体
/// SIMDベクトルで座標・速度を管理し、高速な物理演算を可能にする
struct ParticleState: Identifiable {
    let id: UUID
    
    /// 粒子の位置（画面座標系）
    var position: SIMD2<Float>
    
    /// 粒子の速度ベクトル（ピクセル/秒）
    var velocity: SIMD2<Float>
    
    /// 粒子の半径（描画用）
    var radius: Float
    
    /// 粒子の質量（衝突計算用、将来的にはボルツマン分布で使用）
    var mass: Float
    
    /// 粒子の「表情」状態（シュール演出用）
    var emotionState: EmotionState
    
    /// 最後に衝突した時刻（エフェクト用）
    var lastCollisionTime: TimeInterval
    
    /// 初期化
    init(
        id: UUID = UUID(),
        position: SIMD2<Float>,
        velocity: SIMD2<Float> = .zero,
        radius: Float = 10.0,
        mass: Float = 1.0
    ) {
        self.id = id
        self.position = position
        self.velocity = velocity
        self.radius = radius
        self.mass = mass
        self.emotionState = .neutral
        self.lastCollisionTime = 0
    }
    
    /// 運動エネルギー（温度計算用）
    var kineticEnergy: Float {
        0.5 * mass * simd_length_squared(velocity)
    }
    
    /// 速さ（速度の大きさ）
    var speed: Float {
        simd_length(velocity)
    }
}

/// 粒子の表情状態（シュール演出用）
enum EmotionState: CaseIterable {
    case neutral      // 無表情（固体状態）
    case surprised    // びっくり（衝突時）
    case excited      // 興奮（高温時）
    case panicked     // パニック（プラズマ化直前）
    
    /// 表情を表す絵文字（デバッグ/プロトタイプ用）
    var emoji: String {
        switch self {
        case .neutral: return "😐"
        case .surprised: return "😲"
        case .excited: return "😆"
        case .panicked: return "🥵"
        }
    }
}

// MARK: - SIMD2 Extensions for Physics

extension SIMD2 where Scalar == Float {
    /// ゼロベクトル
    static var zero: SIMD2<Float> { SIMD2(0, 0) }
    
    /// ランダムな単位ベクトルを生成
    static func randomDirection() -> SIMD2<Float> {
        let angle = Float.random(in: 0...(2 * .pi))
        return SIMD2(cos(angle), sin(angle))
    }
    
    /// 指定された速さでランダムな速度ベクトルを生成
    static func randomVelocity(speed: Float) -> SIMD2<Float> {
        randomDirection() * speed
    }
    
    /// ベクトルを正規化（長さを1にする）
    var normalized: SIMD2<Float> {
        let len = simd_length(self)
        return len > 0 ? self / len : .zero
    }
    
    /// ベクトルの大きさの二乗（距離比較用の高速版）
    var lengthSquared: Float {
        simd_length_squared(self)
    }
}
