# Bois de Veille • Sources et licences

## La garde de nuit

Les neuf nouvelles constructions, leur signalétique, leurs portes et leur mobilier fixe sont des créations du projet. Les assemblages d’origine se trouvent dans `architecture.gd`, `architecture_lot.gd` et `annexes.gd`. Les petits objets et les matériaux réemploient les ressources du jeu créditées ci-dessous. La carte de la table est calculée à partir du relief et des chemins de cette vallée.

Les costumes, le camp, les offrandes, les billets et la marque de la porte ont été réalisés pour ce jeu. Les silhouettes reprennent le squelette des trappeurs et les mouvements CMU crédités ci-dessous. Aucun élément du projet Unity de référence n’a été importé.

Les trois nouveaux enregistrements sont sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

- [Low chant.wav, adharca](https://freesound.org/people/adharca/sounds/319253/). Chant grave sans paroles enregistré par son interprète. [Extrait MP3 public](https://cdn.freesound.org/previews/319/319253_4366671-hq.mp3) de 13,04 secondes, mono, sans boucle.
- [Ax on Wood, Joseph Sardin, BigSoundBank](https://bigsoundbank.com/ax-on-wood-s0536.html). Deux coups de hache entre 4,50 et 6,64 secondes.
- [Man Whistling a Melody, Joseph Sardin, BigSoundBank](https://bigsoundbank.com/man-whistling-a-melody-s1162.html). Deux notes sifflées entre 0 et 1,24 seconde.

Le film utilise les enregistrements du jeu, découpés, placés en stéréo et mixés pour les douze plans dans `work/son_veille.py`. Aucune voix de joueur n’est utilisée.

## Relief, forêt et sol

Le jeu fourni utilise des données [LiDAR HD de l’IGN](https://geoservices.ign.fr/lidarhd), sous [Licence Ouverte 2.0](https://www.etalab.gouv.fr/licence-ouverte-open-licence/). La grille du jeu reçue au pas de 1 m a été retravaillée le 22 décembre 2026. La nouvelle grille à 50 cm contient des valeurs interpolées et du relief créé pour le jeu. Elle ne décrit pas le terrain réel.

[Forest Ground 03](https://polyhaven.com/a/forrest_ground_03), Rob Tuytel, Poly Haven, [CC0 1.0](https://polyhaven.com/license). Les cartes de couleur et de normales OpenGL en 2K ont été adaptées pour la litière d’aiguilles.

## Falaises et éboulis

Les maillages et les cartes de couleur et de normales proviennent de [Poly Haven](https://polyhaven.com/license), sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

- [Namaqualand Cliff 01](https://polyhaven.com/a/namaqualand_cliff_01) de Jenelle van Heerden et Rico Cilliers.
- [Namaqualand Cliff 02](https://polyhaven.com/a/namaqualand_cliff_02) de Dario Barresi et Rico Cilliers.
- [Coastal Cliff 01](https://polyhaven.com/a/coastal_cliff_01) de Rob Tuytel et Rico Cilliers.

Les parois ont été découpées ou déformées, allégées, prolongées au dos et dotées de collisions distinctes. Les blocs réutilisent les modèles Poly Haven [Namaqualand Boulder 02](https://polyhaven.com/a/namaqualand_boulder_02), [04](https://polyhaven.com/a/namaqualand_boulder_04), [05](https://polyhaven.com/a/namaqualand_boulder_05) et [06](https://polyhaven.com/a/namaqualand_boulder_06) déjà présents dans le projet.

## Visages des trappeurs

Les quatre corps et leurs 53 os reprennent le modèle `trappeur.glb` fourni avec Bois de Veille. La laine provient des textures du projet.

- Le [maillage de base](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj), les [déformations morphologiques](https://github.com/makehumancommunity/makehuman/tree/master/makehuman/data/targets) et les [globes oculaires](https://github.com/makehumancommunity/makehuman/tree/master/makehuman/data/eyes/low-poly) proviennent de MakeHuman Community. Ces données graphiques sont distribuées sous [CC0 1.0](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.ASSETS.md).
- Les textures faciales proviennent du [lot Skins 02 de MakeHuman](https://static.makehumancommunity.org/assets/assetpacks/skins02.html), sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Jartur69 a réalisé la peau du premier visage, Mindfront celle du deuxième et sa carte de normales, onlytheghosts celle du troisième et MargaretToigo celle du quatrième.

Les adaptations comprennent le détourage du visage et du cou dans les maillages et leurs coordonnées UV, la morphologie de chaque tête, les iris, les mèches de barbe et sourcils, les coiffes, les cache-cous et le rattachement au squelette d’origine. Aucun code de MakeHuman n’est intégré au jeu.

## Moteur et ressources reçues

- [Godot 4.8 et modèle d’export Windows](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable) sous [licence MIT](https://godotengine.org/license/). Les notices de Godot et de ses bibliothèques sont jointes à l’exécutable.
- Snow Deformation sous licence MIT. La notice complète figure dans LICENCE-NEIGE.txt.
- La hache [Wooden Axe 03](https://polyhaven.com/a/wooden_axe_03), le foyer [Stone Fire Pit](https://polyhaven.com/a/stone_fire_pit) et les autres accessoires et textures Poly Haven étaient inclus dans le jeu sous CC0. Les animaux fournis sont crédités à Grab3D sous CC0 dans la notice d’origine.
- Mouvements du jeu d’origine. The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.
- Aucun modèle, code, son ni texture du projet Unity de référence n’a été repris.

## Sons reçus avec le projet

Les crédits ci-dessous reprennent la notice d’origine. Les deux appels assemblent plusieurs enregistrements.
La licence [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) prévoit l’attribution de l’auteur. La [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) s’applique aux fichiers indiqués.

- `appel` — Patrascu Lucian-Marius / National Park Service / Shan Burson / Linda Lötjönen / Lcporschen · CC BY 4.0, CC0 et domaine public · Voir brame.wav, renard.wav, elan.wav, respiration.wav
- `appel_bref` — Patrascu Lucian-Marius / National Park Service / Shan Burson / Linda Lötjönen / Lcporschen · CC BY 4.0, CC0 et domaine public · Voir brame.wav, renard.wav, elan.wav, respiration.wav
- `arc_lacher` — Joseph Sardin / BigSoundBank · CC0 1.0 · https://bigsoundbank.com/archery-s0549.html
- `arc_tension` — Deane Barnhardt, 34th Red Bull Infantry Division / DVIDS · Domaine public · https://www.dvidshub.net/video/67677/basra-bow-club
- `bois` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/brindilles-cassees-2-s1300.html
- `brame` — Patrascu Lucian-Marius · CC0 1.0 · https://www.inaturalist.org/observations/331198435
- `coeur` — James Heilman, MD · CC0 1.0 https://creativecommons.org/publicdomain/zero/1.0/ · https://commons.wikimedia.org/wiki/File:HROgg.ogg
- `corneille` — James Feehan · CC0 1.0 · https://www.inaturalist.org/observations/415619690
- `feu` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/fireplace-4-s2856.html
- `fusil` — Olivia Lauer, U.S. Army V Corps / DVIDS · Domaine public · https://www.dvidshub.net/video/1033420/b-roll-us-army-soldiers-conduct-m320-and-m500-qualification-ranges-estonia
- `hibou_hululement` — Marius K. · CC BY 4.0 · https://www.inaturalist.org/observations/419469011
- `impact_fleche` — Joseph Sardin / BigSoundBank · CC0 1.0 · https://bigsoundbank.com/an-arrow-on-a-target-s0548.html
- `loup` — U.S. Fish and Wildlife Service · Domaine public · https://commons.wikimedia.org/wiki/File:Wolf_howls.ogg
- `ours` — National Park Service et MSU Acoustic Atlas / Jennifer Jerrett · Domaine public · https://commons.wikimedia.org/wiki/File:Yellowstone_sound_library_-_Grizzly_Bears_Roar_-_001.mp3
- `pas_neige_1` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/steps-in-the-snow-3-s3363.html
- `pas_neige_12` — Lukas Beck · CC BY 4.0 · https://commons.wikimedia.org/wiki/File:Walking_through_snow.mp3
- `pas_neige_4` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/steps-in-the-snow-3-s3363.html
- `pas_neige_7` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/steps-in-the-snow-3-s3363.html
- `pas_neige_9` — Lukas Beck · CC BY 4.0 · https://commons.wikimedia.org/wiki/File:Walking_through_snow.mp3
- `pas_plancher_1` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/steps-on-a-wooden-floor-3-s1517.html
- `pas_plancher_3` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/steps-on-a-wooden-floor-3-s1517.html
- `pompe` — Olivia Lauer, U.S. Army V Corps / DVIDS · Domaine public · https://www.dvidshub.net/video/1033420/b-roll-us-army-soldiers-conduct-m320-and-m500-qualification-ranges-estonia
- `porte` — leonmire · Domaine public · https://commons.wikimedia.org/wiki/File:Squeaky_door.ogg
- `ruisseau` — jackthemurray · CC0 1.0 · https://commons.wikimedia.org/wiki/File:433589_jackthemurray_stream-river-water-up-close.wav
- `vent_branches` — Joseph Sardin / LaSonothèque · CC0 1.0 · https://bigsoundbank.com/wind-and-tree-squeaks-s1051.html
- `wapiti` — National Park Service et MSU Acoustic Atlas / Jennifer Jerrett · Domaine public · https://www.nps.gov/yell/learn/photosmultimedia/sounds-elk.htm

## Faune et animations du 22 décembre 2026

- **Cerf, biche, loup et lièvre.** Les modèles de départ et leurs clips sont ceux de [Grab3D](https://grab3d.com/) fournis avec le projet sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.fr). La biche dérive du cerf, sans ses bois, avec une silhouette plus petite. Le script `work/vie/biche.py` conserve ses cinq animations. Les adaptations originales, les mouvements de broutage, d'écoute, de mulotage, les appuis et les chutes articulées sont sous CC0 1.0. Sources dans `jeu/scripts/posture.gd`, `bete.gd` et `chute_bete.gd`.
- **Renard**. Adaptation du modèle Grab3D livré avec le projet, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.fr), provenance [Grab3D](https://grab3d.com/) inscrite dans le GLB d'origine. Le script `work/renard/pelage.py` adoucit les raccords du maillage, recalcule les normales et ajoute le pelage et les doigts. Ces retouches originales sont sous CC0 1.0. Les animations et le squelette du projet sont conservés.

### Sanglier de Bois de Veille

- Modèle, texture, squelette et six animations d'origine créés pour cette mission, sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.fr). Les sources sont `work/sanglier/anatomie.py` et `work/sanglier/armature.py`. Ces scripts reconstruisent le fichier `jeu/modeles/sanglier.glb` sans télécharger ni importer de modèle tiers. Les noms et les points d'attache des principaux os restent compatibles avec le gibier du projet.
- Le sanglier de Grab3D fourni avec la version précédente a été remplacé. Aucune de ses textures ni de ses animations n'est utilisée par le nouveau modèle.

### Oiseaux et petits mammifères

Les oiseaux, l'écureuil et la souris sont des modèles originaux de Bois de Veille. Les maillages, les animations articulées et le calcul des perchoirs sont créés pour le jeu dans `work/petite_faune/formes.py` et `jeu/scripts/petite_faune.gd`. Ces créations et les animations originales sont sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.fr). Les assemblages, les battements d’ailes et les mouvements des pattes figurent aussi dans `jeu/scripts/oiseaux_formes.gd`.

Les huit nouveaux extraits proviennent d'enregistrements de terrain sur iNaturalist, tous sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Chaque lien mène à l'observation d'origine. Extraits courts, coupe-bas, fondus et normalisation, mono 24 kHz. Détails et durées dans `work/petite_faune/prises.py`.

- Mésange charbonnière — [pevel65](https://www.inaturalist.org/observations/409405185), [valentinkempf](https://www.inaturalist.org/observations/416691566) et [Joseph Gardner](https://www.inaturalist.org/observations/418948729).
- Pic épeiche — [Zoltán Stekkelpak](https://www.inaturalist.org/observations/401562798) et [ahabo](https://www.inaturalist.org/observations/410052974).
- Chouette hulotte — [James Feehan](https://www.inaturalist.org/observations/415292227), [Jeremy Barker](https://www.inaturalist.org/observations/416758968) et [Francesco Cecere](https://www.inaturalist.org/observations/420570937).

Les enregistrements de corneille et de hululement déjà crédités dans le jeu sont également utilisés.

## Mission 4 · Les vivants

### Les six adultes de la clairière

- Les personnages utilisent les quatre trappeurs du jeu, leur squelette à 53 os, leurs doigts et les prises de mouvement [CMU](https://mocap.cs.cmu.edu/). Les visages et les yeux viennent des [données MakeHuman](https://github.com/makehumancommunity/makehuman/tree/master/makehuman/data) et des [peaux Skins 02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html), sous [CC0 1.0](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.ASSETS.md). Les auteurs des peaux figurent dans les crédits des trappeurs. Deux visages ont des pommettes et des mâchoires remaniées. Les six silhouettes ont des proportions et des allures propres.
- Les masques ajourés, les capuches, les cols, les empiècements de fourrure, les pèlerines, les reprises, les sangles, les fermoirs et la gibecière ont été dessinés pour ce jeu. Les trois niveaux de détail sont reproductibles avec `python -B work/secte/patrons.py` et NumPy. Leurs gestes combinent les prises CMU et des poses articulées originales.
- Les textures de laine et de bois, la [hache](https://polyhaven.com/a/wooden_axe_03), la [lampe à huile](https://polyhaven.com/a/vintage_oil_lamp) et le [bol](https://polyhaven.com/a/wooden_bowl_01) reprennent les ressources déjà livrées du jeu, [Poly Haven, CC0 1.0](https://polyhaven.com/license).

### Ruisseau et source chaude

- [Truite arc-en-ciel, Mint](https://mint.gg/free-3d-models/rainbow-trout), [fichier original](https://cdn.mint.gg/owned-artifacts/bcd5dde4e227521935ef1cb509ecd6b70a29c0b997cb5f270eaf53985eb6ba77). Maillage statique et textures, 19 912 triangles, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Animation de nage par déformation progressive, nage en banc, fuite, saut et gestes de pêche réalisés dans Godot pour cette version.
- [Moustique, Nicole, observation iNaturalist 242209328](https://www.inaturalist.org/observations/242209328), [enregistrement original](https://static.inaturalist.org/sounds/1203024.wav?1726537736) sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Extrait mono de 1,45 seconde à partir de 3,25 secondes, filtre passe-haut, fondus et compression MP3. Le claquement de la touche reprend le son de brindilles de Joseph Sardin déjà crédité.
- La canne, le flotteur, la glace et les nuées sont des créations du projet. Les rives réutilisent les roches et les touffes de Poly Haven déjà fournies. Le bol d’appât reprend [Wooden Bowl 01](https://polyhaven.com/a/wooden_bowl_01) sous [CC0](https://polyhaven.com/license).

## Chauves-souris de la galerie et rapace du versant

Deux modèles de Mint, maillages et textures sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), téléchargés directement le 23 décembre 2026.

- [Bat](https://mint.gg/free-3d-models/bat) · [GLB original](https://cdn.mint.gg/owned-artifacts/41b2fb191c3f52bf9060e4d1269ec378896580c064c580b8e52b3034a147ae6b) · 18 862 triangles. Le même maillage sert aux quatre chauves-souris. Le fichier local « pipistrelle » désigne une chauve-souris générique.
- [Flying Bald Eagle](https://mint.gg/free-3d-models/flying-bald-eagle) · [GLB original](https://cdn.mint.gg/owned-artifacts/dc1e26c135a8e9a9c96c093293d2d9010d3db5b08b1ee66ca16a7a2b48b545dd) · 18 796 triangles. Le pygargue en vol a été recoloré pour évoquer un grand rapace brun de montagne. La silhouette reste celle du modèle source.

Les modèles sont livrés statiques par Mint. Les battements articulés, le repli au repos, les virages et les trajectoires sont animés dans Godot par « vols.gd ».

## Mains et talkie

- Mains gantées : « vr_glove » du [plugin SteamVR pour Unity](https://github.com/ValveSoftware/steamvr_unity_plugin), © Valve Corporation, [licence BSD à 3 clauses](https://github.com/ValveSoftware/steamvr_unity_plugin/blob/master/LICENSE), notice jointe dans LICENCE-GANT.txt. Couleurs refaites en cuir, manche, os de l’avant-bras et sept prises ajoutés pour ce jeu (`work/mains`). Valve ne soutient ni ne parraine ce jeu.
- Talkie : modèle et texture créés pour Bois de Veille, d’après un dessin de Max.

## Neige, pierre et sons du 23 décembre 2026

Textures Poly Haven, [CC0 1.0](https://polyhaven.com/license) : [Snow 01](https://polyhaven.com/a/snow_01), [Snow 02](https://polyhaven.com/a/snow_02) et [Mossy Rock](https://polyhaven.com/a/mossy_rock) de Rob Tuytel, [Gray Rocks](https://polyhaven.com/a/gray_rocks) de Dimitrios Savva. Normales et hauteurs réunies dans `congere.png` et `croute.png`. `grains.png` et `etincelles.png` sont des bruits calculés pour ce jeu.

Pas sur le bois, la pierre et la terre, chocs, portes, tissu, pages, lames et casseroles : [Impact Sounds](https://kenney.nl/assets/impact-sounds) et [RPG Audio](https://kenney.nl/assets/rpg-audio), Kenney, CC0 1.0.

Enregistrements de terrain du [National Park Service](https://www.nps.gov/subjects/sound/gallery.htm), domaine public (œuvres du gouvernement fédéral américain) : [corbeau](https://www.nps.gov/yell/learn/photosmultimedia/sounds-raven.htm), [feu de poêle, vent dans la cabane, bûches et petit bois](https://www.nps.gov/yell/learn/photosmultimedia/sounds-soundscapes.htm), [glace qui chante](https://www.nps.gov/yell/learn/photosmultimedia/sounds-singinglake.htm), [renard](https://www.nps.gov/yell/learn/photosmultimedia/sounds-redfox.htm), [écureuil](https://www.nps.gov/yell/learn/photosmultimedia/sounds-redsquirrel.htm), [aigle](https://www.nps.gov/yell/learn/photosmultimedia/sounds-goldeneagle.htm), [grizzly, pour la bête](https://www.nps.gov/yell/learn/photosmultimedia/grizzlysounds.htm), [bison qui broute](https://www.nps.gov/yell/learn/photosmultimedia/sounds-bisoneating.htm), [motoneige](https://www.nps.gov/yell/learn/photosmultimedia/sounds-snowmobile.htm), [loups](https://www.nps.gov/subjects/sound/sounds-wolf.htm), [lagopède](https://www.nps.gov/subjects/sound/sounds-ptarmigan.htm), [avalanche](https://www.nps.gov/subjects/sound/avalanche.htm), [éboulement](https://www.nps.gov/subjects/sound/rockfall.htm), [tronçonneuse](https://www.nps.gov/subjects/sound/sounds-chainsaw.htm), [hélicoptère](https://www.nps.gov/subjects/sound/sounds-helicopter.htm).

Découpe, coupe-bas, fondus et niveaux : `work/sons_publics/preparer.py`. La gourde associe le torrent et une casserole, le ventre est un grognement ralenti et filtré.
## Simulation · intérieurs et vallée

Les dix-neuf objets et les quatre bois ci-dessous relèvent de la [licence CC0 1.0 de Poly Haven](https://polyhaven.com/license). Les fichiers ont été choisis à la résolution de 1 024 pixels. Les maillages ont été recentrés, simplifiés et réorientés dans Blender. Les surfaces sont adaptées à l'échelle du jeu. La liste de collecte est dans `work/interieurs/sources.json`.

- [Rubber Boots](https://polyhaven.com/a/rubber_boots) · L
- [Vintage Electric Kettle](https://polyhaven.com/a/vintage_electric_kettle) · SV Garip
- [Vintage Radio Transceiver](https://polyhaven.com/a/vintage_radio_transceiver) · Mateusz Sadek
- [Vintage Telephone Wall Clock](https://polyhaven.com/a/vintage_telephone_wall_clock) · Adrian C
- [Binder Notebook](https://polyhaven.com/a/binder_notebook) · DaDrood
- [Alarm Clock 01](https://polyhaven.com/a/alarm_clock_01) · Yann Kervran, James Ray Cock
- [Metal Toolbox](https://polyhaven.com/a/metal_toolbox) · Mateusz Sadek
- [Adjustable Wrench](https://polyhaven.com/a/adjustable_wrench) · Mateusz Sadek
- [Wooden Cutting Board](https://polyhaven.com/a/wooden_cutting_board) · Kuutti Siitonen
- [Wooden Spoon](https://polyhaven.com/a/wooden_spoon) · Ronnie Barter
- [Painted Wooden Bench](https://polyhaven.com/a/painted_wooden_bench) · Kirill Sannikov
- [Throw Pillows 01](https://polyhaven.com/a/throw_pillows_01) · Serhii Khromov
- [Handsaw Wood](https://polyhaven.com/a/handsaw_wood) · Konrad Szałankiewicz
- [Carved Wooden Plate](https://polyhaven.com/a/carved_wooden_plate) · Jan Martens
- [Food Apple 01](https://polyhaven.com/a/food_apple_01) · Oliver Harries
- [Vintage Suitcase](https://polyhaven.com/a/vintage_suitcase) · Maximilian Schuster
- [Portable Generator](https://polyhaven.com/a/portable_generator) · James Ray Cock
- [Wooden Broom](https://polyhaven.com/a/wooden_broom) · Balen
- [Industrial Wall Lamp](https://polyhaven.com/a/industrial_wall_lamp) · Kuutti Siitonen

### Bois

- [Coated Pine](https://polyhaven.com/a/coated_pine) · Charlotte Baglioni, Rico Cilliers
- [Dark Wood](https://polyhaven.com/a/dark_wood) · Dario Barresi, Dimitrios Savva, Rico Cilliers
- [Old Wooden Floor 02](https://polyhaven.com/a/old_wooden_floor_02) · Charlotte Baglioni, Jenelle van Heerden
- [Distressed Painted Planks](https://polyhaven.com/a/distressed_painted_planks) · Rob Tuytel

### Motoneige et créations du projet

- [Skidoo Snowmobile, Arctic Station FPS Kit](https://3dassets.dev/assets/arctic-station-fps-kit-skidoo-snowmobile-ea701cbe) · 3DAssets.dev · [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) · [Fichier initial](https://cdn.3dassets.dev/assets/28491/v1/model.glb). Le modèle a été réexporté depuis Blender pour Godot. Empreinte SHA-256 du fichier de 457 676 octets `66C74B624FC8B34F96C6E61A37087BC06230C1B1DFFE8EDBAE3F96BF91608E3F`.
- Les pompes, le duvet, la veste et la corde ont été modélisés pour le jeu. Les paysages des cadres et du calendrier proviennent de deux captures de la vallée dans le jeu. Les photos de référence des refuges ont servi uniquement à la comparaison.

## Petite faune et ailes, mission 6

Les spécimens proviennent d’Objaverse 1.0, diffusé par Allen Institute for AI. Les modèles ont été détourés, refermés, simplifiés et articulés pour le jeu. Les atlas de couleur, de normales et d’occlusion sont recalculés. La mésange et le pic sont des adaptations de plumage et de silhouette. Les ailes du geai et de la chouette de l’Oural sont adaptées aux cinq espèces en vol. Le modèle de souris de jc.sekinger fournit aussi la base anatomique de l’écureuil. Ses proportions, ses oreilles et sa queue ont été remodelées. Des mèches ont été ajoutées et le pelage du spécimen d’écureuil est reprojeté sur cette base.

- Effraie des clochers, [Barn owl](https://sketchfab.com/3d-models/0e65de5934db4f0eae02835ba7227dcc), WirtualneMuzeaMalopolski, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- Grand corbeau, [Common raven](https://sketchfab.com/3d-models/ec9c0ac738fd4495af334ea2092e8d89), WirtualneMuzeaMalopolski, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Le code conserve le nom historique « corneille ».
- Ailes, [Ural owl](https://sketchfab.com/3d-models/0fad6850e40542e0bf62e9fb4ce583e0), darwinmuseum.ru, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Ailes, [Blue Jay](https://sketchfab.com/3d-models/6408ce75336142c09e5069145b66180b), RISDNaturelab, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Mésange charbonnière, d’après [Gray-cheeked Thrush](https://sketchfab.com/3d-models/efd1e09f4a2f4fa9b0ed0122d77d1e6e), RISDNaturelab, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Pic épeiche, d’après [Pileated Woodpecker](https://sketchfab.com/3d-models/4474051b2496481fa9e59d89531f3cbc), cmp_innovation_studio, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Rapace, [Red-tailed Hawk](https://sketchfab.com/3d-models/a0154c1dde464e54a8017998c1afd4f3), cmp_innovation_studio, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Écureuil, d’après [Eastern Gray Squirrel](https://sketchfab.com/3d-models/871a80f891c44ccebf1697d34a24c9db), cmp_innovation_studio, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Pelage adapté au roux.
- Souris domestique, [House Mouse](https://sketchfab.com/3d-models/b2737ba987794081bfb9cebc6aa6b55e), jc.sekinger, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Sons choisis par une oreille artificielle (23/12/2026)

Enregistrements de [Freesound](https://freesound.org) réunis dans [FSD50K](https://zenodo.org/records/4060432) (Fonseca et al., CC BY 4.0). Extraits découpés, filtrés sous 55 Hz et mis à niveau. Les sons remplacés dans les listes plus haut ne sont plus dans le jeu : `allumette`, `arc_lacher`, `arc_tension`, `bete_cri`, `bete_grogne`, `bete_souffle`, `branche`, `casserole`, `chair`, `choc_metal`, `choc_mou`, `choc_tronc`, `chouette`, `corbeau`, `declic`, `douleur`, `essouffle`, `feu`, `generateur`, `gourde`, `goutte`, `grince`, `hache`, `lac`, `loup_grogne`, `manger`, `mesange`, `moustique`, `os`, `page`, `pas_bois`, `pas_neige`, `pas_pierre`, `pas_terre`, `pic`, `plouf`, `poele`, `porte_ferme`, `porte_ouvre`, `sac`, `sanglier`, `talkie`, `tissu`, `verre`.

- `allumette` — Match - Strike and Light 02.wav · JarredGibb · CC0 1.0 · https://freesound.org/s/248236/
- `allumette` — Match Strike 02.wav · squareal · CC0 1.0 · https://freesound.org/s/237391/
- `arc_lacher` — Longbow Release 1.wav · saturdaysoundguy · CC0 1.0 · https://freesound.org/s/394178/
- `arc_lacher` — Arrow  Loose.wav · saturdaysoundguy · CC0 1.0 · https://freesound.org/s/394185/
- `arc_lacher` — ArrowHit03.mp3 · Yap_Audio_Production · CC BY 3.0 · https://freesound.org/s/218462/
- `arc_lacher` — bow01.wav · Erdie · CC BY 3.0 · https://freesound.org/s/65733/
- `arc_tension` — Balloon_Creak_Short_Twist_Multiple_1.wav · Terhen · CC BY 3.0 · https://freesound.org/s/234210/
- `arc_tension` — Balloon_Creak_Long_Twist_5.wav · Terhen · CC BY 3.0 · https://freesound.org/s/234204/
- `bete_cri` — Dragon Growl 03 (Close) · Slaking_97 · CC BY 3.0 · https://freesound.org/s/334474/
- `bete_cri` — screech.wav · Chesshunter · CC0 1.0 · https://freesound.org/s/340940/
- `bete_cri` — Dinosaur_11.wav · LittleRobotSoundFactory · CC BY 3.0 · https://freesound.org/s/316411/
- `bete_cri` — Dragons Dying Breath · MickBoere · CC0 1.0 · https://freesound.org/s/276577/
- `bete_grogne` — Beast Roar from raw to finish.wav · cylon8472 · CC0 1.0 · https://freesound.org/s/326743/
- `bete_grogne` — Monster - Dry.wav · joshuaempyre · CC BY 3.0 · https://freesound.org/s/251279/
- `bete_grogne` — BEARGrowl_02.wav · tberger2168 · CC BY 3.0 · https://freesound.org/s/416860/
- `bete_grogne` — BEARGrowl_03.wav · tberger2168 · CC BY 3.0 · https://freesound.org/s/416859/
- `bete_grogne` — BEARGrowl_01.wav · tberger2168 · CC BY 3.0 · https://freesound.org/s/416861/
- `bete_souffle` — Horse Breathing.wav · metaepitome · CC0 1.0 · https://freesound.org/s/275388/
- `bete_souffle` — horse snort 2.wav · ERH · CC BY 3.0 · https://freesound.org/s/32043/
- `bete_souffle` — Horse Breathing CU.wav · n_audioman · CC BY 3.0 · https://freesound.org/s/321849/
- `branche` — Tree Branch breaking_1.wav · speedygonzo · CC BY 3.0 · https://freesound.org/s/257652/
- `branche` — Snapping Stick.wav · shutup_outcast · CC0 1.0 · https://freesound.org/s/367826/
- `branche` — Stick Snap 1.wav · worthahep88 · CC0 1.0 · https://freesound.org/s/319231/
- `branche` — Snapping sticks and branches 06 · Jagadamba · CC BY 3.0 · https://freesound.org/s/257105/
- `casserole` — pots n pans n trashcan 01.aif · volivieri · CC BY 3.0 · https://freesound.org/s/80135/
- `casserole` — PanClanking.wav · samule44 · CC BY 3.0 · https://freesound.org/s/96027/
- `casserole` — elevating pan.wav · leanemac · CC0 1.0 · https://freesound.org/s/366112/
- `chair` — Body fall_04.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346692/
- `chair` — Body_impact_wood.aiff · MaxDemianAGL · CC BY 3.0 · https://freesound.org/s/183602/
- `chair` — bodyslam_into_wall.aiff · nothayama · CC BY 3.0 · https://freesound.org/s/172507/
- `chair` — Punch.wav · ztrees1 · CC BY 3.0 · https://freesound.org/s/134934/
- `chair`, `choc_mou` — Body fall_03.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346693/
- `choc_metal` — Clang metallic 1.wav · Adam_N · CC0 1.0 · https://freesound.org/s/164562/
- `choc_metal` — Clang metallic 2.wav · Adam_N · CC0 1.0 · https://freesound.org/s/164561/
- `choc_metal` — metalic clangs and scrapes.mp3 · soundmary · CC BY 3.0 · https://freesound.org/s/194995/
- `choc_metal` — metal_clank.wav · vibe_crc · CC0 1.0 · https://freesound.org/s/59317/
- `choc_mou` — snowball to door.wav · juskiddink · CC BY 3.0 · https://freesound.org/s/65925/
- `choc_mou` — Drips on Steel Grate.wav · kwahmah_02 · CC BY 3.0 · https://freesound.org/s/260617/
- `choc_tronc` — Wood - Chopping 4 · ldezem · CC0 1.0 · https://freesound.org/s/386222/
- `choc_tronc` — Falling logs 01 · Jagadamba · CC BY 3.0 · https://freesound.org/s/258042/
- `choc_tronc` — Wood - Chopping 1 · ldezem · CC0 1.0 · https://freesound.org/s/386223/
- `chouette` — barred_owl.wav · soundbytez · CC BY 3.0 · https://freesound.org/s/110988/
- `chouette` — owl.wav · AndrewJonesFoto · CC BY 3.0 · https://freesound.org/s/361899/
- `chouette` — Owl in Arkansas Backyard 01 · gfrog · CC0 1.0 · https://freesound.org/s/157870/
- `corbeau` — Crows_02.wav · Q.K. · CC0 1.0 · https://freesound.org/s/56234/
- `corbeau` — Raven.mp3 · Bidone · CC0 1.0 · https://freesound.org/s/66763/
- `corbeau` — crow call Field recording with zoom h2n · Garuda1982 · CC0 1.0 · https://freesound.org/s/418181/
- `corbeau` — 042616 ravens in Sapporo.mp3 · pflanigan · CC0 1.0 · https://freesound.org/s/390250/
- `declic` — Flashlight clicking.wav · Marissrar · CC0 1.0 · https://freesound.org/s/366897/
- `douleur` — Injured Grunts · trettfilms · CC0 1.0 · https://freesound.org/s/128227/
- `douleur` — Grunts · ckvoiceover · CC BY 3.0 · https://freesound.org/s/401340/
- `douleur` — Male grunt.MP3 · SoundsForHim · CC0 1.0 · https://freesound.org/s/399626/
- `essouffle` — Scared Breathing 2.flac · TheCurlyOne · CC0 1.0 · https://freesound.org/s/434548/
- `essouffle` — Man Breathing · balloonhead · CC0 1.0 · https://freesound.org/s/427365/
- `feu` — wood fire 1 · TimBahrij · CC0 1.0 · https://freesound.org/s/191579/
- `feu` — Fire_Wood_Crackle_Dry.WAV · 29chaza · CC0 1.0 · https://freesound.org/s/418274/
- `generateur` — CM Lawnmower Startup 1.wav · JustinBW · CC BY 3.0 · https://freesound.org/s/70120/
- `generateur` — CM Lawnmower Startup 3.wav · JustinBW · CC BY 3.0 · https://freesound.org/s/70122/
- `gourde` — Drinking_Water.wav · georgisound · CC0 1.0 · https://freesound.org/s/369293/
- `gourde` — Drinking soda · dbbaker01 · CC0 1.0 · https://freesound.org/s/401763/
- `goutte` — 37 - 10 Water drops.WAV · 14FPanska_Nemec_Petr · CC0 1.0 · https://freesound.org/s/420221/
- `goutte` — 37 - 11 Water drops - Short.WAV · 14FPanska_Nemec_Petr · CC0 1.0 · https://freesound.org/s/420220/
- `goutte` — Ambience INT water drip dropping cave grotto spooky (quinta da regaleira portugal).flac · corkob · CC0 1.0 · https://freesound.org/s/392668/
- `grince` — Goahti door creaks.wav · el-bee · CC BY 3.0 · https://freesound.org/s/318892/
- `grince` — Big door creak.wav · jemburyturner · CC0 1.0 · https://freesound.org/s/273466/
- `grince` — Door creak 2.wav · Ryding · CC0 1.0 · https://freesound.org/s/125956/
- `hache` — Axe Chopping.wav · yadronoff · CC BY 3.0 · https://freesound.org/s/320376/
- `hache` — Chopping Wood_02.wav · CGEffex · CC BY 3.0 · https://freesound.org/s/158972/
- `hache` — WOOD CHOPPING_ Chopping hard wood with metal Axe (SFX).wav · GuntherDorksen · CC BY 3.0 · https://freesound.org/s/328076/
- `lac` — amy breaking ice.flac · Corsica_S · CC BY 3.0 · https://freesound.org/s/28658/
- `lac` — Weathering 01 - earth, water and frost. · newagesoup · CC BY 3.0 · https://freesound.org/s/336732/
- `loup_grogne` — Dog snarl.mp3 · strongbot · CC0 1.0 · https://freesound.org/s/341090/
- `loup_grogne` — dog growls.wav · klangfabrik · CC0 1.0 · https://freesound.org/s/434049/
- `loup_grogne` — Dog light growls.wav · mikewest · CC0 1.0 · https://freesound.org/s/394223/
- `manger` — eating.WAV · ThePacifist · CC0 1.0 · https://freesound.org/s/335478/
- `manger` — Eating cereal; close.wav · TylerAM · CC0 1.0 · https://freesound.org/s/389655/
- `mesange` — Bird Chirp.wav · hmoosher · CC0 1.0 · https://freesound.org/s/393655/
- `mesange` — Bird Chirps · shw489 · CC0 1.0 · https://freesound.org/s/234391/
- `mesange` — bird calls.flac · Corsica_S · CC BY 3.0 · https://freesound.org/s/34355/
- `mesange` — Bird call - set of three · majkanolan · CC0 1.0 · https://freesound.org/s/394239/
- `moustique` — Flying Mosquito.wav · Zywx · CC0 1.0 · https://freesound.org/s/188708/
- `moustique` — flyrawflyby2.wav · NoiseCollector · CC BY 3.0 · https://freesound.org/s/80785/
- `os` — Cracks & Crunches -of Celery.wav · GJOS · CC0 1.0 · https://freesound.org/s/382258/
- `os` — Wood panel small snap crack prise · LampEight · CC0 1.0 · https://freesound.org/s/400653/
- `os` — 27 Knuckles cracking.wav · adegenerate · CC0 1.0 · https://freesound.org/s/71221/
- `page` — Paper Fluttering.wav · bbrocer · CC0 1.0 · https://freesound.org/s/382654/
- `page` — Paper Crinkling · Krizin · CC0 1.0 · https://freesound.org/s/366167/
- `pas_bois` — wood_18c_trekkingboots_run.wav · sturmankin · CC0 1.0 · https://freesound.org/s/273409/
- `pas_bois` — wood_16c_trekkingshoes_run.wav · sturmankin · CC0 1.0 · https://freesound.org/s/273402/
- `pas_neige` — fotsteg i djupsnö 1.wav · Ryding · CC0 1.0 · https://freesound.org/s/94322/
- `pas_neige` — Snow Footsteps Foley 1222014.flac · THEWULFMAN · CC BY 3.0 · https://freesound.org/s/215137/
- `pas_neige` — walking in the deep snow · 13F_Panska_Petruzelova_Anna · CC0 1.0 · https://freesound.org/s/379212/
- `pas_pierre` — Footsteps_In_Gravel.wav · n_audioman · CC BY 3.0 · https://freesound.org/s/321847/
- `pas_pierre` — tlf-walking_running_gravel_01.wav · islandan · CC0 1.0 · https://freesound.org/s/394856/
- `pas_terre` — Footsteps on leaves.wav · ceberation · CC BY 3.0 · https://freesound.org/s/235514/
- `pas_terre` — Australian Bush Atmos 02 - Walking.flac · GammaScorpii · CC BY 3.0 · https://freesound.org/s/250991/
- `pic` — woodpecker.wav · goinon · CC0 1.0 · https://freesound.org/s/434196/
- `pic` — woodpecker2.flac · wjoojoo · CC0 1.0 · https://freesound.org/s/187861/
- `plouf` — Small Splash (field recording walk with daughter - rec 3).wav · gis_sweden · CC0 1.0 · https://freesound.org/s/425140/
- `plouf` — Head dunk into bathtub_medium water splash.wav · tlcolbe · CC0 1.0 · https://freesound.org/s/406668/
- `plouf` — Splash into water · WolffVisuals · CC0 1.0 · https://freesound.org/s/399577/
- `plouf` — Splash.wav · APallot · CC0 1.0 · https://freesound.org/s/389518/
- `poele` — fire_short.wav · 13FPanska_Kolar_Jan · CC0 1.0 · https://freesound.org/s/378639/
- `poele` — Fire Crackle and Flames 002 · FractalStudios · CC0 1.0 · https://freesound.org/s/363092/
- `poele` — fire_crackling_oven.WAV · Fasolt · CC0 1.0 · https://freesound.org/s/91114/
- `porte_ferme` — Back door slam.flac · vacuumfan7072 · CC0 1.0 · https://freesound.org/s/421478/
- `porte_ferme` — pine door shut - light.wav · Imitatia Dei · CC0 1.0 · https://freesound.org/s/96471/
- `porte_ferme` — Bathroom door shut inside.flac · vacuumfan7072 · CC0 1.0 · https://freesound.org/s/421477/
- `porte_ferme`, `porte_ouvre` — Door Open Close Heavy Wooden Medium Creak Seal Theatre · LampEight · CC0 1.0 · https://freesound.org/s/402464/
- `porte_ouvre` — Old Creaky Door 2 · deleted_user_7146007 · CC0 1.0 · https://freesound.org/s/383816/
- `sac` — clothes into rucksack and zip up 002.WAV · uwesoundboiz · CC0 1.0 · https://freesound.org/s/60381/
- `sac` — Unzip, dig through bag, zip · jeffdutton10 · CC0 1.0 · https://freesound.org/s/332538/
- `sac` — BACKPACK_ZIPPER.WAV · dansotak · CC0 1.0 · https://freesound.org/s/137394/
- `sanglier` — Pig - Grunt 5 (deep) - 96kHz.wav · JarredGibb · CC0 1.0 · https://freesound.org/s/233173/
- `sanglier` — Pig_Grunts_Snorts_Breathing_Hackney_City_Farm.wav · tompallant · CC0 1.0 · https://freesound.org/s/257858/
- `talkie` — Cell phone interference 3 · MrAuralization · CC BY 3.0 · https://freesound.org/s/157592/
- `talkie` — Cell Phone Interference 4 · MrAuralization · CC BY 3.0 · https://freesound.org/s/157591/
- `talkie` — Cell Phone Interference Noise 2.wav · RutgerMuller · CC0 1.0 · https://freesound.org/s/50700/
- `tissu` — cape-swoosh · CosmicEmbers · CC BY 3.0 · https://freesound.org/s/161415/
- `tissu` — Putting coat on and off with zippers.wav · ryanconway · CC BY 3.0 · https://freesound.org/s/260743/
- `tissu` — jacket zipping and rustling · Ownederd · CC0 1.0 · https://freesound.org/s/208689/
- `verre` — Breaking a glass bottle · dasebr · CC0 1.0 · https://freesound.org/s/212698/
- `verre` — Glass Breaking · ToxicFilmzSRsounds · CC0 1.0 · https://freesound.org/s/378568/
- `verre` — Breaking glass · jsbarrett · CC0 1.0 · https://freesound.org/s/321139/
- `verre` — Glass Smash.wav · chewiesmissus · CC0 1.0 · https://freesound.org/s/244238/
- `verre` — Glass Break 001.wav · VSokorelos · CC0 1.0 · https://freesound.org/s/346173/

## Bois, neige et bûches (23/12/2026)

- [Wood Planks](https://polyhaven.com/a/wood_planks), [Brown Planks 09](https://polyhaven.com/a/brown_planks_09), [Poly Wool Herringbone](https://polyhaven.com/a/poly_wool_herringbone) et [Snow 03](https://polyhaven.com/a/snow_03) · Poly Haven · CC0 1.0. Le tapis est teint par bandes.
- [Snow006](https://ambientcg.com/a/Snow006) et [Snow014](https://ambientcg.com/a/Snow014) · ambientCG · CC0 1.0.
- [Masonry of firewood](https://sketchfab.com/3d-models/969d091b9bf447ac944f1fd602820cea) · malovsky · CC BY 4.0, mis à l’échelle.
- [Dry Firewood](https://sketchfab.com/3d-models/01edee22484048ff94c64e404e20771b) · DigitalSouls · CC BY 4.0, mis à l’échelle.
- `voix_sifflet` — Joseph Sardin / BigSoundBank · CC0 1.0 · https://bigsoundbank.com/man-whistling-a-melody-s1162.html

## Wendigo n° 3 et grottes (24/12/2026)
- Corps, pattes, gueule, animations, grottes et ossements sculptés et calculés pour ce projet.
- Crâne : [White-Tailed Deer Skull With Antlers](https://sketchfab.com/3d-models/29bccce82a184e93bea39933d33b4760) · RISDNaturelab · CC BY 4.0, retravaillé (bois, mâchoire et chairs refaits).
- Écorces, roches et cuirs utilisés pour les textures du corps : Poly Haven · CC0 1.0.

## Sons créés par une IA locale (24/12/2026)

Une partie des bruitages est générée sur le PC par [MOSS-SoundEffect v2.0](https://huggingface.co/OpenMOSS-Team/MOSS-SoundEffect-v2.0) (OpenMOSS, licence Apache 2.0), puis découpée, filtrée et mise à niveau. Une seconde IA, [CLAP](https://huggingface.co/laion/larger_clap_general) (LAION, Apache 2.0), a écouté tous les extraits. Un son généré n'est retenu que s'il obtient une meilleure note que les enregistrements déjà présents. Les cris de la chouette, du corbeau, de la mésange et du pic restent de vrais enregistrements.

## Étude de mouvement (24/12/2026)

- La posture de ski a été réglée en mesurant les angles d'une vidéo de slalom d'Erika Terai (Wikimedia Commons, CC BY 3.0). Aucune image de cette vidéo n'est dans le jeu.

## Rires des trappeurs (24/12/2026)

Vrais rires, tous CC0 1.0, tirés de FSD50K / Freesound : fley.erm (428990, 428991), SilentStrikeZ (389640), MadamVicious (238638), Eneasz (119459), Kalibrk (433921), rwan0731 (399089).

## Bruitages refaits (24/12/2026, soir)

Bête, coups, blessures, fusil, portes, objets, neige qui cède, avalanche et coups à la porte sont composés à partir de vrais enregistrements de FSD50K / Freesound, superposés, accordés et placés dans une même acoustique de forêt. Certains sont modifiés en hauteur et en durée.

- Tearing_cloth.WAV · 13FPanska_Cerny_Jan · CC0 1.0 · https://freesound.org/s/378915/
- oblékání a svlékání bundy - dressing and undressin · 13FPanska_Prochazkova_Lucie · CC0 1.0 · https://freesound.org/s/381656/
- Dropping a metal spoon · 14G_Panska_Kaminkova_A · CC0 1.0 · https://freesound.org/s/419972/
- horse.mp3 · 3bagbrew · CC BY · https://freesound.org/s/59569/
- Squelch_4.wav · Adam_N · CC0 1.0 · https://freesound.org/s/148972/
- Body fall_04.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346692/
- Body fall_03.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346693/
- Body fall_02.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346694/
- Body fall_01.wav · Adam_N · CC0 1.0 · https://freesound.org/s/346695/
- Cigarette lighter · Adam_N · CC0 1.0 · https://freesound.org/s/325277/
- wood stove latch.wav · adeluc4 · CC0 1.0 · https://freesound.org/s/125343/
- crit - Shout - scream · albertgrinyo · CC0 1.0 · https://freesound.org/s/420015/
- Walk Snow · alegemaate · CC0 1.0 · https://freesound.org/s/231852/
- Mossberg 500A - 1 shot and pump · AnthonyChan0 · CC0 1.0 · https://freesound.org/s/159710/
- Mossberg 500A - 1 shot and pump alt · AnthonyChan0 · CC0 1.0 · https://freesound.org/s/159705/
- chips - crunch - with plate rattle.wav · Anthousai · CC0 1.0 · https://freesound.org/s/398774/
- soda - can - crunch 05.wav · Anthousai · CC0 1.0 · https://freesound.org/s/398988/
- bullet shells - handfull - consolidated.wav · Anthousai · CC0 1.0 · https://freesound.org/s/337236/
- bullet shells - single - consolidated.wav · Anthousai · CC0 1.0 · https://freesound.org/s/337233/
- footsteps - ice 02.wav · Anthousai · CC0 1.0 · https://freesound.org/s/405633/
- footsteps - ice 03.wav · Anthousai · CC0 1.0 · https://freesound.org/s/405632/
- Steps on snow passing by · Aurelon · CC0 1.0 · https://freesound.org/s/422630/
- Zippo Lighter.wav · Benboncan · CC BY · https://freesound.org/s/63257/
- Grunts.wav · bennychico11 · CC BY · https://freesound.org/s/80438/
- Door slam.wav · bsumusictech · CC0 1.0 · https://freesound.org/s/62327/
- Quebrando um Ovo // Cracking an Egg (Studio) · Cabelin_Brabo · CC0 1.0 · https://freesound.org/s/429498/
- Small lighter - 03.03.2016, omni-directional laval · cabled_mess · CC0 1.0 · https://freesound.org/s/339058/
- Zipper.wav · Caio_Pereira · CC0 1.0 · https://freesound.org/s/390889/
- Shell_9mm_luger_03.wav · CGEffex · CC BY · https://freesound.org/s/159008/
- Door, unlocked · chrillz3r · CC0 1.0 · https://freesound.org/s/336659/
- Grunts · ckvoiceover · CC BY · https://freesound.org/s/401340/
- Unlocking Door.mp3 · Coonick · CC0 1.0 · https://freesound.org/s/235661/
- amy breaking ice.flac · Corsica_S · CC BY · https://freesound.org/s/28658/
- Amb Hipica + Renill.wav · Crater RF · CC BY · https://freesound.org/s/189282/
- tree_creak_06.wav · Department64 · CC0 1.0 · https://freesound.org/s/95264/
- 20070325.distant.snort.wav · dobroide · CC BY · https://freesound.org/s/32854/
- Door opening; unlocking_1-2.aif · domrodrig · CC0 1.0 · https://freesound.org/s/119077/
- Kettle Boil and Switch Off.wav · earthsounds · CC BY · https://freesound.org/s/101468/
- horse snort 2.wav · ERH · CC BY · https://freesound.org/s/32043/
- Fabric Rip.wav · fotoshop · CC0 1.0 · https://freesound.org/s/93346/
- ponies.wav.wav · gipsi · CC0 1.0 · https://freesound.org/s/398091/
- Scream NO - Female.wav · guamorims · CC0 1.0 · https://freesound.org/s/391358/
- human grunts 2 · Halgrimm · CC0 1.0 · https://freesound.org/s/218894/
- human grunts 3 · Halgrimm · CC0 1.0 · https://freesound.org/s/218895/
- pressing a light toggle switch · hintringer · CC0 1.0 · https://freesound.org/s/249931/
- pine door shut - light.wav · Imitatia Dei · CC0 1.0 · https://freesound.org/s/96471/
- Liquid splatter on floor 4 · JakLocke · CC BY · https://freesound.org/s/261299/
- Liquid splatter on floor 1 · JakLocke · CC BY · https://freesound.org/s/261302/
- Pig - Grunt and Squeal 3 - 96kHz.wav · JarredGibb · CC0 1.0 · https://freesound.org/s/233176/
- Ice 4 · JarredGibb · CC0 1.0 · https://freesound.org/s/263931/
- Ice 1 · JarredGibb · CC0 1.0 · https://freesound.org/s/263905/
- Ice 8 · JarredGibb · CC0 1.0 · https://freesound.org/s/263920/
- Oven Door close 10 feet_wav.wav · Jbricker1997 · CC0 1.0 · https://freesound.org/s/426390/
- tiger roards at zoo - edit.wav · jeremywen · CC BY · https://freesound.org/s/347258/
- Flesh Bite.wav · jgriffie919 · CC BY · https://freesound.org/s/400174/
- Random Grunting · jlaclare · CC0 1.0 · https://freesound.org/s/329908/
- Angry Pig Oinking · josepharaoh99 · CC0 1.0 · https://freesound.org/s/352698/
- Dogs growling.wav · juskiddink · CC BY · https://freesound.org/s/121565/
- AK47 SFX.mp3 · kennysvoice · CC0 1.0 · https://freesound.org/s/351778/
- Thunder Clap And Rumble · Kinoton · CC0 1.0 · https://freesound.org/s/397952/
- Punching a Door · Kodack · CC0 1.0 · https://freesound.org/s/256857/
- Open Gun Shot  · Kodack · CC0 1.0 · https://freesound.org/s/259539/
- metal clips and climbing gear handling ext rattlin · kyles · CC0 1.0 · https://freesound.org/s/405043/
- Wood panel small snap crack prise · LampEight · CC0 1.0 · https://freesound.org/s/400653/
- Button Click Switch Valve Water Drips · LampEight · CC0 1.0 · https://freesound.org/s/402461/
- shotgun sounds · lensflare8642 · CC0 1.0 · https://freesound.org/s/145209/
- Very angry dog · locontrario23 · CC0 1.0 · https://freesound.org/s/395921/
- Flashlight clicking.wav · Marissrar · CC0 1.0 · https://freesound.org/s/366897/
- Liquid Gurgle Pour Splash FF211.aif · martinimeniscus · CC0 1.0 · https://freesound.org/s/200349/
- Big Liquid Gurgle Pour Splash FF203.aif · martinimeniscus · CC0 1.0 · https://freesound.org/s/162887/
- Liquid Gurgle Pour Splash FF210.aif · martinimeniscus · CC0 1.0 · https://freesound.org/s/199653/
- SHOTGUN_BERETTA_SHOT_02.wav · Mattix · CC BY · https://freesound.org/s/408099/
- SHOTGUN_BERETTA_686_SILVER_PIGEON_1_SHOT_01.wav · Mattix145 · CC BY · https://freesound.org/s/381526/
- Distant shotgun 1.wav · moosegravy · CC0 1.0 · https://freesound.org/s/431822/
- Medium distance shotgun 1.wav · moosegravy · CC0 1.0 · https://freesound.org/s/431825/
- Pig in slop squealing · mrmunk · CC0 1.0 · https://freesound.org/s/344972/
- panning knock-knock.wav · NoAiOne · CC0 1.0 · https://freesound.org/s/372917/
- thud_me.wav · opriema · CC0 1.0 · https://freesound.org/s/400188/
- Apple crunch.wav · pallen33 · CC0 1.0 · https://freesound.org/s/405629/
- Fridge Door Closing · pbharri · CC0 1.0 · https://freesound.org/s/426363/
- Eating Juicy Meat.wav · ProductionNow · CC0 1.0 · https://freesound.org/s/234237/
- Soldier raking through sand and panting, Traning C · qubodup · CC0 1.0 · https://freesound.org/s/162254/
- Howitzer Artillery Gun Shot Sound Effect 02 · qubodup · CC0 1.0 · https://freesound.org/s/161342/
- Shotgun Shots.flac · qubodup · CC0 1.0 · https://freesound.org/s/184418/
- FX-metal cissor w_spring-090720.wav · ra_gun · CC0 1.0 · https://freesound.org/s/81265/
- Crack.wav · Ranne_Madsen · CC0 1.0 · https://freesound.org/s/399302/
- Door Open and Close 1.wav · rdneubauer · CC0 1.0 · https://freesound.org/s/93771/
- SCREAMAH.wav · Reitanna · CC0 1.0 · https://freesound.org/s/343954/
- yet another scream again.wav · Reitanna · CC0 1.0 · https://freesound.org/s/343930/
- screamy scream.wav · Reitanna · CC0 1.0 · https://freesound.org/s/343915/
- big scream, big gasp.wav · Reitanna · CC0 1.0 · https://freesound.org/s/343879/
- big thud.wav · Reitanna · CC0 1.0 · https://freesound.org/s/332661/
- big thud2.wav · Reitanna · CC0 1.0 · https://freesound.org/s/332668/
- big thud3.wav · Reitanna · CC0 1.0 · https://freesound.org/s/332667/
- Dog Panting and Barking.mp3 · rhostik · CC0 1.0 · https://freesound.org/s/220901/
- Lion lament · roman_cgr · CC0 1.0 · https://freesound.org/s/223978/
- Skinnjacka.wav · Ryding · CC0 1.0 · https://freesound.org/s/97167/
- Vårjacka.wav · Ryding · CC0 1.0 · https://freesound.org/s/97171/
- Thunder big (wav) · s-light · CC0 1.0 · https://freesound.org/s/427417/
- Thunder big · s-light · CC0 1.0 · https://freesound.org/s/414050/
- blood and guts 2.wav · SAMAMM101 · CC0 1.0 · https://freesound.org/s/328816/
- DOOR KNOCKING · SamuelGremaud · CC0 1.0 · https://freesound.org/s/426736/
- JacketZipper1.wav · shyseraph · CC0 1.0 · https://freesound.org/s/328091/
- Opening-and-closing-snap-fasteners-on-jacket.wav · sound_ims · CC BY · https://freesound.org/s/131218/
- african_lion.wav · soundbytez · CC BY · https://freesound.org/s/97380/
- Knock on door #3.MP3 · SoundsForHim · CC0 1.0 · https://freesound.org/s/399664/
- Knocking four times.MP3 · SoundsForHim · CC0 1.0 · https://freesound.org/s/412855/
- Submachine gun automatic fire.wav · SuperPhat · CC0 1.0 · https://freesound.org/s/417689/
- lunch_of_monster04(meat).mp3 · Taira Komori · CC BY · https://freesound.org/s/216921/
- Pig Squealing.mp3 · TheAcidRomance · CC0 1.0 · https://freesound.org/s/260640/
- Scared Breathing 2.flac · TheCurlyOne · CC0 1.0 · https://freesound.org/s/434548/
- wood fire 1 · TimBahrij · CC0 1.0 · https://freesound.org/s/191579/
- Door Knock 2 · Timmeh515 · CC0 1.0 · https://freesound.org/s/413271/
- Door Knock · Timmeh515 · CC0 1.0 · https://freesound.org/s/413270/
- Girl Screaming_01.wav · tomattka · CC0 1.0 · https://freesound.org/s/400183/
- Girl Screaming_04.wav · tomattka · CC0 1.0 · https://freesound.org/s/400182/
- Triple Knock on Door · Tombombadil1988 · CC0 1.0 · https://freesound.org/s/351144/
- Injured Grunts · trettfilms · CC0 1.0 · https://freesound.org/s/128227/
- frontdoor-lock.wav · TwistedLemon · CC BY · https://freesound.org/s/374/
- Keycard lock + code.aif · Ubehag · CC0 1.0 · https://freesound.org/s/262277/
- Gun Shot Close.wav · udikagan · CC0 1.0 · https://freesound.org/s/147317/
- Heavy Breathing · Under7dude · CC0 1.0 · https://freesound.org/s/163383/
- Dog Growling at Microphone.wav · va7mjl · CC BY · https://freesound.org/s/262520/
- Bathroom door shut inside.flac · vacuumfan7072 · CC0 1.0 · https://freesound.org/s/421477/
- Back door slam.flac · vacuumfan7072 · CC0 1.0 · https://freesound.org/s/421478/
- Front door slam.flac · vacuumfan7072 · CC0 1.0 · https://freesound.org/s/421487/
- Jeanette - Scream 2.wav · Vampirella17 · CC0 1.0 · https://freesound.org/s/82418/
- tiger roar · videog · CC BY · https://freesound.org/s/149190/
- Woman scream.wav · Vidrik · CC0 1.0 · https://freesound.org/s/384213/
- BoneClicks&GoreSquelches_7.aif · vincentoliver · CC BY · https://freesound.org/s/180493/
- Zippo lighter sounds · VlatkoBlazek · CC BY · https://freesound.org/s/213865/
- OWI_Four Knocks.wav · Xenluo · CC0 1.0 · https://freesound.org/s/352673/
- tear3.bi.wav · yotamorimoto · CC0 1.0 · https://freesound.org/s/397449/
- tear2.bi.wav · yotamorimoto · CC0 1.0 · https://freesound.org/s/397450/

## Tenues, tremplins, avalanche (24/12/2026)

Doudounes, surpantalons, chaussures, sacs, relief et avalanche sont sculptés et calculés pour ce projet. Les visages restent ceux de MakeHuman (CC0 1.0), déjà crédités.


## Van
- D'après [2014 Fiat Ducato](https://sketchfab.com/3d-models/8a651ad182414bb0a8b6c6d8d5bd7c01), razor24, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Modèle remis à l'échelle, pièces mobiles séparées, matières et aménagement intérieur refaits.
- L'empreinte sur la vitre et la balance ont été dessinées pour le jeu.
