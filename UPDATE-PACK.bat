@echo off
rem Drag your new AincradUI / saojob jar(s) onto this file. Double-click with nothing to just republish.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update-pack.ps1" %*
echo.
pause
