"""Valider puis copier les rendus natifs et les relevés anonymes de la garde de nuit."""
from pathlib import Path
from collections import Counter
import csv
import json
import filecmp
import re
import shutil
import subprocess
import sys
from PIL import Image

R = Path(__file__).resolve().parents[1]
T = R / 'work/tests'
O = R / 'outputs'
M = O / 'Mesures'
J = O / 'Bois de Veille'
F = R / 'work/film/veille.mp4'
ESPECES = {'cerf', 'sanglier', 'loup', 'renard', 'lievre'}
LIEUX = 'tour poste station chapelle galerie cabane latrines hangar relais'.split()


def exiger(valide, explication):
    if not valide:
        raise SystemExit('À vérifier — ' + explication)


def lire(nom, *signes, export=False):
    chemin = T / nom
    texte = chemin.read_text(encoding="utf-8-sig")
    if export:
        exiger(chemin.stat().st_mtime >= (J / 'Bois de Veille.pck').stat().st_mtime, nom + ' ancien')
    for erreur in ['ERROR:', 'SCRIPT ERROR', 'SHADER ERROR', 'ÉCHEC', 'ECHEC', 'RATÉ', 'coincé vers ']:
        exiger(erreur not in texte, nom + ' ' + erreur)
    for signe in signes:
        exiger(signe in texte, nom + ' ' + signe)
    return texte


def tableau(nom, entete, lignes):
    with (M / nom).open('w', encoding='utf-8', newline='') as f:
        out = csv.writer(f, lineterminator='\n')
        out.writerow(entete.split(','))
        out.writerows(lignes)


def controle_image(f, taille):
    with Image.open(f) as img:
        exiger(img.size == taille and img.format == "PNG", f.name)
        img.verify()


