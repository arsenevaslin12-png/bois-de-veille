# Reproduire les essais de Bois de Veille

Toutes les commandes partent du dossier de la mission en Git Bash. Le projet se trouve dans `jeu/`. Les lanceurs utilisent Godot 4.8 Windows dans `work/moteur/`, gardent le profil de test dans `work/godot-data/` et écrivent les journaux dans `work/tests/`.

## Mission 2 • Animaux et forêt

En dehors des essais, fermer le jeu et l'éditeur avant de changer les ressources. Garder au moins 20 Go libres. Les lanceurs ne ferment aucune application tierce. Réserver les mesures de temps d'image à une carte disponible.

```bash
bash work/import.sh
bash work/chutes/test.sh controle
bash work/chutes/test.sh debout
bash work/essai.sh chutes
bash work/physique.sh instinct
bash work/essai.sh vie 720
bash work/essai.sh trajet,partie,gibier,chasse,nuit 560
bash work/reseau.sh
bash work/affut.sh jeu 298563
bash work/affut.sh jeu 421776
bash work/chutes/clairiere.sh
bash work/chutes/test.sh foulee
```

- Les chutes relisent les sommets du modèle déformé sur 24 reliefs par type, à parts égales sur chaque flanc. Le test debout mesure 32 autres emplacements par type et quatre appuis par emplacement. La surface de référence comprend la neige interpolée. Les rides et les traces du shader relèvent du contrôle en images.
- Le test de comportement `instinct` travaille sur les acteurs du jeu sans rendu. Le test `vie` utilise le rendu à pas fixe de 24 images par seconde de simulation. Il revisite les mêmes cinq points hors piste et cinq points des itinéraires de jour puis de nuit. Les relevés proviennent du champ de la caméra, de la taille à l'écran, des obstacles physiques et des lecteurs sonores. Les aiguilles opaques sans collision et le volume physique du casque échappent à ces tests. L'alerte du Wendigo est vérifiée séparément.
- Chaque scénario repart d'une partie neuve. La nuit laisse un joueur immobile dehors, il peut mourir. Le trajet contrôle la route et les six sentiers. Le réseau utilise deux instances sur 127.0.0.1. L'hôte arbitre le gibier et le silence partagé. Les oiseaux et les rongeurs sont locaux.
- L'affût tire quatre grands et quatre petits sujets, les sites, heures, orientations et délais. L'observateur est à 1,64 m du sol, avec une focale adaptée à la taille du sujet. Il ne fait pas fuir les animaux. Les huit PNG bruts sont sous `work/tests/affut-<graine>/`. Le jugement extérieur porte sur toute la série, indépendamment des huit images de présentation. La série 298563 est le dernier tirage inédit. La série 421776 complète les vues de l’écureuil au repos. Une même graine fixe le tirage initial, mais le jeu en mouvement et les tests de visibilité peuvent modifier le lieu de rencontre et le cadrage. L’essai `bash work/chutes/clairiere.sh` replace l’observateur au point 01 du précédent tirage 938150, où un sabot semblait suspendu. Après mise à jour des squelettes, il contrôle les trois cervidés pendant 30 images puis enregistre les distances extrêmes pour chacun dans `work/tests/clairiere.log`. Le test `foulee` simule deux secondes de déplacement du lièvre à 0,8 m/s sur le site de la vue 06 de la série 298563. Il relève les quatre pattes à 60 Hz. Il s’agit d’une nouvelle trajectoire de contrôle.

## Cadence

```bash
bash work/chronos.sh avant
bash work/chronos.sh apres
bash work/essai.sh fluidite
```

Le témoin local sous `work/tests/temoin` correspond au jeu initial avec l'instrumentation du commit `e4bde14`. Pour le recréer dans un répertoire vide, extraire le sous-arbre `jeu` de ce commit dans ce dossier, puis le faire importer par Godot 4.8. Les images du relevé ne représentent pas une partie entière. Chaque apparition place une bête à la même distance devant la caméra fixe, le reste de la simulation est suspendu. Les 90 intervalles sont lus à l'horloge monotone. Le diagnostic isole ensuite la lecture GPU, une compression PNG synchrone volontaire et 45 intervalles sans ombres. Ces PNG témoins servent à mesurer le blocage de l'ancien photographe. Dans l'essai de chasse distribué le PNG part dans une tâche de fond.

Le test de fluidité garde la partie active aux quatre points habituels, 90 images après stabilisation, 1600 × 900 moyen et synchronisation verticale désactivée. Le profil moyen d'origine dessine la 3D à 70 % par axe. Le relevé de charge de Windows sépare Godot, le bureau et les autres programmes. Les journaux GPU bruts sont sous `work/tests/*-gpu.txt` et le script `work/mesurer.ps1` permet de refaire le contrôle des quatre points avec la charge.

