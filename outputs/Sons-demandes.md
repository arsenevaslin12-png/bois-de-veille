# Sons de la simulation pour Claude

Prévoir quatre prises mono courtes, isolées, au format MP3. Les appels à `Sons.jouer` sont déjà conditionnés à la présence du fichier dans `jeu/sons/`.

| Fichier | Geste et intention |
|---|---|
| `ventre.mp3` | Faim marquée. Gargouillis sourd et bref, proche du corps. |
| `gorge_seche.mp3` | Soif marquée. Une déglutition sèche, sans parole. |
| `gourde.mp3` | Une gorgée suivie d'un petit bruit d'eau dans le métal. |
| `motoneige_demarrage.mp3` | Dernier geste de la fuite en motoneige. Le moteur tousse, prend, puis monte en régime. |

Ces quatre sons restent muets si leur fichier manque. La réparation de la bougie garde le bruit mécanique existant. Aucun fichier du lot audio partagé n'est modifié.
