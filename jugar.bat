@echo off
rem Ejecuta Le Tocata con Godot 4.7.2 (instalado via winget).
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"

if not exist "%GODOT%" (
    echo No se encontro Godot en:
    echo   %GODOT%
    echo Edita la variable GODOT en este archivo con la ruta correcta.
    pause
    exit /b 1
)

start "" "%GODOT%" --path "%~dp0."
