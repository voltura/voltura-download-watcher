# Voltura Download Watcher

<p align="center">
  <img src="assets/branding/voltura-download-watcher-master.png" alt="Voltura Download Watcher application icon" width="128">
</p>

A minimal .NET 10 Windows panel for live Downloads activity. It keeps short-lived downloads visible even when another app immediately removes them, shows browser download progress, opens files with the Windows shell, and stays available as a compact always-on-top panel or tray app.

Safe Recycle Bin deletion, direct-delete opt-out, optional sound/startup behavior, adaptive file sizes, and a daily activity log are built in without stock Windows UI chrome.

## Download for Windows x64

[Get the latest release](https://github.com/voltura/voltura-download-watcher/releases/latest)

- **Compact installer** uses the .NET 10 Desktop Runtime already on your PC or downloads it from Microsoft if needed.
- **Offline installer** includes the runtime and can install without an internet connection.

Starting with v0.2.1, both installers and the app they install carry a timestamped Voltura AB signature. Windows may still show a SmartScreen warning because the certificate is self-signed. [Microsoft SmartScreen guidance](https://learn.microsoft.com/windows/apps/package-and-deploy/smartscreen-reputation)

![Voltura Download Watcher with fictional capture data](docs/assets/voltura-download-watcher.png)

## Highlights

- Borderless, resizable, always-on-top WPF panel with a compact cyberpunk blueprint UI.
- Shows the latest 40 downloads with compact timestamps and adaptive file sizes, marks removed files without launching dead paths, and can clean missing-file rows permanently from restored history.
- Provides a compact icon flyout for persistent date, size, or filename sorting with reversible direction.
- Detects browser staging activity without listing temporary `.crdownload`, `.part`, `.partial`, or `.download` files.
- The tray's `Default action` controls what a single click does. The file menu also offers copy, copy as path, cut, rename, copy SHA-256, and delete.
- Calculates SHA-256 automatically through a serialized background queue after each live file becomes stable. Large files never block the UI; the hash action remains disabled with a themed calculating tooltip until ready and is never enabled for deleted files.
- Recycle Bin deletion by default, with a direct-delete opt-out and a daily activity text log for downloads, calculated hashes, file actions, setting changes, and removals.
- Tray actions open Downloads or explicitly delete every top-level file in Downloads, with a themed warning that reflects Recycle Bin versus permanent deletion.
- File-operation races fail gracefully with a themed dismiss-only notice, while timestamped diagnostic details are queued to the log off the UI thread.
- The watcher starts in the notification area by default and can tuck into a small tab on the screen edge. Closing the panel keeps monitoring active in the tray.
- The neon notification-area icon pulses during browser download staging; its tooltip updates immediately for progress and briefly consolidates completed download bursts. Optional download sound uses a tested stereo cue and previews immediately when enabled.
- A quiet daily GitHub release check can be disabled under `About`; available updates add a small yellow tray/menu marker without automatic installation.
- Single-instance activation brings the existing watcher forward instead of opening another panel.

## Develop

Requires the .NET 10 SDK on Windows.

```powershell
dotnet test .\VolturaDownloadWatcher.Tests\VolturaDownloadWatcher.Tests.csproj --configuration Release
dotnet run --project .\VolturaDownloadWatcher\VolturaDownloadWatcher.csproj
```

## Branding

The repository uses PowerShell jobs rather than npm as a task runner:

```powershell
.\scripts\generate-icon.ps1
.\scripts\generate-installer-images.ps1
.\scripts\capture-app-screenshot.ps1
.\scripts\generate-branding.ps1
```

Screenshot capture launches an isolated demo mode at `0,0`, renders only fictional filenames, and composites the translucent UI onto black. It never enumerates the real Downloads folder.

## Package

NSIS is discovered from `PATH` or its standard Program Files locations. Packaging produces a small framework-dependent installer and a full self-contained installer:

```powershell
.\scripts\package-win.ps1
```

Outputs are written to `artifacts\publish`. Both installers use the local Voltura Markdown signing configuration by default. See [the release guide](docs/release.md) for signing setup.

## Trust And Distribution

Voltura Download Watcher is freeware from Voltura AB and is open source under the [MIT License](LICENSE). It can be used without payment, registration, trial limits, or feature locks.

## Commands

```powershell
# Build or run the app under the Debug configuration
.\scripts\build.ps1
.\scripts\build.ps1 -Configuration Debug
.\scripts\run-debug.ps1

# Test and regenerate visual assets
dotnet test .\VolturaDownloadWatcher.Tests\VolturaDownloadWatcher.Tests.csproj --configuration Release
.\scripts\generate-branding.ps1

# Build both local NSIS installers
.\scripts\package-win.ps1

# Complete local release: bump, test, build, push, upload, and publish as Latest
.\scripts\release-full.ps1
```

The local release command requires a clean `main` branch, .NET 10, NSIS, Windows SDK signing tools, the configured signing certificate, Git, and an authenticated GitHub CLI. It refreshes the screenshot and branding, runs tests, signs both installers, commits and pushes the version, audits a draft, and publishes it as Latest. Rerun the same command to resume an interrupted release.

The [release notes](docs/release-notes.md) cover changes in each version. The GitHub Actions release workflow is disabled because releases are built and signed locally.

GitHub Pages publishes this README as the [project site](https://voltura.github.io/voltura-download-watcher/).

## Optional Support

- [Ko-fi](https://ko-fi.com/voltura)
- [PayPal](https://www.paypal.me/voltura)

## Statistics

[![Code size](https://img.shields.io/github/languages/code-size/voltura/voltura-download-watcher)](https://github.com/voltura/voltura-download-watcher)
[![Stars](https://img.shields.io/github/stars/voltura/voltura-download-watcher)](https://github.com/voltura/voltura-download-watcher/stargazers)
[![Forks](https://img.shields.io/github/forks/voltura/voltura-download-watcher)](https://github.com/voltura/voltura-download-watcher/forks)
[![Last commit](https://img.shields.io/github/last-commit/voltura/voltura-download-watcher?color=red)](https://github.com/voltura/voltura-download-watcher/commits)
[![Languages](https://img.shields.io/github/languages/count/voltura/voltura-download-watcher)](https://github.com/voltura/voltura-download-watcher)
[![Top language](https://img.shields.io/github/languages/top/voltura/voltura-download-watcher)](https://github.com/voltura/voltura-download-watcher)
