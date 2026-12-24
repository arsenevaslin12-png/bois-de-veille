# Choisit trois flancs raides et dégagés pour les entrées
import numpy as np,json
C='../../jeu/carte/'; H=np.fromfile(C+'sol.bin','<f4').reshape(841,841); A=np.fromfile(C+'arbres.bin','<f4').reshape(-1,6)[:,[0,2]]; c=json.load(open(C+'carte.json',encoding='utf8')); V=np.fromfile(C+'voie.bin','<f4').reshape(841,841,4)
import re; E=re.search(r'const PLAN := \{(.*?)\n\}',open('../../jeu/scripts/emprises.gd',encoding='utf8').read(),re.S)[1]; sites=[(float(m[0]),float(m[1]),float(m[2])) for m in re.findall(r'=\[(-?[\d.]+),(-?[\d.]+),[^,]+,([\d.]+)',E)]+[(s[0],s[1],c['rayons'][k]) for k,s in c['sites'].items()]
h=lambda x,z:H[np.clip((z*2+420).round().astype(int),0,840),np.clip((x*2+420).round().astype(int),0,840)]
rng=np.random.default_rng(1); X=rng.uniform(-175,175,(60000,2)); gx=(h(X[:,0]+2,X[:,1])-h(X[:,0]-2,X[:,1]))/4; gz=(h(X[:,0],X[:,1]+2)-h(X[:,0],X[:,1]-2))/4; p=np.hypot(gx,gz); d=-np.stack([gx,gz],1)/(p[:,None]+1e-6); av=X+d*5; pa=np.abs(h(av[:,0],av[:,1])-h(X[:,0]+d[:,0]*2.2,X[:,1]+d[:,1]*2.2))/2.8; ha=h(X[:,0]-d[:,0]*3,X[:,1]-d[:,1]*3)-h(X[:,0]+d[:,0]*1.5,X[:,1]+d[:,1]*1.5)
ok=(p>.42)&(p<1.0)&(pa<.42)&(ha>1.6)
for sx,sz,r in sites: ok&=np.hypot(X[:,0]-sx,X[:,1]-sz)>r+9
r_=c['ruisseau']; ok&=np.min([np.hypot(X[:,0]-q[0],X[:,1]-q[1]) for q in r_],0)>9
I=np.where(ok)[0]; dt=np.array([np.min(np.hypot(A[:,0]-x,A[:,1]-z)) for x,z in X[I]]); ds=np.array([np.min(np.hypot(A[:,0]-x,A[:,1]-z)) for x,z in av[I]]); m=(dt>1.6)&(ds>1.8); I=I[m]; print(len(I),'candidats')
v=V[(X[I,1]*2+420).round().astype(int),(X[I,0]*2+420).round().astype(int)]; print('voie',v[:4]); no=ha[I]-np.abs(v[:,1]-16)*.05; o=[]
for i in I[np.argsort(-no)]:
    if all(np.hypot(*(X[i]-X[j]))>85 for j in o): o.append(i)
    if len(o)==3: break
print(json.dumps([[round(float(X[i,0]),2),round(float(X[i,1]),2),round(float(np.arctan2(d[i,0],d[i,1])),3),round(float(ha[i]),2),round(float(p[i]),2)] for i in o]))
