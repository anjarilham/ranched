@echo off
setlocal

where godot >nul 2>nul
if %errorlevel%==0 (
    rem Refresh Godot's cache first, so new scripts and fonts load after an update.
    godot --headless --import --path "%~dp0."
    godot --path "%~dp0"
    exit /b %errorlevel%
)

set "WINGET_GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
if exist "%WINGET_GODOT%" (
    start "" /wait "%WINGET_GODOT%" --headless --import --path "%~dp0."
    start "" "%WINGET_GODOT%" --path "%~dp0"
    exit /b 0
)

echo Could not find Godot 4 automatically.
echo Please install Godot 4 or open project.godot in Godot 4.
pause
exit /b 1
