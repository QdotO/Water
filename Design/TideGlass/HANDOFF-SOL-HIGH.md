# Tide Glass — detailed handoff for a Sol High orchestrator

Prepared September 16, 2026. Workspace: `/Users/quincyobeng/Documents/Apple Developer/Water`. This is a project handoff, not permission to override a newer user request. Read `NEXT.md` first for the current bounded objective, then use the sections below as needed.

## 1. Outcome and immediate next step

A native SwiftUI/Metal Tide Glass prototype now exists and runs on the iPhone simulator. A full container represents the day's water still to drink; logging a drink lowers its level. Empty means success. The latest pass replaces a flat bright bottom with separate inner-floor and rounded outer-heel geometry, glass thickness, and separated reflections.

The user approved the Tide Glass direction and asked repeatedly for closer fidelity to the original generated mockup. They have NOT explicitly accepted the latest rounded-foot appearance as the final design. Their latest request was to have a subagent create a commit, prepare this detailed handoff, and assess moving orchestration to GPT-5.6 Sol at High reasoning. No production rollout, push, physical-device installation, or replacement of the current production home screen was requested in that handoff turn.

Next operator action: inspect the approved mockup and latest comparison, refresh repository status, and respond to the user's next design feedback. If asked to continue refinement, keep the work on the glass base/material fidelity. Do not restart broad design exploration. If asked to integrate the accepted design, follow the production integration section below.

## 2. User intent and non-negotiable design decisions

- The existing bottle filling as water is consumed felt backwards to the user. The new vessel starts full and drains as consumption increases.
- Capacity represents the customizable daily goal. Remaining water must never become negative; reaching or exceeding the goal is the empty/success state.
- The chosen concept is a broad, clear cylindrical glass with luminous azure/cyan water, subtle surface movement, animated caustics, and a legible external light source through reflections and a ground-light pool.
- The container itself must have no measurement markings. A background waterline guide can be Hidden, Soft/blurred, or Clear/sharp.
- User priorities in successive feedback: glass clarity, water color, placement/readability of light, then the base geometry. Improved color alone did not fix the bottom mismatch.
- A celebratory hydration treatment is desired at completion. The current prototype offers a warm rim/checkmark/glow and completion feedback; do not claim a rich particle celebration has been implemented.
- Simulator screenshots must be evaluated against the original concept. A successful build or a generated image is not proof of rendered fidelity.
- Keep real hydration data, existing reminders, history, Watch/cloud behavior, and other work intact.

### Units and defaults: source is the authority

The initial conversational estimate mentioned roughly 100 milliliters; that is not the implemented app's default and should not silently drive a migration. Current source stores ounces: `Water/WaterIntake.swift` defines `WaterIntake.amount` and `WaterGoal.dailyGoal` in ounces, with a 64 oz default. `WaterTrackingView.swift` also falls back to 64 oz. The prototype uses 64 oz and starts half-full at 32 oz remaining.

Production vessel sizes are 15, 19, 24, and 32 oz; regular is 19 oz. The prototype's 8 oz button is only a convenient animation test control. Preserve production sizes and use real stored goal/intake values during eventual integration. Unit conversion is a separate product change if requested.

## 3. Orchestrator and worker allocation

Requested orchestrator: `gpt-5.6-sol`, reasoning `high`. The handoff does not itself change the active task's model. The user can select Sol High in the app and continue in this workspace; a separate task is not technically required.

The user authorized subagents and wants speed without losing quality. They do not want Sol Max. Sol High and Terra High are their normal upper limits; a concrete reason is needed before proposing Extra High. Luna Max is acceptable, though many small tasks need less.

Use parallel workers only for independent bounded work. Do not fill slots merely because they are available. Every active worker adds cost and coordination overhead.

| Work | Suggested owner | Boundaries |
| --- | --- | --- |
| Design interpretation, acceptance criteria, final visual judgment | Sol High orchestrator | Own the approved reference and final comparison; do not delegate judgment blindly |
| Shader/geometry implementation | One Sol High or Terra High worker | Exclusive write ownership of Metal shader and coordinated geometry constants |
| Geometry/math review | Terra High | Read-only; report concrete clipping, boundary, or projection issues |
| Screenshot/state review, artifact checks | Luna High; Max if warranted | Independent evidence review; no concurrent simulator control |
| Documentation or selective staging | Luna High for straightforward work; Sol High for mixed-file staging | Inspect scope; preserve unrelated changes; no push without authorization |

