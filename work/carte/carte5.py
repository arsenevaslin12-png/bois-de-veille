import numpy as np, cv2, heapq, json, base64
def gaussian_filter1d(v,s,mode=None):
    r=int(4*s); k=np.exp(-.5*(np.arange(-r,r+1)/s)**2); k/=k.sum(); return np.convolve(np.pad(np.asarray(v,float),r,mode='edge'),k,'valid')
def maximum_filter(a,size): return cv2.dilate(a,np.ones((size,size),'u1'))
L='C:/Users/maxva/Projets/Agents-IA/Codex/Courchevel-3D-2026-12-21/work/aero/lidar/'
T=420; N=T*2; n,i,j='0984-6487',640,0; z=np.load(L+n+'.npz'); K=.62   # relief réel, pente ramenée à 62 % pour rester praticable à pied
G=z['ground'][i:i+N,j:j+N].astype('f8')[::-1]; H=np.nan_to_num(z['canopy'][i:i+N,j:j+N]).astype('f4')[::-1]   # ligne 0 = nord = z négatif
GMIN=float(G.min()); G=(G-G.min())*K; g=cv2.resize(cv2.GaussianBlur(G,(0,0),1.1),(T+1,T+1),interpolation=cv2.INTER_AREA); rng=np.random.default_rng(3)
P=lambda x,zz:(int(round(zz+T/2)),int(round(x+T/2)))   # (ligne, colonne)
gy,gx=np.gradient(cv2.GaussianBlur(g,(0,0),3)); pente=np.hypot(gx,gy); plat=cv2.GaussianBlur(pente,(0,0),7)
def plate(x,zz,r=26):
    a,b=P(x,zz); s=plat[a-r:a+r,b-r:b+r]; k=np.unravel_index(s.argmin(),s.shape); return [float(b-r+k[1]-T/2),float(a-r+k[0]-T/2)]
S=dict(gare=plate(-20,150),meules=plate(-95,70),scierie=plate(70,55),col=plate(-10,-70),abandon=plate(105,-60),feux=plate(-105,-55,34)); R=dict(gare=12,meules=14,scierie=11,col=9,abandon=9,feux=11)
def aplanir(c,r,m):
    global g
    yy,xx=np.mgrid[:T+1,:T+1]; a,b=P(*c); d=np.hypot(xx-b,yy-a); h=float(np.median(g[d<r*.7])); w=np.clip((d-r)/m,0,1); w=w*w*(3-2*w); g=h+(g-h)*w; return h
# ---------- Ruisseau : écoulement réel sur le relief (cuvettes comblées, puis pente la plus forte)
f=cv2.GaussianBlur(g,(0,0),2.2); F=[(f[a,b],a,b) for a in range(T+1) for b in(0,T)]+[(f[a,b],a,b) for b in range(1,T) for a in(0,T)]; vu=np.zeros((T+1,T+1),bool); av=-np.ones((T+1,T+1,2),int); ordre=[]
for _,a,b in F: vu[a,b]=True
heapq.heapify(F)
while F:
    h,a,b=heapq.heappop(F); ordre.append((a,b))
    for da in(-1,0,1):
        for db in(-1,0,1):
            c,d=a+da,b+db
            if (da or db) and 0<=c<=T and 0<=d<=T and not vu[c,d]: vu[c,d]=True; av[c,d]=(a,b); heapq.heappush(F,(max(f[c,d],h+1e-4),c,d))
acc=np.ones((T+1,T+1))
for a,b in ordre[::-1]:
    c,d=av[a,b]
    if c>=0: acc[c,d]+=acc[a,b]
amont={}
for a,b in ordre:
    c,d=av[a,b]
    if c>=0: amont.setdefault((c,d),[]).append((a,b))
def remonter(q):
    l=[q]
    while l[-1] in amont:
        n=max(amont[l[-1]],key=lambda z:acc[z]); 
        if acc[n]<700: break
        l.append(n)
    return l
bords=sorted([(a,b) for a in range(T+1) for b in range(T+1) if av[a,b][0]<0],key=lambda z:-acc[z]); cand=[]
for q in bords[:60]:
    if any(np.hypot(q[0]-c[0][0],q[1]-c[0][1])<25 for c in cand): continue
    cand.append(remonter(q))
