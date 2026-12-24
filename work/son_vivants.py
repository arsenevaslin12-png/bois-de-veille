"""Bande sonore de la visite, uniquement des prises de terrain déjà créditées."""
from pathlib import Path
import math
import subprocess

ROOT = Path(__file__).resolve().parents[1]
FILM = ROOT / "work" / "film"
# Secondes, enregistrement, durée, gain, panoramique et décalage dans la prise.
gestes = [
    (.31,"corneille",2.5,-15,-.54,0),
    (3.08,"bois",.65,-9,.45,0),
    (4.39,"wapiti",1.94,-19,-.29,0),
    (6.86,"loup",4.92,-12,-.56,.04),
    (12.07,"ruisseau",6.39,-12,.14,.15),
    (16.71,"ruisseau",.67,-7,-.29,2.1),
    (18.6,"ruisseau",6.29,-12,-.27,.55),
    (21.46,"bois",.39,-5,.25,0),
    (23.04,"ruisseau",.62,-6,.05,1.3),
    (25.28,"pas_neige_7",.54,-8,-.25,0),
    (26.01,"pas_neige_1",.61,-8,.2,0),
    (26.19,"bois",.43,-10,.32,0),
    (29.73,"ruisseau",3.9,-18,-.34,1.4),
    (31.22,"moustique",1.45,-1,.58,0),
    (34.17,"pas_neige_9",.62,-9,.23,0),
    (35.21,"pas_neige_4",.7,-8,-.22,0),
    (37.5,"pas_neige_1",.57,-10,.09,0),
    (39.82,"corneille",2.34,-15,.64,.26),
    (41.44,"bois",.66,-8,-.09,0),
    (45.54,"chant_bas",6.41,-5,-.17,.71),
    (45.66,"feu",6.1,-11,.38,.54),
    (52.54,"hibou_hululement",2.85,-19,-.57,.14),
    (55.9,"appel_bref",2.24,-10,-.04,0),
    (58.45,"bois",.61,-7,.31,0)
]
for depart,n,gain in [(4.62,5,-11),(8.2,4,-13),(36.55,3,-10),(42.38,6,-8),(47.52,6,-12),(57.48,5,-8)]:
    for i in range(n):
        gestes.append((depart+i*(.29 if n==5 or depart==42.38 else .54),
                       "pas_neige_"+str([1,4,7,9,12][i%5]),.49,gain-i*.8,(-1)**i*.26,0))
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
                       "-c:a", "pcm_s16le", str(FILM / "vivants.wav")], check=True)
