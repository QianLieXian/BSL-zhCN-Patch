@echo off
setlocal DisableDelayedExpansion
if "%~1"=="" goto picker
if "%~2"=="" goto dragged
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Apply-Optimized.ps1" -SourceZip "%~1" -OutputZip "%~2"
exit /b %errorlevel%
:dragged
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Apply-Optimized.ps1" -SourceZip "%~1"
goto done
:picker
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Apply-Optimized.ps1"
:done
set "result=%errorlevel%"
if not "%result%"=="0" echo Patch failed. The original BSL ZIP was not modified.
pause
exit /b %result%
