#!/bin/sh
# Uso: sh tools/captura.sh capturas/antes [horas=noche] [vistas=calle,porton]
cd "$(dirname "$0")/.." || exit 1
GODOT="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe"
SALIDA="${1:-capturas/ahora}"
shift
"$GODOT" --path . --resolution 640x480 -s res://tools/captura.gd -- "salida=$SALIDA" "$@" 2>&1 | grep -vE '^(Godot Engine|Vulkan|D3D12|OpenGL|$)'