print('ruisseaux',[(len(c),int(acc[c[0]]),(c[0][1]-210,c[0][0]-210),(c[-1][1]-210,c[-1][0]-210)) for c in cand[:8]])
RU=max(cand,key=len)[::-1]; ru=np.array([[b-T/2,a-T/2] for a,b in RU],float); s_=np.r_[0,np.cumsum(np.hypot(*np.diff(ru,axis=0).T))]; tt=np.arange(0,s_[-1],1.); ru=np.stack([np.interp(tt,s_,ru[:,k]) for k in(0,1)],1); ru=np.stack([gaussian_filter1d(ru[:,k],3.2) for k in(0,1)],1)
ru+=np.stack([np.sin(tt/7.3)*.9,np.cos(tt/9.1)*.9],1)
S['camp']=None
# clairière du campement : le replat le plus proche du ruisseau, loin des maisons
best=None
for i in range(20,len(ru)-20,3):
    for s in(-1,1):
        dx,dz=ru[i+3]-ru[i-3]; l=np.hypot(dx,dz); x,zz=ru[i]+np.array([-dz,dx])/l*s*13; a,b=P(x,zz)
        if not(30<a<T-30 and 30<b<T-30) or any(v and np.hypot(x-v[0],zz-v[1])<48 for v in S.values()): continue
        c=plat[a-6:a+7,b-6:b+7].mean()+.0009*np.hypot(x-S['meules'][0],zz-S['meules'][1])
        if best is None or c<best[0]: best=(c,x,zz)
