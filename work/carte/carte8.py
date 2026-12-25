# Des bois différents les uns des autres. Les troncs gardent leur place et leur rang, seules l'essence et la taille changent.
import json,numpy as np
C='../jeu/carte/'; c=json.load(open(C+'carte.json',encoding='utf8')); T=np.fromfile('carte/avant8/arbres.bin','<f4').reshape(-1,6); n=c['narbres']; A=T[:n]; r=np.random.default_rng(8)
Z=[("Le bois mort",-62,-20,50),("La boulaie",72,98,46),("La jeune plantation",12,150,34),("L'alpage",42,-82,44),("La vieille futaie",-158,18,44)]
bruit=lambda x,z:4.5*np.sin(x*.21+z*.13)+3.5*np.sin(z*.27-x*.09)
for k,(nom,x,z,R) in enumerate(Z):
    d=np.hypot(A[:,0]-x,A[:,2]-z)+bruit(A[:,0],A[:,2]); m=d<R; q=r.random(n)
    if k==0:
        s=m&(q<.93); A[s,5]=8; A[s,3]=r.uniform(.9,2.1,s.sum())
    if k==1:
        s=m&(q<.86); A[s,5]=7; A[s,3]=r.uniform(.8,1.25,s.sum())
    if k==2:
        s=m&(q<.9); A[s,5]=r.choice([4,5,6],s.sum()); A[s,3]=r.uniform(.8,1.3,s.sum())
    if k==3: # presque plus rien : on voit loin
        s=m&(q<.90); A[s,0]=np.where(A[s,0]>0,208.5,-208.5); A[s,2]=r.uniform(-208,208,s.sum()); A[s,5]=5; A[s,3]=.6
    if k==4:
        s=m&(q<.55); A[s,5]=r.choice([1,3],s.sum()); A[s,3]=r.uniform(1.25,1.5,s.sum())
        s=m&(q>.80); A[s,5]=5; A[s,3]=.5
    print(nom,int(m.sum()),'arbres')
H=np.fromfile(C+'sol.bin','f4').reshape(841,841); i=np.abs(A[:,0])>208.4; A[i,1]=H[np.clip((A[i,2]*2+420).astype(int),0,840),np.clip((A[i,0]*2+420).astype(int),0,840)]
T[:n]=A; T.astype('<f4').tofile(C+'arbres.bin'); json.dump([[a,b,d,e] for a,b,d,e in Z],open(C+'zones.json','w',encoding='utf8'),ensure_ascii=False)
