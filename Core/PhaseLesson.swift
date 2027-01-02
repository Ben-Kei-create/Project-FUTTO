import Foundation

/// Schematic particle positions for comparison, not a simulation or measured geometry.
enum ParticleArrangement: String, CaseIterable, Identifiable {
    case solid, liquid, gas
    var id: String { rawValue }
    var title: String {
        switch self {
        case .solid: return "固体"
        case .liquid: return "液体"
        case .gas: return "気体"
        }
    }
    var explanation: String {
        switch self {
        case .solid:
            return "粒子は近くに集まり、互いの位置関係が保たれやすい。粒子は静止しているわけではなく、熱運動をしています。図は結晶性の固体の一例です。"
        case .liquid:
            return "粒子は近くにありますが、位置関係が変わりやすく流動します。液体は容器の形に沿います。"
        case .gas:
            return "粒子間の距離は一般に大きく、容器全体に広がります。閉じた容器では粒子が壁と衝突します。"
        }
    }
    var positions: [SIMD2<Double>] {
        switch self {
        case .solid:
            return (0..<12).map { index in
                SIMD2(Double(3 + index % 4) / 12, Double(5 + index / 4) / 10)
            }
        case .liquid:
            return [[0.19,0.58],[0.37,0.55],[0.55,0.61],[0.73,0.54],
                    [0.27,0.71],[0.45,0.72],[0.63,0.73],[0.81,0.69],
                    [0.19,0.87],[0.37,0.87],[0.55,0.87],[0.73,0.87]].map { SIMD2($0[0], $0[1]) }
        case .gas:
            return [[0.12,0.13],[0.48,0.19],[0.82,0.11],
                    [0.29,0.35],[0.66,0.36],[0.91,0.44],
                    [0.10,0.57],[0.45,0.55],[0.74,0.63],
                    [0.25,0.87],[0.57,0.84],[0.90,0.88]].map { SIMD2($0[0], $0[1]) }
        }
    }
}

/// One deliberately simple example of partially ionized gas with singly charged ions.
enum PlasmaSymbol: String, CaseIterable, Identifiable {
    case neutral, ion, electron
    var id: Self { self }

    var charge: Int {
        switch self {
        case .neutral: 0
        case .ion: 1
        case .electron: -1
        }
    }
    var glyph: String {
        switch self {
        case .neutral: "0"
        case .ion: "+"
        case .electron: "−"
        }
    }
    var title: String {
        switch self {
        case .neutral: "中性の原子"
        case .ion: "正イオン"
        case .electron: "自由電子"
        }
    }
}

struct PlasmaSchematic {
    struct Mark {
        let symbol: PlasmaSymbol
        let position: SIMD2<Double>
    }

    /// Equal numbers of singly charged ions and free electrons plus remaining neutral atoms.
    /// Positions and particle ratios are illustrative, not a model of any specific plasma.
    static let marks: [Mark] = [
        .init(symbol: .neutral, position: SIMD2(0.14, 0.15)),
        .init(symbol: .ion, position: SIMD2(0.38, 0.20)),
        .init(symbol: .electron, position: SIMD2(0.68, 0.14)),
        .init(symbol: .ion, position: SIMD2(0.86, 0.27)),
        .init(symbol: .electron, position: SIMD2(0.14, 0.45)),
        .init(symbol: .neutral, position: SIMD2(0.43, 0.48)),
        .init(symbol: .electron, position: SIMD2(0.64, 0.39)),
        .init(symbol: .neutral, position: SIMD2(0.85, 0.57)),
        .init(symbol: .ion, position: SIMD2(0.18, 0.79)),
        .init(symbol: .electron, position: SIMD2(0.39, 0.79)),
        .init(symbol: .neutral, position: SIMD2(0.64, 0.83)),
        .init(symbol: .ion, position: SIMD2(0.88, 0.82))
    ]

    static func count(_ symbol: PlasmaSymbol) -> Int {
        marks.filter { $0.symbol == symbol }.count
    }
    static var netCharge: Int { marks.reduce(0) { $0 + $1.symbol.charge } }
}

struct PhaseQuestion: Identifiable {
    let id: Int
    let prompt: String
    let choices: [String]
    let answer: Int
    let explanation: String

    static let all = [
        PhaseQuestion(id: 0, prompt: "固体の粒子はどのような状態？",
                      choices: ["常に完全に静止", "互いの位置関係を保ちながら熱運動", "必ず容器全体に広がる"],
                      answer: 1, explanation: "固体にも熱運動があります。結晶では粒子が一定の位置の周辺で振動します。"),
        PhaseQuestion(id: 1, prompt: "一定圧力で純粋な氷と水が平衡状態にあり、氷が融けている間の温度は？",
                      choices: ["加熱量に比例して必ず上がる", "必ず下がる", "融点付近に保たれる"],
                      answer: 2, explanation: "加えたエネルギーは相の変化に使われます。これを融解の潜熱といいます。自由実験の温度操作は、この過程を再現しません。"),
        PhaseQuestion(id: 2, prompt: "固体から液体を経ずに気体へ変わる現象は？",
                      choices: ["昇華", "凝縮", "融解"],
                      answer: 0, explanation: "昇華の例は常圧付近のドライアイスです。どの相が安定するかは物質・温度・圧力に依存します。"),
        PhaseQuestion(id: 3, prompt: "プラズマについて正しい説明は？",
                      choices: ["重力が消える", "必ず原子核が崩壊する", "イオンや自由電子を含む"],
                      answer: 2, explanation: "プラズマは電離した粒子を含む状態です。電磁場との相互作用が重要で、重力がなくなるわけではありません。"),
        PhaseQuestion(id: 4, prompt: "正イオン4個と自由電子4個の模式図で、全体の電荷が0なのはなぜ？",
                      choices: ["どの粒子も電荷を持たないから", "正と負の電荷が打ち消し合うから", "電子の質量が0だから"],
                      answer: 1, explanation: "この図の正イオンは+1、自由電子は−1の電荷を持つので、合計は+4−4=0です。全体の正味電荷が0でも荷電粒子は存在します。実際のプラズマではイオンの価数や電離の割合はさまざまです。")
    ]

    func isCorrect(_ index: Int) -> Bool { choices.indices.contains(index) && index == answer }
}
