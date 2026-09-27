# Water — current handoff

Updated September 27, 2026.

- Objective: validate Water's current pixel-droplet notification icon and keep the approved olive-and-gold iPhone build available on Quincy's 17 Pro.
- Source: `Water/WaterHomeView.swift` is the production iPhone launch view; `Water/WaterTheme.swift` and `Water/Assets.xcassets/` hold palette and art. `Design/Avatar/README.md` records the visual source, state rules, screenshot, and device runbook.
- Verified: `RemindersView` now offers a Debug-only “Send test in 10 seconds” button after notification permission is granted. The iPhone 17 simulator build succeeded, the test reminder was delivered, and its Notification Center icon matched the olive-and-gold pixel droplet. Screenshots: `Design/Avatar/notification-test-2026-09-27/01-reminders-test-control.png` and `05-delivered-notification-center.png`. A signed Debug iPhone build succeeded at `/private/tmp/Water-notification-test-iphone-2026-09-27/Build/Products/Debug-iphoneos/Water.app`; `codesign --verify --deep --strict` passed. `devicectl` installed and launched `com.quincy.Water` on the paired iPhone 17 Pro.
- Physical-device finding: Quincy's first September 27 reminder showed the old glass-drop notification icon even though the signed iPhone bundle contained the new pixel droplet. Quincy confirmed that restarting the iPhone resolved the icon mismatch. The cause was not proven; Apple has acknowledged delayed notification-icon refresh after app updates (Apple Developer Forums thread 775787).
- Remaining: inspect a live choose-then-Add interaction and avatar-state change on the physical iPhone. Remove the Debug-only test control when it is no longer needed.
- Repository: local `main` and the remaining detached Water worktrees are clean and aligned. The merged `copilot/historic-octopus` branch was removed. Local `main` has unpublished commits ahead of `origin/main`. The older Tide Glass handoff remains at `Design/TideGlass/HANDOFF-SOL-HIGH.md`.
