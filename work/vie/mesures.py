"""Conserver les mesures de la mission sans chemins locaux ni journaux de diagnostic."""
import csv
import json
import re
import shutil
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[2]
S = R / 'work' / 'tests'
D = R / 'outputs' / 'Mesures'
D.mkdir(exist_ok=True)

def lire(chemin):
    return (S / chemin).read_text(encoding="utf-8")

def lignes(fichier, en_tete, valeurs):
    with (D / fichier).open("w", encoding="utf-8", newline="") as f:
        sortie = csv.writer(f)
        sortie.writerow(en_tete)
        sortie.writerows(valeurs)

def copier_chutes():
    for nom in ("chutes", "debout", "foulee"):
        shutil.copyfile(S / (nom+".csv"), D / (nom+".csv"))

def apparitions():
    serie = []
    photos = []
    for version in ('avant', 'apres'):
        journal = lire(version+'/mesure.log')
        assert 'qualite=1' in journal and '(1600, 900)' in journal
        for bete, source in re.findall(r'^INTERVALLES ([^ ]+) (\[.*\])$', journal, re.M):
            valeurs = json.loads(source)
            sans = bete.endswith('-sans_ombre')
            assert len(valeurs) == (45 if sans else 90)
            for i, dt in enumerate(valeurs):
                serie.append([version, bete.split('-')[0], int(not sans), i, round(dt, 3)])
        for sujet, lecture, png in re.findall(r'^PHOTO (\w+) lecture_ms=([\d.]+) png_ms=([\d.]+)', journal, re.M):
            photos.append([version, sujet, lecture, png])
    lignes("images.csv", ["version","sujet","ombres","image","intervalle_ms"], serie)
    lignes("cout_photo_synchrone.csv", ["version","sujet","lecture_ms","compression_png_ms"], photos)
    chiffres = re.findall(r"^APPARITION (\w+) images=(\d+) max_ms=([\d.]+)", lire('export/chasse.log'), re.M)
    assert len(chiffres) == 5
    lignes("chasse_windows.csv", ["espece","images_avec_photo","maximum_ms"], chiffres)
    postes = re.findall(r'^(camp|meules|col|scierie) : (\d+) images/s, (\d+) k triangles', lire('fluidite.log'), re.M)
    assert len(postes) == 4
    lignes("postes.csv", ["poste","images_par_seconde","milliers_de_triangles"], postes)
    donnees = []
    for essai in ("avant", "apres", "points"):
        for t, jeu, bureau, autre in re.findall(r'^(\d\d:\d\d:\d\d) +(\d+) +(\d+) +(\d+)', lire(essai+'-gpu.txt'), re.M):
            donnees.append([essai,t,jeu,bureau,autre])
    lignes("activite_gpu.csv", ["essai","heure_locale","moteur_godot","bureau","autres"], donnees)

def vie():
    rangs = []
    for s in lire("vie.log").splitlines():
        if not re.match(r'^VIE [\d.]+h ',s): continue
        _, heure, indice, *donnees = s.split()
        v = dict(d.split('=',1) for d in donnees)
        rangs.append([heure[:-1],indice,*(v[k] for k in ('x','z','cap','duree','vus','gibier','sons','sans_evenement_max'))])
    assert len(rangs) == 20
    lignes('vie.csv',["heure_jeu","poste","x","z","cap_degres","secondes","petits_mouvements","gibier","appels","intervalle_max_s"], rangs)

def captures():
    sys.path.insert(0, str(R / "work"))
    from verifier_livraison import VUES
    from PIL import Image
    cible = R / 'outputs' / 'Captures'
    cible.mkdir(exist_ok=True)
    for nom in VUES:
        with Image.open(S / nom) as vue:
            assert vue.size == (1920,1080) and vue.format == "PNG", nom
            vue.verify()
    for i,nom in enumerate(VUES,1):
        shutil.copyfile(S / nom, cible / f"{i:02}.png")

if __name__ == "__main__":
    if "--captures" in sys.argv[1:]:
        captures()
    copier_chutes()
    apparitions()
    vie()
