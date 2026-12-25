@echo off
setlocal
"%~dp0AtlasSetup.exe" update
set "result=%errorlevel%"
pause
exit /b %result%
