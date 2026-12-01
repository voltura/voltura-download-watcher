# Local Release

Releases are built on the maintainer's Windows machine. The preserved GitHub release workflow is disabled to avoid hosted-runner charges.

## Prerequisites

- Clean `main` worktree with no merge or rebase in progress
- Local branch not behind `origin/main`
- .NET 10 SDK
- NSIS with `makensis.exe`
- Windows SDK with `signtool.exe`
- Local Voltura code-signing certificate and configuration
- Git and an authenticated GitHub CLI with repository and workflow access
- GitHub release workflow in the `disabled_manually` state

## End-user notes

Maintain `docs/release-notes.md` newest first. Each stable version uses one heading such as `## v0.1.4`, followed by short, non-technical bullets about features and fixes users can observe. A release may contain as many bullets as its user-visible changes require, but each feature description must stay brief and high-level. Do not include tests, refactors, build plumbing, workflow changes, or internal implementation details.

The release command refuses to change the project version if the target section is missing, duplicated, or empty.

## One-command release

```powershell
.\scripts\release-full.ps1
```

The default command advances the existing odometer version, for example `0.1.9` to `0.2.0`. An explicit stable version is also supported:

```powershell
.\scripts\release-full.ps1 -Version 0.2.0
```

The command validates its environment, regenerates all branding including the safe screenshot, runs release-tool and .NET tests, builds both installers, commits and pushes the version, rebuilds from the final commit, audits a draft release, and publishes it as Latest. A matching pending version or draft is resumed automatically after an interrupted attempt.

Installer outputs remain under `artifacts\publish`:

- `VolturaDownloadWatcher-Setup-<version>-win-x64.exe` is the compact framework-dependent installer.
- `VolturaDownloadWatcher-Setup-<version>-win-x64-full.exe` is the self-contained offline installer.

The command prints both SHA-256 hashes after publication.

## Code signing

Packaging and local releases reuse `%LOCALAPPDATA%\Voltura\Markdown\Signing\signing.json`. If needed, run `scripts\setup-signing.ps1` from the Voltura Markdown repository to initialize it. The configuration selects a certificate in the current user's Personal store and an RFC 3161 timestamp service. The private key remains in the Windows certificate store.

The build signs each app executable before NSIS packages it, then signs each finished installer. Packaging verifies the file digest, certificate, and timestamp before placing the installers in the publish directory. SmartScreen may still show a warning for the self-signed Voltura AB certificate.

Pass `-SigningConfig <path>` to `package-win.ps1` or `release-full.ps1` to select another local configuration. For unsigned development builds, use `package-win.ps1 -Unsigned`. The local release command requires signing.

## Preserved GitHub workflow

The workflow file remains available for future use but has no push trigger and is disabled remotely. Hosted release builds require a signing certificate and configuration on the runner before the workflow can package installers.

```powershell
gh workflow enable release.yml
gh workflow run release.yml
```

Disable it again after use with `gh workflow disable release.yml`.
