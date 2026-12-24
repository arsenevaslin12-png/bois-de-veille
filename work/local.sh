#!/usr/bin/env bash
# Tous les processus Godot de contrôle écrivent dans la mission.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../jeu"
ROOT="$(cd .. && pwd -W)"
G="$ROOT/work/moteur/Godot_v4.8-stable_win64_console.exe"
S="$ROOT/work/tests"
mkdir -p "$S" "$ROOT/work/godot-data" "$ROOT/work/vues"
export APPDATA="$ROOT/work/godot-data" LOCALAPPDATA="$ROOT/work/godot-data" TEMP="$ROOT/work/godot-data" TMP="$ROOT/work/godot-data"
export PYTHONDONTWRITEBYTECODE=1
# Conserver toutes les erreurs dans le journal, filtrer seulement l'affichage.
afficher() {
  grep -vE '^Godot|^Vulkan|^$|RID|leaked|Leaked|PagedAlloc|_free_rids|~Dep|never freed|ShaderRD|cleanup' "$1" | cut -c1-300 | head -n "${2:-80}" || true
}
importer() {
  timeout 650 "$G" --headless --path . --import --log-file "$S/import-godot.log" > "$S/import.log" 2>&1
  grep -E 'ERROR|SCRIPT|Parse' "$S/import.log" | head -25 || true
}