The completed foot pass was implemented by the primary agent, with Terra High reviewing geometry and Luna High reviewing state screenshots. Reviews found the first new heel too dark/opaque; the final revision increased transmission and added the rear inner-floor reflection. The requested commit is handled by a Sol High worker because `WaterApp.swift` has mixed changes.

Workers should receive the relevant source, exact artifact paths, ownership, and acceptance checks—not the whole session history by default. Return findings and verification, not raw logs. Only one worker may build/test/control the shared simulator at a time.

## 4. Repository and commit boundaries

Starting HEAD before this checkpoint: `02e7e80` (`Add historical backfill and entry editing`), branch `main`. The checkpoint commit is discoverable with:

```sh
git log -1 --format='%H %s' -- Design/TideGlass/HANDOFF-SOL-HIGH.md
git status --short
git diff -- Water/WaterApp.swift
```

The document is included in that checkpoint, so it does not embed its own changing commit hash. The final handoff response reports the hash. No push is part of this request.

### What belongs to this checkpoint

- `Water/TideGlassCaustics.metal`
- `Water/TideGlassScene.swift`
- `Water/TideGlassPrototypeView.swift`
- `WaterUITests/TideGlassPrototypeTests.swift`
- Only the prototype entry/configuration changes in `Water/WaterApp.swift`
- This handoff, `NEXT.md`, the TideGlass README, approved concept, current screenshots/comparison/video, and the previous half-full screenshot used in the comparison

`Water` and `WaterUITests` already use filesystem-synchronized Xcode groups in HEAD. New files do not require sweeping project-file changes.

### Mixed WaterApp change: read before staging or resetting

The working tree has a pre-existing `init()` that starts NotificationManager, WaterWatchConnectivityManager, and WaterCloudSyncCoordinator. The Tide work added an early prototype guard to skip that startup in the sample flow. HEAD had no initializer. The scoped checkpoint intentionally stages the DEBUG prototype flag, in-memory model configuration, and root-view routing without staging the unrelated initializer. The entire guarded initializer remains in the working tree as an unstaged change. That is intentional—not a lost Tide change.

A clean checkout of the checkpoint has no unrelated service initializer to guard. Continuing in this dirty workspace must retain the guard when preserving/committing the other startup work later. Do not discard or wholesale stage `WaterApp.swift` to make status look clean.

### Other dirty work to preserve

At handoff preparation, unrelated tracked modifications included:

- `Water.xcodeproj/project.pbxproj`
- `Water.xcodeproj/xcuserdata/quincyobeng.xcuserdatad/xcschemes/xcschememanagement.plist`
- `Water/GoalEditorView.swift`, `HistoryView.swift`, `NotificationManager.swift`, `WaterTrackingView.swift`
- `WaterTests/WaterTests.swift`
- The service initializer remainder in `Water/WaterApp.swift`

Other untracked work included shared schemes, `Water/Water.entitlements`, `WaterCloudSyncCoordinator.swift`, `WaterWatchConnectivityManager.swift`, `WaterShared/`, `WaterVision/`, `WaterWatch/`, `build/`, and other Design assets. Historical Tide screenshots/logs not selected for the checkpoint also remain local. Do not use `git add .`, discard/reset, or delete these to obtain a clean worktree. Refresh status because this inventory can change.

## 5. Implementation map

### TideGlassPrototypeView.swift

Local SwiftUI state: goal 64, consumed 32, guide Soft, optional quiet motion, and one-step undo. Remaining is `max(0, goal-consumed)`; fraction is remaining divided by a positive goal and capped at one. Controls: log 8 oz, undo, goal menu 32/64/96/128, Full/Half/Empty samples, guide picker, Still water switch. Goal changes preserve consumed sample intake.

The scene is approximately 270–360 points tall depending on available height. Content scrolls on smaller screens. Debug sample values do not touch persistent intake or sync services. Haptics and accessibility announcements are triggered by sample logging, but physical delivery has not been validated.

Launch flags, in addition to `--tide-glass-prototype`:

