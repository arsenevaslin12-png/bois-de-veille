"""Vérification locale en lecture seule du dossier Windows, des images et de la vidéo."""
from pathlib import Path
import csv
import filecmp
import re
from collections import Counter
import json
import subprocess
from PIL import Image

RACINE = Path(__file__).resolve().parents[1]
SORTIE = RACINE / "outputs"
TESTS = RACINE / "work" / "tests"
VUES = [
    "album/harde-130.png",
    "album/sanglier-5.png",
    "album/sanglier-155.png",
    "e-flanc-cerf.png",
    "album/mesange-61.png",
    "album/ecureuil-74.png",
    "album/renard-26.png",
    "album/chouette-44.png",
]
JEU = SORTIE / "Bois de Veille"


def verifier(condition, message):
    if not condition:
        raise SystemExit(f"Échec du contrôle — {message}")


def controler():
    for nom in ("Bois de Veille.exe", "Bois de Veille.pck", "LIRE-MOI.txt", "CREDITS.md",
                "LICENCE-GODOT.txt", "BIBLIOTHEQUES-GODOT.txt", "LICENCE-NEIGE.txt"):
        verifier((JEU / nom).stat().st_size > 0, nom)
    verifier(filecmp.cmp(JEU / "CREDITS.md", SORTIE / "CREDITS.md", shallow=False), "crédits")
    verifier((SORTIE / "Bilan.md").stat().st_size > 0, "bilan")
    log = (TESTS / "export" / "jeu.log").read_text(encoding="utf-8")
    verifier("ERROR:" not in log and "SCRIPT ERROR" not in log, "journal de l’exécutable")
    for action in ("marche", "traces", "pieds"):
        verifier("photo " + action in log, action)
        with Image.open(TESTS / "export" / f"e-{action}.png") as vue:
            vue.verify()
    chasse = (TESTS / "export" / "chasse.log").read_text(encoding="utf-8")
    verifier("ERROR:" not in chasse, "chasse depuis l’exécutable")
    mesures = re.findall(r"^APPARITION (\w+) images=(\d+) max_ms=([\d.]+)", chasse, re.M)
    especes = {"cerf", "sanglier", "loup", "renard", "lievre"}
    verifier({x[0] for x in mesures} == especes, "cinq apparitions dans le binaire")
    for animal, images, pic in mesures:
        verifier(int(images) > 5 and float(pic) < 50, f"apparition de {animal}, {pic} ms")
    for action in ["bete-" + animal for animal in sorted(especes)] + ["mort-cerf", "mort-loup"]:
        verifier("photo " + action in chasse, action)
        with Image.open(TESTS / "export" / f"e-{action}.png") as vue:
            verifier(vue.size == (1600, 900), action)
            vue.verify()
    print("Dossier Windows, notices et deux essais de l’exécutable conformes.")

    with (TESTS / "chutes.csv").open("r", encoding="utf-8", newline="") as f:
        morts = list(csv.DictReader(f))
    comptes = Counter(m["espece"] for m in morts)
    verifier(comptes.keys() == especes | {"biche"} and min(comptes.values()) >= 20, "nombre de chutes")
    for m in morts:
        verifier(float(m["angle_flanc_deg"]) <= 15, "inclinaison du bassin")
        for pied in ("avant_g_m", "avant_d_m", "arriere_g_m", "arriere_d_m"):
            verifier(abs(float(m[pied])) <= .04, "écart à la neige")
        if m["espece"] == "cerf":
            verifier(float(m["min_bois_m"]) >= 0, "bois enterrés")
    print(f"{len(morts)} poses de chute conformes sur les quatre appuis.")
    with (TESTS / "debout.csv").open("r", encoding="utf-8", newline="") as f:
        debout = list(csv.DictReader(f))
    verifier(len(debout) == 192, "nombre de poses debout")
    verifier(max(abs(float(b[f"appui{i}_m"])) for i in range(1,5) for b in debout) <= .04, "appuis debout")
    print("768 appuis en station debout dans les tolérances.")
    with (TESTS / "foulee.csv").open("r", encoding="utf-8", newline="") as f:
        foulee = list(csv.DictReader(f))
    verifier(len(foulee)==120 and all(abs(float(v["vitesse_m_s"])-.8)<.001 for v in foulee), "foulée du lièvre")
    contact = [min(float(v[k]) for k in ("avant_g_m", "avant_d_m", "arriere_g_m", "arriere_d_m"))
               for v in foulee]
    verifier(all(-.1 < x < .005 for x in contact), "appuis du lièvre sur la trajectoire contrôlée")
    clairiere = (TESTS / "clairiere.log").read_text(encoding="utf-8")
    verifier("3 cervidés, 90 poses mesurées, 0 écart(s)." in clairiere and "ERROR:" not in clairiere,
             "appuis de la harde dans la clairière")
    instinct = (TESTS / "cpu-instinct.log").read_text(encoding="utf-8")
    verifier(instinct.count("OK  ") >= 10 and "27 animaux" in instinct, "réactions de la faune")
    for graine in ("298563", "421776"):
        affut = TESTS / f"affut-{graine}"
        rencontres = (affut / "affut.log").read_text(encoding="utf-8")
        verifier(rencontres.count("AFFUT ") == 8 and "ERROR:" not in rencontres, "rencontres aléatoires")
        for i in range(8):
            with Image.open(affut / f"e-affut-{i:02}.png") as vue:
                verifier(vue.size == (1920,1080), "dimensions à l’affût")
                vue.verify()
    for nom in ["debout.csv","chutes.csv","images.csv","vie.csv","postes.csv","chasse_windows.csv","activite_gpu.csv","cout_photo_synchrone.csv"]:
        verifier((SORTIE / "Mesures" / nom).stat().st_size>64,nom)
    for etape in ("avant", "apres"):
        journal = (TESTS / etape / "mesure.log").read_text(encoding="utf-8")
        lignes = re.findall(r"^INTERVALLES (\w+) (\[.*\])$", journal, re.M)
        series = {k: json.loads(s) for k, s in lignes if k in especes}
        verifier(series.keys() == especes and all(len(s) == 90 for s in series.values()), etape)
        if etape == "apres":
            verifier(max(max(s) for s in series.values()) < 50., "pics à l’apparition")
    points = (TESTS / "fluidite.log").read_text(encoding="utf-8")
    ips = re.findall(r"^(camp|meules|col|scierie) : (\d+) images/s", points, re.M)
    verifier(len(ips) == 4 and min(int(v) for _,v in ips) >= 60, "fluidité aux quatre points")
    vie = (TESTS / "vie.log").read_text(encoding="utf-8")
    fenetres = re.findall(r"^VIE [\d.]+h \d+ .*?duree=([\d.]+) vus=(\d+) gibier=(\d+) sons=(\d+)", vie, re.M)
    verifier(len(fenetres) == 20 and all(float(t) >= 30 and int(v)+int(g)+int(s)>0 for t,v,g,s in fenetres), "vie")
    verifier("VIE BILAN 20/20" in vie and "OK  retour des oiseaux" in vie, "silence et reprise")
    for nom in ["trajet.log","partie.log","gibier.log","chasse.log","nuit.log","cpu-instinct.log","hote.txt","invite.txt","vie.log"]:
        journal = (TESTS / nom).read_text(encoding="utf-8")
        verifier(all(x not in journal for x in ["ERROR:", "ÉCHEC", "RATÉ", "coincé vers "]), nom)
    verifier((TESTS / "trajet.log").read_text(encoding="utf-8").count("blocages 0")==7, "route et sentiers")
    verifier("fini true en jeu false" in (TESTS / "partie.log").read_text(encoding="utf-8"),"victoire")
    verifier("OK  dégâts du fusil" in (TESTS / "gibier.log").read_text(encoding="utf-8"),"dégâts")
    verifier("faim 30 → 75" in (TESTS / "gibier.log").read_text(encoding="utf-8"),"viande cuite")
    verifier("photo mort-cerf" in (TESTS / "chasse.log").read_text(encoding="utf-8"),"cerf abattu")
    verifier("fin de la nuit" in (TESTS / "nuit.log").read_text(encoding="utf-8"),"nuit")
    for role, critere in [("hote","silence décidé"), ("invite","oiseaux se taisent")]:
        journal = (TESTS / (role+".txt")).read_text(encoding="utf-8")
        verifier(critere in journal and journal.count("OK ") >= 13, role)
    with (SORTIE / "Mesures" / "vie.csv").open("r", encoding="utf-8", newline="") as f:
        observations = list(csv.DictReader(f))
    verifier(len(observations) == 20, "nombre de relevés")
    for i in range(10):
        jour, nuit = observations[i], observations[i+10]
        verifier(jour["heure_jeu"] == "10.5" and nuit["heure_jeu"] == "22.0", "heures d’observation")
        verifier(all(jour[k] == nuit[k] for k in ("x", "z", "cap_degres")), "mêmes points et directions")
    verifier(max(float(o["intervalle_max_s"]) for o in observations)<30., "intervalle sans activité")
    for nom in ("chutes.csv", "debout.csv", "foulee.csv"):
        verifier(filecmp.cmp(TESTS / nom, SORTIE / "Mesures" / nom, shallow=False), nom)
    print("Temps d’image, vingt observations et journaux des scénarios contrôlés.")

    captures = sorted((SORTIE / "Captures").glob("*.png"))
    verifier(len(captures) == 8, "huit captures attendues")
    for i, image in enumerate(captures):
        verifier(image.name == f"{i+1:02}.png", image.name)
        verifier(filecmp.cmp(image, TESTS / VUES[i], shallow=False), f"source de {image.name}")
        with Image.open(image) as vue:
            verifier(vue.format == "PNG" and vue.size == (1920, 1080), image.name)
            vue.verify()
    print("Huit PNG 1920 × 1080 identiques aux rendus du moteur.")

    film = SORTIE / "Bois de Veille.mp4"
    infos = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_format", "-show_streams", "-of", "json", str(film)]))
    duree = float(infos["format"]["duration"])
    taille = film.stat().st_size
    verifier(40 <= duree <= 60 and taille < 28_000_000, "durée ou taille du film")
    flux = {s["codec_type"]: s for s in infos["streams"]}
    verifier(flux["video"]["codec_name"] == "h264" and flux["audio"]["codec_name"] == "aac", "flux")
    verifier(abs(float(flux["audio"]["duration"]) - float(flux["video"]["duration"])) < .05, "synchro")
    subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-threads", "4", "-i", str(film),
                    "-map", "0:v:0", "-map", "0:a:0", "-f", "null", "-"], check=True)
    print(f"Décodage intégral H.264 et AAC réussi. Durée {duree:g} s, taille {taille} octets.")


if __name__ == "__main__":
    controler()
