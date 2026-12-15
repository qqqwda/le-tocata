@echo off
rem Le Tocata: empieza directo en la tocata (para probar). No pisa tus partidas.
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"

if not exist "%GODOT%" (
    echo No se encontro Godot en:
    echo   %GODOT%
    echo Edita la variable GODOT en este archivo con la ruta correcta.
    pause
    exit /b 1
)

rem Atajo para probar: abre la tocata de inmediato, con la tarde y lo opcional listo.
start "" "%GODOT%" --path "%~dp0." -s res://tools/atajo_tocata.gd