| Flag | Initial state |
| --- | --- |
| none | 32 of 64 oz remaining |
| `--tide-glass-full` | 64 oz remaining |
| `--tide-glass-empty` | Goal reached |
| `--tide-glass-near-empty` | 1 oz remaining |
| `--tide-glass-reduce-motion` | Still water enabled; deterministic ambient frame |

Use one fill-state flag at a time. The motion flag can accompany a state flag. These are prototype controls, not public app settings.

### TideGlassScene.swift

`TideGlassScene` accepts remainingFraction, goal, guideMode, and motionPaused. It clamps the fraction. A `TimelineView` requests a minimum interval of 1/30 second while active and nonempty. That is a requested cadence, not a measured device FPS guarantee.

System Reduce Motion, the explicit Still water option, inactive scene phase, disappearance, or an empty vessel stop the ambient animation/simulator. Animation time accumulates only while active. Passing a large absolute timestamp as Float to Metal previously risked loss of animation precision; retain the accumulated-time approach.

`TideGlassRenderer` is Animatable on remainingFraction, keeping the water and background guide synchronized during the 0.85-second drain transition. The sample wrapper also uses an outer 1.1-second state animation; consider both if tuning timings.

`TideGlassMetrics` centers and sizes the vessel. Waterline endpoints are normalized `0.103` (full) and `0.851` (floor center). If the shader's floor center changes, update this Swift constant together. Clear labels sit 17 points above the guide, outside the vessel. Soft guide uses blur; Hidden removes it.

`FluidSimulator` is reused from `Water/MotionManager.swift`. Its endpoint difference is converted into a small tilt input. This is not a full 3D simulation of the liquid volume. Do not claim hardware tilt has passed based on simulator rendering.

The vessel uses `ShaderLibrary.tideGlassOptics` as a SwiftUI colorEffect on a white rectangle, plus a warm completion checkmark. Shadow and light pool are composed in SwiftUI beneath the vessel.

### TideGlassCaustics.metal

Artist-directed analytic optical approximation, not ray tracing or a mesh-based physical glass/liquid engine. The key/fill are procedural reflected bands. Animated warped cellular/Voronoi caustics are projected onto the water and surface. Tone mapping softens bright values.

Key geometry in normalized vessel coordinates:

```text
x = (uv.x - 0.5) / 0.47
radial = sqrt(max(0, 1 - x*x))
innerRadius = 0.947
floorCenter = 0.851
innerRadial = sqrt(max(0, 1 - (x/innerRadius)^2))
innerFloorFront = floorCenter + 0.032 * innerRadial
outerHeelFront = 0.885 + 0.078 * radial
waterY = mix(floorCenter, 0.103, clampedFraction) + tilt contribution
surfaceDepth = 0.032 * innerRadial
```

The shell mask follows the outer heel; water clips against the inner floor and inner radius. A filled heel is shaded by depth between these two boundaries, with upper/lower reflections and a darker middle band. It also receives transmitted caustic detail and a focused underside reflection. A restrained ellipse represents the rear inner-floor reflection, visible even when empty. Completion keeps its glass reflections while removing water.

Do not add unrelated bright rings to hide a geometry problem. Any outer contour refinement must also affect the shell mask or it will be clipped. Any water-floor adjustment must update the water mask/depth and Swift guide endpoint consistently.

## 6. Visual reference and evidence

All paths in this table are relative to `Design/TideGlass/` and are selected for the checkpoint unless otherwise noted. Open images with a viewer; filenames are not proof of appearance.

| Artifact | Purpose |
| --- | --- |
| `approved-concept.png` | Original generated direction; visual authority, not proof of achievable physical optics |
| `foot-comparison.png` | Unretouched comparable crops: original / previous simulator / final rounded-foot simulator |
| `material-half-soft.png` | Previous material pass before rounded heel; comparison source |
| `foot-half-soft.png` | Final half-full state with blurred background guide |
| `foot-half-clear.png`, `foot-half-hidden.png` | Background-guide variants |
| `foot-full.png` | Full daily reservoir |
| `foot-near-empty.png` | 1 oz remaining, water above the inner floor |
| `foot-complete.png`, `foot-near-empty-complete.png` | Empty/success state from sample button and last drink |
| `foot-drained-24.png` | Log action reduced 32 to 24 oz |
| `foot-custom-goal.png` | 96 oz goal with 64 oz remaining |
| `foot-still-water.png` | Still water option enabled; test scrolls to the switch |
| `foot-motion.mp4` | 10-second final-render simulator capture, approximately 7 MB |

