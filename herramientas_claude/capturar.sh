#!/bin/bash
# Abre el juego ya compilado (compilar.sh) en modo humo y saca capturas SOLO de su ventana (PrintWindow).
# Uso: RR_SMOKE_SCREEN=<caso> [RR_SMOKE_PC=1] [RR_SMOKE_LONG=1] bash herramientas_claude/capturar.sh <carpeta> <ms> [ms...]
#   ms = milisegundos desde que se abre el Runner. La ventana aparece a los ~8.5 s (antes corren las autopruebas).
#   Deja <carpeta>/cap_<ms>.png. "sin ventana <ms>" = todavía no había ventana: pedir tiempos más tarde.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$1"; shift; mkdir -p "$DIR"
TIMES="$(IFS=,; echo "$*")"
G="$(cygpath -w "$(ls "$ROOT"/.superpowers/build/out/*.win | head -1)")"
RR_SMOKE=1 powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& '$(cygpath -w "$ROOT/herramientas_claude/capture.ps1")' -Exe 'C:\ProgramData\GameMakerStudio2-LTS2026\Cache\runtimes\runtime-2026.0.0.23\windows\x64\Runner.exe' -Game '$G' -OutDir '$(cygpath -w "$DIR")' -Times @($TIMES)"
