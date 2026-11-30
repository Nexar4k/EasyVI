@echo off
title EasyVI - first-time setup
rem Run this once: it builds EasyVI.exe on this PC and opens it. After that, use EasyVI.exe.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0hub\Setup.ps1"
