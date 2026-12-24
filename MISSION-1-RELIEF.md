# Mission Astra (22/12/2026) : un vrai relief, au niveau de The Forest

Max, mot pour mot : « C'est bien, mais le sol, il est encore trop plat. C'est pas du tout assez réaliste, ça fait genre tout plat partout. C'est pas du tout, The Forest. »
Tu prends la suite du jeu. Tout est dans ce dossier : `jeu/` (projet Godot 4.8), `work/moteur/` (Godot portable), `work/carte/carte5.py` (relief), `work/arbres/`, `work/chalet/`, `work/LIRE-MOI.txt` (règles). Travaille seulement ici. Commence par un `git init` et un commit de l'état reçu.

## Pourquoi c'est plat aujourd'hui (causes connues)
- `carte5.py` écrase les pentes : `K=.62`, flou gaussien 1.1, grille de 1 m alors que le LiDAR IGN est à 0,5 m.
- Les bosses ajoutées font 0,42 m d'écart type, à courte longueur d'onde : on ne voit ni ravin, ni barre rocheuse, ni crête.
- Aucun rocher géant, aucune falaise, aucun surplomb, aucun arbre couché qui barre le passage. La neige blanche uniforme efface les volumes.

## Ce que Max doit voir
1. **De grandes formes** : ravins, ressauts de 3 à 8 m, barres rocheuses, éboulis, crêtes, cuvettes, terrasses, un ruisseau encaissé avec de petites cascades. L'horizon, à hauteur d'yeux, ne doit presque jamais être une ligne droite.
2. **Des falaises et blocs en maillage** (Poly Haven CC0, par exemple coastal_cliff, namaqualand_cliff, rock_face, mountainside, boulders), bien fondus dans le terrain, avec neige sur le dessus et roche nue sur les flancs.
3. **Un sol varié** : neige, aiguilles, mousse, racines, terre, pierres, souches, troncs couchés, branches, herbes sèches, selon la pente, le couvert et l'exposition. Pas une nappe blanche partout.
4. **Des arbres qui épousent la pente**, troncs tordus, bases à racines, chablis avec leur galette de racines.
5. Tout reste jouable : les six chemins et la route se parcourent à pied, les maisons restent accessibles, les bêtes et le Wendigo ne traversent pas les falaises.

`work/reference-unity/` : un projet que Max trouve inspirant (maison, station-service, menu, façon Fears to Fathom). AUCUNE licence jointe : regarde le rythme, l'ambiance, l'aménagement de la maison, mais ne copie ni modèle, ni texture, ni musique, ni code.

## Ensuite, dans l'ordre, si le relief est vraiment réussi
- Quatre trappeurs aux visages réalistes et différents (mêmes noms d'os que `trappeur.glb`).
- Construction façon jeu de survie : couper un jeune arbre, porter des rondins, monter un abri et un feu.
- Chute de neige visible, discrète, sans boucle sonore.

## Interdits et règles
- Jamais de texte bavard, de messages « je suis là », de souffle ou de vent en boucle, de look « IA » dans les menus.
- Rien de payant, aucun compte, aucun envoi. Téléchargements : public et libre (CC0, CC BY), source et licence notées dans `outputs/CREDITS.md`.
- Pas de code ni de modèle tiré d'un jeu existant.
- Une image avant tout : fais d'abord valider le relief par toi-même avec 8 vues à hauteur d'yeux prises au hasard (`work/vues.sh`), pas des vues choisies. Un sous-agent qui ne connaît pas le projet doit dire si le sol paraît plat. Recommence tant que la réponse est oui.
- Mesures à donner : dénivelé et pente moyenne avant/après, images par seconde (`bash work/essai.sh fluidite`), au moins 55 sur la RTX 3050 quand rien d'autre n'utilise la carte.
- Tests à garder verts : `essai.sh trajet,partie,gibier,nuit`, `reseau.sh`. Dis honnêtement ce qui n'a pas été testé.
- Un calcul du film Courchevel utilise la carte graphique jusqu'à environ 19 h 30 : tes mesures d'images par seconde faites avant ne comptent pas. Ne l'arrête pas.

## À livrer dans `outputs/`
`Bois de Veille/` (exe + pck + LIRE-MOI), 8 captures 1920x1080, une vidéo de 30 à 60 s sous 28 Mo (`jeu/outils/film.gd` montre comment), et `Bilan.md` en français, court.