Earlier `tide-*`, other `material-*`, `foot-pass1.png`, draft comparisons, and initial screenshots/logs are historical local artifacts, not current acceptance evidence. The directory previously totaled about 111 MB; only the useful checkpoint subset is committed. The README contains chronological references to those older local artifacts; their absence from a clean checkout is expected.

For comparable crops, the original was cropped at `(225,300,795,995)` and simulator captures at `(250,780,958,1690)`, then proportionally resized into equal comparison columns. No pixels inside those crops were retouched. Reuse those coordinates only for matching source resolutions/layouts.

### Honest visual assessment

Verified: the final bottom has a rounded silhouette and a separated glass floor/underside; full, half, near-empty, and empty screenshots show no obvious water leakage into the heel. The previous flat, over-bright bottom is replaced.

Still imperfect: the foot is darker/softer and looks heavier than the original generated mockup. The mockup has richer bright curved refractions and more convincing clear-glass depth. The water's caustic pattern is more graphic/cellular than the reference. These are rendering choices/limitations of the current approximation, not a prohibition imposed by tools. Do not call it an exact match or claim the user accepted it.

Review notes worth retaining: the near-empty state retains a perspective ellipse at the bottom; a geometry reviewer flagged that its constant projected depth can read as a residual lens just above zero. It looked coherent at the tested 1 oz state, but sub-1 oz, arbitrary goals, and actual tilt were not comprehensively sampled. `innerRadial` reaches zero at the inner radius, creating a short flat transition toward the outer wall; watch for a shelf/cusp if changing proportions.

## 7. Verification already completed

Environment: Xcode 27.0 build 27A266a, matching Metal compiler installed. Current project iOS deployment target is 26.2. iPhone 17 simulator runtime iOS 26.5. Simulator UDID used: `FB048164-AF00-4999-8F26-A582878C6D2F`. Verify availability before reusing it.

Working-tree validation from the completed rendering pass:

- Debug Swift/Metal compilation passed.
- All three `TideGlassPrototypeTests` passed, 0 failures, final run about 44 seconds.
- Reservoir test covers 32→24 log, undo→32, Clear/Hidden/Soft guide selection, Full, Empty, disabled logging on completion, and goal change to 96 with 64 remaining.
- Near-empty test covers 1 oz remaining→Goal reached after logging 8 oz, with logging then disabled.
- Reduced-motion launch test checks the Still water switch. This tests the explicit launch option, not toggling the OS accessibility setting.
- Separate actual pixel check: two paused captures several seconds apart had identical RGB vessel-region pixels (crop `(250,780,960,1610)`).
- Final 10-second video was decoded; water-region pixels differed between seconds 2 and 6, confirming ambient animation is active.
- Full, half, near-empty, empty, and guide screenshots were visually inspected.
- `git diff --check` passed.

Ephemeral evidence: `/private/tmp/tide-foot-final-tests.xcresult`, `/private/tmp/tide-foot-final-tests.log`, `/private/tmp/tide-foot-final-attachments/`, `/private/tmp/tide-foot-paused-a.png`, `/private/tmp/tide-foot-paused-b.png`. Temporary files may disappear; committed screenshots are the durable handoff evidence.

These tests ran in the existing dirty working tree. Do not treat them as proof that all unrelated dirty work is part of this checkpoint. Standalone staged-source build validation is recorded in the checkpoint validation note below after the commit worker completes its check.

Unverified: physical iPhone appearance, sustained FPS/energy/thermal impact, real sensor response, actual haptic delivery, OS Reduce Motion end-to-end, comprehensive Dynamic Type/VoiceOver/compact-device layouts, Release behavior testing, production integration/data-preservation testing, Watch/Vision fidelity. Production UI test coverage from older work is not new proof for this prototype.

## 8. Repeatable build, interaction, and capture workflow

Run from the repository root. Keep one simulator/build owner. Use a new result-bundle name for each test invocation; xcodebuild refuses an existing result path.