S['camp']=[float(best[1]),float(best[2])]; R['camp']=9
for k,c in S.items(): aplanir(c,R[k],16)
def chemin(a,b,raide,pas=2):
    q=cv2.GaussianBlur(g,(0,0),2)[::pas,::pas]; A=tuple(v//pas for v in P(*a)); B=tuple(v//pas for v in P(*b)); D={A:0}; O={}; F=[(0,A)]; V=[(di,dj) for di in range(-3,4) for dj in range(-3,4) if (di or dj) and np.gcd(di,dj)==1]
    while F:
        c,u=heapq.heappop(F)
        if u==B: break
        if c>D[u]+1e-6+0: 
            if c-0>D[u]+pas*np.hypot(u[0]-B[0],u[1]-B[1])+1e-3: continue
        for di,dj in V:
            v=(u[0]+di,u[1]+dj)
            if not(4<v[0]<q.shape[0]-5 and 4<v[1]<q.shape[1]-5): continue
            l=pas*np.hypot(di,dj); p=abs(q[v]-q[u])/l; cc=D[u]+l*(1+(p/raide)**4)
            if cc<D.get(v,1e18): D[v]=cc; O[v]=u; heapq.heappush(F,(cc+pas*np.hypot(v[0]-B[0],v[1]-B[1]),v))
    l=[B]
    while l[-1]!=A: l.append(O[l[-1]])
    p=np.array(l[::-1],float)*pas; p=np.stack([p[:,1]-T/2,p[:,0]-T/2],1); s=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; t=np.arange(0,s[-1],1.5); p=np.stack([np.interp(t,s,p[:,k]) for k in (0,1)],1); return np.c_[gaussian_filter1d(p[:,0],7,mode='nearest'),gaussian_filter1d(p[:,1],7,mode='nearest')]
bord=[[-T/2+8,150.],[T/2-8,-150.]]
routes=[('route',np.vstack([chemin(bord[0],S['gare'],.11)[:-1],chemin(S['gare'],S['scierie'],.11)[:-1],chemin(S['scierie'],S['abandon'],.11)])),('sentier',chemin(S['gare'],S['meules'],.2)),('sentier',chemin(S['meules'],S['col'],.2)),('sentier',chemin(S['scierie'],S['col'],.2)),('sentier',chemin(S['meules'],S['feux'],.24)),('sentier',chemin(S['meules'],S['camp'],.2)),('sentier',chemin(S['camp'],S['col'],.2))]
# Terrassement : la plateforme suit le profil lissé, talus de part et d'autre.
yy,xx=np.mgrid[:T+1,:T+1]; dr=np.full((T+1,T+1),1e3); ds=dr.copy()
for typ,p in routes:
    q=np.stack([p[:,1]+T/2,p[:,0]+T/2],1); h=np.array([g[int(np.clip(a,0,T)),int(np.clip(b,0,T))] for a,b in q]); h=gaussian_filter1d(h,7 if typ=='route' else 3,mode='nearest'); dm=np.full((T+1,T+1),1e3); hm=g.copy()
    for (a,b),hh in zip(q,h):
        s=(slice(max(0,int(a)-13),int(a)+14),slice(max(0,int(b)-13),int(b)+14)); d=np.hypot(yy[s]-a,xx[s]-b); m=d<dm[s]; dm[s]=np.where(m,d,dm[s]); hm[s]=np.where(m,hh,hm[s])
    l,t=(3.1,6.5) if typ=='route' else (.9,2.6); w=np.clip((dm-l)/t,0,1); w=w*w*(3-2*w); g=hm*(1-w)+g*w
    if typ=='route': dr=np.minimum(dr,dm)
    else: ds=np.minimum(ds,dm)
for k,c in S.items(): aplanir(c,R[k]+(-3 if k in('gare','feux') else 1.5),7)
# Lit creusé, sauf sous la route (buse) ; le niveau ne remonte jamais.
hr=np.array([cv2.GaussianBlur(g,(0,0),1.2)[P(*q)] for q in ru]); hr=np.minimum.accumulate(gaussian_filter1d(hr,2.5)-.62); la=1.0+.35*np.sin(tt/11)+.3*np.linspace(0,1,len(ru)); dru=np.full((T+1,T+1),1e3); eau=np.zeros((T+1,T+1)); lar=np.ones((T+1,T+1))
for (x,zz),h,w in zip(ru,hr,la):
    a,b=zz+T/2,x+T/2; s=(slice(max(0,int(a)-9),int(a)+10),slice(max(0,int(b)-9),int(b)+10)); d=np.hypot(yy[s]-a,xx[s]-b); m=d<dru[s]; dru[s]=np.where(m,d,dru[s]); eau[s]=np.where(m,h,eau[s]); lar[s]=np.where(m,w,lar[s])
fond=eau-.28; w=np.clip((dru-lar)/(1.5+np.clip(g-eau,0,3)*.8),0,1); w=w*w*(3-2*w); c=np.clip((dr-3.4)/1.6,0,1); g=g*(1-c)+(np.minimum(g,fond*(1-w)+g*w))*c
ponts=[]
for typ,p in routes:
    if typ=='route': continue
    for i in range(3,len(p)-3):
        d=np.hypot(ru[:,0]-p[i][0],ru[:,1]-p[i][1]); j=int(d.argmin())
        if d[j]<.9 and all(np.hypot(p[i][0]-q[0],p[i][1]-q[1])>9 for q in ponts): t_=p[i+3]-p[i-3]; a=float(np.arctan2(t_[0],t_[1])); u=np.array([np.sin(a),np.cos(a)]); y=max(g[P(*(p[i]+u*2.7))],g[P(*(p[i]-u*2.7))]); ponts.append([float(p[i][0]),float(p[i][1]),a,float(y)])
print('ruisseau',len(ru),'m, chute',round(hr[0]-hr[-1],1),'ponts',len(ponts),'camp',S['camp'])
# Arbres : sommets de la canopée relevée, plus un regain dans les couloirs trop nus.
C=cv2.GaussianBlur(H,(0,0),1.3); m=(C==maximum_filter(C,size=7))&(C>3.2); a,b=np.nonzero(m); A=[(bb/2-T/2,aa/2-T/2,float(H[max(0,aa-1):aa+2,max(0,bb-1):bb+2].max())) for aa,bb in zip(a,b)]; reels=len(A)
occ=np.zeros((T+1,T+1),bool)
for x,zz,_ in A: occ[P(x,zz)]=True
for _ in range(160000):
    x,zz=rng.uniform(-T/2+1,T/2-1,2); f=np.sin(x/23+1)*np.cos(zz/19)+np.sin((x+zz)/37); r,c=P(x,zz); e=2 if f>.1 else 3
    if f<-1.25 or occ[max(0,r-e):r+e+1,max(0,c-e):c+e+1].any(): continue
    occ[r,c]=True; A.append((x,zz,float(rng.choice([rng.uniform(1.6,6.5),rng.uniform(11,25)],p=[.36,.64]))))
def libre(x,zz,h):
    r,c=P(x,zz); return dr[r,c]>4.6+h*.05 and ds[r,c]>1.7 and dru[r,c]>lar[r,c]+1.1 and all(np.hypot(x-s[0],zz-s[1])>R[k]+1.5 for k,s in S.items())
A=[t for t in A if libre(*t)]; print('arbres relevés',reels,'gardés + regain',len(A),'dénivelé',round(np.ptp(g),1),'sites',{k:[round(v) for v in c]+[round(float(g[P(*c)]),1)] for k,c in S.items()}); print('route',round(len(routes[0][1])*1.5),'m',[round(len(p)*1.5) for _,p in routes[1:]])

# ---------- Le sol d'une vraie forêt n'est jamais lisse : bosses, creux, ressauts rocheux, buttes au pied des arbres
def bruit_(l,s):
    r=np.random.default_rng(s); n=int(T/l)+4; q=cv2.resize(r.normal(0,1,(n,n)).astype('f4'),None,fx=l,fy=l,interpolation=cv2.INTER_CUBIC); o=int(r.integers(0,int(l)+1)); return q[o:o+T+1,o:o+T+1]
calme=np.clip((dr-3.6)/3.5,0,1)*np.clip((ds-1.0)/1.6,0,1)*np.clip((dru-lar-.2)/1.4,0,1)
for k,c in S.items(): a,b=P(*c); calme*=np.clip((np.hypot(xx-b,yy-a)-R[k]+1.5)/5,0,1)
bo=bruit_(15,1)*.42+bruit_(8,2)*.24+bruit_(4.2,3)*.115+bruit_(2.3,4)*.05
cr=1-np.abs(bruit_(21,5)); cr=np.clip(cr-.55,0,1)*1.25*np.clip(bruit_(40,6)+.3,0,1)   # échines rocheuses
bu=np.zeros((T+1,T+1),'f4')
for x,zz,h in A: a,b=P(x,zz); bu[a,b]+=min(.95,.10+h*.045)
bu=np.minimum(cv2.GaussianBlur(bu,(0,0),1.0)*4.2,.42)
g=g+(bo+cr*.9)*calme+bu*np.clip(calme+.15,0,1); print('bosses',round(float(np.std((bo+cr*.9)*calme)),2),'m')
# ---------- Export pour Godot
import os
J='C:/Users/maxva/Projets/Agents-IA/Codex/Bois-de-Veille-Godot-2026-12-22/jeu/carte/'; os.makedirs(J,exist_ok=True); AE='C:/Users/maxva/Projets/Agents-IA/Codex/Courchevel-3D-2026-12-21/work/aero/'
g.astype('<f4').tofile(J+'sol.bin'); gz_,gx_=np.gradient(g); np.stack([gx_,gz_],-1).astype('<f4').tofile(J+'pente.bin')
sg=np.full((T+1,T+1),99.); 
for typ,p in routes[:1]:
    for a_,b_ in zip(p[:-1],p[1:]):
        v=b_-a_; l=np.hypot(*v) or 1; y0,x0=int((a_[1]+b_[1])/2+T/2),int((a_[0]+b_[0])/2+T/2); s=(slice(max(0,y0-10),y0+11),slice(max(0,x0-10),x0+11)); dx,dz=xx[s]-T/2-a_[0],yy[s]-T/2-a_[1]; u=np.clip((dx*v[0]+dz*v[1])/l/l,0,1); d=np.hypot(dx-v[0]*u,dz-v[1]*u); q=np.where(dx*v[1]-dz*v[0]<0,-1,1); m=d<np.abs(sg[s]); sg[s]=np.where(m,d*q,sg[s])
SP=['epicea_a','epicea_b','epicea_c','epicea_d','jeune_a','jeune_b','jeune_c','bouleau','chandelle']; HS=[19,23,15,21,5.4,3.1,8.5,14,7]
def espece(h):
    u=rng.random()
    if h<4: return 5
    if h<7: return 4
    if h<10: return 6
    return 7 if u<.045 else 8 if u<.065 else int(rng.choice([0,1,2,3],p=[.3,.25,.25,.2]))
lignes=[]
for x,zz,h in A: k=espece(h); lignes.append((x,float(cv2.remap(g.astype('f4'),np.array([[x+T/2]],'f4'),np.array([[zz+T/2]],'f4'),1)[0,0]),zz,h/HS[k] if k!=8 else rng.uniform(.6,1.2),rng.uniform(0,6.28),k))
print('forêt',len(lignes))
cov=np.zeros((T+1,T+1),'f4')
for x,_,zz,s,_,k in lignes: a,b=P(x,zz); cov[a,b]+=min(3.,HS[k]*s*.16)
cov=np.clip(cv2.GaussianBlur(cov,(0,0),2.6)*7.5,0,1); np.stack([sg,ds,dru-lar,cov],-1).astype('<f4').tofile(J+'voie.bin')
# ---------- Montagnes autour : relief IGN réel
CX,CY=74.779,482.241; mo=np.load(AE+'lidar/mosaic.npz'); lo=np.load(AE+'sol/lointain_regulier.npz')
def alt(x,zz):
    X,Y=CX+x,CY-zz; b=cv2.remap(np.nan_to_num(lo['z']).astype('f4'),((X+18000)/20).astype('f4'),((Y+18000)/20).astype('f4'),1); i=((X+1135.2212)/.5).astype('f4'); j=((Y+1047.7594)/.5).astype('f4'); a=cv2.remap(np.nan_to_num(mo['ground']).astype('f4'),i,j,1,borderMode=cv2.BORDER_REPLICATE); m=(i>4)&(j>4)&(i<3995)&(j<3995)&(a>100); return np.where(m,a,b)
def haut(x,zz):
    r=np.maximum(np.abs(x),np.abs(zz)); k=K+(1.-K)*np.clip((r-260)/1800,0,1)**.8; b=np.clip((r-T/2)/60,0,1); b=b*b*(3-2*b); u=np.clip(x+T/2,0,T).astype('f4'); v=np.clip(zz+T/2,0,T).astype('f4'); bord_=cv2.remap(g.astype('f4'),u,v,1); return bord_*(1-b)+((alt(x,zz)-GMIN)*k)*b
nb=105; per=np.concatenate([np.stack([np.linspace(-1,1,nb)[:-1],-np.ones(nb-1)],1),np.stack([np.ones(nb-1),np.linspace(-1,1,nb)[:-1]],1),np.stack([np.linspace(1,-1,nb)[:-1],np.ones(nb-1)],1),np.stack([-np.ones(nb-1),np.linspace(1,-1,nb)[:-1]],1)]); ray=np.r_[T/2-1.,T/2*1.0,T/2*1.025**np.arange(1,30),(T/2*1.025**29)*1.075**np.arange(1,46)]; X=(per[None,:,0]*ray[:,None]).astype('f4'); Z=(per[None,:,1]*ray[:,None]).astype('f4'); Y=haut(X,Z); Y[0]-=.6
tr=np.load(AE+'lidar/trees_dense.npy'); tx,tz=tr[:,0]-CX,CY-tr[:,1]; rr=np.maximum(np.abs(tx),np.abs(tz)); q=(rr>T/2+1)&(rr<T/2+330); tx,tz,th=tx[q],tz[q],tr[q,3]*.8; ty=haut(tx.astype('f4')[None],tz.astype('f4')[None])[0]; loin=[]
for x,y,zz,h in zip(tx,ty,tz,th): k=espece(max(h,5)); loin.append((x,y,zz,max(h,5)/HS[k] if k!=8 else 1,rng.uniform(0,6.28),k))
print('arbres au-delà',len(loin),'anneaux',X.shape,'rayon',ray[-1],'hauteur max',Y.max())
np.array(lignes+loin,'<f4').tofile(J+'arbres.bin')
ca=np.load(AE+'lidar/trees_dense.npy'); den=np.zeros((512,512),'f4'); u=((ca[:,0]-CX+2048)/8).astype(int); v=((CY-ca[:,1]+2048)/8).astype(int); q=(u>=0)&(v>=0)&(u<512)&(v<512); np.add.at(den,(v[q],u[q]),1); den=np.clip(cv2.GaussianBlur(den,(0,0),1.2)*.55,0,1); bo=cv2.remap(den,((X+2048)/8).astype('f4'),((Z+2048)/8).astype('f4'),1); al=Y/K+GMIN; r_=np.maximum(np.abs(X),np.abs(Z)); pt=np.where((r_>850)&(alt(X,Z)<2050),np.clip(np.sin(X/310)*np.cos(Z/270)+.75,0,1),bo)
np.stack([X,Y,Z,pt],-1).astype('<f4').tofile(J+'loin.bin')
json.dump(dict(t=T,especes=SP,hauteurs=HS,narbres=len(lignes),ntotal=len(lignes)+len(loin),anneaux=list(X.shape),sites=S,rayons=R,routes=[[t_,np.round(p,2).tolist()] for t_,p in routes],ruisseau=[[round(float(v),3) for v in(x,z_,h,w)] for (x,z_),h,w in zip(ru,hr,la)],ponts=ponts),open(J+'carte.json','w'))
