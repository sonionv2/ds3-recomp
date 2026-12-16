@echo off
rem Builds Dark Souls III's native code library on this PC (see Build-DS3-Library.ps1 and README-DS3.txt).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build-DS3-Library.ps1" %*
pause
