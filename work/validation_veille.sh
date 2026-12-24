#!/usr/bin/env bash
# Contrôles distincts des prises de vue. Les copies réseau restent sur 127.0.0.1.
source "$(dirname "$0")/local.sh"
cd "$ROOT"
case "$1" in
  binaire)
    bash work/export.sh sans-rendu
    cd "$ROOT/outputs/Bois de Veille"
    for essai in batiments ronde secte; do
      journal="$S/export/$essai.log"
      timeout 240 './Bois de Veille.exe' --headless --fixed-fps 60 --log-file "$journal" -- "--essai=$essai" "--sortie=$S/export" > "$S/export/$essai-console.log" 2>&1
      ! grep -Eq 'ERROR: |SCRIPT ERROR|ÉCHEC|ECHEC|RATÉ' "$journal" || { tail -12 "$journal"; exit 1; }
      tail -1 "$journal"
    done
    ;;
  ecran)
    bash work/veille.sh hasard
    bash work/veille.sh album
    bash work/reseau.sh
    bash work/controler_veille.sh
    ;;
  film)
    bash work/veille.sh film
    bash work/encoder_veille.sh
    ;;
  *) exit 2 ;;
esac
