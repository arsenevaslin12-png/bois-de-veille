# Rejouer les contrôles de la mission 5

Depuis la racine du dossier, avec Godot 4.8 portable et Git Bash, lancer ces commandes en série. Les essais écrivent dans `work/tests`, avec des emplacements de contrôle distincts des parties accessibles par le lanceur. Attendre la fin d'un jeu avec rendu avant d'en ouvrir un autre.

```bash
bash work/import.sh
bash work/interieurs/controles.sh trajet partie gibier nuit batiments secte ronde survie
bash work/interieurs/controles.sh liaisons,acces,parois approche chutes instinct ia_betes ia_secte ia_wendigo peche insectes mains talkie
bash work/interieurs/controles.sh histoires fins reprise survie_longue
bash work/interieurs/matins.sh
bash work/reseau.sh leger
bash work/voix.sh
bash work/micro.sh
powershell.exe -NoProfile -File work/quotidien/reprise_lan.ps1
bash work/interieurs/controles.sh prises interieurs fluidite chasse apparitions vie
bash work/chutes/test.sh controle
bash work/chutes/test.sh debout
bash work/chutes/test.sh foulee
```

- **Intérieurs.** Le comptage parcourt les modèles instanciés, hors structures et petits éléments assemblés par le moteur. Un ensemble de livres vaut un modèle. Les deux pièces de la station sont séparées par la cloison. Les 174 points d'action comprennent des éléments du mobilier initial, notamment des lits. La présence d'un point ne garantit pas que tout le décor à proximité est déplaçable.
- **Rendu.** Les captures sont des PNG bruts en 1 920 × 1 080, aux heures et points de vue fixés par `jeu/outils/interieurs.gd`. Le courant est rétabli, le corps et l'interface sont cachés. Une passe distincte en 1 600 × 900, réglage moyen et échelle 3D de 70 %, attend 64 images puis chronomètre 120 images par vue. Le parcours historique mesure 90 images sur chacun de cinq sites. Les apparitions sont mesurées avant la compression PNG.
- **Histoires.** Les cent tirages simulent la mémoire locale, huit matins et douze choix de scène. Les routes entre seuils sont vérifiées par A* et les positions d'action par la capsule du joueur. Les lectures des 300 indices utilisent les propositions d'action du jeu. Chacune des huit tâches est réalisée au moins une fois. Le test ne fait pas parcourir la vallée à pied cent fois.
- **Fins.** Le pilote se place à portée, saisit les actions du jeu et vérifie l'issue et l'écran final. Il est protégé pendant le scénario. Pour la chasse, la cible est placée à quatre mètres. Le temps d'attente du téléphérique est réduit dans cet essai. La commande `partie` vérifie séparément le départ normal de la cabine.
- **Menu et reprise.** Sur un profil vierge, `matins` actionne les boutons du titre et teste le changement de jour, l'écriture automatique et la reprise de la même enquête. Après cette reprise, le test ouvre une nouvelle partie et vérifie que la première ronde et la vérité changent sans écraser d'emblée le matin sauvegardé.
- **Réseau et son.** Les processus se connectent sur la boucle locale. Le premier couple hôte et invité ferme le jeu après sauvegarde. Un second couple le relance avec une autre identité réseau. Les essais audio passent une phrase de contrôle au pilote virtuel. Ils ne sollicitent aucun enregistrement personnel.
- **Journaux.** Les fichiers reprennent la dernière exécution de chaque contrôle. Les avertissements de neige sans rendu et les avertissements de libération des objets des bancs physiques sont conservés. Les captures des mains et du talkie sont ignorées en mode sans rendu. Le contrôle `nuit` observe la mort de froid d'un joueur immobile. Le séjour de trois nuits est un essai distinct.
