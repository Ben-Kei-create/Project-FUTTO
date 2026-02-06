import CoreMotion
import Foundation
import simd

/// CoreMotionを統合し、デバイスの傾きから重力ベクトルを提供
/// 相状態に応じた重力影響度を管理
final class MotionManager: @unchecked Sendable {
    
    // MARK: - Properties
    
    /// CoreMotionマネージャー
    private let motionManager = CMMotionManager()
    
    /// 現在の重力ベクトル（正規化済み、画面座標系）
    /// x: 右が正、y: 下が正
    private(set) var gravityVector: SIMD2<Float> = SIMD2(0, 0)
    
    /// 重力加速度の大きさ（px/s²）
    /// 実際の9.8 m/s² を画面ピクセルスケールに変換
    let gravityMagnitude: Float = 500.0
    
    /// モーション更新頻度（Hz）
    let updateFrequency: Double = 60.0
    
    // MARK: - Initialization
    
    init() {
        setupMotion()
    }
    
    // MARK: - Setup
    
    /// CoreMotionを初期化
    private func setupMotion() {
        guard motionManager.isDeviceMotionAvailable else {
            print("⚠️ Device Motion not available")
            // シミュレータ用フォールバック：下向き重力
            gravityVector = SIMD2(0, 1)
            return
        }
        
        motionManager.deviceMotionUpdateInterval = 1.0 / updateFrequency
        
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let self = self, let motion = motion, error == nil else {
                if let error = error {
                    print("❌ Motion update error: \(error)")
                }
                return
            }
            
            self.updateGravity(from: motion)
        }
        
        print("✅ Motion manager initialized")
    }
    
    // MARK: - Gravity Update
    
    /// デバイスモーションから重力ベクトルを更新
    private func updateGravity(from motion: CMDeviceMotion) {
        // CMDeviceMotionのgravityは正規化済み
        // iOS座標系: x右, y上, z手前（画面に垂直）
        // Canvas座標系: x右, y下 なので y を反転
        let x = Float(motion.gravity.x)
        let y = Float(-motion.gravity.y)  // 反転
        
        gravityVector = SIMD2(x, y)
    }
    
    // MARK: - Gravity Calculation
    
    /// 相状態に応じた重力加速度ベクトルを計算
    /// - Parameter phase: 現在の相状態
    /// - Returns: 重力加速度ベクトル (px/s²)
    func gravityAcceleration(for phase: PhaseState) -> SIMD2<Float> {
        let influence = gravityInfluence(for: phase)
        return gravityVector * gravityMagnitude * influence
    }
    
    /// 相状態ごとの重力影響度を返す
    /// - Parameter phase: 相状態
    /// - Returns: 重力影響度 (0.0 - 1.0)
    private func gravityInfluence(for phase: PhaseState) -> Float {
        switch phase {
        case .absoluteZero:
            return 0.0  // 絶対零度では粒子は動かない
        case .solid:
            return 1.0  // 100% - 完全に重力に支配される
        case .liquid:
            return 0.8  // 80% - 粘性あり、ゆっくり流れる
        case .gas:
            return 0.1  // 10% - 熱運動が圧倒的に勝る
        case .plasma:
            return 0.0  // 0% - 反重力（異常な挙動）
        }
    }
    
    // MARK: - Lifecycle
    
    /// モーション更新を停止
    func stop() {
        motionManager.stopDeviceMotionUpdates()
        print("⏸️ Motion manager stopped")
    }
    
    deinit {
        stop()
    }
}
