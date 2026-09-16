# Tide Glass animation prototype

Approved direction: `approved-concept.png`, generated during the image-first exploration (creative prompt identifier 74771991; not a deterministic renderer seed).

This is a native SwiftUI / Metal interaction study, not a replacement home screen. It uses local sample intake and an in-memory model container, and skips notification, Watch, and cloud service startup. Production launch behavior remains unchanged. No production data migration.

## Try it

Build Debug and launch with `--tide-glass-prototype`. The initial state is 32 oz remaining from a 64 oz sample goal. Log 8 oz to lower the level. Undo reverses the last sample drink. Full / Half / Empty let you inspect the extremes. The goal menu tests other capacities.

Background guide modes:
- Hidden: uninterrupted background.
- Soft: diffused light at the waterline.
- Clear: a more precise background guide, outside the unmarked glass.

Still water stops ambient motion; the system Reduce Motion preference also applies. The light is a procedural caustics approximation, not ray-traced refraction. Physical device appearance, tilt, haptics, and energy use require a separate hardware check.

## Repeatable simulator run

```sh
xcodebuild -project Water.xcodeproj -scheme Water -configuration Debug \
  -destination 'platform=iOS Simulator,id=FB048164-AF00-4999-8F26-A582878C6D2F' \
  -derivedDataPath /private/tmp/water-tide-build CODE_SIGNING_ALLOWED=NO build
xcrun simctl install FB048164-AF00-4999-8F26-A582878C6D2F \
  /private/tmp/water-tide-build/Build/Products/Debug-iphonesimulator/Water.app
xcrun simctl launch --terminate-running-process FB048164-AF00-4999-8F26-A582878C6D2F \
  com.quincy.Water --tide-glass-prototype
```

Optional launch arguments: `--tide-glass-full`, `--tide-glass-empty`, `--tide-glass-reduce-motion`.

## Scope

Added `TideGlassScene.swift`, `TideGlassCaustics.metal`, and `TideGlassPrototypeView.swift`; added a Debug-only entry route in `WaterApp.swift`. Existing hydration, history, reminders, Watch, and Vision Pro implementation files are not modified by this prototype. Existing unrelated working changes are preserved.

## Validation — refined rendering, 2026-09-16

Xcode 27.0 (27A266a), iPhone 17 / iOS 26.5 simulator. Matching Metal compiler installed; the prior license/build blocker is resolved.

- Debug build and Metal shader compilation succeeded.
- `TideGlassPrototypeTests`: 2 tests, 0 failures. Draining 32 → 24 oz, undo → 32, all three guide modes, full, empty/disabled log, custom goal, and Still water launch validated.
- The affected interaction test passed again after correcting guide-label overlap and softening the background glow.
- Exported simulator screenshots: `tide-half-soft.png`, `tide-half-clear.png`, `tide-half-hidden.png`, `tide-drained-24.png`, `tide-full.png`, `tide-complete.png`, `tide-custom-goal.png`, `tide-still-water.png`.
- `tide-glass-motion.mp4`: 10-second real simulator capture. The water pixels change between recorded frames; this is a working animated renderer, not a moving concept image. This clip predates the final guide-label/glow-only adjustment; the water shader is identical.
- Still-water verification: two captures several seconds apart had identical vessel-region pixels; the ambient animation pauses correctly.
- Existing data is isolated by the Debug launch argument: in-memory SwiftData, local sample state, and skipped notification/Watch/cloud startup.
- `git diff --check` passes. No commit created; unrelated working changes preserved.

The primary agent directly implemented and visually compared this refinement with the approved concept. The renderer uses curved-wall projection, animated multi-layer caustics, a separately textured water surface, refractive base details, and varying glass highlights. It remains a stylized analytic rendering; it is not photorealistic ray tracing and does not exactly reproduce the generated concept. Physical iPhone appearance, battery/thermal impact, motion sensor behavior, and haptics are unverified.

Xcode 27 moved SimulatorKit and the old AXe CLI no longer works with its framework layout. Native XCUITest provided the interaction checks; `simctl` provided screenshots/video. The old Simulator GUI was stale; the screenshot and test evidence comes from the active runtime, not that window.

