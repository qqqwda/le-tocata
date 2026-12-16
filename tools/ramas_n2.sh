#!/bin/sh
# Juega la Noche 2 por todas las ramas de tools/prueba_noche2.gd (RAMAS 0..3), una tras otra.
# Uso (Git Bash): sh tools/ramas_n2.sh [capturas/ramas_n2]
# Cada rama deja sus fotos en <salida>/rama_N y su registro en <salida>/rama_N.log.
# Termina con "RAMAS N2 OK" o con la lista de ramas que fallaron.
GODOT="${GODOT:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe}"
SALIDA="${1:-capturas/ramas_n2}"
mkdir -p "$SALIDA"
FALLAS=""
for N in 0 1 2 3; do
	"$GODOT" --path . --resolution 640x480 -s res://tools/prueba_noche2.gd -- salida="$SALIDA/rama_$N" rama=$N > "$SALIDA/rama_$N.log" 2>&1
	grep -E "^RAMA:|^CARTEL:|PRUEBA N2|SCRIPT ERROR" "$SALIDA/rama_$N.log"
	if ! grep -q "PRUEBA N2 OK" "$SALIDA/rama_$N.log" || grep -q "SCRIPT ERROR" "$SALIDA/rama_$N.log"; then
		FALLAS="$FALLAS $N"
	fi
done
if [ -z "$FALLAS" ]; then
	echo "RAMAS N2 OK"
else
	echo "RAMAS N2 FALLARON:$FALLAS"
	exit 1
fi
