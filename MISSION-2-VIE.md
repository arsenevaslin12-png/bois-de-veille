# Mission Astra n° 2 (22/12/2026) : des bêtes réussies et une forêt vivante

Max a reçu ta version et répond, mot pour mot : « Oui et quil ajiute plus de vie a la foret » (oui = corriger le cerf mort, le sanglier et les baisses d'images).
Tu continues dans le même dossier. Le relief et les commandes restent comme ils sont. Les règles de `MISSION-1-RELIEF.md` tiennent toujours (interdits, licences, tests honnêtes).

## 1. Corriger d'abord (images dans `work/defauts/`)
1. **Le cerf mort finit sur le dos, pattes en l'air** (`cerf-mort.png`, produit par `--essai=chasse` dans l'exe final). La chute physique est dans `scripts/bete.gd`, fonction `tomber`. Le corps doit finir couché sur le flanc, pattes souples au sol, bois qui ne traversent pas la neige, aussi sur une pente. Même contrôle pour le loup, le renard, le lièvre, le sanglier. Vérifie avec au moins 20 morts par espèce, impacts et pentes variés : mesure l'orientation du bassin et la hauteur des sabots, et regarde les images.
2. **Le sanglier est un bloc de poils grossier** (`sanglier.png`). Remplace-le par un modèle libre de meilleure qualité, ou refais-le : tête, groin, défenses, pattes fines, soies couchées dans le bon sens, vraies animations. Regarde-le de près, à 2 m, de profil et de trois quarts.
3. **Les images chutent à 30-45 par seconde quand une bête apparaît** (cerf 34, sanglier 45, loup 45, lièvre 29, contre 75 ailleurs). Trouve la vraie cause en la mesurant (compilation d'ombres, chargement, squelette physique, pelage) avant de corriger. Donne avant et après, bête par bête, en temps d'image maximal et pas seulement en moyenne.

## 2. Plus de vie dans la forêt
Une forêt vivante se remarque sans qu'on la cherche. À toute heure, un joueur immobile 30 secondes doit voir ou entendre bouger quelque chose de naturel, sans que ce soit un manège.
- **Oiseaux** : mésanges et corneilles posées qui s'envolent quand on approche, pic sur un tronc, rapace très haut, chouette la nuit.
- **Petites bêtes** : écureuils qui montent aux troncs en tournant autour, lièvres qui détalent, souris dans les chalets abandonnés.
- **Comportements** : une petite harde de biches et de cerfs qui broute, lève la tête, écoute puis fuit ensemble ; le renard qui mulote ; les loups en meute qui suivent les traces ou le sang ; le sanglier qui fouille le sol. Les bêtes se croisent et réagissent entre elles.
- **Traces** : empreintes propres à chaque espèce, crottes, écorce frottée, poils, restes de repas. On doit pouvoir pister une bête pour la chasser.
- **La forêt elle-même** : branches souples qui bougent, neige qui tombe d'une branche quand un oiseau part ou qu'on tire, brume du matin dans les ravins, givre sur le ruisseau, insectes près du feu, buée.
- **Le Wendigo change tout** : quand il approche, les oiseaux se taisent et les bêtes fuient. C'est l'alerte naturelle du joueur, sans texte à l'écran.

## Règles de cette mission
- Sons : seulement de vrais enregistrements libres (CC0, CC BY), ponctuels, placés dans l'espace, jamais en boucle continue. Max a rejeté tout souffle ou vent permanent, et tout son fabriqué par synthèse.
- Modèles et animations : publics et libres, source et licence dans `outputs/CREDITS.md`. Rien tiré d'un jeu, rien de `work/reference-unity/`.
- Multijoueur : l'hôte décide des bêtes qui comptent (gibier, loups). Les petites bêtes de décor peuvent être locales, mais le silence des oiseaux doit être le même pour tous.
- Fluidité : au moins 60 images par seconde en moyenne aux quatre points habituels et aucun à-coup de plus de 50 ms à l'apparition d'une bête, en 1600x900 qualité moyenne. Fais dormir ce qui est loin.
- Pas de nouveau texte à l'écran ni de nouveau menu.
- Garde verts : `essai.sh trajet,partie,gibier,chasse,nuit` et `reseau.sh`. Ajoute un essai `vie` : 10 points au hasard, 30 s immobile, de jour et de nuit, et compte ce qui se voit ou s'entend.
- Max peut être en train de jouer ou d'utiliser la carte graphique : ne ferme aucun autre programme, et attends pour mesurer.
- Laisse au moins 20 Go libres sur C:. Un commit par étape.
- Juge à l'œil : un sous-agent qui ne connaît pas le projet regarde 8 images prises au hasard et dit si la forêt paraît vivante, et si une bête paraît fausse. Recommence tant que la réponse ne va pas.

## À livrer dans `outputs/`
La nouvelle version complète dans `Bois de Veille/`, 8 captures dont le cerf mort, le sanglier de près et la harde, une vidéo de 40 à 60 s sous 28 Mo qui montre surtout la vie de la forêt, `Bilan.md` court en français avec les mesures avant et après, et ce qui n'a pas été testé.
