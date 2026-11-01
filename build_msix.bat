@echo off
REM KeepFrame - MSIX Package builder entrypoint
setlocal
cd /d "%~dp0"
call packaging\build_msix.bat %*
endlocal
