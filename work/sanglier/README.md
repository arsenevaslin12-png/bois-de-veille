# Sanglier

Le GLB prêt à jouer est dans `jeu/modeles/sanglier.glb`. Il comporte 34 114 triangles répartis sur deux surfaces opaques. Le pelage est peint dans une texture de 2 048 × 1 024, prolongée par des soies orientées le long de la silhouette. Le squelette utilise 21 os et les six animations sont inscrites dans le fichier.

## Refaire le modèle

Depuis la racine de la mission, avec Python, NumPy et OpenCV, exécuter `python -B work/sanglier/anatomie.py`. Le résultat est écrit dans `work/sanglier/sanglier.glb`. Une fois le jeu et l'éditeur fermés, le copier dans `jeu/modeles/` et lancer `bash work/import.sh`.

## Contrôler le modèle importé

Depuis la racine dans Git Bash, exécuter les commandes suivantes. Le premier contrôle ne sollicite pas la carte graphique. Le second rend trois vues dans un décor de test éclairé par le ciel du jeu. La distance entre la caméra et son point de visée vaut deux mètres.

```bash
source work/local.sh
mkdir -p "$ROOT/work/sanglier/apercus"
"$G" --path . --headless --script "$ROOT/work/sanglier/voir.gd"
"$G" --path . --audio-driver Dummy --script "$ROOT/work/sanglier/voir.gd" --resolution 1920x1080 --borderless
```

Le test échantillonne chaque clip à 121 instants. Le repère inférieur du groin descend à 4 mm du plan au cours des 5 secondes de fouissage. Le pied antérieur parcourt 44,7 cm d'avant en arrière en marche et 52,2 cm en fuite. Ces valeurs sont mesurées dans l'espace du modèle, avant application de la pente et de l'épaisseur de neige. La chute est contrôlée séparément dans l'essai des cinq espèces.

Le fichier `voir.py` propose un contrôle supplémentaire du modèle de travail par réimport dans Blender et rendu Cycles sur processeur. Il accepte des couples clip et temps en secondes, par exemple `blender --background --factory-startup --threads 5 --python work/sanglier/voir.py -- repos fouille=2.5 fuite=0.1`.
