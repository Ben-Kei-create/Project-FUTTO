import SwiftUI

/// 分子運動を描画するキャンバス
/// TimelineView + Canvas で60FPSの滑らかな描画を実現
struct MolecularCanvas: View {
    
    @Bindable var universe: UniverseManager
    var paused = false
    var display = ObservationDisplay()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    /// タップ位置（加熱エフェクト用）
    @State private var tapLocation: CGPoint?
    @State private var showHeatEffect: Bool = false
    
    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(paused: paused)) { timeline in
                Canvas { context, size in
                    // 背景描画
                    drawBackground(context: context, size: size)
                    
                    if display.grid { drawGrid(context: context, size: size) }
                    // 粒子描画
                    for particle in universe.particles {
                        drawParticle(context: context, particle: particle, size: size)
                    }
                    
                    // 加熱エフェクト
                    if !reduceMotion, !display.clearParticles, showHeatEffect, let tap = tapLocation {
                        drawHeatEffect(context: context, at: tap)
                    }
                }
                .onChange(of: timeline.date) { _, newDate in
                    // 物理シミュレーション更新
                    universe.update(currentTime: newDate.timeIntervalSinceReferenceDate)
                }
            }
            // メタボール効果（液体状態のみ）
            .modifier(MetaballEffect(isLiquid: universe.currentPhase == .liquid && !display.clearParticles && !reduceMotion))
            .background(Color.black)
            .onAppear {
                // キャンバスサイズをUniverseに反映
                universe.bounds = SIMD2(Float(geometry.size.width), Float(geometry.size.height))
            }
            .onChange(of: geometry.size) { _, newSize in
                universe.bounds = SIMD2(Float(newSize.width), Float(newSize.height))
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !paused else { return }
                        // タップで加熱
                        tapLocation = value.location
                        showHeatEffect = true
                        universe.heat(by: 50) // 50K加熱
                        
                        // ハプティックフィードバック
                        universe.hapticEngine.playHeatFeedback(temperature: universe.temperature)
                    }
                    .onEnded { _ in
                        // エフェクト終了
                        withAnimation(.easeOut(duration: 0.3)) {
                            showHeatEffect = false
                        }
                    }
            )
        }
    }
    
    // MARK: - Drawing Methods
    
    /// 背景のグラデーション描画
    private func drawBackground(context: GraphicsContext, size: CGSize) {
        let phase = universe.currentPhase
        let color = phase.color
        
        // 相状態に応じた背景色
        let baseColor = Color(
            red: Double(color.red * 0.1),
            green: Double(color.green * 0.1),
            blue: Double(color.blue * 0.1)
        )
        
        let gradient = Gradient(colors: [
            baseColor,
            Color.black
        ])
        
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                gradient,
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
        
        // プラズマ状態では発光エフェクト
        if phase == .plasma && !display.clearParticles && !reduceMotion {
            drawPlasmaGlow(context: context, size: size)
        }
    }
    
    private func drawGrid(context: GraphicsContext, size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        var grid = Path()
        for index in 1..<10 {
            let x = size.width * CGFloat(index) / 10
            let y = size.height * CGFloat(index) / 10
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(grid, with: .color(.white.opacity(0.18)), lineWidth: 1)
    }

    /// 粒子を描画
    private func drawParticle(context: GraphicsContext, particle: ParticleState, size: CGSize) {
        let x = CGFloat(particle.position.x)
        let y = CGFloat(particle.position.y)
        let r = CGFloat(particle.radius)
        
        let phase = universe.currentPhase
        let phaseColor = phase.color
        
        // 粒子の色（速度に応じて明るさ変化）
        let speedFactor = min(particle.speed / 100.0, 1.0)
        let brightness = 0.5 + Double(speedFactor) * 0.5
        
        let particleColor = Color(
            red: Double(phaseColor.red) * brightness,
            green: Double(phaseColor.green) * brightness,
            blue: Double(phaseColor.blue) * brightness
        )
        
        // 粒子本体
        // 液体状態では半径を拡大してメタボール効果を強化
        let radiusMultiplier: CGFloat = phase == .liquid && !display.clearParticles && !reduceMotion ? 1.5 : 1.0
        let particleRect = CGRect(
            x: x - r * radiusMultiplier,
            y: y - r * radiusMultiplier,
            width: r * 2 * radiusMultiplier,
            height: r * 2 * radiusMultiplier
        )
        
        // グロー効果（高温時）
        if universe.temperature > 500 && !display.clearParticles && !reduceMotion {
            let glowRect = particleRect.insetBy(dx: -r * 0.3, dy: -r * 0.3)
            context.fill(
                Circle().path(in: glowRect),
                with: .color(particleColor.opacity(0.3))
            )
        }
        
        // 本体を描画
        context.fill(
            Circle().path(in: particleRect),
            with: .color(particleColor)
        )
        
        // 衝突直後は赤くフラッシュ
        let timeSinceCollision = Date().timeIntervalSinceReferenceDate - particle.lastCollisionTime
        if !display.clearParticles && !reduceMotion && timeSinceCollision >= 0 && timeSinceCollision < 0.1 {
            let flashIntensity = 1.0 - (timeSinceCollision / 0.1)
            context.fill(
                Circle().path(in: particleRect),
                with: .color(Color.red.opacity(flashIntensity * 0.5))
            )
        }
        
        // 顔を描画（シュール演出）
        drawFace(context: context, particle: particle, at: CGPoint(x: x, y: y), radius: r)
    }
    
    /// 粒子の「顔」を描画（シュール演出）
    private func drawFace(context: GraphicsContext, particle: ParticleState, at center: CGPoint, radius: CGFloat) {
        // 半径が小さすぎる場合はスキップ
        guard radius > 5 else { return }
        
        let eyeSize = radius * 0.2
        let eyeOffset = radius * 0.25
        
        // 目（黒い点）
        let leftEye = CGRect(
            x: center.x - eyeOffset - eyeSize / 2,
            y: center.y - eyeSize / 2,
            width: eyeSize,
            height: eyeSize
        )
        let rightEye = CGRect(
            x: center.x + eyeOffset - eyeSize / 2,
            y: center.y - eyeSize / 2,
            width: eyeSize,
            height: eyeSize
        )
        
        context.fill(Circle().path(in: leftEye), with: .color(.black))
        context.fill(Circle().path(in: rightEye), with: .color(.black))
        
        // 表情に応じた口
        switch particle.emotionState {
        case .neutral:
            // 無表情（横線）
            var path = Path()
            path.move(to: CGPoint(x: center.x - radius * 0.3, y: center.y + radius * 0.3))
            path.addLine(to: CGPoint(x: center.x + radius * 0.3, y: center.y + radius * 0.3))
            context.stroke(path, with: .color(.black), lineWidth: 1)
            
        case .surprised:
            // びっくり（丸い口）
            let mouthRect = CGRect(
                x: center.x - radius * 0.15,
                y: center.y + radius * 0.2,
                width: radius * 0.3,
                height: radius * 0.3
            )
            context.fill(Ellipse().path(in: mouthRect), with: .color(.black))
            
        case .excited:
            // 興奮（笑顔）
            var path = Path()
            path.addArc(
                center: CGPoint(x: center.x, y: center.y + radius * 0.1),
                radius: radius * 0.3,
                startAngle: .degrees(0),
                endAngle: .degrees(180),
                clockwise: false
            )
            context.stroke(path, with: .color(.black), lineWidth: 1.5)
            
        case .panicked:
            // パニック（ジグザグ口）
            var path = Path()
            let y = center.y + radius * 0.35
            path.move(to: CGPoint(x: center.x - radius * 0.3, y: y))
            path.addLine(to: CGPoint(x: center.x - radius * 0.1, y: y - radius * 0.1))
            path.addLine(to: CGPoint(x: center.x + radius * 0.1, y: y + radius * 0.1))
            path.addLine(to: CGPoint(x: center.x + radius * 0.3, y: y))
            context.stroke(path, with: .color(.black), lineWidth: 1.5)
        }
    }
    
    /// 加熱エフェクト
    private func drawHeatEffect(context: GraphicsContext, at location: CGPoint) {
        let gradient = Gradient(colors: [
            Color.orange.opacity(0.6),
            Color.red.opacity(0.3),
            Color.clear
        ])
        
        context.fill(
            Circle().path(in: CGRect(
                x: location.x - 50,
                y: location.y - 50,
                width: 100,
                height: 100
            )),
            with: .radialGradient(
                gradient,
                center: location,
                startRadius: 0,
                endRadius: 50
            )
        )
    }
    
    /// プラズマ発光エフェクト
    private func drawPlasmaGlow(context: GraphicsContext, size: CGSize) {
        // ランダムな「稲妻」線を描画
        for _ in 0..<3 {
            var path = Path()
            let startX = CGFloat.random(in: 0...size.width)
            let startY = CGFloat.random(in: 0...size.height)
            
            path.move(to: CGPoint(x: startX, y: startY))
            
            var currentPoint = CGPoint(x: startX, y: startY)
            for _ in 0..<5 {
                let nextPoint = CGPoint(
                    x: currentPoint.x + CGFloat.random(in: -50...50),
                    y: currentPoint.y + CGFloat.random(in: -50...50)
                )
                path.addLine(to: nextPoint)
                currentPoint = nextPoint
            }
            
            context.stroke(
                path,
                with: .color(Color.white.opacity(0.3)),
                lineWidth: 1
            )
        }
    }
}

// MARK: - Metaball Effect Modifier

/// メタボール効果（液体の表面張力表現）
/// Plan B+: Blur & Threshold 法
struct MetaballEffect: ViewModifier {
    let isLiquid: Bool
    
    func body(content: Content) -> some View {
        if isLiquid {
            content
                // 強めのぼかしで粒子の境界を溶かす
                .blur(radius: 12)
                // コントラストを強めてエッジを鋭利に
                .contrast(2.5)
                // 明るさを調整して融合部分を強調
                .brightness(0.1)
        } else {
            content
        }
    }
}

#Preview {
    MolecularCanvas(universe: UniverseManager(
        particleCount: 50,
        bounds: CGSize(width: 400, height: 600),
        temperature: 300
    ))
}
