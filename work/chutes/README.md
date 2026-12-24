# Contrôle des chutes

Depuis la racine du dossier, sous Git Bash, lancer `bash work/chutes/test.sh` puis `bash work/chutes/vues.sh`. Le premier lance Godot sans rendu. Le second contrôle les huit images en 1920 × 1080.

Le test de pose utilise 24 animaux par modèle, dont 12 impacts de chaque côté, sur quatre classes de pente de la vraie carte. Avant le tir, il alterne repos, marche et course. Un tiers des animations est mis en veille à distance. Le test appelle la même fonction `Bete.tomber` qu’en partie puis attend la fin de la chute. Il mesure en relisant les sommets transformés du maillage, indépendamment des cibles utilisées pour poser les membres.

- L’angle est l’écart entre l’axe transversal du bassin et la normale locale à la surface. Zéro correspond au flanc. La limite du test est 15°.
- Chaque hauteur de patte est le minimum signé des sommets de son extrémité. Une mesure négative indique un léger enfoncement. La limite est de 4 cm de chaque côté. Le minimum des bois doit être positif ou nul.
- La surface comprend la hauteur interpolée du terrain, le lissage de proximité et la litière neigeuse. Les rides fines et les empreintes calculées sur la carte graphique ne sont pas lues. Les vues dans le moteur servent à vérifier le rendu.

Le détail des 144 chutes est écrit dans `work/tests/chutes.csv` et les images dans `work/tests/e-flanc-*.png`. Pour tester 240 cerfs, passer `controle` puis dix fois `cerf` à `test.sh`. Chaque lancement remplace le CSV.

En cas de changement de maillage, vérifier les numéros d’os avec `bash work/chutes/test.sh inspection`, actualiser les groupes dans `work/chutes/calibrer.py`, lancer `bash work/chutes/test.sh points`, puis `python -B work/chutes/calibrer.py` pour recalculer les points d’appui. Le script Python utilise NumPy.
