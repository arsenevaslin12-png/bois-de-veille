from pathlib import Path
import requests,gzip,json
WD=Path(__file__).resolve().parents[1]
def charger(uid,nom):
    base='https://huggingface.co/datasets/allenai/objaverse/resolve/main/'
    ref=json.loads(gzip.decompress(requests.get(base+'object-paths.json.gz',timeout=50).content))[uid]
    r=requests.get(base+'metadata/'+ref.split('/')[1]+'.json.gz',timeout=40)
    r.raise_for_status()
    d=json.loads(gzip.decompress(r.content))[uid]
    print(d['name'],d['user']['username'],d['license'],flush=True)
    assert d['license'] in ['cc0','by']
    r=requests.get(base+ref,timeout=80);r.raise_for_status()
    assert r.content[:4]==b'glTF'
    (WD/'tests'/'faune6'/(nom+'.glb')).write_bytes(r.content)
    print(nom,len(r.content),flush=True)
if __name__=='__main__':
    charger('b2737ba987794081bfb9cebc6aa6b55e','mulot')
