#!/usr/bin/env bash
# Vérifier le volume sans produire un nouvel exécutable ni toucher à la livraison précédente.
source "$(dirname "$0")/../local.sh"
timeout 340 "$G" --headless --path . --export-pack Windows "$S/mesure6.pck" --log-file "$S/taille6-godot.log" > "$S/taille6.log" 2>&1
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$S/taille6.log"; then grep -m8 'ERROR' "$S/taille6.log"; exit 1; fi
pck=$(wc -c < "$S/mesure6.pck")
moteur=$(wc -c < "$ROOT/work/moteur/windows_release_x86_64.exe")
printf 'Ressources %d octets\nMoteur existant %d octets\nSomme %d octets\n' "$pck" "$moteur" "$((pck+moteur))" | tee "$S/taille6.txt"
test "$((pck+moteur))" -lt 1200000000
