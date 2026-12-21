#!/bin/bash
# Fabrique build/JeuCartes.zip, à envoyer aux testeurs (Windows).
# Usage, depuis le dossier du projet, dans Git Bash :  bash tools/make_build.sh <chemin de Godot>
set -e
mkdir -p build/JeuCartes
touch build/.gdignore
"$1" --headless --path . --export-release "Windows" build/JeuCartes/JeuCartes.exe
cp tools/LISEZ-MOI.txt build/JeuCartes/
python -c "import shutil; shutil.make_archive('build/JeuCartes', 'zip', 'build', 'JeuCartes')"
ls -la build/JeuCartes build/JeuCartes.zip