def examens():
    for nom in ('Bois de Veille.exe', 'Bois de Veille.pck', 'LIRE-MOI.txt', 'CREDITS.md',
                'LICENCE-GODOT.txt', 'BIBLIOTHEQUES-GODOT.txt', 'LICENCE-NEIGE.txt'):
        exiger((J / nom).stat().st_size, nom)
    exiger(filecmp.cmp(J / 'CREDITS.md', O / 'CREDITS.md', shallow=False), 'crédits')
    extraits = []
    def preuve(f, termes, motif, binaire=False):
        journal = lire(f, *termes, export=binaire)
        extraits.append('[' + f + ']\n' + '\n'.join(x for x in journal.splitlines() if re.search(motif, x)))
        return journal

    for source in ['trajet.log', 'cpu-trajet.log']:
        traj = preuve(source, ['blocages 0'], r'blocages ')
        exiger(traj.count('blocages 0') == 7, source)
    preuve('partie.log', ['fini true en jeu false'], 'Démarrer le téléphérique|fini true')
    preuve('gibier.log', ['faim 30 → 75', 'OK  dégâts du fusil'], 'faim |^OK |Wendigo, vie')
    preuve('nuit.log', ['fin de la nuit'], 'fin de la nuit')
    preuve('cpu-survie.log', ['abri construit', 'foyer allumé', 'nouvelle partie'], '^OK |^Abri ')
    preuve('cpu-instinct.log', ['27 animaux', 'fuient le Wendigo'], '^OK ')
    preuve('commande-garde.log', ['GARDE erreurs=0', 'jumelles en main', 'filtre absent'], '^OK |^GARDE')
    lire('chasse.log', 'photo mort-cerf', 'photo mort-loup')
    lire('batiments.log', 'BILAN BATIMENTS 0 erreurs')
    lire('secte.log', 'SECTE BILAN 21/21')
    acces = preuve('export/batiments.log', ['BILAN BATIMENTS 0 erreurs'], '^BAT OK |^BILAN', True)
    for lieu in LIEUX + ['Wendigo galerie', 'Wendigo hangar']:
        for sens in ('entrée', 'sortie'):
            exiger('BAT OK ' + lieu + ' ' + sens in acces, lieu + ' ' + sens)
    ronde = preuve('export/ronde.log', ['quatorze actions'], '^RONDE OK |^OK ', True)
    exiger(ronde.count('RONDE OK ') == 14, 'actions par E')
    preuve('export/secte.log', ['SECTE BILAN 21/21 contrôles, erreurs=0'], '^SECTE ', True)
    for role, critere in [('hote', 'abri partagé'), ('invite', 'deux rondins consommés')]:
        preuve(role + '.txt', ['procession visible', critere], '^OK |^Aperçu')
        preuve('voix-' + role + '.log', ['BILAN ' + role + ' erreurs=0'],
               'Mesure sortie|défaut|refus|effacé|Plafond|Purge|^BILAN')
    lire('invite.txt', 'position de la porte partagée', 'dernier rondin posé')
    lire('voix-hote.log', 'Aucun appel imitable après refus', 'Plafond de trois leurres',
         'effacés en fin de partie', 'choix de l\'invité effacés', 'Atténuation réellement mixée derrière le mur')
    preuve('export/jeu.log', ['photo marche', 'photo traces', 'photo pieds', 'dépeçage, cuisson et repas',
                              'dégâts du fusil'], '^photo |^OK |faim ', True)
    chasse = preuve('export/chasse.log', ['photo mort-cerf', 'photo mort-loup'], '^APPARITION', True)
    passages = re.findall(r"^APPARITION (\w+) images=(\d+) max_ms=([\d.]+) photo_incluse", chasse, re.M)
    exiger({t[0] for t in passages} == ESPECES and len(passages) == 5, "cinq espèces")
    exiger(max(float(t[2]) for t in passages) < 50., 'chasse avec photo')
    for n in ['marche', 'traces', 'pieds', 'mort-cerf', 'mort-loup'] + ['bete-' + e for e in ESPECES]:
        controle_image(T / ('export/e-' + n + '.png'), (1600, 900))
    bilan = preuve('fluidite.log', ['tour : '], 'images/s')
    fps = re.findall(r"^(\w+) : ([\d.]+) images/s, (\d+) k triangles", bilan, re.M)
    exiger(len(fps) == 5 and min(float(t[1]) for t in fps) >= 60., 'cinq moyennes au-dessus de 60')
    gpu = lire('contexte-gpu.txt', 'RTX 3050')
    graphiques = [x.split() for x in gpu.splitlines()[3:] if x.strip()]
    exiger(len(graphiques) >= 5 and all(len(x) == 4 for x in graphiques), 'charge GPU')
    mesures = preuve('ambiance/mesure.log', ['PROTOCOLE (1600, 900)'], '^PROTOCOLE|^MESURE |^PHOTO ')
    series = {k: json.loads(v) for k, v in re.findall(r'^INTERVALLES (\w+) (\[.*\])$', mesures, re.M) if k in ESPECES}
    exiger(set(series) == ESPECES and all(len(v) == 90 for v in series.values()), '450 intervalles')
    pic = max(max(s) for s in series.values())
    exiger(pic < 50, 'pics sans PNG')
    photos = re.findall(r'^PHOTO (\w+) lecture_ms=([\d.]+) png_ms=([\d.]+)', mesures, re.M)
    exiger(len(photos) == 5, 'cinq lectures chronométrées')
    vie = preuve('vie.log', ['VIE BILAN 20/20', 'OK  retour des oiseaux'], '^VIE BILAN|^OK ')
    fenetres = re.findall(r'^VIE ([\d.]+)h (\d+) x=([-\d.]+) z=([-\d.]+) cap=([-\d.]+) duree=([\d.]+) vus=(\d+) gibier=(\d+) sons=(\d+) sans_evenement_max=([\d.]+)', vie, re.M)
    exiger(len(fenetres) == 20 and all(float(t[5]) >= 30 and sum(map(int, t[6:9])) > 0 for t in fenetres), '20 fenêtres')
    for i in range(10):
        exiger(fenetres[i][1:5] == fenetres[i+10][1:5], 'mêmes points et caps')
    preuve('chutes-controle.log', ['BILAN 144 morts, 0 hors tolérances'], ' chutes, |^BILAN')
    preuve('chutes-debout.log', ['768 appuis, 0 hors tolérances'], '^DEBOUT|^BILAN')
    preuve('clairiere.log', ['3 cervidés, 90 poses mesurées, 0 écart(s).'], '^Clairière')
    preuve('chutes-foulee.log', ['120 poses, 120 avec appui'], '^LIÈVRE')
    with (T / 'chutes.csv').open(encoding='utf-8-sig') as f:
        chutes = list(csv.DictReader(f))
    exiger(Counter(c['espece'] for c in chutes) == {e: 24 for e in ESPECES | {'biche'}}, 'chutes')
    exiger(all(float(c['angle_flanc_deg']) < 15 for c in chutes), 'bassin')
    exiger(all(float(c['min_bois_m']) >= 0 for c in chutes if c['espece'] == 'cerf'), 'bois du cerf')
    extrait = '\n\n'.join(extraits) + '\n'
    exiger('C:/' not in extrait and 'C:\\' not in extrait, 'journaux sans chemin personnel')
    (M / 'controles.txt').write_text(extrait, encoding='utf-8')
    tableau('chasse_windows.csv', 'espece,images_avec_photo,maximum_ms', passages)
    ancien = T / 'avant-ambiance/Mesures/postes.csv'
    if ancien.is_file():
        shutil.copyfile(ancien, M / 'postes_mission_2.csv')
    tableau('postes.csv', 'poste,images_par_seconde,milliers_de_triangles', fps)
    tableau('activite_gpu.csv', 'heure_locale,moteur_godot,bureau,autres', graphiques)
    tableau('images.csv', 'sujet,image,intervalle_ms', [(e, i+1, round(t, 3)) for e, v in series.items() for i, t in enumerate(v)])
    tableau('cout_photo_synchrone.csv', 'sujet,lecture_ms,compression_png_ms', photos)
    tableau('vie.csv', 'heure_jeu,poste,x,z,cap_degres,secondes,petits_mouvements,gibier,appels,intervalle_max_s', fenetres)
    for n in ('chutes.csv', 'foulee.csv', 'debout.csv'):
        shutil.copyfile(T / n, M / n)
    print('Contrôles réussis.', fps, 'Pics en ms', round(pic, 3), passages)
    print(next(l for l in vie.splitlines() if l.startswith('VIE BILAN')))


