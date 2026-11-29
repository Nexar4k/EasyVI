@echo off
title EasyVI Hub - debug
rem Opens the hub with a console so any error is visible.
powershell -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Hub.ps1"
pause
