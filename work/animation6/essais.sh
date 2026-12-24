#!/usr/bin/env bash
# Un monde neuf pour chaque essai. Les profils et journaux restent dans l'atelier.
source "$(dirname "$0")/../local.sh"
acces="$S/mission6"
mkdir -p "$acces"
cd "$ROOT"
bilan=0
for nom in "$@"; do
  printf '%s DEBUT %s\n' "$(date +%T)" "$nom" | tee -a "$acces/batch.log"
  code=0
  case "$nom" in
    voix) bash work/voix.sh > "$acces/$nom.log" 2>&1 || code=$?;;
    reseau) bash work/reseau.sh leger > "$acces/$nom.log" 2>&1 || code=$?;;
    fenetre-reseau) bash work/fenetre-reseau.sh > "$acces/$nom.log" 2>&1 || code=$?;;
    *)
      mode=(--headless --fixed-fps 60)
      if [[ "$nom" == vie ]]; then mode=(--headless --fixed-fps 24); fi
      timeout 455 "$G" --path "$ROOT/jeu" "${mode[@]}" --log-file "$acces/$nom-godot.log" -- "--essai=$nom" "--sortie=$acces" > "$acces/$nom.log" 2>&1 || code=$?
      ;;
  esac
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: |coincé vers |ÉCHEC|ECHEC|RATÉ' "$acces/$nom.log"; then code=1; fi
  if [[ "$nom" == partie ]] && ! grep -q 'fini true' "$acces/$nom.log"; then code=1; fi
  if [[ "$nom" == gibier ]] && ! grep -q 'cerf mort true' "$acces/$nom.log"; then code=1; fi
  printf '%s FIN %s %d\n' "$(date +%T)" "$nom" "$code" | tee -a "$acces/batch.log"
  if [[ "$code" != 0 ]]; then bilan=1; tail -10 "$acces/$nom.log"; fi
done
exit "$bilan"
