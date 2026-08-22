import Foundation
import simd

/// Buttons common to a two-button spatial tool.
///
/// A device adapter decides how its physical controls map onto these semantic
/// positions. Consumers do not import GameController or know the device model.
public enum SpatialToolButton: String, Sendable, Codable {
    case primary
    case secondary
}

/// Device-independent input from a tracked tool in three-dimensional space.
public enum SpatialToolEvent: Sendable {
    /// The complete world-space pose changed.
    case moved(transform: simd_float4x4)

    /// A semantic tool button was pressed or released.
    case buttonChanged(button: SpatialToolButton, pressed: Bool)

    /// A compatible tracked tool connected or disconnected.
    case connectionChanged(connected: Bool)
}

public extension simd_float4x4 {
    /// World-space location of the tracked tool's active tip.
    var spatialToolTipPosition: SIMD3<Float> {
        SIMD3<Float>(columns.3.x, columns.3.y, columns.3.z)
    }

    /// Forward ray emitted from the tracked tool's active tip.
    var spatialToolAimDirection: SIMD3<Float> {
        -SIMD3<Float>(columns.2.x, columns.2.y, columns.2.z)
    }
}
