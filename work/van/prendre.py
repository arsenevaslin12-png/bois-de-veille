import json,gzip,urllib.request as u,concurrent.futures as F
B='https://huggingface.co/datasets/allenai/objaverse/resolve/main/'
P=json.load(gzip.open('../../../sources/objaverse/object-paths.json.gz')); S={x['id']:x for x in json.load(open('../../../sources/objaverse/vans.json'))}
def un(q):
    i,n=q; d=u.urlopen(u.Request(B+P[i],headers={'User-Agent':'generic-client/1.0'}),timeout=150).read(); assert d[:4]==b'glTF'; open(f'bruts/{n}.glb','wb').write(d); x=S[i]; return n,len(d),x['n'],x['u'],x['l'],x['url'],x['d'][:160]
for r in F.ThreadPoolExecutor(5).map(un,[('5c0007c0c6ed4d298b8c80646efa09d2','carry'),('f69de1315bb049c8946d57f6006acd73','sprinter'),('8a651ad182414bb0a8b6c6d8d5bd7c01','ducato'),('e5c6f6ad01d146d5af2fd55b7c5b6845','m208'),('718f8f0185bb4ce1b34242796b19418c','vw')]): print(r)
