#!/usr/bin/env bash
# Bancs unitaires de rig sans fenêtre, sans carte graphique, hors session de jeu.
source "$(dirname "$0")/../local.sh"
statut=0
for cas in "${@:-mesurer terrain detente}"; do
  for nom in $cas; do
    case "$nom" in
      mesurer|terrain|detente|anatomie) ;;
      *) echo "Banc inconnu $nom" >&2; exit 2 ;;
    esac
    log="$S/gibier6-$nom.log"
    timeout 90 "$G" --headless --path . --script "$ROOT/work/gibier6/$nom.gd" --log-file "$S/gibier6-$nom-moteur.log" -- "$S" > "$log" 2>&1 || statut=1
    if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ÉCHEC' "$log"; then statut=1; fi
    if [[ "$statut" == 1 ]]; then head -30 "$log"; else grep -E '^ALLURES|^VIRAGE|^LIÈVRE|^SOL ' "$log"; fi
  done
done
exit "$statut"