```sh
xcodebuild -version
xcrun simctl list devices booted
xcodebuild -project Water.xcodeproj -scheme Water -configuration Debug \
  -destination 'platform=iOS Simulator,id=FB048164-AF00-4999-8F26-A582878C6D2F' \
  -derivedDataPath /private/tmp/water-tide-build \
  CODE_SIGNING_ALLOWED=NO build
xcrun simctl install FB048164-AF00-4999-8F26-A582878C6D2F \
  /private/tmp/water-tide-build/Build/Products/Debug-iphonesimulator/Water.app
xcrun simctl launch --terminate-running-process \
  FB048164-AF00-4999-8F26-A582878C6D2F com.quincy.Water --tide-glass-prototype
```

Wait for the app to render before capturing; an immediate screenshot can show the launch screen. Sample a meaningful settled state, and allow at least 1.2 seconds after a fill change for the deliberate animation to settle.

```sh
xcrun simctl io FB048164-AF00-4999-8F26-A582878C6D2F \
  screenshot /private/tmp/tide-next-review.png
xcodebuild -project Water.xcodeproj -scheme Water -configuration Debug \
  -destination 'platform=iOS Simulator,id=FB048164-AF00-4999-8F26-A582878C6D2F' \
  -derivedDataPath /private/tmp/water-tide-build \
  -resultBundlePath /private/tmp/tide-next-review-tests.xcresult \
  -only-testing:WaterUITests/TideGlassPrototypeTests \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
xcrun xcresulttool export attachments \
  --path /private/tmp/tide-next-review-tests.xcresult \
  --output-path /private/tmp/tide-next-review-attachments
```

Attachment `manifest.json` maps `exportedFileName` to `suggestedHumanReadableName`. Test captures are named `tide-half-soft`, etc.; copy them to a new clearly identified evidence set before claiming an updated render. Never silently reuse an old screenshot for new code.

For video, run `xcrun simctl io <UDID> recordVideo --codec=h264 <path.mp4>` in a controllable terminal and send Ctrl-C after the desired recording interval. Do not leave recording running. The prior clip was trimmed to 10 seconds with AVFoundation using a start time of 2 seconds. Temporary helper scripts were `/private/tmp/export-tide-foot-video.swift` and `/private/tmp/inspect-tide-video.swift`; they are convenience files, not durable dependencies.

### Known tooling traps

Xcode was upgraded during this session; its license and matching Metal-toolchain setup blockers were resolved. Do not keep repeating license/download steps unless a fresh error requires them.

The old AXe CLI failed after Xcode 27 moved SimulatorKit. Native XCUITest provided reliable interactions and `simctl` provided screenshots/video. The old Simulator window was stale/black, and a DeviceHub UI attempt did not solve that. Use runtime/test evidence rather than diagnosing app rendering from that stale window. Do not spend the next turn repeatedly retrying the known incompatible AXe binary. If interacting through a UI becomes necessary, re-evaluate current tools and load the applicable simulator skill.

## 9. If the next request is another fidelity pass

1. Open `approved-concept.png`, `foot-comparison.png`, and the full-resolution current screenshot. Inspect the lower sidewalls, inner floor, dark band, underside, and ground contact independently.
2. Translate feedback into a small visual target: e.g. more transparent foot with curved bright reflections, preserving silhouette and water clipping. Avoid unrelated whole-screen restyling.
3. Assign one writer to shader/geometry; let an independent reviewer inspect masks and boundary continuity. Change matching Swift/Metal constants together.
4. Build once after a coherent change, render, and compare. Color-only tuning cannot fix silhouette or projection errors.
5. Inspect full/half/near-empty/empty and active/paused states. Repeat affected tests after final code changes; avoid running the entire suite for every coefficient tweak.
6. Show the actual updated simulator crop/clip and name the remaining mismatch. Let the user's next feedback determine whether the visual is accepted.

Acceptance for any pass: full means goal left; drinks lower the level; zero has no water; the water floor and glass bottom stay aligned; no duplicate/disconnected outlines; background guide stays synchronized and outside the glass; quiet motion is actually still; prior isolation is intact.

## 10. If the design is approved for production integration

This is planned follow-on work, not completed implementation. Inspect the actual production view and dirty changes first. Use the existing goal and today's intake aggregate as the source of truth. Compute remaining/fraction for presentation without altering stored intake semantics.

Preserve `addWater` persistence, selected-size behavior, 15/19/24/32 oz choices, history editing/backfill, notifications, and existing Watch/cloud updates. Do not replace real logging with the prototype's 8 oz local state. Preserve `VesselButton` usage on History unless the requested change explicitly includes it. Keep the existing default branch as the compatibility baseline and account for intentionally supported dirty work before removing any path.

