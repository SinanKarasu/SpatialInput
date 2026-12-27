import simd

/// Renderer-neutral triangle surface for confirmed probes. Hover does not scan the mesh.
public struct SpatialSurface: Sendable {
    public var positions: [SIMD3<Float>]
    public var indices: [UInt32]
    public init(positions: [SIMD3<Float>], indices: [UInt32]) {
        self.positions = positions; self.indices = indices
    }
    public func intersect(origin: SIMD3<Float>, direction: SIMD3<Float>) -> SIMD3<Float>? {
        guard simd_length_squared(direction) > 0 else { return nil }
        let ray = simd_normalize(direction)
        var nearest: Float = .infinity
        guard indices.count >= 3 else { return nil }
        for i in stride(from: 0, through: indices.count - 3, by: 3) {
            let ids = [Int(indices[i]), Int(indices[i + 1]), Int(indices[i + 2])]
            guard ids.allSatisfy({ $0 < positions.count }) else { continue }
            let a = positions[ids[0]], e1 = positions[ids[1]] - a, e2 = positions[ids[2]] - a
            let p = simd_cross(ray, e2), determinant = simd_dot(e1, p)
            guard abs(determinant) > 1e-8 else { continue }
            let inverse = 1 / determinant, t = origin - a
            let u = simd_dot(t, p) * inverse
            guard u >= 0, u <= 1 else { continue }
            let q = simd_cross(t, e1), v = simd_dot(ray, q) * inverse
            guard v >= 0, u + v <= 1 else { continue }
            let distance = simd_dot(e2, q) * inverse
            if distance >= 0, distance < nearest { nearest = distance }
        }
        return nearest.isFinite ? origin + ray * nearest : nil
    }
}
