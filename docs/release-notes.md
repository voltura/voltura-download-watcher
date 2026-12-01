## v0.2.1

- Both Windows installers and the app they install are signed by Voltura AB.

## v0.2.0

- UI fixes
- Hardens the compact installer by verifying the Microsoft .NET Desktop Runtime before installation.

## v0.1.9

- Keeps the inactive screen-edge tab border matched to the main download panel.
- Adds a tapered screen-edge tab that smoothly tucks the download panel aside while keeping download notifications available.

## v0.1.8

- Adds an Open file shortcut to the main download actions and completion notification.
- Briefly confirms file actions with a neon status beside the main panel and brings newly opened application windows forward.
- Shows icon explanations almost immediately throughout the app, with continuous hover targets across both top action strips.
- Changes the tray menu's first action between Show and Hide to match the main window's current visibility.
- Keeps the tray menu and its submenus above the main window, including when the window is maximized.
- Adds an Open file shortcut to the main download actions and completion notification.
- Scrolls the complete filename only far enough to reveal its end at the right edge.

## v0.1.7

- Prevents stale download events from appearing after monitoring is paused and resumed.
- Gives overflowing filenames an even two-second pause at both ends of their hover animation.

## v0.1.6

- Adds a default-on Start minimized option so the splash screen is shown while the main panel starts hidden in the notification area.
- Shows release-check results in a nearby themed dialog, with a direct button for downloading an available update.
- Keeps the running version visible as a neon header at the top of the About menu.

## v0.1.5

- Keeps the app icon visible in the notification area whenever Windows allows it, and adds a compact notification panel above the notification area when the main panel is hidden. The notification includes quick file actions and a configurable display time.
- Consolidates startup, sound, deletion, default-action, Open log, and download-notification options in a new Settings menu. Notifications close after a successful action but remain available when an action is cancelled or fails.

## v0.1.4

- Makes the interface easier to use with tooltips that prefer the space above their controls and natural mouse-wheel and two-finger touchpad scrolling anywhere over the download list.
- Keeps removed downloads—including short-lived files—in the 40-item history until they are displaced by newer entries.

## v0.1.3

- Windows and Task Manager now show the properly spaced Voltura Download Watcher name.
- Task Manager, the app, and the notification area now use the same brighter neon download icon.
- Upgrades preserve an existing Start with Windows choice.

## v0.1.2

- Introduced a brighter neon download icon across the app, notification area, splash screen, and installers.
- Improved the active-download and paused notification-area indicators.
- Improved the optional download sound and added Cleanup deleted files.

## v0.1.1

- Added a persistent 40-item history that remembers short-lived downloads such as torrent files removed by another application.
- Added session-only pause and resume monitoring with distinct notification-area states.
- Added sorting, configurable single-click actions, compact file controls, and background checksums.
- Added file-type icons, browser progress indication, update checks, and improved recovery.

## v0.1.0

- First public release of the compact, borderless, always-on-top Downloads activity panel.
- Tracks valid downloads and preserves quickly removed files while ignoring browser staging files.
- Includes sorting, file actions, close-to-tray behavior, optional startup and sound, and activity logging.
