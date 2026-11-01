# KeepFrame — Windows Packaging & Installation

This directory contains the tools and configuration files needed to package KeepFrame into a standalone Windows executable (`KeepFrame.exe`), a professional Windows installer (`KeepFrame-Setup-x.y.z.exe`), and official Windows Package Manager (`winget`) manifests.

---

## 1. Quick Build (One-Click)

From the project root:
```bat
build_installer.bat
```
or from `packaging\`:
```bat
build_exe.bat
```

This automated script:
1. Detects or sets up the Python build environment.
2. Ensures `pyinstaller` and dependencies are installed.
3. Checks if the AI model (`src\keepframe\models\dinov2_vits14.onnx`) is available.
4. Reads the version from `pyproject.toml`.
5. Compiles `dist\KeepFrame\KeepFrame.exe` using PyInstaller.
6. Automatically discovers Inno Setup 6 compiler (`ISCC.exe`).
7. Compiles the installer: `dist\KeepFrame-Setup-<version>.exe`.

---

## 2. Inno Setup Compiler (`ISCC.exe`)

The Windows Setup installer is built using **Inno Setup 6**.

If Inno Setup is not yet installed on your Windows machine, install it in seconds using `winget`:
```powershell
winget install JRSoftware.InnoSetup
```
or download it from: https://jrsoftware.org/isdl.php

`build_exe.bat` automatically checks:
- `%PATH%`
- `%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe`
- `%ProgramFiles%\Inno Setup 6\ISCC.exe`
- `%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe`

### Installer Highlights (`installer.iss`)
- **Modern UI & Localization:** English and Turkish setup wizard.
- **64-bit Architecture:** Native 64-bit Windows support (`ArchitecturesAllowed=x64compatible`).
- **Flexible Privileges:** Installs for current user or all users (`PrivilegesRequired=lowest` with commandline override).
- **Silent Deployment:** Fully compatible with silent installs (`/SILENT`, `/VERYSILENT /NORESTART`) for `winget` and enterprise deployment.
- **Single Instance & Process Handling:** Automatically checks for running instances during install/uninstall (`AppMutex`, `CloseApplications=yes`).
- **Windows Integration:**
  - Start Menu shortcut and optional Desktop shortcut.
  - Windows Run (`Win+R`) and command-line path integration (`App Paths\KeepFrame.exe`).
  - Clean uninstaller registered in Windows Settings > Apps > Installed apps.

---

## 3. Windows Package Manager (`winget`)

The `packaging/winget/` directory contains validated manifests for Microsoft's official Windows Package Manager:
```
packaging/winget/manifests/o/OmerBek/KeepFrame/0.1.0/
├── OmerBek.KeepFrame.yaml              (Version manifest)
├── OmerBek.KeepFrame.installer.yaml    (Installer specification)
├── OmerBek.KeepFrame.locale.en-US.yaml (English metadata)
└── OmerBek.KeepFrame.locale.tr-TR.yaml (Turkish metadata)
```

### Validate Manifests
You can validate the manifests anytime using:
```powershell
winget validate packaging/winget/manifests/o/OmerBek/KeepFrame/0.1.0/
```

### Publishing to winget-pkgs
When a new release is published on GitHub:
1. Calculate the SHA256 of `dist\KeepFrame-Setup-<version>.exe`:
   ```powershell
   Get-FileHash dist\KeepFrame-Setup-<version>.exe -Algorithm SHA256
   ```
2. Update `InstallerSha256` and `InstallerUrl` in `OmerBek.KeepFrame.installer.yaml`.
3. Submit a pull request to [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs) or use `wingetcreate`:
   ```powershell
   wingetcreate submit packaging/winget/manifests/o/OmerBek/KeepFrame/<version>/
   ```
Users will then be able to install KeepFrame simply by running:
```powershell
winget install OmerBek.KeepFrame
```

---

## 4. File Structure

| File | Purpose |
|---|---|
| `installer.iss` | Inno Setup 6 script configured for Windows 10/11 (TR + EN) |
| `build_exe.bat` | End-to-end Windows build and installer batch script |
| `keepframe.spec` | PyInstaller specification (bundles icons, ONNX models, and runtimes) |
| `launcher.py` | Top-level entry script with Windows multiprocessing freeze support |
| `keepframe.manifest` | Windows application manifest (DPI PerMonitorV2, UTF-8, long paths) |
| `keepframe.ico` | Application icon in multiple resolutions (16 to 256 px) |
| `winget/` | Official Windows Package Manager (winget) manifests |
