"""Vérifier et assembler les pièces du bilan à partir des essais locaux."""
from pathlib import Path
import csv, json, shutil, subprocess as sp, re, hashlib, sys
from PIL import Image
racine=Path(__file__).resolve().parents[1]
tests=racine/"work/tests"
sortie=racine/"outputs"
jeu=sortie/"Bois de Veille"
dossier=sortie/"Mesures/Vivants"
dossier.mkdir(parents=True,exist_ok=True)
def ecrire(n,s):
    (dossier/n).write_text(s,encoding="utf-8",newline="\n")
def lecture(n):
    s=(tests/n).read_text(encoding="utf-8-sig",errors="replace")
    erreur=re.search(r"SCRIPT ERROR|SHADER ERROR|ERROR: |ECHEC|ÉCHEC|RATÉ|coincé vers |blocages [1-9]",s)
    assert not erreur,(n,erreur.group())
    return s
def filtrer(n,motif):
    return "\n".join(l for l in lecture(n).splitlines() if re.search(motif,l) and len(l)<620 and ":/" not in l and ":\\" not in l)
def conserver(n,cible=None):
    shutil.copyfile(tests/n,dossier/(cible or Path(n).name))
t=[]
for essai in ["trajet","partie","gibier","nuit","batiments","ronde","secte","instinct","liaisons,acces,parois","survie","approche","chutes","vie","ia_betes","ia_secte","ia_wendigo","peche,insectes"]:
    n="m4/"+essai+".txt"
    lignes=lecture(n)
    assert "--- "+essai.split(",")[0] in lignes,essai
    if essai in ["ia_secte","ia_betes","peche,insectes"]:
        assert len(re.findall(r"^OK ",lignes,re.M))>={"ia_secte":39,"ia_betes":32,"peche,insectes":40}[essai]
    if essai=="ia_wendigo": assert "26/26" in lignes
    if essai=="vie": assert "20/20" in lignes
    if essai=="secte": assert "21/21" in lignes
    t.append(filtrer(n,r"^(--- |OK |SECTE |BILAN |VIE |IA_|JOURNEE |COUT |PECHE |INSECTES |sentier |fin de la nuit|fini |Approches |Poursuites |Pente |RONDE OK )"))
for n in ["chutes-controle.log","chutes-debout.log","chutes-foulee.log","habits-audit.log","vols_smoke.log","chasse.log"]:
    t.append(filtrer(n,"^(cerf |loup |biche |renard |sanglier |lievre |DEBOUT |BILAN |LIÈVRE |HABIT|VOLS |APPARITION )"))
for n in ["m4/ia_wendigo.csv","m4/journee_faune.csv","chutes.csv","debout.csv","foulee.csv"]: conserver(n)
with (dossier/"ia_wendigo.csv").open(encoding="utf-8-sig") as f:
    tirages=[l["tactique"] for l in csv.DictReader(f)]
assert len(tirages)==20 and len(set(tirages))==7 and all(a!=b for a,b in zip(tirages,tirages[1:]))
ecrire("controles.txt","Essais du 23 décembre 2026. Relevés par scénario, sans rendu sauf vie, chasse et vols.\nLes essais bâtiments et ronde sont exécutés séparément. Nuit inclut la mort du joueur laissé sans soins.\n\n"+"\n\n".join(t)+"\n")
m=filtrer("fluidite.log",r" images/s|^COUT ")
assert len(re.findall(r" images/s",m))==5 and all(float(f)>=60 for f in re.findall(r" ([0-9.]+) images/s",m))
conserver("contexte-gpu.txt")
ecrire("fluidite.txt","RTX 3050 • 1 600 × 900 • échelle 70 % • qualité moyenne • synchronisation verticale désactivée\nCoût CPU du groupe et de la boucle de décision, déplacements et animation inclus.\n\n"+m+"\n\nCadence par animal, lecture des pixels et écriture PNG mesurées à part.\n"+filtrer("vivants/mesure.log",r"^MESURE |^PHOTO |^PROTOCOLE")+"\n")
r=[]
for n in ["hote.txt","invite.txt","voix-hote.log","voix-invite.log"]:
    s=filtrer(n,r"^OK |^BILAN ")
    if n.startswith("voix"): assert "erreurs=0" in s
    else: assert "prise et stock" in s and "filet côté" in s
    r.append(n+"\n"+s)
