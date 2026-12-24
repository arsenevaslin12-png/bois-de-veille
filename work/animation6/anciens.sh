#!/usr/bin/env bash
# Contrôles supplémentaires des missions antérieures. Une seule session à la fois,
# hormis les paires hôte-invité. Les profils de sauvegarde sont locaux.
source "$(dirname "$0")/../local.sh"
out="$S/mission6"
mkdir -p "$out"
cd "$ROOT"
bilan=0
for cas in "$@"; do
  for attente in {1..120}; do
    libre=$(df -k . | tail -1 | awk '{print $4}')
    seuil=15400000
    if [[ "$cas" == "micro" || "$cas" == "lan" || "$cas" == "fenetre-reseau" ]]; then seuil=16800000; fi
    if [[ "$libre" -gt "$seuil" ]] && ! powershell.exe -NoProfile -Command 'if (Get-Process -Name "Godot*win64","javaw","hl2","Batman*","cs2","GTA5*","FortniteClient*","RDR2" -ErrorAction SilentlyContinue) { "attendre" }' | grep -q 'attendre'; then break; fi
    sleep 5
  done
  if [[ "$libre" -le "$seuil" || "$attente" == 120 ]]; then exit 2; fi
  printf '%s DEBUT %s\n' "$(date +%T)" "$cas" | tee -a "$out/batch.log"
  code=0
  log="$out/$cas.log"
  case "$cas" in
    mesures) essais=fluidite,apparitions;;
    photos) essais=mains,talkie,chutes;;
    salles) essais=interieurs;;
  esac
  case "$cas" in
    mesures|photos|salles)
      timeout 430 "$G" --path "$ROOT/jeu" --position 3000,3000 --resolution 1600x900 --disable-vsync --log-file "$out/$cas-godot.log" -- "--essai=$essais" "--sortie=$out" > "$log" 2>&1 || code=$?
      if [[ "$cas" == mesures ]]; then cp "$log" "$S/apres6.log"; fi;;
    matins)
      profil="$S/m5/matin-$(date +%s)-$$"
      mkdir -p "$profil"
      APPDATA="$profil" LOCALAPPDATA="$profil" TEMP="$profil" TMP="$profil" timeout 230 "$G" --headless --audio-driver Dummy --fixed-fps 60 --path "$ROOT/jeu" --log-file "$out/matins-godot.log" --script "$ROOT/work/interieurs/matins.gd" > "$log" 2>&1 || code=$?
      grep -q 'MATINS erreurs=0' "$log" || code=1;;
    lan) powershell.exe -NoProfile -File work/quotidien/reprise_lan.ps1 > "$log" 2>&1 || code=$?;;
    micro|fenetre-reseau) bash "work/$cas.sh" > "$log" 2>&1 || code=$?;;
    foulee) bash work/chutes/test.sh foulee > "$log" 2>&1 || code=$?;;
    parcours) timeout 460 "$G" --headless --fixed-fps 60 --path "$ROOT/jeu" --log-file "$out/$cas-godot.log" -- --essai=survie,liaisons,acces,parois,approche "--sortie=$out" > "$log" 2>&1 || code=$?;;
    *) echo "Essai non reconnu $cas"; exit 2;;
  esac
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]' "$log"; then code=1; fi
  printf '%s FIN %s %d\n' "$(date +%T)" "$cas" "$code" | tee -a "$out/batch.log"
  if [[ "$code" != 0 ]]; then bilan=1; tail -10 "$log"; fi
done
exit "$bilan"