def captures(numeros):
    exiger(len(numeros) == len(set(numeros)) == 10, 'dix vues distinctes')
    lire('veille-album/prise.log', 'FIN images utiles = 484')
    lire('veille-hasard/prise.log', 'FIN images utiles = 220')
    for i in numeros:
        controle_image(T / f'veille-album/{i:02}.png', (1920, 1080))
    for i, numero in enumerate(numeros, 1):
        origine = T / f'veille-album/{numero:02}.png'
        cible = O / f'Captures/{i:02}.png'
        shutil.copyfile(origine, cible)
        exiger(filecmp.cmp(origine, cible, shallow=False), cible.name)
    exiger(len(list((O / 'Captures').glob('*.png'))) == 10, 'dossier de captures')
    print('Dix PNG identiques aux rendus 1920 × 1080', numeros)


def film():
    lire('veille-film/prise.log', 'FIN images utiles = 1800')
    exiger(F.stat().st_mtime > (T / 'veille-film/prise.log').stat().st_mtime, 'date du montage')
    infos = json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-show_format', '-show_streams', '-of', 'json', str(F)]))
    flux = {s['codec_type']: s for s in infos['streams']}
    v, a = flux['video'], flux['audio']
    exiger(v['codec_name'] == 'h264' and a['codec_name'] == 'aac' and a['channels'] == 2, 'codecs')
    exiger(v['nb_frames'] == '1800' and (v['width'], v['height']) == (1600, 900), 'images du film')
    exiger(float(infos['format']['duration']) == 60 and abs(float(a['duration'])-60) < .05, '60 s')
    exiger(F.stat().st_size < 28_000_000, 'taille du film')
    subprocess.run(['ffmpeg', '-v', 'error', '-xerror', '-threads', '4', '-i', str(F), '-map', '0:v:0', '-map', '0:a:0', '-f', 'null', '-'], check=True)
    cible = O / 'Bois de Veille.mp4'
    shutil.copyfile(F, cible)
    exiger(filecmp.cmp(F, cible, shallow=False), 'copie du film')
    print('Film entièrement décodé, 60 s,', cible.stat().st_size, 'octets.')


if __name__ == '__main__':
    if sys.argv[1] == 'captures':
        captures(list(map(int, sys.argv[2:])))
    elif sys.argv[1] == 'film':
        film()
    elif sys.argv[1] == 'mesures':
        examens()
    else:
        raise SystemExit('Utiliser captures et dix numéros, film ou mesures.')