for n in ["reseau-leger/hote.txt","reseau-leger/invite.txt"]:
    s=filtrer(n,r"^OK ")
    assert "remontée de la truite" in s and "filet côté" in s
    r.append(n+"\n"+s)
ecrire("reseau.txt","Deux processus sur le même PC. Premier passage avec rendu. Dernier passage sans rendu, avec contrôle du fil après ferrage. Les appels utilisent des sifflements fournis.\n\n"+"\n\n".join(r)+"\n")
print("Journaux valides. Contrôles réseau hors appels",sum(x.count("OK ") for x in r[:2]),sum(x.count("OK ") for x in r[-2:]))
if "journaux" in sys.argv: sys.exit()
assert (jeu/"CREDITS.md").read_bytes()==(sortie/"CREDITS.md").read_bytes()
assert "photo traces" in lecture("export/jeu.log")
l=filtrer("export/m4-godot.log",r"^(--- |OK |IA_SECTE |PECHE |INSECTES |SECTE )")
assert "PECHE OK" in l and "INSECTES OK" in l and "IA_SECTE fin" in l and "truite remontée" in l and "ballot du porteur" in l
l+="\n"+filtrer("export/secte-godot.log",r"^SECTE ")
assert "SECTE BILAN 21/21" in l
ecrire("export.txt","Exécutable de diffusion. Marche en 3D puis scénarios automatisés sans rendu.\n"+filtrer("export/jeu.log",r"^(--- |photo )")+"\n"+l+"\n")
captures=sortie/"Captures"
for k,i in enumerate([11,12,13,5,1,2,10,7,8,6],1):
    f=tests/"m4-album"/f"{i:02}.png"
    with Image.open(f) as im:
        assert im.size==(1920,1080)
        im.verify()
    shutil.copyfile(f,captures/f"{k:02}.png")
assert len(list(captures.glob("*.png")))==10
film=sortie/"Bois de Veille.mp4"
m=json.loads(sp.check_output(["ffprobe","-v","error","-show_entries","stream=codec_name,nb_frames,duration,width,height:format=duration,size","-of","json",str(film)]))
assert [s["codec_name"] for s in m["streams"]]==["h264","aac"] and int(m["streams"][0]["nb_frames"])==1440
assert all(abs(float(s["duration"])-60)<.01 for s in m["streams"]) and film.stat().st_size<28000000
sp.run(["ffmpeg","-v","error","-threads","3","-xerror","-i",str(film),"-f","null","-"],check=True)
ecrire("film.json",json.dumps(m,indent=2)+"\n")
def empreinte(f):
    with f.open("rb") as h:
        sha=hashlib.sha256()
        for bloc in iter(lambda:h.read(2097152),b""): sha.update(bloc)
        return sha.hexdigest()
fichiers=sorted(jeu.glob("*"))+sorted(captures.glob("*.png"))+[film]
assert all((jeu/("Bois de Veille."+ext)).stat().st_size>100_000_000 for ext in ["exe","pck"])
assert not list(jeu.glob("*.tmp"))
lignes=[empreinte(f)+"  "+f.relative_to(sortie).as_posix() for f in fichiers if f.is_file()]
assert len(set(l[:64] for l in lignes))==len(lignes)
ecrire("SHA256.txt","\n".join(lignes)+"\n")
print("Jeu en octets",sum(f.stat().st_size for f in jeu.glob("*") if f.is_file()),"film",film.stat().st_size,"10 images 1080p")
print("Libre en Gio",round(shutil.disk_usage(racine).free/2**30,2))
