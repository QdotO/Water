# Water iPhone simulator style audit

Captured September 24, 2026 on the connected `iPhone17-Build` simulator (iPhone 17, iOS 26.2), running the installed `com.quincy.Water` app. Screenshots are actual simulator captures. One temporary 19 oz log was added to inspect History, then deleted; the simulator was returned to its empty state. No app source was changed.

## Screen sequence

1. `01-home-empty.png` — Home at 0 oz. Olive, gold, pixel avatar, and two-tap quick log are present.
2. `02-history-empty.png` — History empty state. Older glass and bottle pictograms remain in the logging presets. The helper line is visibly truncated.
3. `03-history-date-picker.png` — Date picker. Native translucent sheet and blue selected date interrupt the olive and gold palette.
4. `04-settings-menu.png` — Settings menu. Native white system menu.
5. `05-daily-goal.png` — Daily Goal. Olive and gold styling is present.
6. `06-reminders.png` — Reminders permission state. Olive and gold styling is present; notification permission is off.
7. `07-home-progress.png` — Home after one temporary 19 oz log. Progress and avatar state updated. The status row uses a generic droplet silhouette.
8. `08-history-populated.png` — Populated History. Same older vessel pictograms and truncated helper line.
9. `09-history-entry.png` — Expanded History entry. Edit and Trash controls are small in the accessibility tree.
10. `10-history-entry-editor.png` — Entry editor at its initial medium sheet size. The title and amount controls lie outside the visible sheet, leaving only the calendar usable until expansion.
11. `11-history-editor-expanded.png` — Expanded entry editor. White and blue native styling; unselected amount options are effectively invisible on the white background.

## Notification boundary

The source reminder titles still include a standard `💧` emoji (`Water/NotificationManager.swift`). The installed simulator app icon is the new gold pixel droplet. No separate notification artwork is specified in the source. The actual delivered reminder could not be captured: automatic approval review rejected enabling notification permission on this simulator because the user had not explicitly authorized that access-control change. No permission setting was changed.

## Repeatable capture setup

AXe expects `SimulatorKit.framework` under the Xcode developer directory, while this Xcode places it under `Contents/SharedFrameworks`. A temporary Xcode-shaped path under `/private/tmp/WaterAxeXcode.app` linked the existing framework and Info.plist; AXe then worked with `DEVELOPER_DIR=/private/tmp/WaterAxeXcode.app/Contents/Developer` and the simulator UDID `10F06D0D-5BC5-4F2C-AC8D-E1FECA2203DD`. Run AXe commands with that environment setting against the explicit UDID. The temporary path does not modify Xcode or the Water app.
