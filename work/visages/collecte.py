"""Récupération CC0, sans installation de MakeHuman, à partir de la racine."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
import requests

base=Path(__file__).resolve().parent
sources=json.loads((base/"sources.json").read_text(encoding="utf-8"))

def recuperer(fiche):
    dest=base/fiche["nom"]
    if dest.exists():
        data=dest.read_bytes()
    else:
        rep=requests.get(fiche["url"],timeout=120)
        rep.raise_for_status()
        data=rep.content
    if sha256(data).hexdigest()!=fiche["sha256"]:
        raise ValueError(f"{dest.name} diffère de la version CC0 attendue")
    if not dest.exists():dest.write_bytes(data)
    print(dest.name,len(data),"OK")

if __name__=="__main__":
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(recuperer,sources))
