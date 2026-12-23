#!/bin/bash
# Fabrique build/JeuCartesDebug/JeuCartesDebug.exe : le jeu avec le menu de debug (F1).
# Usage, depuis le dossier du projet, dans Git Bash :  bash tools/make_debug_build.sh <chemin de Godot>
set -e
mkdir -p build/JeuCartesDebug
touch build/.gdignore
"$1" --headless --path . --export-release "Debug" build/JeuCartesDebug/JeuCartesDebug.exe
ls -la build/JeuCartesDebug
