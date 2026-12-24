# Le bas de l'encolure était accroché à la mâchoire et aux pattes : il s'étirait dès que la tête baissait.
# On rattache chaque morceau de peau à la vertèbre la plus proche, puis on lisse. Les longs poils plats sont retirés.
import numpy as np; from glb import Glb
s3=lambda x:(lambda u:u*u*(3-2*u))(np.clip(x,0,1))
def voisins(v,f):
    q=np.round(v/1e-4).astype(int); _,ix,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); f=inv[f]; E=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); E=np.unique(np.sort(E,1),axis=0); E=E[E[:,0]!=E[:,1]]; return inv,len(ix),np.concatenate([E,E[:,::-1]])
def renouer(e,chaine,masque,mince=0.,tours=14):
    g=Glb(f'avant/{e}.glb'); 
    for m in g.g['meshes']: m['primitives']=[p for p in m['primitives'] if g.g['materials'][p['material']]['name']!='Jarres-hiver']
    if chaine:
        p=g.prims()[0][2]; v=g.monde(p); f=g.arr(p['indices']).reshape(-1,3).astype(int); J=g.attr(p,'JOINTS_0'); Wa=g.attr(p,'WEIGHTS_0'); ech=255. if Wa.dtype==np.uint8 else 65535. if Wa.dtype==np.uint16 else 1.; n=len(g.nom); W=np.zeros((len(v),n)); np.add.at(W,(np.arange(len(v))[:,None],J.astype(int)),Wa.astype(float)/ech); W/=W.sum(1,keepdims=True)
        P=np.array([c[1] for c in chaine]); L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; q=v[:,[2,1]]; best=np.full(len(v),1e9); t=np.zeros(len(v)); C=np.zeros((len(v),2))
        for i in range(len(P)-1):
            u=P[i+1]-P[i]; k=((q-P[i])@u)/(u@u); k=np.clip(k,-.6 if i==0 else 0,1.6 if i==len(P)-2 else 1); d=np.hypot(*(q-P[i]-k[:,None]*u).T); b=d<best; best[b]=d[b]; t[b]=L[i]+k[b]*np.hypot(*u); C[b]=(P[i]+k[:,None]*u)[b]
        N=np.zeros_like(W); T=np.clip(t,L[0],L[-1])
        for i,(b,_) in enumerate(chaine): h=np.interp(T,L,np.eye(len(L))[i]); N[:,g.IX[b]]+=h
        m=masque(v,t,L)[:,None]; W=W*(1-m)+N*m; inv,nu,E=voisins(v,f); Wu=np.zeros((nu,n)); cp=np.bincount(inv,minlength=nu)[:,None]; np.add.at(Wu,inv,W); Wu/=cp; mu=np.zeros((nu,1)); np.maximum.at(mu,inv,np.clip(m*1.6+.0,0,1)); 
        for _ in range(3): a=np.zeros((nu,1)); np.maximum.at(a,E[:,0],mu[E[:,1]]*.85); mu=np.maximum(mu,a)
        dg=np.bincount(E[:,0],minlength=nu)[:,None]; so=np.zeros_like(Wu)
        for _ in range(tours): so[:]=0; np.add.at(so,E[:,0],Wu[E[:,1]]); Wu=Wu*(1-.6*mu)+so/np.maximum(dg,1)*.6*mu
        W=Wu[inv]; o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w/=w.sum(1,keepdims=True); J[:]=o.astype(J.dtype); Wa[:]=np.round(w*ech).astype(Wa.dtype) if ech>1 else w.astype(Wa.dtype)
        if mince: # la crinière remonte vers le cou, surtout dessous
            dessous=s3((best-.13)/.16)*m[:,0]*(q[:,1]<C[:,1]); q2=q-(q-C)*(mince*dessous)[:,None]; v2=v.copy(); v2[:,2],v2[:,1]=q2[:,0],q2[:,1]; g.attr(p,'POSITION')[:]=g.local(v2).astype('f4')
        print(e,'peau rattachée',int((m>.5).sum()))
    g.ecrire(f'../../jeu/modeles/{e}.glb')
def cou_cerf(v,t,L): # sous la ligne de la mâchoire, devant le garrot
    y,z=v[:,1],v[:,2]; bas=s3((1.375+(z-.68)*.30-y)/.07); return bas*s3((.82-z)/.10)*s3((t+.10)/.14)*s3((z-.16)/.16)*(y>.86)*s3((y-.86)/.10)
def cou_loup(v,t,L):
    y,z=v[:,1],v[:,2]; bas=np.maximum(s3((.735+(z-.55)*.35-y)/.05),s3((.47-z)/.08)); return bas*s3((.585-z)/.06)*s3((t+.06)/.12)*s3((z-.12)/.12)*s3((y-.50)/.09)
CERF=[('neck_01',(.24,1.15)),('neck_02',(.42,1.22)),('neck1',(.55,1.35)),('neck2',(.65,1.50))]
renouer('cerf',CERF,cou_cerf,.26); renouer('biche',CERF,cou_cerf,.10)
renouer('loup',[('neck_01',(.25,.72)),('neck1',(.38,.78)),('neck2',(.50,.86))],cou_loup,.10)
for e in('renard','sanglier','lievre'): renouer(e,None,None)
