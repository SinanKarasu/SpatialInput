import Foundation
import simd

/// Scene-local physical metres. Never use these coordinates as universe/database positions.
public struct SpatialAccessorySample: Sendable {
    public let deviceID: UUID
    public let frameID: UUID
    public let timestamp: TimeInterval
    public let transform: simd_float4x4
    public let isTracked: Bool
    public let primaryPressed: Bool
    public let secondaryPressed: Bool
    public let tipPressure: Float
    public let secondaryPressure: Float

    public init(deviceID: UUID, frameID: UUID, timestamp: TimeInterval,
                transform: simd_float4x4, isTracked: Bool,
                primaryPressed: Bool = false, secondaryPressed: Bool = false,
                tipPressure: Float = 0, secondaryPressure: Float = 0) {
        self.deviceID = deviceID; self.frameID = frameID; self.timestamp = timestamp
        self.transform = transform
        let finite = (0..<4).allSatisfy { column in (0..<4).allSatisfy { transform[column][$0].isFinite } }
        let valid = isTracked && finite && simd_length_squared(SIMD3<Float>(transform.columns.2.x, transform.columns.2.y, transform.columns.2.z)) > 1e-12
        self.isTracked = valid
        self.primaryPressed = valid && primaryPressed
        self.secondaryPressed = valid && secondaryPressed
        self.tipPressure = valid && tipPressure.isFinite ? min(max(tipPressure, 0), 1) : 0
        self.secondaryPressure = valid && secondaryPressure.isFinite ? min(max(secondaryPressure, 0), 1) : 0
    }
}

/// Tracks transitions without turning continuous hover into semantic edits.
public struct SpatialActivationGate: Sendable {
    private var blocked = Set<UUID>()
    private var previous: [UUID: Bool] = [:]
    private var lastTimestamp: [UUID: TimeInterval] = [:]
    public init() {}
    public mutating func shouldActivate(_ sample: SpatialAccessorySample) -> Bool {
        guard sample.timestamp.isFinite,
              sample.timestamp > (lastTimestamp[sample.deviceID] ?? -.infinity) else { return false }
        lastTimestamp[sample.deviceID] = sample.timestamp
        if !sample.isTracked {
            blocked.insert(sample.deviceID)
            previous[sample.deviceID] = false
            return false
        }
        if blocked.contains(sample.deviceID) {
            if !sample.primaryPressed { blocked.remove(sample.deviceID) }
            previous[sample.deviceID] = sample.primaryPressed
            return false
        }
        let wasPressed = previous[sample.deviceID] ?? false
        previous[sample.deviceID] = sample.isTracked && sample.primaryPressed
        return sample.isTracked && sample.primaryPressed && !wasPressed
    }
    public mutating func remove(deviceID: UUID) {
        blocked.remove(deviceID)
        previous.removeValue(forKey: deviceID)
        lastTimestamp.removeValue(forKey: deviceID)
    }
    public mutating func reset() { blocked.removeAll(); previous.removeAll(); lastTimestamp.removeAll() }
}
