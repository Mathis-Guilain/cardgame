#!/bin/bash
# Refait toutes les gravures du jeu : dessins au trait -> images -> gravures (une minute).
#   bash tools/engrave/engrave.sh <chemin de Godot (…_console.exe)>
# Rien ne s'ouvre à l'écran. Il faut Python et Windows (pour csc.exe) ; rien à installer.
set -e
cd "$(dirname "$0")/../.."
G="$1"; T="$(cygpath -m "$(mktemp -d)")"
python tools/make_art.py </dev/null
touch art/drawings/.gdignore
cp -r art/drawings "$T/in"; cp tools/engrave/furry.txt "$T/"
/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe -nologo -o+ -platform:x64 -r:System.Drawing.dll -out:"$(cygpath -w "$T/Engraver.exe")" "$(cygpath -w tools/engrave/Engraver.cs)"
for k in 1 2 3 4 5 6; do "$G" --headless --script tools/engrave/rasterize.gd -- "$T/in" $k/6 </dev/null >/dev/null 2>&1 & done; wait
"$T/Engraver.exe" "$T/in" "$(pwd -W)/art"
