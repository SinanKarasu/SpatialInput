import simd
import Testing
@testable import SpatialInput

@Suite
struct SpatialInputTests {
    @Test func poseExposesTipAndAimWithoutADeviceFramework() {
        var transform = matrix_identity_float4x4
        transform.columns.3 = SIMD4<Float>(1, 2, 3, 1)

        #expect(transform.spatialToolTipPosition == SIMD3<Float>(1, 2, 3))
        #expect(transform.spatialToolAimDirection == SIMD3<Float>(0, 0, -1))
    }

    @Test func buttonsHaveStableSemanticNames() {
        #expect(SpatialToolButton.primary.rawValue == "primary")
        #expect(SpatialToolButton.secondary.rawValue == "secondary")
    }
}
