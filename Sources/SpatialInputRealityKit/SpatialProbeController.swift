import Foundation
import Observation
import RealityKit
import SpatialInput
import SwiftUI
import simd

/// Shared integration for geometry viewers. Probes report model-local metres;
/// application code decides what selecting that location means.
@available(macOS 15.0, iOS 18.0, visionOS 26.0, *)
@MainActor @Observable
public final class SpatialProbeController {
    public private(set) var selectedPoint: SIMD3<Float>?
    public var onProbe: ((SIMD3<Float>) -> Void)?
    public var surface = SpatialSurface(positions: [], indices: []) {
        didSet { selectedPoint = nil; marker.removeFromParent() }
    }
    public weak var model: Entity?
    private var gate = SpatialActivationGate()
    private let marker = ModelEntity(mesh: .generateSphere(radius: 0.012), materials: [UnlitMaterial(color: .yellow)])
#if os(visionOS)
    public let accessory = SpatialStylusSession()
    public var status: String { accessory.status }
#else
    public var status: String { "Muse input available on Vision Pro" }
#endif
    public init() {}

    public func start(in root: Entity, content: some RealityViewContentProtocol) async {
#if os(visionOS)
        accessory.onDisconnect = { [weak self] id in self?.gate.remove(deviceID: id) }
        accessory.onSample = { [weak self] sample in self?.receive(sample) }
        await accessory.start(in: root, content: content)
#endif
    }
    public func stop() {
#if os(visionOS)
        accessory.stop()
#endif
        gate.reset(); marker.removeFromParent(); selectedPoint = nil
    }
    public func setManipulationEnabled(_ enabled: Bool) {
#if os(visionOS)
        guard let model else { return }
        if enabled {
            model.generateCollisionShapes(recursive: true)
            ManipulationComponent.configureEntity(model)
        } else {
            model.components.remove(ManipulationComponent.self)
            model.components.remove(InputTargetComponent.self)
        }
#endif
    }

    public func clearSelection() {
        selectedPoint = nil; marker.removeFromParent()
    }
#if os(visionOS)
    private func receive(_ sample: SpatialAccessorySample) {
        guard gate.shouldActivate(sample), let model else { return }
        // RealityKit performs the scene-to-model transform, including model rotation/scale.
        let origin = model.convert(position: sample.transform.spatialToolTipPosition, from: nil)
        let direction = model.convert(direction: sample.transform.spatialToolAimDirection, from: nil)
        guard let point = surface.intersect(origin: origin, direction: direction) else { return }
        selectedPoint = point
        marker.position = point
        model.addChild(marker)
        onProbe?(point)
        accessory.confirm(deviceID: sample.deviceID)
    }
#endif
}

@available(macOS 15.0, iOS 18.0, visionOS 26.0, *)
public struct SpatialProbeReadout: View {
    let probe: SpatialProbeController
    public init(_ probe: SpatialProbeController) { self.probe = probe }
    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(probe.status).font(.caption)
#if os(visionOS)
            if let sample = probe.accessory.latestSample {
                Text(sample.isTracked ? String(format: "Tip %.0f%% · Side %.0f%%", sample.tipPressure * 100, sample.secondaryPressure * 100) : "Tracking lost — release and reacquire")
                    .font(.caption2)
            }
#endif
            if let point = probe.selectedPoint {
                Text(String(format: "Probe: %.4f, %.4f, %.4f m", point.x, point.y, point.z))
                    .font(.caption.monospaced())
                Button("Clear Probe") { probe.clearSelection() }
            }
        }.padding(8).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
