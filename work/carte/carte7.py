# Relief à skier : congères en tremplin et champs de bosses, loin des troncs, des voies et des maisons.
import numpy as np,json
from scipy.ndimage import distance_transform_edt,gaussian_filter,map_coordinates
N=841; C='../../jeu/carte/'; H=np.fromfile('avant7/sol.bin','f4').reshape(N,N).copy(); G=np.fromfile('avant7/pente.bin','f4').reshape(N,N,2); V=np.fromfile(C+'voie.bin','f4').reshape(N,N,4); A=np.fromfile(C+'arbres.bin','f4').reshape(-1,6); c=json.load(open(C+'carte.json'))
gx=np.gradient(H,.5,axis=1); gz=np.gradient(H,.5,axis=0); r=np.polyfit(gx[50:-50,50:-50].ravel()[::97],G[50:-50,50:-50,0].ravel()[::97],1); print('échelle pente.bin',r)

ix=lambda x:np.clip(np.round((np.asarray(x)+210)*2).astype(int),0,N-1); X,Z=np.meshgrid(np.arange(N)*.5-210,np.arange(N)*.5-210)
tr=np.ones((N,N),bool); a=A[A[:,3]>.32]; tr[ix(a[:,2]),ix(a[:,0])]=False; tr[np.fromfile('../tests/obstacles.bin','u1').reshape(N,N)>0]=False; dt=distance_transform_edt(tr)*.5
s=np.hypot(gaussian_filter(gx,2),gaussian_filter(gz,2)); S=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
pl=np.ones((N,N)); PL=dict(tour=(-130,-22,10),poste=(-134,145,9),station=(57,143,11),chapelle=(-77,45,8),galerie=(-28,8,8),cabane=(-113,-5,7),latrines=(-132,68,4),hangar=(43,83,7),relais=(-148,-25,7),repaire=(-67,-13,7),source=(-119,45,5),lac=(95,103,8))
for k,v in c['sites'].items(): PL['s_'+k]=(v[0],v[1],c['rayons'].get(k,8))
for x,z,R in PL.values(): pl*=S(R+1.5,R+5.,np.hypot(X-x,Z-z))
voies=S(2.6,4.5,np.abs(V[...,0]))*S(1.4,2.6,np.abs(V[...,1]))*S(2.,3.5,np.abs(V[...,2])); bord=S(204,196,np.maximum(abs(X),abs(Z))); LIBRE=pl*voies*bord; print('libre',LIBRE.mean().round(3),'arbres loin de 2 m',(dt>2).mean().round(3))
rng=np.random.default_rng(12); n1=gaussian_filter(rng.normal(size=(N,N)),3.4); n1/=n1.std(); n2=gaussian_filter(rng.normal(size=(N,N)),6.5); n2/=n2.std()
b=(.105*n1+.16*n2*S(1.6,3.0,dt))*LIBRE*S(.9,2.1,dt)*S(.10,.22,s)*S(.95,.70,s); D=b.copy()
ch=lambda F,x,z:(lambda q:q if np.ndim(x) else float(q[0]))(map_coordinates(F,[np.atleast_1d((np.asarray(z)+210)*2.),np.atleast_1d((np.asarray(x)+210)*2.)],order=1,mode='nearest'))
dx,dz=gaussian_filter(gx,4),gaussian_filter(gz,4); cand=[]
for z in np.arange(-190,191,2.):
    for x in np.arange(-190,191,2.):
        p=np.array([ch(dx,x,z),ch(dz,x,z)]); m=np.hypot(*p)
        if not .17<m<.62: continue
        d=-p/m; u=np.arange(-6.5,15,1.); lat=np.array([-d[1],d[0]]); ok=1e9; li=1.
        for w in(-.8,0,.8): qx,qz=x+d[0]*u+lat[0]*w,z+d[1]*u+lat[1]*w; ok=min(ok,ch(dt,qx,qz).min()); li=min(li,ch(LIBRE,qx,qz).min())
        if ok<.8 or li<.35: continue
        h=ch(H,x+d[0]*u,z+d[1]*u); chute=h[0]-h[-1]
        if np.abs(np.diff(h,2)).max()>.7 or chute<3: continue
        cand.append((min(ok,2.)+chute*.10,x,z,d,m))
cand.sort(key=lambda q:-q[0]); T=[]
for q in cand:
    if all(np.hypot(q[1]-t[1],q[2]-t[2])>12 for t in T): T.append(q)
    if len(T)>=46: break
for k,(_,x,z,d,m) in enumerate(T):
    U=(X-x)*d[0]+(Z-z)*d[1]; W=-(X-x)*d[1]+(Z-z)*d[0]; hk=rng.uniform(.95,1.65); lg=rng.uniform(6.5,8.5); la=rng.uniform(1.5,2.3)
    p=np.where(U<0,np.clip((U+lg)/lg,0,1)**2.0,1-S(0,1.7,U)); D=np.maximum(D*(1-S(-lg,-lg+2,U)*S(3,1,U)*S(la+1.3,la,abs(W))),p*hk*S(la+1.3,la,abs(W))*S(.8,1.7,dt)) if True else D
    D-= .22*np.exp(-((U-3.)**2)/2.4)*S(la+1.,la,abs(W))*S(1.,2.,dt)
H2=(H+D).astype('f4'); print('tremplins',len(T),'delta',D.min().round(2),D.max().round(2),'moyen',np.abs(D).mean().round(3)); gx2=(np.gradient(H2,.5,axis=1)-gx)*r[0]; gz2=(np.gradient(H2,.5,axis=0)-gz)*r[0]
G2=G.copy(); G2[...,0]+=gx2; G2[...,1]+=gz2; bl=lambda g:(np.hypot(g[...,0],g[...,1])>1.01).mean(); print('interdit avant/après',bl(G).round(4),bl(G2).round(4))
H2.tofile(C+'sol.bin'); G2.astype('f4').tofile(C+'pente.bin'); json.dump([[float(x),float(z),float(np.arctan2(d[0],d[1])),float(m)] for _,x,z,d,m in T],open(C+'tremplins.json','w'))
