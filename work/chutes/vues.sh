#!/usr/bin/env bash
source "$(dirname "$0")/../local.sh"
log="$S/chutes-1080.log"
timeout 110 "$G" --path . --position 3000,3000 --resolution 1280x720 --disable-vsync --log-file "$S/chutes-rendu.log" -- --essai=chutes "--sortie=$S" > "$log" 2>&1 || { tail -30 "$log"; exit 1; }
afficher "$log"
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|ERROR: ' "$log"; then exit 1; fi
python -B - "$S" <<'PY'
from pathlib import Path
import struct
import sys
for espece in ('cerf', 'cerf-bois', 'pente', 'biche', 'sanglier', 'lievre', 'loup', 'renard'):
    with (Path(sys.argv[1]) / f'e-flanc-{espece}.png').open('rb') as f:
        taille = struct.unpack('>II', f.read(24)[16:])
    assert taille == (1920, 1080), (espece, taille)
print("8 vues en 1920 x 1080")
PY
