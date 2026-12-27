import SpatialInput
import Foundation
import Observation
import SwiftUI

#if os(visionOS)
import RealityKit
@preconcurrency import GameController
@preconcurrency import CoreHaptics
import simd

/// Samples the accessory on scene updates rather than SwiftUI RealityView.update.
/// One callback on the main actor; no unbounded queue of high-frequency poses.
@available(visionOS 26.0, *)
@MainActor @Observable
public final class SpatialStylusSession {
    public private(set) var status = "Muse not connected"
    public private(set) var latestSample: SpatialAccessorySample?
    public var onSample: ((SpatialAccessorySample) -> Void)?
    public var onDisconnect: ((UUID) -> Void)?
    private var session: SpatialTrackingSession?
    private var root: Entity?
    private var subscription: EventSubscription?
    private var observers: [NSObjectProtocol] = []
    private var generation = UUID()
    private var frameID = UUID()
    private var devices: [ObjectIdentifier: Device] = [:]
    private var connecting = Set<ObjectIdentifier>()
    private struct Device {
        let id: UUID
        let stylus: GCStylus
        let anchor: AnchorEntity
        var haptics: CHHapticEngine?
    }

    public init() {}

    public func start(in root: Entity, content: some RealityViewContentProtocol) async {
        guard session == nil else { return }
        self.root = root
        frameID = UUID()
        let epoch = UUID(); generation = epoch
        let tracking = SpatialTrackingSession()
        session = tracking
        status = "Starting accessory tracking"
        await tracking.run(.init(tracking: [.accessory]))
        guard generation == epoch else { return }
        guard !Task.isCancelled else { stop(); return }
        for name in [NSNotification.Name.GCStylusDidConnect, .GCStylusDidDisconnect] {
            let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                guard let stylus = note.object as? GCStylus else { return }
                let connected = note.name == .GCStylusDidConnect
                Task { @MainActor [weak self] in
                    guard let self, self.generation == epoch else { return }
                    if connected { await self.connect(stylus, epoch: epoch) }
                    else { self.disconnect(stylus) }
                }
            }
            observers.append(token)
        }
        let delivery = FrameDelivery()
        subscription = content.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            guard delivery.begin() else { return }
            Task { @MainActor [weak self] in
                defer { delivery.finish() }
                guard let self, self.generation == epoch else { return }
                self.sample()
            }
        }
        status = "Muse not connected"
        for stylus in GCStylus.styli { await connect(stylus, epoch: epoch) }
    }

    public func stop() {
        generation = UUID()
        subscription?.cancel(); subscription = nil
        observers.forEach { NotificationCenter.default.removeObserver($0) }; observers.removeAll()
        for device in devices.values {
            device.stylus.input?.buttons[.stylusPrimaryButton]?.pressedInput.pressedDidChangeHandler = nil
            device.anchor.removeFromParent()
            device.haptics?.stop(completionHandler: nil)
            onDisconnect?(device.id)
        }
        devices.removeAll(); connecting.removeAll()
        let oldSession = session
        session = nil; root = nil
        Task { await oldSession?.stop() }
        latestSample = nil; status = "Muse stopped"
    }

    private func connect(_ stylus: GCStylus, epoch: UUID) async {
        let key = ObjectIdentifier(stylus)
        guard stylus.productCategory == GCProductCategorySpatialStylus,
              devices[key] == nil, connecting.insert(key).inserted else { return }
        defer { if generation == epoch { connecting.remove(key) } }
        do {
            let source = try await AnchoringComponent.AccessoryAnchoringSource(device: stylus)
            guard generation == epoch, let root,
                  GCStylus.styli.contains(where: { $0 === stylus }),
                  let location = source.locationName(named: "aim") else { return }
            let anchor = AnchorEntity(.accessory(from: source, location: location),
                                      trackingMode: .predicted, physicsSimulation: .none)
            root.addChild(anchor)
            let haptics = stylus.haptics?.createEngine(withLocality: .default)
            try? await haptics?.start()
            guard generation == epoch, GCStylus.styli.contains(where: { $0 === stylus }) else {
                anchor.removeFromParent(); try? await haptics?.stop(); return
            }
            devices[key] = Device(id: UUID(), stylus: stylus, anchor: anchor, haptics: haptics)
            // Deliver button edges independently of pose coalescing, even for a very short click.
            stylus.input?.buttons[.stylusPrimaryButton]?.pressedInput.pressedDidChangeHandler = { [weak self] _, _, pressed in
                Task { @MainActor [weak self] in
                    guard let self, self.generation == epoch else { return }
                    self.sendSample(for: key, primaryOverride: pressed)
                }
            }
            status = "Muse connected"
        } catch { if generation == epoch { status = "Accessory tracking: \(error.localizedDescription)" } }
    }

    private func disconnect(_ stylus: GCStylus) {
        guard let device = devices.removeValue(forKey: ObjectIdentifier(stylus)) else { return }
        device.stylus.input?.buttons[.stylusPrimaryButton]?.pressedInput.pressedDidChangeHandler = nil
        device.anchor.removeFromParent()
        device.haptics?.stop(completionHandler: nil)
        onDisconnect?(device.id)
        if latestSample?.deviceID == device.id { latestSample = nil }
        status = devices.isEmpty ? "Muse not connected" : "Muse connected"
    }

    private func sample() {
        for key in devices.keys { sendSample(for: key) }
    }

    private func sendSample(for key: ObjectIdentifier, primaryOverride: Bool? = nil) {
            guard let device = devices[key] else { return }
            let input = device.stylus.input
            let value = SpatialAccessorySample(deviceID: device.id, frameID: frameID,
                timestamp: ProcessInfo.processInfo.systemUptime,
                transform: device.anchor.transformMatrix(relativeTo: nil),
                isTracked: device.anchor.isAnchored,
                primaryPressed: primaryOverride ?? input?.buttons[.stylusPrimaryButton]?.pressedInput.isPressed ?? false,
                secondaryPressed: input?.buttons[.stylusSecondaryButton]?.pressedInput.isPressed ?? false,
                tipPressure: input?.buttons[.stylusTip]?.pressedInput.value ?? 0,
                secondaryPressure: input?.buttons[.stylusSecondaryButton]?.pressedInput.value ?? 0)
            latestSample = value
            onSample?(value)
    }

    /// Call after a successful semantic action, never merely because a button was pressed.
    public func confirm(deviceID: UUID) {
        guard let engine = devices.values.first(where: { $0.id == deviceID })?.haptics else { return }
        do {
            let pattern = try CHHapticPattern(events: [CHHapticEvent(eventType: .hapticTransient,
                parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45)], relativeTime: 0)], parameters: [])
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch { /* Haptics are optional; input remains usable. */ }
    }
}
/// Coalesce render callbacks before crossing onto the UI actor.
private final class FrameDelivery: @unchecked Sendable {
    private let lock = NSLock()
    private var pending = false
    func begin() -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard !pending else { return false }
        pending = true; return true
    }
    func finish() { lock.lock(); pending = false; lock.unlock() }
}
#endif
