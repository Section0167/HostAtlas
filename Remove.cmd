@echo off
setlocal
"%~dp0AtlasSetup.exe" remove
set "result=%errorlevel%"
pause
exit /b %result%
