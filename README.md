# SpatialInput

`SpatialInput` is the device-neutral event seam for tracked spatial tools.
It deliberately contains no GameController, RealityKit, SwiftUI, or
VisualMesh dependencies.

A device adapter maps native tracking and buttons into `SpatialToolEvent`.
Applications then translate those events into their own interaction commands.
For example:

```text
Logitech Muse
    -> visionOS Muse adapter
    -> SpatialToolEvent
    -> MeshInteractionIntent or manifold-probe command
```

This keeps hardware lifecycle and coordinate acquisition separate from the
semantic model being explored.

## Apple-framework integration

The optional `SpatialInputRealityKit` product provides `SpatialStylusSession`,
`SpatialProbeController`, and `SpatialProbeReadout` for native Muse input and
geometry probing. Core consumers need not import RealityKit or GameController.

See [Integration](Docs/Integration.md) for source research, app wiring, device
validation, coordinate contracts, and current distribution limits. MIT licensed.
