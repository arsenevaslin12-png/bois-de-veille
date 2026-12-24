"""Publier localement les dernières mesures réussies et dix PNG bruts du moteur."""
from pathlib import Path
import hashlib
import re
import shutil
import struct

racine = Path(__file__).resolve().parents[2]
tests = racine / "work/tests"
journal = tests / "m5"
sortie = racine / "outputs"
mesures = sortie / "Mesures/Simulation"
captures = sortie / "Captures-Simulation"
statuts = dict(l.split() for l in (journal / "statut.txt").read_text(encoding="utf-8-sig").splitlines() if l.strip())
plans = {
    1: "Refuge des Meules", 2: "Cuisine", 3: "Dortoir", 4: "Tour de guet le matin",
    5: "Tour au crépuscule", 6: "Poste de garde", 8: "Comptoir de la station",
    9: "Chapelle", 10: "Galerie", 11: "Cabane du chasseur",
}
anciens = ["trajet","partie","gibier","chasse","nuit","vie","batiments","secte","ronde","instinct",
           "liaisons,acces,parois","approche","chutes","survie","ia_betes","ia_secte","ia_wendigo",
           "peche","insectes","mains","talkie"]
nouveaux = ["survie_longue","reprise","matins","histoires","fins","interieurs","prises"]
preuves = {}
def verifier(cle, fichier):
    texte = fichier.read_text(encoding="utf-8-sig").strip()
    if not texte or statuts.get(cle) != "0" or re.search(r"SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]", texte):
        raise SystemExit(f"Résultat absent ou à reprendre pour {cle}")
    # Ignorer les numéros de connexion éphémères et les chemins absolus.
    return "\n".join(l.rstrip() for l in texte.splitlines() if not l.startswith("Session ") and not re.search(r"[A-Za-z]:[\\/]",l))
for cle in anciens + nouveaux + ["fluidite","apparitions"]:
    preuves[cle] = verifier(cle, journal / (cle+".txt"))
for cle in ["controle","debout","foulee"]:
    preuves[cle] = verifier("physique-"+cle, tests / ("chutes-"+cle+".log"))
for cle in ["reseau", "voix", "micro", "reprise_lan"]:
    morceaux = []
    for qui in ["hote","invite"]:
        fichiers = [tests/"reseau-leger"/(qui+".txt")] if cle=="reseau" else [tests/(cle+"-"+qui+".log")]
        if cle=="reprise_lan":
            fichiers = [racine/"work/quotidien"/("lan-"+qui)/(phase+".log") for phase in ["ecrire","relire"]]
        for fichier in fichiers:
            morceaux.append(qui+" • "+fichier.stem+"\n"+verifier(cle,fichier))
    preuves[cle] = "\n\n".join(morceaux)
assert "fini true" in preuves["partie"]
assert preuves["fins"].count("OK  Fin jouée") == 9
assert "100 tirages, 0 inaccessibles" in preuves["histoires"]
assert "SURVIE_LONGUE OK" in preuves["survie_longue"]
assert "REPRISE SOLO OK" in preuves["reprise"]
assert "MATINS erreurs=0" in preuves["matins"]
assert "VIE BILAN 20/20" in preuves["vie"]
assert preuves["reprise_lan"].count("erreurs=0") == 4
assert "INTERIEURS OK" in preuves["prises"] and preuves["interieurs"].count("MESURE ") == 15
assert shutil.disk_usage(racine).free > 22_500_000_000
mesures.mkdir(parents=True,exist_ok=True)
captures.mkdir(parents=True,exist_ok=True)
empreintes = []
for numero, (plan, nom) in enumerate(plans.items(),1):
    image = journal / f"salle-{plan:02d}.png"
    data = image.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(1920,1080)
    cible = captures / f"{numero:02d}.png"
    shutil.copyfile(image,cible)
    sha = hashlib.sha256(data).hexdigest()
    assert hashlib.sha256(cible.read_bytes()).hexdigest()==sha
    empreintes.append(f"{sha}  {cible.name}  ·  plan {plan:02d}  ·  {nom}")
assert len(set(e.split()[0] for e in empreintes))==10
assert len(list(captures.glob("*.png")))==10

def publier(nom, contenu):
    (mesures / nom).write_text(contenu.strip()+"\n", encoding="utf-8",newline="\n")
def reunir(*cles):
    return "\n\n".join("=== "+cle+" ===\n"+preuves[cle] for cle in cles)
publier("Captures-SHA256.txt","\n".join(empreintes))
publier("Controles.txt",reunir(*anciens,"controle","debout","foulee"))
publier("Reseau.txt",reunir("reseau","reprise_lan","voix","micro"))
publier("Sejour.txt",reunir("survie_longue","reprise","matins"))
publier("Fluidite.txt",reunir("interieurs","fluidite","apparitions"))
publier("Prises.txt",preuves["prises"])
publier("../histoires-et-fins.log",reunir("histoires","fins"))
publier("../histoires-journal.md",(journal/"histoires-journal.md").read_text(encoding="utf-8-sig"))
for n in ["chutes","debout","foulee"]:
    fichier = tests/(n+".csv")
    if fichier.exists() and fichier.stat().st_mtime >= (journal/"ia_betes.txt").stat().st_mtime:
        shutil.copyfile(fichier,mesures/fichier.name)
print(len(preuves),"contrôles et groupes de contrôles, dix vues uniques en 1 920 × 1 080")
for nom,texte in preuves.items():
    print(nom,len(re.findall(r"^OK +",texte,re.M)),"lignes OK")
print("Place restante",shutil.disk_usage(racine).free)
