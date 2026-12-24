"""Bande sonore de la visite, uniquement des prises de terrain déjà créditées."""
from pathlib import Path
import math
import subprocess

ROOT = Path(__file__).resolve().parents[1]
FILM = ROOT / "work" / "film"
# Secondes, enregistrement, durée, gain, panoramique et décalage dans la prise.
gestes = [
    (.28, "corneille", 2.85, -16, -.56, 0),
    (.63, "pas_neige_7", .62, -6, -.18, 0),
    (1.39, "pas_neige_1", .54, -6, .18, 0),
    (2.18, "pas_neige_4", .59, -7, -.16, 0),
    (3.02, "pas_neige_9", .57, -8, .13, 0),
    (4.38, "porte", 1.49, -10, .45, 0),
    (6.05, "pas_plancher_3", .72, -10, -.18, 0),
    (6.84, "pas_plancher_1", .59, -11, .13, 0),
    (9.74, "bois", .58, -16, .29, 0),
    (12.08, "voix_sifflet", 1.24, -16, .46, 0),
    (15.52, "corneille", 3.2, -15, .55, 0),
    (19.15, "voix_hache", 2.14, -11, -.51, 0),
    (21.5, "pas_neige_12", .54, -6, .15, 0),
    (22.17, "pas_neige_4", .55, -7, -.12, 0),
    (22.91, "pas_neige_9", .54, -9, .18, 0),
    (24.47, "porte", 1.42, -12, -.44, 0),
    (26.85, "bois", .69, -11, -.31, 0),
    (30.64, "corneille", 2.4, -18, -.56, 0),
    (33.21, "pas_neige_1", .54, -7, .14, 0),
    (34.13, "pas_neige_7", .54, -8, -.14, 0),
    (36.77, "pas_plancher_3", .77, -9, -.19, 0),
    (37.68, "pas_plancher_1", .8, -9, .18, 0),
    (39.65, "voix_sifflet", 1.24, -16, -.76, 0),
    (42.12, "bois", .67, -12, .39, 0),
    (44.62, "feu", 4.77, -13, .52, .2),
    (46.41, "hibou_hululement", 2.77, -16, -.71, 0),
    (48.95, "chant_bas", 10.96, -8, -.14, .3),
    (50.2, "feu", 7.79, -16, -.56, .55),
    (55.29, "pas_neige_4", .54, -10, .56, 0),
    (55.93, "pas_neige_12", .57, -10, .33, 0),
    (56.57, "pas_neige_7", .53, -11, .15, 0),
    (58.39, "voix_sifflet", 1.24, -11, .58, 0),
]
args = ["ffmpeg", "-v", "error", "-y"]
mix, noms = [], []
for i, (instant, nom, duree, db, pan, depart) in enumerate(gestes):
    args.extend(["-i", str(ROOT / "jeu/sons" / (nom + ".mp3"))])
    g, d = math.sqrt((1 - pan) / 2), math.sqrt((1 + pan) / 2)
    noms.append(f"[p{i}]")
    fade = .53 if duree > 2.5 else .078
    mix.append(f"[{i}:a]atrim=start={depart}:duration={duree},asetpts=PTS-STARTPTS,aresample=48000,"
               f"aformat=channel_layouts=mono,afade=in:d={.43 if nom in ('chant_bas','feu') else .012},"
               f"afade=out:st={duree-fade:.3f}:d={fade},volume={db}dB,"
               f"pan=stereo|c0={g:.3f}*c0|c1={d:.3f}*c0,adelay={round(1000*instant)}:all=1[p{i}]")
mix.append("".join(noms) + f"amix=inputs={len(noms)}:duration=longest:normalize=0,"
           "apad=whole_dur=60,afade=out:st=59.52:d=0.48,"
           "loudnorm=I=-21:TP=-2.3:LRA=14,aresample=48000[son]")
subprocess.run(args + ["-filter_complex", ";".join(mix), "-map", "[son]", "-t", "60",
                       "-c:a", "pcm_s16le", str(FILM / "veille.wav")], check=True)
