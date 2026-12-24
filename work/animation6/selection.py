from pathlib import Path
from shutil import copyfile
from PIL import Image
from hashlib import sha256
import re
d=Path("work/tests/cinema6/album")
o=Path("outputs/Captures-Animations")
o.mkdir(exist_ok=True)
selection=[
    ("01-chouette","Effraie"),("02-corneille","Grand-corbeau"),("03-mesange","Mesange"),
    ("04-ecureuil","Ecureuil"),("05-cerf","Cerf"),("07-renard","Renard"),
    ("09-lievre","Lievre"),("10-loup","Loup"),("11-trappeur","Trappeur"),
    ("12-guetteur","Guetteur"),("13-fenetre-110","Vitre"),("13-fenetre-158","Effraction")
]
vus=set()
for k,(nom,lib) in enumerate(selection,1):
    f=d/(nom+".png")
    with Image.open(f) as im:
        assert im.size==(1920,1080), (f,im.size)
        im.verify()
    empreinte=sha256(f.read_bytes()).hexdigest()
    assert empreinte not in vus
    vus.add(empreinte)
    sortie=o/f"{k:02d}-{lib}.png"
    copyfile(f,sortie)
    assert sortie.read_bytes()==f.read_bytes()
assert len(list(o.glob("*.png")))==12
planches=sorted(Path("outputs/Planches-Animations").glob("*.jpg"))
assert len(planches)==25
for p in planches:
    with Image.open(p) as im:
        assert im.size==(2512,1590)
        im.verify()
    cle=p.stem
    assert len(list(Path("work/tests/profils6").glob(cle+"-??.jpg")))==24
    assert Path("work/tests/profils6",cle.split("-")[0]+"-face.jpg").exists()
print("12 captures natives distinctes, 25 planches, 600 poses et 13 portraits frontaux contrôlés.")
