# Reconstruire les sept espèces

À la racine du dossier de mission, avec PowerShell, Python 3, NumPy, OpenCV, Requests et Blender 5.2. Les données fournies sont dans `work/scans`. Le modèle de souris est téléchargé après contrôle de la licence sur Objaverse. Les intermédiaires sont placés dans `work/tests/faune6`. Les fichiers .bin et .json du jeu sont directement utilisables sans le téléchargement.

```powershell
$env:OPENBLAS_NUM_THREADS=2
New-Item -ItemType Directory -Force work/tests/faune6
$especes = 'effraie','corbeau','grive','pic','buse','ecureuil','chouette_oural_ailes','geai_ailes','mulot'
python -B work/faune6/candidats.py
python -B work/faune6/inspecter.py @especes
python -B work/faune6/isolat.py @especes
& work/faune6/atelier.ps1 @especes
python -B work/faune6/assembler.py --controle
bash work/essai.sh envols
```

Le repère local est en mètres, vers −Z, avec les doigts au niveau Y=0. Les squelettes et poses sont instanciés par `oiseaux_formes.gd`. Les ailes et le corps ont des atlas et des poids séparés, un squelette commun et trois niveaux. Le canal bleu de la seconde carte donne l’occlusion, l’alpha la rugosité. Le test `envols` contrôle les influences et échantillonne les déplacements des os et du nœud sur une trajectoire connue. Il ne valide pas les collisions de chaque trajectoire en forêt ni l’apparence de chaque angle de vue.