## Fabriquer et vérifier les livrables

```bash
bash work/album.sh jeu
bash work/filmer.sh
bash work/encoder.sh
bash work/export.sh
bash work/chasse_export.sh
python -B work/vie/mesures.py --captures
python -B work/verifier_livraison.py
```

L'album et le film utilisent neuf scènes du moteur cadrées pour la présentation. Le test de chutes fournit le cerf au sol. La commande `python -B work/vie/mesures.py --captures` copie les huit sources de `VUES` dans `outputs/Captures/` de 01 à 08 après vérification de leur format. Les autres contrôles visuels restent dans le dossier de travail. FFmpeg encode les 1 290 images à 30 images/s et superpose à la prise originale quelques sons brefs issus des enregistrements crédités. Le jeu Windows utilise le modèle officiel `windows_release_x86_64.exe` de Godot 4.8. Les lanceurs vérifient la marche puis les cinq apparitions dans le dossier de distribution. Le dernier contrôle relit les CSV et journaux de tests, compare les PNG octet par octet et décode l'intégralité du film. Il nécessite Pillow, FFmpeg et FFprobe.

## Contrôles complémentaires du relief

```bash
bash work/essai.sh liaisons,acces,parois,survie,portraits
bash work/physique.sh approche
bash work/verifier_axes.sh
bash work/vues.sh
```

Les vues de terrain de la mission 1 restent sous `work/vues`. Elles ne sont plus les images de présentation de la mission 2.

## Régénérer les données si nécessaire

Fermer le jeu et l’éditeur avant de régénérer les ressources. Les fichiers du jeu sont déjà prêts. Ces commandes servent à reproduire le terrain et le feuillage à partir de la grille initiale conservée dans Git. Elles demandent Python, NumPy et OpenCV.

```bash
python -B work/carte/carte6.py
python -B work/carte/litiere.py
python -B work/arbres/arbres.py
bash work/import.sh
```

La commande de terrain lit le commit `ff2f84b` et recalcule `work/carte/mesures.json`. Les scripts des falaises et des visages sont rangés dans leurs dossiers respectifs avec les sources et les licences. L’exécutable distribué n’utilise aucun de ces scripts Python.

## Mission 4 • Les vivants

Lancer les blocs séparément, depuis la racine. Garder la carte graphique disponible pour les mesures. Les deux fenêtres réseau et le rendu du film consomment beaucoup de mémoire et doivent tourner à des moments distincts. Les commandes de Godot travaillent dans le profil local de la mission.

~~~bash
bash work/verifier_vivants.sh trajet partie gibier nuit batiments ronde secte instinct liaisons,acces,parois survie approche chutes
bash work/verifier_vivants.sh ia_betes ia_secte ia_wendigo peche,insectes vie
bash work/essai.sh chasse
bash work/chutes/test.sh controle
bash work/chutes/test.sh debout
bash work/chutes/test.sh foulee
bash work/voix.sh
bash work/reseau.sh
bash work/reseau.sh leger
bash work/essai.sh fluidite
bash work/chronos.sh vivants
~~~

Chaque argument du lanceur ouvre un monde neuf. Une virgule conserve le monde entre deux scénarios. Le test des bâtiments neutralise certaines entrées et doit se terminer avant une nouvelle ronde. Les journées et les vingt nuits produisent leurs CSV dans `work/tests/m4/`. Le coût de la boucle est relevé avant le rendu et les chronos par animal séparent le transfert GPU et la compression. Dans la version de livraison, le script PowerShell `work/mesurer.ps1` complète la mesure de fluidité avec la charge des autres processus.

~~~bash
bash work/vivants.sh film
bash work/vivants.sh raccords
python -B work/montage_vivants.py lecture
bash work/vivants.sh album
python -B work/montage_vivants.py
bash work/export_vivants.sh
python -B work/livraison_vivants.py
~~~

Godot enregistre dix plans à 24 images/s dans `work/film/vivants.avi`. Le mode supplémentaire de raccord tourne quatre plans courts pour le porteur, la pêche au ruisseau et sous la glace, puis les truites. Le script de tournage choisit les lieux, l’heure, le cadre, les positions de départ et les provocations. Les mouvements, les capteurs et les gestes passent par le code de jeu. Le mode `lecture` génère huit extraits muets de 240 images et leurs planches à 2 images/s. Le montage final utilise FFmpeg en deux passes, avec les prises sonores créditées. Le contrôle final demande Pillow, FFmpeg et les journaux locaux des audits de costumes, de vol et de charge graphique. Il copie dix images originales, décode le MP4, relit les essais du binaire et calcule les empreintes des fichiers livrés.
