import Foundation
import Testing
import simd
@testable import SpatialInput

struct AccessoryTests {
    let id = UUID(), frame = UUID()
    func sample(_ time: Double, pressed: Bool, tracked: Bool = true) -> SpatialAccessorySample {
        SpatialAccessorySample(deviceID: id, frameID: frame, timestamp: time,
            transform: matrix_identity_float4x4, isTracked: tracked, primaryPressed: pressed,
            tipPressure: 2, secondaryPressure: -.infinity)
    }
    @Test func onlyRisingEdgesActivate() {
        var gate = SpatialActivationGate()
        let actual1 = gate.shouldActivate(sample(1, pressed: true))
        #expect(actual1)
        let actual2 = !gate.shouldActivate(sample(2, pressed: true))
        #expect(actual2)
        let actual3 = !gate.shouldActivate(sample(3, pressed: false))
        #expect(actual3)
        let actual4 = gate.shouldActivate(sample(4, pressed: true))
        #expect(actual4)
        let actual5 = !gate.shouldActivate(sample(2, pressed: false))
        #expect(actual5)
    }
    @Test func trackingLossRequiresReleaseBeforeRearming() {
        var gate = SpatialActivationGate()
        let actual6 = !gate.shouldActivate(sample(1, pressed: true, tracked: false))
        #expect(actual6)
        let actual7 = !gate.shouldActivate(sample(2, pressed: true))
        #expect(actual7)
        let actual8 = !gate.shouldActivate(sample(3, pressed: false))
        #expect(actual8)
        let actual9 = gate.shouldActivate(sample(4, pressed: true))
        #expect(actual9)
    }
    @Test func pressureAndInvalidTrackingAreSanitized() {
        #expect(sample(1, pressed: true).tipPressure == 1)
        #expect(sample(1, pressed: true).secondaryPressure == 0)
        #expect(!sample(1, pressed: true, tracked: false).primaryPressed)
    }
    @Test func surfaceProbeReturnsNearestTriangleAndRejectsMisses() {
        let surface = SpatialSurface(positions: [SIMD3(-1, -1, -2), SIMD3(1, -1, -2), SIMD3(0, 1, -2),
                                                SIMD3(-1, -1, -4), SIMD3(1, -1, -4), SIMD3(0, 1, -4)],
                                     indices: [3, 4, 5, 0, 1, 2])
        #expect(surface.intersect(origin: .zero, direction: SIMD3(0, 0, -1)) == SIMD3(0, 0, -2))
        #expect(surface.intersect(origin: .zero, direction: SIMD3(0, 0, 1)) == nil)
        #expect(surface.intersect(origin: .zero, direction: .zero) == nil)
    }
}
