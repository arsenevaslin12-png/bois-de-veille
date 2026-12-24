# Appels et leurres

Les deux extraits sont des enregistrements de Joseph Sardin, publiés sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Le grincement de porte faisait déjà partie du jeu.

| Fiche | Original | Découpe à partir du MP3 |
|---|---|---|
| [Ax on Wood](https://bigsoundbank.com/ax-on-wood-s0536.html) | [0536.mp3](https://bigsoundbank.com/UPLOAD/mp3/0536.mp3) | Deux coups de hache entre 4,50 et 6,64 s |
| [Man Whistling a Melody](https://bigsoundbank.com/man-whistling-a-melody-s1162.html) | [1162.mp3](https://bigsoundbank.com/UPLOAD/mp3/1162.mp3) | Deux notes sifflées entre 0 et 1,24 s |

Une fois les MP3 originaux placés ici, les commandes suivantes se lancent à la racine du dossier de la mission. Les sons du jeu sont déjà prêts.

```bash
ffmpeg -n -ss 4.50 -i work/voix/0536.mp3 -t 2.14 -af 'afade=t=in:d=0.035,afade=t=out:st=1.96:d=0.18' -map_metadata -1 -ac 1 -ar 44100 -b:a 112k jeu/sons/voix_hache.mp3
ffmpeg -n -i work/voix/1162.mp3 -t 1.24 -af 'afade=t=in:d=0.035,afade=t=out:st=1.145:d=0.095' -map_metadata -1 -ac 1 -ar 44100 -b:a 112k jeu/sons/voix_sifflet.mp3
bash work/import.sh
bash work/essai.sh voix
```

Le test ouvre deux copies de la scène sur 127.0.0.1, port 7777. Ne pas lancer le test réseau en même temps. Le niveau indiqué est celui du bus Godot, mesuré sur l'ensemble d'une fenêtre de lecture d'environ 1,6 seconde après spatialisation. Le pilote de sortie virtuel ne permet pas de juger le son d'un casque. La version à sifflements utilise uniquement les prises embarquées et ne capture aucune parole. Les journaux sont dans `work/tests/voix-hote.log` et `work/tests/voix-invite.log`.
