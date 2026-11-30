@echo off
title EasyVI (console mode)
rem Same launcher as the hub, but in this window. The hub itself is EasyVI.exe.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hub\Launch.ps1"
pause
