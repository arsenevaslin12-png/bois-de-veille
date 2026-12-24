"""Son du court métrage. Uniquement les prises de terrain déjà créditées dans le jeu."""
from pathlib import Path
import math
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
FILM = ROOT / "work" / "film"
debut = float(sys.argv[1])
# Instant à l'image, fichier, durée, gain dB, position stéréo.
# La prise du moteur conserve le ruisseau, les chants synchrones et les foulées.
# Les sons ponctuels accompagnent le départ, les griffes, la neige et la dernière réponse.
gestes = [
    (6.72, "bois.mp3", .67, -11, -.25),
    (8.55, "mesange2.bin", 3.18, -18, .56),
    (9.74, "bois.mp3", .82, -6, .13),
    (12.68, "corneille.mp3", 3.41, -14, -.55),
    (21.05, "pas_neige_7.mp3", .61, -9, -.31),
    (22.52, "pas_neige_1.mp3", .5, -8, -.39),
    (23.19, "pas_neige_4.mp3", .62, -10, -.45),
    (29.23, "mesange3.bin", 1.11, -21, -.62),
    (31.46, "pas_neige_9.mp3", .49, -10, .27),
    (31.73, "pas_neige_12.mp3", .57, -12, .13),
    (41.19, "chouette3.bin", 1.38, -18, .59),
]
commande = ["ffmpeg", "-v", "error", "-y", "-ss", str(debut), "-i", str(FILM / "prise.avi")]
mix = ["[0:a]atrim=duration=43,asetpts=PTS-STARTPTS,aresample=48000[direct]"]
noms = ["[direct]"]
for i, (instant, nom, duree, db, pan) in enumerate(gestes, 1):
    if nom.endswith(".bin"):
        commande.extend(["-f", "s16le", "-ar", "24000", "-ac", "1", "-i", str(ROOT / "jeu/bosquet" / nom)])
    else:
        commande.extend(["-i", str(ROOT / "jeu/sons" / nom)])
    g, d = math.sqrt((1 - pan) / 2), math.sqrt((1 + pan) / 2)
    noms.append(f"[p{i}]")
    mix.append(f"[{i}:a]atrim=duration={duree},asetpts=PTS-STARTPTS,aresample=48000,"
               f"aformat=channel_layouts=mono,afade=in:d=0.012,afade=out:st={duree-.09:.3f}:d=0.09,"
               f"volume={db}dB,pan=stereo|c0={g:.3f}*c0|c1={d:.3f}*c0,adelay={round(1000*instant)}:all=1[p{i}]")
mix.append("".join(noms) + f"amix=inputs={len(noms)}:duration=first:normalize=0,"
           "afade=in:d=0.25,afade=out:st=42.5:d=0.5[son]")
subprocess.run(commande + ["-filter_complex", ";".join(mix), "-map", "[son]", "-t", "43",
                          "-c:a", "pcm_s16le", str(FILM / "foret.wav")], check=True)
