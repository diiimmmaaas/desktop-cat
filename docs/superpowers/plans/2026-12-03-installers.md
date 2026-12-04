# Installers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `.dmg` for macOS built locally by one script; Inno Setup installer for Windows built and smoke-tested in GitHub Actions.

**Architecture:** `tool/make_dmg.sh` wraps `flutter build macos` and `hdiutil`. `windows/installer/desktop_cat.iss` packages `build\windows\x64\runner\Release`; `.github/workflows/windows.yml` compiles it with `ISCC.exe`, installs and uninstalls it silently as a check, uploads it, and attaches it to tagged Releases.

**Tech Stack:** bash + hdiutil, Inno Setup 6, GitHub Actions (`windows-latest`, pwsh).

**Spec:** [docs/superpowers/specs/2026-12-03-installers-design.md](../specs/2026-12-03-installers-design.md)

## Global Constraints

- No explanatory comments in code (scripts, `.iss`, yaml included).
- App name `Desktop Cat`; Windows exe `desktop_cat.exe`; install dir `{autopf}\Desktop Cat` with `PrivilegesRequired=lowest`.
- Autostart values to remove on uninstall: name `com.nativeapi.launch_at_login.desktop_cat` under `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` and `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run`.
- Version = `pubspec.yaml` `version:` without `+build`.
- Installer file `DesktopCat-Setup-<version>.exe`; dmg file `build/Desktop Cat <version>.dmg`.
- Russian installer UI. Desktop shortcut task unchecked by default. Installer never enables autostart.
- Commits without Claude attribution. README updated.

## Review Focus

- Upgrade over a running cat: the old `desktop_cat.exe` must be closed before files are replaced, otherwise setup fails on locked files. (Task 2 CI check installs twice with the app running.)
- Uninstall while the cat runs: files deleted, no leftovers. (Task 2 CI check.)
- Uninstall with autostart on: Run value gone afterwards. (Task 2 CI check.)
- Path with spaces (`Desktop Cat`, `Desktop Cat.app`): every script quotes it. (Task 1 run, Task 2 CI.)
- dmg rebuilt when one already exists: overwritten, not failed. (Task 1 runs the script twice.)

---

### Task 1: dmg for macOS

**Files:**
- Create: `tool/make_dmg.sh` (executable)
- Modify: `README.md` (macOS build section)

- [ ] **Step 1: Check it fails first:** `bash tool/make_dmg.sh` → Expected: `No such file`.
- [ ] **Step 2: Write `tool/make_dmg.sh`** — `set -euo pipefail`; cd to repo root; `flutter build macos`; version from pubspec; stage dir via `mktemp -d` with `Desktop Cat.app` copied (`ditto`) and `ln -s /Applications`; `hdiutil create -volname "Desktop Cat" -srcfolder <stage> -ov -format UDZO "build/Desktop Cat <version>.dmg"`; remove stage dir; print the dmg path.
- [ ] **Step 3: Verify:** run it twice; then `hdiutil attach -nobrowse -readonly -mountpoint <tmp> <dmg>`; Expected: `<tmp>/Desktop Cat.app/Contents/MacOS/Desktop Cat` exists and `<tmp>/Applications` is a symlink to `/Applications`; `hdiutil detach <tmp>`.
- [ ] **Step 4: README:** macOS section — `tool/make_dmg.sh`, where the dmg lands, open it and drag the cat into «Программы».
- [ ] **Step 5: Commit** `Build a dmg for macOS`

---

### Task 2: Windows installer in Actions

**Files:**
- Create: `windows/installer/desktop_cat.iss`
- Modify: `.github/workflows/windows.yml`, `README.md`

- [ ] **Step 1: Write the CI check first** in `windows.yml` (pwsh steps after the installer build step):
  - read version: `(Select-String '^version:' pubspec.yaml).Line -replace '^version:\s*','' -replace '\+.*',''` → `$env:GITHUB_ENV` as `APP_VERSION`;
  - `Smoke test` step: run `DesktopCat-Setup-$env:APP_VERSION.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART` (wait); assert `$env:LOCALAPPDATA\Programs\Desktop Cat\desktop_cat.exe` exists; start it, sleep 5 s, assert process `desktop_cat` runs; run the installer again (upgrade over the running app), assert exit code 0 and the exe still exists; write `HKCU:\...\Run` value `com.nativeapi.launch_at_login.desktop_cat` = `"<exe path>"`; start the app again; run `unins000.exe /VERYSILENT /SUPPRESSMSGBOXES` from the install dir (wait); sleep 3 s; assert the install dir is gone or empty of `desktop_cat.exe`, and the Run value is absent; `throw` on each failed assertion.
- [ ] **Step 2: Push the branch, run the workflow** (`gh workflow run windows.yml --ref installers`, `gh run watch`). Expected: FAIL at the installer build step (no `.iss`).
- [ ] **Step 3: Write `windows/installer/desktop_cat.iss`:** `#ifndef AppVersion` guard; `[Setup]` AppId GUID, AppName `Desktop Cat`, AppVersion, AppPublisher `Desktop Cat`, `DefaultDirName={autopf}\Desktop Cat`, `DefaultGroupName=Desktop Cat`, `DisableProgramGroupPage=yes`, `PrivilegesRequired=lowest`, `OutputDir` = repo `build\installer`, `OutputBaseFilename=DesktopCat-Setup-{#AppVersion}`, `SetupIconFile` = `..\runner\resources\app_icon.ico`, `UninstallDisplayIcon={app}\desktop_cat.exe`, `UninstallDisplayName=Desktop Cat`, `Compression=lzma2`, `SolidCompression=yes`, `WizardStyle=modern`, `CloseApplications=no`; `[Languages]` `compiler:Languages\Russian.isl`; `[Tasks]` `desktopicon` unchecked; `[Files]` `..\..\build\windows\x64\runner\Release\*` recursive; `[Icons]` group + optional desktop; `[Run]` launch, `postinstall nowait skipifsilent`, description `Запустить Desktop Cat`; `[UninstallRun]` `taskkill.exe /F /IM desktop_cat.exe`, `runhidden`, `RunOnceId`; `[Registry]` two `ValueType: none` entries with `uninsdeletevalue dontcreatekey` for the autostart value names; `[Code]` `PrepareToInstall` runs `taskkill.exe /F /IM desktop_cat.exe` and sleeps 1 s, returns ''.
- [ ] **Step 4: Workflow build:** ensure ISCC (`C:\Program Files (x86)\Inno Setup 6\ISCC.exe`; if missing `choco install innosetup --no-progress -y`); `ISCC.exe /DAppVersion=$env:APP_VERSION windows\installer\desktop_cat.iss`; drop the zip pack step; upload `build/installer/DesktopCat-Setup-*.exe` as artifact `desktop_cat-windows-installer`; tag release attaches the same file.
- [ ] **Step 5: Run the workflow again.** Expected: build + smoke test PASS; download the artifact and check its size is plausible (> 10 MB).
- [ ] **Step 6: README:** Windows section (download installer from Actions artifacts / Releases, SmartScreen, where it installs, update = run new installer, uninstall via «Приложения», autostart only via tray), Устройство table gets `windows/installer/desktop_cat.iss` and `tool/make_dmg.sh`, Планы: installers done, next settings; link spec and plan.
- [ ] **Step 7: Commit** `Build a Windows installer in Actions` (workflow, iss, README).
