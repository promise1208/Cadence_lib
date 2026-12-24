@echo off
setlocal

for %%I in ("%~dp0..") do set "LIB_ROOT=%%~fI"
set "ENV_FILE=D:\Cadence\SPB_Data\pcbenv\env"

echo Updating Cadence library paths...
echo Library root: %LIB_ROOT%
echo Env file    : %ENV_FILE%
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update-CadenceLibraryPath.ps1" -LibraryRoot "%LIB_ROOT%" -EnvFile "%ENV_FILE%"

echo.
if errorlevel 1 (
  echo Failed to update Cadence library paths.
) else (
  echo Cadence library paths updated successfully.
)

echo.
if /i "%~1"=="--no-pause" goto :eof
pause
