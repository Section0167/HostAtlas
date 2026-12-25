@echo off
setlocal
"%~dp0AtlasSetup.exe" install
set "result=%errorlevel%"
pause
exit /b %result%
