#!/bin/bash
# Resculpte tous les personnages (art/figures). Rien ne s'ouvre à l'écran.
#   bash tools/sculpt/sculpt.sh <chemin de Godot (…_console.exe)>
set -e
cd "$(dirname "$0")/../.."
G="$1"; T="$(cygpath -m "$(mktemp -d)")"
"$G" --headless --path . --script res://tools/sculpt/dump_figures.gd -- "$T" </dev/null
/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -nowarn:675 -o+ -platform:x64 -out:"$(cygpath -w "$T/Sculptor.exe")" "$(cygpath -w tools/sculpt/Sculptor.cs)"
"$T/Sculptor.exe" "$T"
"$G" --headless --path . --script res://tools/sculpt/pack_figures.gd -- "$T" </dev/null
