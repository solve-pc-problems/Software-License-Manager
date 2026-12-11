@echo off
setlocal
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" (
  echo Windows PowerShell 5.1 is required.
  pause
  exit /b 1
)
"%PS%" -NoLogo -NoProfile -STA -File "%~dp0Software-License-Manager.ps1"
if errorlevel 1 pause
