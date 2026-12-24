# Mission Astra n° 3 (22/12/2026) : bâtiments, secte, voix. L'ambiance d'un garde seul dans la forêt

Max, mot pour mot : « Oui et ajoute d'autre batiment je veux une ambiance fear to fathom 4 ». Le « oui » valide deux idées : le Wendigo qui imite les voix, et la secte dans la forêt.
Référence d'ambiance : Fears to Fathom épisode 4, Ironbark Lookout (un garde-feu affecté à une tour de guet isolée, jeu narratif à la première personne, rendu cassette vidéo). On reprend le RYTHME et le SENTIMENT, jamais ses lieux, plans, personnages, textes, sons, modèles ni son histoire. Tout doit être original et se passer dans notre vallée alpine.
Les règles des missions 1 et 2 tiennent toujours (interdits, licences, fluidité, honnêteté des tests, 20 Go libres).

## Le sentiment recherché
- La banalité d'abord : de petites tâches normales, une radio, un poêle, un lit. Puis un détail qui cloche, qu'on n'est pas sûr d'avoir vu.
- Être observé. Une lumière au loin qui s'éteint quand on la regarde. Une porte fermée retrouvée ouverte. Des empreintes d'homme autour du refuge au matin.
- Le silence, l'attente, la distance. Peu de sursauts, tous préparés.
- De nuit on doit encore comprendre où l'on va : jamais un écran noir. Max a déjà refusé une version trop sombre.
- Image : un léger grain et une teinte de vieille caméra portée, réglables et coupables dans les options. Lisible, sans filtre qui gâche la forêt.

## 1. De nouveaux bâtiments, visitables et meublés
Dans cet ordre, chacun avec un usage dans le jeu :
1. **Tour de guet** sur la crête : escalier extérieur, cabine vitrée à 360°, jumelles, carte de la vallée, radio, lit, poêle. De là on repère les feux, les bêtes et ce qui ne devrait pas être là. C'est le nouveau cœur du jeu.
2. **Poste du garde** au bord de la route : bureau, tableau de clés, vieux dossiers, générateur à relancer.
3. **Station-service fermée** avec petite boutique et arrière-salle.
4. **Chapelle de montagne** abandonnée.
5. **Mine ou galerie** courte, avec rails et étais.
6. **Cabane de chasseur, toilettes sèches, hangar à bois, relais radio** : petits lieux qui donnent une vraie géographie.
Vraies proportions, matériaux usés, objets de la vie courante, intérieurs éclairés par leurs lampes. Chaque lieu a sa silhouette et se reconnaît de loin. Portes qui s'ouvrent, tiroirs utiles, cachettes. Modèles CC0 ou CC BY, ou faits dans Blender. Agrandir la carte seulement si c'est nécessaire et si les images par seconde tiennent.

## 2. La secte
- Un campement caché avec feux, tentures, symboles inventés pour ce jeu, offrandes en bois et en os d'animaux près des chalets. Aucun symbole d'une religion ou d'un groupe réel, aucune scène de torture, pas d'enfant.
- Au loin la nuit : des silhouettes en procession, un chant bas (vrai enregistrement libre, ponctuel). Elles s'arrêtent si on les éclaire.
- Ils n'attaquent pas d'abord : ils observent, déplacent des objets, marquent une porte. Un refuge marqué attire le Wendigo. On peut effacer la marque.
- On comprend peu à peu, par ce qu'on trouve, qu'ils nourrissent la bête. Très peu de texte : quelques notes manuscrites courtes, jamais de monologue.

## 3. Les voix
- **Voix de proximité** entre joueurs en réseau local : plus on est loin, moins on entend, étouffée par les murs. Micro coupé par défaut, touche pour parler ou micro ouvert au choix, témoin clair quand le micro est actif.
- **Le Wendigo imite** : il rejoue de loin de courts extraits de ce que les joueurs ont dit pendant la partie, déformés à peine, au mauvais endroit et au bon moment. Rare, trois fois par partie au plus.
- Respect des joueurs : l'imitation est un réglage que chaque joueur accepte pour sa propre voix avant la partie, refusé par défaut. Les extraits restent en mémoire vive sur le réseau local, jamais écrits sur le disque, jamais envoyés ailleurs, effacés à la fin de la partie ou quand le joueur part.
- En solo, sans micro ou sans accord : il imite des bruits familiers (hache, porte, sifflement d'appel), à partir de vrais enregistrements libres.

## 4. Un déroulé simple
Jour : tâches à la tour et au poste, chasse, exploration. Nuit : on se protège, on observe, quelque chose se rapproche. L'objectif du téléphérique reste la sortie. Deux ou trois événements tirés au sort pour que chaque partie diffère. La direction de l'objectif reste visible comme aujourd'hui.

## Contrôles
- Garde verts tous les essais des missions 1 et 2 et `reseau.sh`. Ajoute : `batiments` (chaque lieu atteint à pied, entrée et sortie, y compris par le Wendigo quand c'est voulu), `secte`, `voix` (deux copies sur le PC avec un son de test à la place du micro, vérifie l'effacement et le refus).
- 60 images par seconde en moyenne aux points habituels et dans la tour, qui voit toute la vallée : c'est là que ça risque de chuter.
- Un sous-agent qui ne connaît pas le projet regarde 10 images au hasard, jour et nuit : dit-il « inquiétant » et « vrai lieu » ? Y voit-il quelque chose la nuit ? Recommence sinon.
- Si tout ne tient pas, finis bien la tour, le poste et la secte plutôt que tout à moitié, et dis ce qui manque.

## À livrer dans `outputs/`
Version complète dans `Bois de Veille/`, LIRE-MOI à jour, 10 captures (tour, vue depuis la tour, poste, secte la nuit, intérieurs), une vidéo de 60 s sous 28 Mo, `Bilan.md` court et honnête.

## Retouches rapides de la mission 2, à faire au passage
- Écureuil : de profil il paraît suspendu par les pattes avant, corps décollé du tronc (`outputs/Captures/06.png`). Ventre et quatre pattes contre l'écorce.
- Lièvre : allure encore raide.
- Merci d'avoir montré que les baisses d'images venaient de la compression des captures et pas du jeu : continue à mesurer ainsi.
