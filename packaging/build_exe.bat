@echo off
REM ==============================================================================
REM KeepFrame - Windows Executable and Inno Setup Installer Builder
REM Can be executed directly from root or from packaging\
REM ==============================================================================
setlocal enabledelayedexpansion
cd /d "%~dp0\.."

echo ========================================================
echo  KeepFrame - Windows Build and Installer Script
echo ========================================================

REM [1/5] Detect or setup Python environment
set "PY_EXE="
if exist ".venv\Scripts\python.exe" (
    set "PY_EXE=.venv\Scripts\python.exe"
    echo [1/5] Using existing virtual environment: .venv
) else if exist ".venv-build\Scripts\python.exe" (
    set "PY_EXE=.venv-build\Scripts\python.exe"
    echo [1/5] Using existing build environment: .venv-build
) else (
    where python >nul 2>nul || (
        echo [ERROR] Python 3.10+ is required but not found in PATH: https://www.python.org/downloads/
        exit /b 1
    )
    echo [1/5] Creating build environment: .venv-build
    python -m venv .venv-build || exit /b 1
    set "PY_EXE=.venv-build\Scripts\python.exe"
)

REM [2/5] Ensure PyInstaller and project packages are available
echo [2/5] Checking dependencies...
"%PY_EXE%" -c "import PyInstaller" >nul 2>nul
if %errorlevel% neq 0 (
    echo Installing PyInstaller and dependencies...
    "%PY_EXE%" -m pip install --upgrade pip >nul
    "%PY_EXE%" -m pip install "pyinstaller>=6.6" pywin32 || exit /b 1
)

REM Get project version from pyproject.toml
for /f "delims=" %%v in ('"%PY_EXE%" packaging\get_version.py') do set "APP_VER=%%v"
if "%APP_VER%"=="" set "APP_VER=0.1.0"
echo Target Version: %APP_VER%
REM Check AI model
if not exist "src\keepframe\models\dinov2_vits14.onnx" (
    echo.
    echo [WARNING] AI model dinov2_vits14.onnx not found in src\keepframe\models\
    echo           The EXE will operate in quick/perceptual-hash mode only.
    echo           To bundle the full AI model, run tools\get_model.bat first.
    echo.
) else (
    echo AI model detected and ready to bundle.
)

REM [3/5] Build executable with PyInstaller
echo.
echo [3/5] Building KeepFrame.exe with PyInstaller...
"%PY_EXE%" -m PyInstaller packaging\keepframe.spec --noconfirm --clean || (
    echo [ERROR] PyInstaller build failed!
    exit /b 1
)

if not exist "dist\KeepFrame\KeepFrame.exe" (
    echo [ERROR] dist\KeepFrame\KeepFrame.exe was not created!
    exit /b 1
)
echo Executable bundle created in: dist\KeepFrame\

REM [4/5] Locate Inno Setup 6 compiler (ISCC.exe)
echo.
echo [4/5] Searching for Inno Setup 6 compiler ISCC.exe...
set "ISCC="

where iscc >nul 2>nul
if %errorlevel% equ 0 (
    for /f "tokens=*" %%i in ('where iscc') do (
        if not defined ISCC set "ISCC=%%i"
    )
)

if not defined ISCC (
    if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" (
        set "ISCC=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
    ) else if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" (
        set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
    ) else if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" (
        set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
    )
)

if not defined ISCC (
    if exist "C:\Program Files\Inno Setup 6\ISCC.exe" set "ISCC=C:\Program Files\Inno Setup 6\ISCC.exe"
    if exist "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" set "ISCC=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
)

REM [5/5] Build Windows Installer
if not defined ISCC goto :no_iscc

echo Found Inno Setup Compiler: "!ISCC!"
echo Building Windows Installer: dist\KeepFrame-Setup-%APP_VER%.exe
"!ISCC!" /DAppVersion=%APP_VER% packaging\installer.iss || (
    echo [ERROR] Inno Setup compilation failed!
    exit /b 1
)
echo.
echo ========================================================
echo  SUCCESS: Windows Installer created:
echo  dist\KeepFrame-Setup-%APP_VER%.exe
echo ========================================================
goto :done

:no_iscc
echo.
echo [INFO] Inno Setup 6 was not found on your system.
echo        The portable standalone application is ready at:
echo        dist\KeepFrame\KeepFrame.exe
echo.
echo        To generate the Windows Setup Installer: KeepFrame-Setup-%APP_VER%.exe
echo        install Inno Setup 6 by running:
echo            winget install JRSoftware.InnoSetup
echo        Then re-run this script.
echo.

:done
endlocal