### Repeat the focused checks

```sh
xcodebuild -project Water.xcodeproj -scheme Water -configuration Debug \
  -destination 'platform=iOS Simulator,id=FB048164-AF00-4999-8F26-A582878C6D2F' \
  -derivedDataPath /private/tmp/water-tide-build \
  -only-testing:WaterUITests/TideGlassPrototypeTests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

Historical first-pass files (`half-soft.png`, `drain-24.png`, `prepolish-soft-24.png`, `initial-build.log`, `initial-drink-accessibility.json`) predate the optical rendering rewrite and are retained as comparison evidence.

## Glass, color, and light refinement

The next material pass concentrates on the approved mockup's broader neutral-white reflections, azure water, and light gathered beneath the foot. The shader now has an asymmetric upper-left key reflection and a weaker right fill; the water shifts from teal to blue, and transmitted light is concentrated near the lower left/center. The glass foot has a darker separator between reflective interfaces. A restrained ground-light pool gives the vessel a surface to sit on. The app controls, remaining-water semantics, sample data isolation, and actual hydration code are unchanged.

This is artist-directed analytic lighting rather than a physical scene light or full ray tracing. Source edits for this pass are confined to `TideGlassCaustics.metal` and `TideGlassScene.swift`.

This material pass built successfully with Xcode 27 and passed both focused UI tests (0 failures). Final screenshots use the `material-` prefix. `material-comparison.png` presents unretouched crops of the original mockup, previous simulator render, and updated simulator render at comparable sizes. `material-motion.mp4` is a 10-second capture of the updated rendering. The prototype was left running in the simulator; no hardware deployment or energy profiling was performed.

## Rounded glass foot refinement

The foot now has separate curved inner-floor and outer-heel boundaries. Water clips to the inner floor; the deeper outer contour defines a solid glass thickness. Upper and lower reflections follow this geometry, with a darker band between them, a transmitted central highlight, and a visible rear inner-floor reflection. The background guide's lower reference matches the new floor center.

The primary agent implemented the change. Terra High reviewed boundary and clipping math; Luna High independently reviewed full, near-empty, and completed simulator states. The initial overly opaque foot was revised after both visual reviews.

Added the prototype-only `--tide-glass-near-empty` launch flag and a focused UI check for 1 oz remaining → goal reached, including disabled logging. Final screenshot evidence uses `foot-`; `foot-comparison.png` compares unretouched crops from the mockup, previous implementation, and revised implementation. This remains an analytic rendering rather than an exact match to the generated mockup.

Final validation: Xcode 27 build/Metal compilation succeeded; all 3 focused UI tests passed with 0 failures (`/private/tmp/tide-foot-final-tests.xcresult`). Visually inspected full, half, near-empty, and complete screenshots; no obvious water leakage into the heel. Two Still water captures had identical vessel-region pixels (crop 250,780–960,1610). `git diff --check` passed. The new foot has a rounded silhouette and visible thickness, but its reflections remain softer/darker than the mockup. No hardware deployment or performance/energy acceptance is claimed. Changes remain uncommitted and unrelated working changes are preserved.

`foot-motion.mp4` is a 10-second capture of the final renderer. Extracted frames confirmed changing water pixels; Still water was checked separately as above. The animated half-full prototype was left running in the simulator.

## Sol High handoff checkpoint

See [HANDOFF-SOL-HIGH.md](HANDOFF-SOL-HIGH.md) for the detailed current handoff and `../../NEXT.md` for the short entry point. The scoped source snapshot also built and passed all 3 focused UI tests independently of the unrelated dirty work. Historical notes above describe the state at each earlier pass; the checkpoint commit now contains the selected current artifacts and source. Older intermediate artifacts remain local and are intentionally not all included. In the current workspace, the guarded notification/Watch/cloud initializer remains an unrelated unstaged change; the checkpoint's WaterApp has no such initializer. Do not discard it or silently bundle it into Tide changes.
