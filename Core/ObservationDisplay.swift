import Foundation

/// Display assistance only; the grid and clarity settings do not alter dynamics.
struct ObservationDisplay: Equatable {
    var clearParticles = true
    var grid = false
}

enum ObservationParticleCount: Int, CaseIterable, Identifiable {
    case simple = 40
    case detailed = 100
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .simple: return "少なめ（40）"
        case .detailed: return "標準（100）"
        }
    }
}
