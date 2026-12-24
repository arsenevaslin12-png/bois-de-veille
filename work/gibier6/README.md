# Gibier, mission 6

Les six GLB partent des modèles du dépôt à la fusion `e192aef`. Les sources artistiques et licences d'origine restent dans les crédits du jeu. Aucun téléchargement supplémentaire. `python -B work/gibier6/pelage.py verifier` valide les données en mémoire. `produire` reconstruit les six GLB depuis la fusion et nécessite ensuite un import du projet.

Les planches de Muybridge ont servi de repères de phasage pour les ongulés et les canidés, sans copie des images. Voir [le daim et le saut](https://www.nga.gov/artworks/181235-plate-number-691-fallow-deer-doe-galloping-and-kid-jumping), [le trot](https://www.nga.gov/artworks/221203-plate-number-705-dog-trotting-mastiff-dread) et [le galop](https://www.nga.gov/artworks/220618-plate-number-710-dog-galloping-white-racing-hound-maggie). Les longueurs et les durées sont des réglages d'animation adaptés aux squelettes du jeu. Les descriptions de vidéos consultées ne constituent pas une capture de mouvement ni une comparaison visuelle indépendante.

## Vérification

À la racine, dans Git Bash, après import du projet, lancer séparément les commandes suivantes.

```bash
bash work/essai.sh allures
bash work/chutes/test.sh controle
bash work/chutes/test.sh debout
bash work/gibier6/verifier.sh
```

Le banc `allures` suit huit sommets réels de chaque sole, en tenant compte des poids du squelette. L'appui commence à la réception prévue par le cycle et finit au lever du membre. Il mesure le maximum du déplacement horizontal depuis la première pose en charge, les hauteurs de contact et les phases sans appui. Les 18 essais couvrent deux cycles à 96 poses chacun sur sol horizontal. Les trois vitesses du lièvre sont des bonds.

Le second banc `terrain.gd` passe par `Bete.montrer`, avec la carte chargée, sans dessin de la vallée. Il impose une trajectoire en courbe et une accélération puis un freinage pendant 330 images à 60 Hz. Il mesure le déplacement horizontal des huit mêmes sommets. Il ne valide ni la navigation autonome, ni le tassement de la neige calculé par le processeur graphique, ni la réplication en réseau.

Les CSV détaillés sont dans `work/tests/allures.csv`, `work/tests/appuis-terrain.csv`, `work/tests/debout.csv` et `work/tests/chutes.csv`.

## Contact avec le relief

Sur une pente en travers, le sol peut se trouver plusieurs centimètres plus haut au bord du sabot qu’au centre. À proximité du joueur, chaque pied échantillonne désormais le contour de la sole dans son orientation verrouillée. La correction s’atténue au lever de la patte. Le banc `debout` relit les sommets de peau à l’arrêt sur 192 poses et contrôle les quatre pieds avec une limite de 4 cm.

Le dernier essai sur les six animaux compte 768 appuis immobiles conformes (de −3,6 à +1,0 cm) et 144 chutes conformes (de −2,8 à +1,1 cm, écart d’inclinaison maximal de 11,1°, bois du cerf à 3,0 cm du sol au minimum). Les 18 cycles sur sol plan ont une dérive horizontale maximale de 0,001 mm et un écart vertical maximal de 3,12 mm. Sur les 2 159 observations d’appui en courbe, la dérive horizontale atteint au maximum 0,016 mm.

## Reprise après revue visuelle

La première passe laissait une nappe entre les deux cuisses du lièvre. La peau originale de l’animal assis reliait les mains au thorax et les deux pieds à la queue. La reprise conserve la tête, les oreilles, la cage et le dos du modèle. La face inférieure est rentrée sous la cage et rattachée au tronc. Les quatre membres sont reconstruits en sections séparées et suivent les trois articulations de chaque chaîne. Le banc `detente.gd` contrôle les 24 poses du galop sur les sommets transformés. Il vérifie la garde au sol du ventre, la suspension, le dépassement des antérieurs et la longueur de la détente.

La biche a son propre profil de ventre, une encolure affinée et un frontal arrondi. Le renard a une couche de poils dont les UV suivent la courbe du flanc et une attache de queue lestée sur le bassin. Les deux métatarses des cervidés suivent séparément les phases de poussée et de retour.

Le loup a un col plus étroit, des poils plus courts au-dessus de l’épaule et un contre-mouvement de la tête. Le sanglier relève davantage la queue au galop, sollicite son groin au pas et présente désormais deux défenses de longueurs et de patines différentes. Les captures et la revue visuelle restent nécessaires pour apprécier le rendu.
