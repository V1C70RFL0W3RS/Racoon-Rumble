#!/bin/bash
# Compila con Igor (VM, Windows) y corre el juego con RR_SELFTEST=1 (las autopruebas cierran el juego al terminar).
# Uso (desde el Bash de Claude, NO desde PowerShell):  bash herramientas_claude/compilar.sh [segundos_max] [smoke]
# Salida en .superpowers/build/ (ignorada por git): build.log, game.log, out/*.win. Imprime "SELFTEST: N OK, M FALLAS".
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="$ROOT/.superpowers/build"; mkdir -p "$W/out"
RT=/c/ProgramData/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.0.0.23
R='C:\ProgramData\GameMakerStudio2-LTS2026\Cache\runtimes\runtime-2026.0.0.23'
U='C:\Users\bryan\AppData\Roaming\GameMakerStudio2-LTS2026\seatedspark_4971797'
WIN_ROOT="$(cygpath -w "$ROOT")"; WIN_W="$(cygpath -w "$W")"
rm -f "$W/out/"*.win
"$RT/bin/igor/windows/x64/Igor.exe" -j=8 --project="$WIN_ROOT\Proyecto Videojuegos 2D.yyp" --user="$U" \
  --runtimePath="$R" --pf="C:/ProgramData/GameMakerStudio2-LTS2026/Prefabs" \
  --cache="$WIN_W\cache" --temp="$WIN_W\temp" --of="$WIN_W\out\game.win" -- Windows Compile > "$W/build.log" 2>&1
if ! grep -q "Igor complete." "$W/build.log" || grep -q "^Error :" "$W/build.log"; then
  echo "BUILD FALLÓ"; grep -iE "error|fail" "$W/build.log" | head -30; exit 1
fi
cd "$W/out" || exit 1
if [ "$2" = "smoke" ]; then export RR_SMOKE=1; else export RR_SELFTEST=1; fi
WIN_FILE="$(ls *.win | head -1)"; timeout "${1:-60}" "$RT/windows/x64/Runner.exe" -game "$WIN_FILE" > "$W/game.log" 2>&1
echo "runner exit=$?"
grep -E "SELFTEST FALLA|SELFTEST:|ERROR|############|FATAL" "$W/game.log" | tail -60
