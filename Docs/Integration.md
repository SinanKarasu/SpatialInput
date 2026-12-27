# Spatial input integration — October 2026

## Source research

Apple and Logitech expose Muse through standard GameController and RealityKit/ARKit
APIs. No separate official Logitech Swift SDK was found in this search.

- [Apple: spatial stylus drawing sample](https://developer.apple.com/documentation/visionos/drawing-in-the-air-and-on-surfaces-with-a-spatial-stylus)
- [Apple: spatial accessory input, WWDC25](https://developer.apple.com/videos/play/wwdc2025/289/)
- [Apple: spatial framework integration](https://developer.apple.com/documentation/visionos/combining-spatial-support-from-multiple-frameworks)
- [Matt Pfeiffer: Muse tracking, pressure and haptics in Swift](https://gist.github.com/Matt54/77f73ba07c8b763d384aa75ebbf4135c)
- [Durul: Muse integration example](https://gist.github.com/durul/70efad754c2c7f6fd21fed30c7f935e6)
- [VisionProTeleop](https://github.com/Improbable-AI/VisionProTeleop): broader research/teleoperation example; not adopted as an application dependency.

The community examples are useful references and may explain the earlier
LaTeXViewer experiment. Their authorship is not attributed to Logitech. This
package's new implementation is independently written against Apple's SDK; no
third-party example code is vendored.

## Package boundaries

- `SpatialInput`: portable pose/button contracts, pressure, tracking state,
  scene-frame identity, monotonic timestamps, activation gate, ray/triangle probing.
- `SpatialInputRealityKit`: optional Apple-framework integration; native stylus
  discovery, retained tracking session, anchor lifecycle, tracking validity,
  disconnect/stop cleanup and optional confirmation haptics. Does not depend on math.
- `MathInputSpatial` in MathInputCore: maps confirmed host hits to `.spatial`
  math commands. Hover alone cannot change the expression.
- `VisualMeshSpatial` in VisualMesh: maps host graph hits to hover/select/cancel.
  It does not acquire hardware or assume the graph is three-dimensional.

The legacy `SpatialToolEvent` remains compatible with LaTeXViewer. New integrations
use `SpatialAccessorySample`; no downstream exhaustive switches were broken.

## Applications

ManifoldWorkbench and MorphoVu's main geometry viewer import the RealityKit product.
Muse primary press probes the nearest triangle along the aim ray. The selected
point is shown in model-local metres, marked yellow, and confirmed by optional
haptics. Mesh replacement invalidates the selected probe. Tracking loss suppresses
activation until release; reconnection receives a new session-local device ID.
Tip and side pressure are available in the readout; they are not mathematical edits.

On visionOS, **Grab model** enables Apple's ManipulationComponent for native
translation/rotation/scale. It disables the competing custom orbit gesture.
Turn it off to resume orbit controls. macOS retains mouse orbit and scroll zoom.
The ManifoldWorkbench orbit now uses a captured starting orientation rather than
adding the cumulative drag repeatedly. Both viewers clear orbit origins on cancellation.

VisuSig remains macOS-only. Its VisualMesh dependency now offers a separately tested
spatial command bridge for a future spatial renderer. This does not pretend that
raw Muse tracking can reach a Mac app through Mac Virtual Display. MultilinearMath
remains computation-only and unchanged.

The math keyboard still uses normal SwiftUI buttons, which receive system-supported
accessory interaction. The optional MathInputSpatial module handles custom 3D hit
tests when an app supplies mathematical cursor/palette targets; this work does not
invent handwriting recognition or a spatial expression renderer.

## Build and device checklist

The apps use the local sibling package at `../../Packages/SpatialInput`, consistent
with the existing MorphoVu/VisuSig development layout. A fresh clone must include
that package in the same layout. It has not been published to a new GitHub remote
by this task. Publish/version the package before converting apps to remote references.

The runtime requires visionOS 26 or later; it is compiled with the installed
visionOS 27.2 simulator SDK. Add the Accessory Tracking capability in the signing
configuration if requested by the device/SDK. Both hosts include the
`NSAccessoryTrackingUsageDescription` usage string. Pair Muse in the headset's
Bluetooth settings. No camera access or proprietary Logitech SDK is used.

Validate on a physical headset: allow accessory tracking, connect/disconnect,
move out of tracking, hold/release primary, click a surface, inspect model-local
coordinates, change meshes, and leave/reopen the view. Haptics are optional and
the simulator cannot validate hardware pairing, tracking, pressure or feel.

ManifoldWorkbench resolves ManifoldCore from GitHub; MorphoVu uses the local
curvature-development checkout. This task preserves that existing user work rather
than silently publishing or replacing it. Compare the same published geometry
revision when doing cross-application numerical parity tests.

For local cross-application development, open
`Examples/SharedWorkbenches.xcworkspace`. It includes the three interactive app projects and
the sibling ManifoldCore checkout as an Xcode local package override. Build in
that workspace to compare the same local geometry implementation, while keeping
ManifoldWorkbench's standalone remote dependency intact for distribution. MultilinearMathWorkbench
remains a separate computation project rather than pulling its differentiation
dependencies into the spatial-input integration workspace.
