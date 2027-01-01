import AVFoundation
import AudioToolbox
import Observation

/// 音声エンジン - 衝突音、沸騰音、環境音を管理
/// 温度と速度に応じた音響フィードバックを提供
@Observable
final class AudioEngine {
    
    // MARK: - Singleton
    
    static let shared = AudioEngine()
    
    // MARK: - Properties
    
    /// 音声が有効かどうか
    var isEnabled: Bool = true {
        didSet {
            if !isEnabled {
                stopAllSounds()
            }
        }
    }
    
    /// 全体の音量 (0.0 ~ 1.0)
    var volume: Float = 0.7 {
        didSet {
            updateAllVolumes()
        }
    }
    
    // MARK: - Audio Players
    
    /// 衝突音用のプレイヤープール（同時再生のため複数保持）
    private var collisionPlayers: [AVAudioPlayer] = []
    private let maxCollisionPlayers = 5
    private var currentCollisionIndex = 0
    private var collisionLimiter = FeedbackRateLimiter(minimumInterval: 0.12)
    
    /// 環境音（ループ再生）
    private var ambientPlayer: AVAudioPlayer?
    
    /// 沸騰音（ループ再生）
    private var boilingPlayer: AVAudioPlayer?
    
    /// 現在の温度（環境音の選択に使用）
    private var currentTemperature: Float = 300
    
    // MARK: - Initialization
    
    private init() {
        if let stored = UserDefaults.standard.object(forKey: "soundEnabled") as? Bool {
            isEnabled = stored
        }
        setupAudioSession()
        prepareCollisionPlayers()
    }
    
    /// オーディオセッションの設定
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
        } catch {
            print("⚠️ AudioSession setup failed: \(error)")
        }
    }
    
    /// 衝突音プレイヤーのプール準備
    private func prepareCollisionPlayers() {
        // 実際の音声ファイルがない場合は、システムサウンドで代用
        // TODO: 実際の音声ファイルを追加したら、ここで読み込む
        // 現在はプレースホルダーとして空配列
    }
    
    // MARK: - Collision Sounds
    
    /// 衝突音を再生（速度に応じてピッチを変える）
    /// - Parameter velocity: 衝突時の速度
    func playCollision(velocity: Float) {
        guard isEnabled else { return }
        guard velocity.isFinite, velocity > 0.5,
              collisionLimiter.allow(at: ProcessInfo.processInfo.systemUptime) else { return } // 低速・過頻度の音を抑制
        
        // 速度を3段階に分類
        let intensity: CollisionIntensity
        if velocity < 5 {
            intensity = .soft
        } else if velocity < 15 {
            intensity = .medium
        } else {
            intensity = .hard
        }
        
        // システムサウンドで代用（実際の音声ファイルがあればそちらを使用）
        playSystemCollisionSound(intensity: intensity)
    }
    
    /// システムサウンドで衝突音を再生（音声ファイルがない場合の代替）
    private func playSystemCollisionSound(intensity: CollisionIntensity) {
        // AudioServicesPlaySystemSoundを使用してハプティックフィードバック
        // 実際の音声ファイルを追加するまでの暫定措置
        let soundID: SystemSoundID
        switch intensity {
        case .soft:
            soundID = 1104 // Tink
        case .medium:
            soundID = 1105 // Tock
        case .hard:
            soundID = 1106 // Tock (強め)
        }
        
        AudioServicesPlaySystemSound(soundID)
    }
    
    // MARK: - Boiling Sounds
    
    /// 沸騰音を開始
    func startBoiling() {
        guard isEnabled else { return }
        guard boilingPlayer?.isPlaying != true else { return }
        
        // TODO: 実際の沸騰音ファイルを追加
        // 現在はプレースホルダー
        print("🫧 Boiling sound started")
    }
    
    /// 沸騰音を停止
    func stopBoiling() {
        boilingPlayer?.stop()
        print("🫧 Boiling sound stopped")
    }
    
    // MARK: - Ambient Sounds
    
    /// 温度に応じた環境音を更新
    /// - Parameter temperature: 現在の温度（K）
    func updateAmbient(temperature: Float) {
        guard isEnabled else { return }
        
        currentTemperature = temperature
        
        // 温度帯によって環境音を切り替え
        let ambientType: AmbientType
        if temperature < 10 {
            ambientType = .absoluteZero
        } else if temperature < 273 {
            ambientType = .cold
        } else if temperature < 1000 {
            ambientType = .normal
        } else {
            ambientType = .plasma
        }
        
        // TODO: 実際の環境音ファイルを追加
        // 現在はプレースホルダー
        updateAmbientSound(type: ambientType)
    }
    
    /// 環境音の種類を切り替え
    private func updateAmbientSound(type: AmbientType) {
        // TODO: 実際の音声ファイルでループ再生
        // 現在はログ出力のみ
        print("🌡️ Ambient sound: \(type.rawValue)")
    }
    
    // MARK: - Volume Control
    
    /// すべてのプレイヤーの音量を更新
    private func updateAllVolumes() {
        ambientPlayer?.volume = volume
        boilingPlayer?.volume = volume
        collisionPlayers.forEach { $0.volume = volume }
    }
    
    /// すべての音を停止
    func stopAllSounds() {
        ambientPlayer?.stop()
        boilingPlayer?.stop()
        collisionPlayers.forEach { $0.stop() }
    }
}

// MARK: - Supporting Types

/// 衝突の強度
private enum CollisionIntensity {
    case soft
    case medium
    case hard
}

/// 環境音の種類
private enum AmbientType: String {
    case absoluteZero = "絶対零度"
    case cold = "極低温"
    case normal = "常温"
    case plasma = "プラズマ"
}
