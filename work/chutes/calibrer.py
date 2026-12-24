"""Sélectionner le bord des sabots après bash work/chutes/test.sh points."""
from pathlib import Path
import numpy as np

racine = Path(__file__).resolve().parents[2]
groupes = {
    "cerf": (.077, [[9, 10], [15, 16], [37, 38], [42, 43]]),
    "loup": (.059, [[17, 18, 16], [22, 23, 21], [5, 6], [10, 11]]),
    "sanglier": (.075, [[10, 9], [13, 12], [17, 16], [20, 19]]),
    "renard": (.048, [[13, 12], [16, 15], [4, 3], [7, 6]]),
    "lievre": (.026, [[15, 14], [18, 17], [4, 3], [7, 6]]),
}
# Points de support dans les directions susceptibles de toucher la neige.
directions = np.array([(x, y, z) for x in (-1, 1)
                       for y, z in [(0, 0), (-.8, 0), (.7, 0), (0, -1), (0, 1)]])
texte = ['extends RefCounted', '# Appuis en millimètres dans la pose de repos. Voir work/chutes/calibrer.py.', 'const PIEDS := {']
for espece, (haut, os) in groupes.items():
    mesures = racine / "work" / "tests" / f"appuis-{espece}.bin"
    xyz = np.fromfile(mesures, np.float32).reshape(-1, 5)
    texte.append(f'\t"{espece}": [')
    for ids in os:
        pied = xyz[np.isin(xyz[:, 3], ids) & (xyz[:, 1] < haut), :3]
        selection = np.unique((pied @ directions.T).argmax(0))
        points = np.rint(pied[selection] * 1000).astype(int)
        texte.append('\t\t[' + ','.join(f'Vector3({x},{y},{z})' for x, y, z in points) + '],')
    texte.append('\t],')
texte.append("}")
(racine / "jeu" / "scripts" / "appuis_betes.gd").write_text("\n".join(texte)+"\n", encoding="utf-8", newline="\n")
