# Bois de Veille · Simulation

**23 décembre 2026** · [Jouer avec Godot local](Jouer%20-%20Simulation.cmd) · [Commandes](LIRE-MOI.txt) · [Dix captures](Captures-Simulation/) · [Crédits](CREDITS.md)

Au chalet, suis la première ronde ou appuie sur **N** pour choisir ta route. Maintiens **E** pour agir, **Tab** change de geste et **I** affiche tes besoins. Le matin, le jeu conserve le refuge et les choix en solo ou chez l'hôte.

## Ce qui a été vérifié

- **Intérieurs.** Le [séjour](Captures-Simulation/01.png), la [cuisine](Captures-Simulation/02.png) et le [dortoir](Captures-Simulation/03.png) comptent 35, 35 et 32 modèles. La [tour](Captures-Simulation/04.png) en a 40, le [poste](Captures-Simulation/06.png) 49, le [comptoir](Captures-Simulation/07.png) 51, sa réserve 30 et la [cabane](Captures-Simulation/10.png) 32. Le jeu compte 174 points d'action en intérieur. Une partie du décor reste fixe.
- **Récits.** Six vérités, huit rondes et [neuf fins atteintes](Mesures/histoires-et-fins.log). Sur 100 simulations, aucun placement inaccessible et aucun doublon complet. Sur 4 950 paires, 13,13 % des 22 éléments comparés coïncident en moyenne, jusqu'à 59,09 %. Les [trois journaux](Mesures/histoires-journal.md) gardent des motifs communs.
- **Survie.** [Trois jours et trois nuits accélérés](Mesures/Simulation/Sejour.txt), sauvegarde automatique et reprise par le menu. Sur un profil vierge, la garde suivante a changé de ronde et d'enquête. [Deux copies sur le même PC](Mesures/Simulation/Reseau.txt) ont passé 43 contrôles de réseau et 27 contrôles de sauvegarde et de reconnexion. La voix a été testée avec un signal de contrôle, micro physique fermé.
- **RTX 3050.** [75 à 112,9 images/s](Mesures/Simulation/Fluidite.txt) sur quinze vues à 1 600 × 900 en qualité moyenne, rendu 3D à 70 %. Le point le plus lent est le local du groupe. Les cinq sites historiques donnaient 79 à 111 images/s avant les dernières retouches. Pic de 21,2 ms sur les cinq apparitions d'animaux hors capture. [Autres contrôles](Mesures/Simulation/Controles.txt) · [Protocole](Mesures/Simulation/Protocole.md).

## Limites de cette livraison

Les fins utilisent les actions du jeu avec trajets et temps d'attente raccourcis. Personne n'a joué neuf parties complètes. Pas d'essai à quatre ni sur plusieurs machines. Les [lectures indépendantes](Mesures/Simulation/Lectures.md) signalent surtout les débris des maisons endommagées, la taille du socle des pompes et des répétitions dans les scènes de répit. [Quatre sons](Sons-demandes.md) restent à intégrer par Claude.

Le dossier `jeu` occupe 466 Mo de sources et environ 1,22 Go avec le cache Godot. Claude assure la fusion, l'export, la mesure du binaire et le film. L'exécutable et la vidéo déjà présents appartiennent à l'édition précédente.

Le seuil de 20 Go libres sur C n'a pas tenu en continu. Deux baisses à 17,66 puis 17,30 Go ont interrompu des séries. Les contrôles ont repris après remontée au-dessus de 25 Go.
