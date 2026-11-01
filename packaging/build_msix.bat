@echo off
REM ==============================================================================
REM KeepFrame - MSIX Package Builder
REM Creates dist\KeepFrame-<version>.msix using Windows SDK MakeAppx.exe
REM ==============================================================================
setlocal enabledelayedexpansion
cd /d "%~dp0\.."

echo ========================================================
echo  KeepFrame - MSIX Package Builder
echo ========================================================

REM [1/4] Ensure base executable bundle exists
if not exist "dist\KeepFrame\KeepFrame.exe" (
    echo [1/4] Base executable bundle missing. Running build_exe.bat first...
    call packaging\build_exe.bat || (
        echo [ERROR] Base build failed!
        exit /b 1
    )
) else (
    echo [1/4] Found existing bundle in dist\KeepFrame\
)

REM Get project version
for /f "delims=" %%v in ('python packaging\get_version.py') do set "APP_VER=%%v"
if "%APP_VER%"=="" set "APP_VER=0.1.0"
echo Target Version: %APP_VER%

REM [2/4] Locate Windows SDK MakeAppx.exe and SignTool.exe
echo.
echo [2/4] Searching for Windows SDK MakeAppx.exe...
set "MAKEAPPX="
set "SIGNTOOL="

for /f "delims=" %%p in ('powershell -NoProfile -Command "(Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\*\x64\makeappx.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1).FullName"') do (
    if exist "%%p" set "MAKEAPPX=%%p"
)

if not defined MAKEAPPX (
    echo [ERROR] Windows SDK MakeAppx.exe not found!
    echo         Please install the Windows 10/11 SDK or Visual Studio Desktop development tools.
    exit /b 1
)

for /f "delims=" %%p in ('powershell -NoProfile -Command "(Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\*\x64\signtool.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1).FullName"') do (
    if exist "%%p" set "SIGNTOOL=%%p"
)

echo Found MakeAppx: "!MAKEAPPX!"
if defined SIGNTOOL echo Found SignTool: "!SIGNTOOL!"

REM [3/4] Prepare MSIX staging directory
echo.
echo [3/4] Staging files for MSIX packaging...
if exist "dist\msix_layout" rmdir /s /q "dist\msix_layout"
mkdir "dist\msix_layout"
xcopy /E /I /Q /Y "dist\KeepFrame\*" "dist\msix_layout\" >nul
copy /Y "packaging\msix\AppxManifest.xml" "dist\msix_layout\AppxManifest.xml" >nul
mkdir "dist\msix_layout\Assets"
xcopy /E /I /Q /Y "packaging\msix\Assets\*" "dist\msix_layout\Assets\" >nul

REM [4/4] Package MSIX
echo.
echo [4/4] Packing MSIX package...
set "MSIX_OUT=dist\KeepFrame-%APP_VER%.msix"
if exist "!MSIX_OUT!" del /f /q "!MSIX_OUT!"

powershell -NoProfile -Command "& '!MAKEAPPX!' pack /d 'dist\msix_layout' /p '!MSIX_OUT!' /o"
if %errorlevel% neq 0 (
    echo [ERROR] MakeAppx failed!
    exit /b 1
)

REM Sign with test certificate if SignTool is available
if defined SIGNTOOL (
    echo.
    echo Signing with test certificate for local testing...
    if not exist "dist\KeepFrame-TestCert.pfx" (
        powershell -NoProfile -Command "$cert = New-SelfSignedCertificate -Type Custom -Subject 'CN=KeepFrame' -KeyUsage DigitalSignature -FriendlyName 'KeepFrame Test Certificate' -CertStoreLocation 'Cert:\CurrentUser\My' -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3'); $pwd = ConvertTo-SecureString -String 'KeepFrame123' -Force -AsPlainText; Export-PfxCertificate -Cert $cert -FilePath 'dist\KeepFrame-TestCert.pfx' -Password $pwd | Out-Null"
    )
    powershell -NoProfile -Command "& '!SIGNTOOL!' sign /fd SHA256 /a /f 'dist\KeepFrame-TestCert.pfx' /p 'KeepFrame123' '!MSIX_OUT!'" >nul 2>nul
    if %errorlevel% equ 0 (
        echo Package signed with test certificate: dist\KeepFrame-TestCert.pfx
    )
)

echo.
echo ========================================================
echo  SUCCESS: MSIX package created:
echo  !MSIX_OUT!
echo ========================================================
echo.
echo Note for MSIX Installation:
echo - Microsoft Store: Submit directly to Partner Center (Store signs it automatically).
echo - Local / Sideload Test: Double-click dist\KeepFrame-TestCert.pfx to install it into
echo   Local Machine / Trusted People (Guvenilen Kisiler) before installing the MSIX.
echo.

endlocal
