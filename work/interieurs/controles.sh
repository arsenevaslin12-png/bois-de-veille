#!/usr/bin/env bash
# Tests hors écran, sauf les trois mesures qui lisent effectivement la carte graphique.
source "$(dirname "$0")/../local.sh"
out="$S/m5"
mkdir -p "$out"
code=0
for cas in "$@"; do
  libre=$(df -k . | tail -1 | awk '{print $4}')
  if [[ "$libre" -lt 22000000 ]]; then echo "Espace libre insuffisant pour un nouvel essai"; exit 2; fi
  args=(--headless --fixed-fps 60)
  case "$cas" in
    vie) args=(--position 3000,3000 --resolution 1600x900 --fixed-fps 24 --disable-vsync);;
    interieurs|chasse|fluidite|prises|apparitions) args=(--position 3000,3000 --resolution 1600x900 --disable-vsync);;
  esac
  supplement=()
  nom="$cas"
  if [[ "$cas" == prises ]]; then
    nom=interieurs
    args=(--position 3000,3000 --resolution 1920x1080 --disable-vsync)
    supplement=(--photos=1)
  fi
  if [[ "${args[0]}" != --headless ]]; then
    while powershell.exe -NoProfile -Command 'if (Get-CimInstance Win32_Process | Where-Object { $_.Name -like "Godot*win64.exe" -and $_.CommandLine -notmatch "headless" }) { "attendre" }' | grep -q 'attendre'; do sleep 8; done
    if [[ $(df -k . | tail -1 | awk '{print $4}') -lt 22000000 ]]; then exit 2; fi
  fi
  echo "Début $cas"
  log="$out/$cas.txt"
  retour=0
  timeout 650 "$G" --path . "${args[@]}" --log-file "$out/$cas.log" -- "--essai=$nom" "--sortie=$out" "${supplement[@]}" > "$log" 2>&1 || retour=$?
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]' "$log"; then retour=1; fi
  if [[ "$cas" = partie ]] && ! grep -q 'fini true' "$log"; then retour=1; fi
  echo "$cas $retour" | tee -a "$out/statut.txt"
  tail -4 "$log"
  if [[ "$retour" != 0 ]]; then
    code=1
    grep -E 'SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]' "$log" | head -8 || true
    if grep -q 'Parse Error' "$log"; then exit 1; fi
  fi
done
exit "$code"
