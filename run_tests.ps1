# Lance les tests du moteur avec Godot, sans fenêtre.
# Usage, depuis le dossier du projet :  .\run_tests.ps1
#
# Godot est cherché dans cet ordre :
#   1. la variable d'environnement GODOT (chemin complet vers Godot_..._console.exe) ;
#   2. la commande godot_console, si elle existe ;
#   3. le dossier où winget installe Godot.

$godot = $env:GODOT
if (-not $godot) {
    $cmd = Get-Command godot_console -ErrorAction SilentlyContinue
    if ($cmd) { $godot = $cmd.Source }
}
if (-not $godot) {
    $found = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*\Godot_v4*_console.exe" -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($found) { $godot = $found.FullName }
}
if (-not $godot) {
    Write-Host "Godot introuvable. Indique son chemin avec : `$env:GODOT = 'C:\...\Godot_v4.8-stable_win64_console.exe'"
    exit 1
}

& $godot --headless --path $PSScriptRoot --script res://tests/run_tests.gd
exit $LASTEXITCODE
