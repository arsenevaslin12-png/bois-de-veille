#!/usr/bin/env bash
# voir.sh essai motif_de_lignes [planche photos colonnes]
cd "$(dirname "$0")"; bash essai.sh "$1" ${LIM:-300} 600 | grep -E "$2|RAT|ERROR|KO|Parse" | cut -c1-${L:-240} | head -${N:-40}
[ -n "${3:-}" ] && python grille.py "$(pwd -W)/tests/$3" "$4" "$5"
exit 0