Decide how production guide preference persists and how completion celebrates once rather than replaying unexpectedly; those are product details not fully specified by the prototype. Check day rollover, goal edits, over-goal totals, history edits that affect today, sync updates, and Reduce Motion. Keep the debug sample route useful until real-data behavior and fidelity are accepted. Hardware deployment requires its own verification; simulator evidence alone is insufficient.

## 11. Model cost decision, checked September 16, 2026

Recommendation for this handoff: use Sol High as a cost-conscious default; keep narrowly scoped cheaper workers. Do not promise that Sol High has the same intelligence as Astra Low, or that Astra High necessarily costs less because it is more efficient. Neither exact comparison was established for this workload.

Standard API rates per million tokens are $4 input / $0.40 cached / $20 output for Sol and $10 / $1 / $50 for Astra. Sol's current promotional pricing is documented through at least November 21, 2026. Sources: [Sol model](https://developers.openai.com/api/docs/models/gpt-5.6-sol), [Astra model](https://developers.openai.com/api/docs/models/gpt-6-astra).

At these rates, Astra has a 2.5x price multiplier for the same token mix. To win on model-token cost, it needs a total price-weighted token workload below 40% of Sol's—more than a 60% reduction—assuming equivalent service tier, context pricing regime, and no extra tool charges. This is arithmetic, not a measured Water benchmark. Reducing output alone may not be enough when repeated input/context dominates. Reasoning tokens count as billed output; High is not a discount setting. See [reasoning accounting](https://developers.openai.com/api/docs/guides/reasoning).

OpenAI reports lower estimated task cost for Astra on some evaluations because of token efficiency, but that does not settle Astra High versus Sol High on iterative SwiftUI/Metal work. See [Astra guidance](https://developers.openai.com/api/docs/guides/latest-model).

For Codex/ChatGPT subscription use, monetary API rates are not a direct invoice prediction. Published standard credit rates preserve the same 2.5x ratio (Astra 250/25/1,250 versus Sol 100/10/500 credits per million input/cached/output tokens). Plan allowance, caching, context, tools, and speed settings affect observed consumption. See [app pricing](https://learn.chatgpt.com/docs/pricing). Account billing mode and current speed setting were not audited in this task.

If empirical selection is needed, compare a few equivalent bounded tasks using the same source snapshot and acceptance criteria. Measure total orchestrator-plus-worker usage, retries, tool costs, elapsed time, and whether the result passes visual/functional review. Escalate a difficult geometry or integration issue for a specific reason rather than raising every worker's effort preemptively. Do not run paid comparison experiments merely because this document describes them.

## 12. Ready-to-use continuation prompt

> Use GPT-5.6 Sol at High reasoning as the orchestrator for the Water project. Read NEXT.md and Design/TideGlass/HANDOFF-SOL-HIGH.md in /Users/quincyobeng/Documents/Apple Developer/Water, inspect git status, and open the approved concept plus latest foot comparison. Preserve unrelated dirty work and the isolated prototype route. Continue from my next visual feedback; do not restart design exploration or replace production hydration behavior before the design is accepted. Delegate only bounded independent tasks, use Sol/Terra at no more than High by default, allow Luna up to Max when justified, and keep one simulator/build owner. Report actual rendered evidence and unresolved differences.

## 13. Checkpoint validation note

The commit worker exported the staged index (HEAD plus only scoped checkpoint files) to `/private/tmp/water-tide-staged.Oo427G`. It independently built the Debug simulator app with Xcode 27 and ran all three focused `TideGlassPrototypeTests`: 3 passed, 0 failures, 45.482 seconds. Metal compilation succeeded. Result bundle: `/private/tmp/water-tide-staged-derived-live/Logs/Test/Test-Water-2026.09.16_09-05-22--0500.xcresult`. This establishes that the scoped source checkpoint does not depend on the unrelated dirty Watch/cloud changes. The final handoff markdown was added after that source validation; documentation does not change the compiled source. The worker also checked the staged diff for whitespace errors.

The original workspace working files were not reset to the staged snapshot. Its remaining unrelated modifications are intentional and must be preserved. Both the original working-tree test run and this clean staged-source run are distinct from physical-device or visual acceptance.
