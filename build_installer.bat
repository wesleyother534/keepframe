@echo off
REM KeepFrame - Windows Installer builder entrypoint
setlocal
cd /d "%~dp0"
call packaging\build_exe.bat %*
endlocal
