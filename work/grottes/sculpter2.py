# Le réseau souterrain : cinq lieux, des passages très différents, trois sorties. Écrit carte/grotte.bin et carte/grotte.json
import numpy as np,json,struct,sys; from scipy.spatial import cKDTree; from skimage import measure; from scipy.ndimage import gaussian_filter,zoom,map_coordinates
P=.15; X,Z,Y0,Y1=73.,60.,-3.4,13.2; nx,nz,ny=int(X/P),int(Z/P),int((Y1-Y0)/P); rng=np.random.default_rng(12); xs=np.arange(nx)*P; zs=np.arange(nz)*P; ys=np.arange(ny)*P+Y0; print('grille',nx,ny,nz,round(nx*ny*nz/1e6),'M')
SALLES={'glace':(9.5,10.5,5.0,5.2,6.4,4.6),'lac':(31.,26.,0.,11.5,8.8,7.4),'cathedrale':(24.,48.,2.,7.8,6.8,9.2),'taniere':(57.,14.,1.,6.6,5.0,3.3)}
CHEMINS={ # points (x, z, sol), demi-largeur, hauteur
 'entree_glace':([(2.6,3.2,6.4),(4.6,5.4,5.9),(8,9,5.)],1.15,2.3),'descente':([(12,13.5,4.8),(15.5,17.5,3.9),(19,18.2,2.5),(22,20.5,1.1),(26,24,.1)],1.35,2.7),'corridor':([(30,31,0.),(32.6,36.5,.7),(30.6,41.,1.4),(26,45,1.9)],1.25,2.5),
 'boyau':([(40,24.5,.1),(43.6,21.2,.45),(46.4,22.4,.6),(49,19.6,.8),(52.6,16.5,1.)],.86,1.30),'galerie_basse':([(30,49,2.),(35.5,52,2.35),(41,50.2,2.7),(45.5,45.6,2.95),(48,44,3.)],1.15,2.2),'mine':([(48,44,3.),(66.4,44,3.3)],1.42,2.45),'sortie_mine':([(66.4,44,3.3),(70,44,3.6)],1.3,2.3),
 'crevasse':([(54.5,42.6,3.),(56.2,36,2.5),(53.4,29.5,2.),(55.6,23,1.5),(57,18,1.05)],.74,5.2),'entree_cathedrale':([(8.6,56.4,4.6),(13,54.6,3.9),(18,51,2.5)],1.05,1.95)}
gx,gz=np.meshgrid(xs,zs,indexing='ij'); num=np.zeros_like(gx); den=np.zeros_like(gx); sol=np.zeros_like(gx)
def sdc(a,b): # distance horizontale au segment et paramètre
    ax,az=a[0],a[1]; ux,uz=b[0]-ax,b[1]-az; t=np.clip(((gx-ax)*ux+(gz-az)*uz)/(ux*ux+uz*uz),0,1); return np.hypot(gx-ax-t*ux,gz-az-t*uz),t
def lisse(p,n=5):
    p=np.array(p,float); 
    for _ in range(2): q=[p[0]]; [q.extend([p[i]*.75+p[i+1]*.25,p[i]*.25+p[i+1]*.75]) for i in range(len(p)-1)]; q.append(p[-1]); p=np.array(q)
    return p
CH={k:(lisse(c) if k!='mine' else np.array(c,float),w,h) for k,(c,w,h) in CHEMINS.items()}
for k,(cx,cz,f,rx,rz,h) in SALLES.items(): d=np.sqrt(((gx-cx)/rx)**2+((gz-cz)/rz)**2); w=np.exp(-np.maximum(0,d-.55)*7); num+=w*f; den+=w
for k,(c,wd,h) in CH.items():
    best=np.full_like(gx,1e9); f=np.zeros_like(gx)
    for a,b in zip(c,c[1:]): d,t=sdc(a,b); m=d<best; best[m]=d[m]; f[m]=(a[2]+(b[2]-a[2])*t)[m]
    w=np.exp(-np.maximum(0,best-wd*.6)*2.6)*.8; num+=w*f; den+=w
sol=num/np.maximum(den,1e-6); sol=gaussian_filter(sol,3)
def bruit2(e,g): b=np.random.default_rng(g).standard_normal((nx//4+2,nz//4+2)); b=gaussian_filter(b,e/(P*4)); b/=b.std(); return zoom(b,4,order=1)[:nx,:nz]
lac=np.sqrt(((gx-33.5)/6.6)**2+((gz-26.4)/5.0)**2)+.07*bruit2(1.2,3); sol-=1.55*np.clip((1.02-lac)/.42,0,1)**1.4; sol+=.050*bruit2(1.1,5)+.022*bruit2(.4,6)
D=np.full((nx,ny,nz),9.,np.float32); Yg=ys[None,:,None]
def ajoute(d,k): global D; h=np.maximum(k-np.abs(D-d),0)/k; D=(np.minimum(D,d)-h*h*k*.25).astype(np.float32)
for k,(cx,cz,f,rx,rz,h) in SALLES.items(): r=np.sqrt(((gx-cx)/rx)**2+((gz-cz)/rz)**2)[:,None,:]; v=(Yg-(f+h*.28))/(h*.72); ajoute((np.sqrt(r**2.2+np.abs(v)**2.2)-1)*min(rx,rz,h*.72)*.8,1.2)
for k,(c,wd,h) in CH.items():
    best=np.full_like(gx,1e9); f=np.zeros_like(gx)
    for a,b in zip(c,c[1:]): d,t=sdc(a,b); m=d<best; best[m]=d[m]; f[m]=(a[2]+(b[2]-a[2])*t)[m]
    e=2.0 if k not in('mine','boyau') else 3.2 if k=='mine' else 2.4; v=(Yg-(f+h*.46)[:,None,:])/(h*.56); u=(best/wd)[:,None,:]; ajoute(((u**e+np.abs(v)**e)**(1/e)-1)*min(wd,h*.56),.35 if k in('boyau','mine') else .8)
# reliefs de la roche : gros blocs, strates, cassures ; presque rien dans la mine et le boyau
def bruit3(e,g,pas=3): b=np.random.default_rng(g).standard_normal((nx//pas+2,ny//pas+2,nz//pas+2)).astype(np.float32); b=gaussian_filter(b,[e/(P*pas)]*3); b/=b.std(); return zoom(b,pas,order=1)[:nx,:ny,:nz]
fin=np.ones_like(gx)
for k in('mine','boyau','sortie_mine','crevasse'):
    c,wd,h=CH[k]; b=np.min([sdc(a,q)[0] for a,q in zip(c,c[1:])],0); fin=np.minimum(fin,{'mine':.22,'sortie_mine':.3,'boyau':.34,'crevasse':.45}[k]+np.clip((b-wd*1.6)/2,0,1))
g=bruit3(1.5,21,4)*.34+bruit3(.60,22)*.15; bl=bruit3(.85,24); g+=.16*np.abs(bl); st=np.sin((Yg+.5*bruit3(2.6,23,4))*7.2); g+=.055*st*(1-.5*np.abs(st)); D+=g*fin[:,None,:]
# la roche a bougé : les parois se tordent, les plafonds penchent, plus aucune section n'est ronde
fin3=np.clip(fin*1.15,.25,1)[:,None,:].astype(np.float32); W=[bruit3(1.7,51+i,4)*.62*fin3+bruit3(.62,61+i)*.17*fin3 for i in range(3)]; I_=np.meshgrid(*[np.arange(n,dtype=np.float32) for n in(nx,ny,nz)],indexing='ij',sparse=True)
D=map_coordinates(D,[I_[0]+W[0]/P,I_[1]+W[1]*.8/P,I_[2]+W[2]/P],order=1,mode='nearest').astype(np.float32); del W
# passage garanti, quelle que soit la cassure de la roche
for k,(c,wd,h) in CH.items():
    best=np.full_like(gx,1e9); f=np.zeros_like(gx)
    for a,b in zip(c,c[1:]): d,t=sdc(a,b); m=d<best; best[m]=d[m]; f[m]=(a[2]+(b[2]-a[2])*t)[m]
    u=(best/max(.60,wd*.74))[:,None,:]; v=(Yg-(f+h*.46)[:,None,:])/(h*.52); D=np.minimum(D,((u**2.6+np.abs(v)**2.6)**(1/2.6)-1)*.6).astype(np.float32)
# grille plus fine, puis cassures : la roche se débite en blocs, chaque bloc a sa face, et les joints se creusent
P0=P; P=.12; nx0,ny0,nz0=nx,ny,nz; nx,nz,ny=int(X/P),int(Z/P),int((Y1-Y0)/P); xs=np.arange(nx)*P; zs=np.arange(nz)*P; ys=np.arange(ny)*P+Y0; Yg=ys[None,:,None].astype(np.float32); print('grille fine',round(nx*ny*nz/1e6),'M')
up2=lambda A:map_coordinates(A,np.meshgrid(xs/P0,zs/P0,indexing='ij'),order=1,mode='nearest'); sol=up2(sol); lac=up2(lac); fin=up2(fin); gx,gz=np.meshgrid(xs,zs,indexing='ij')
E=np.empty((nx,ny,nz),np.float32)
for i in range(nx): E[i]=map_coordinates(D,[np.full((ny,nz),i*P/P0),*np.meshgrid(np.arange(ny)*P/P0,zs/P0,indexing='ij')],order=1,mode='nearest')
D=E; del E
glace_=np.clip((np.sqrt(((gx-9.5)/5.8)**2+((gz-10.5)/7.0)**2)-.9)/.5,.12,1); force=(np.clip(fin*1.1,.38,1)*glace_).astype(np.float32); pres=np.argwhere(np.abs(D)<.62); print('voxels de paroi',len(pres))
def casser(cel,amp,joint,g,plat):
    q=np.random.default_rng(g); n_=[int(np.ceil(v/cel))+2 for v in(X,Y1-Y0,Z)]; G=np.stack(np.meshgrid(*[np.arange(n) for n in n_],indexing='ij'),-1).reshape(-1,3); s_=(G-.5+q.uniform(-.46,.46,G.shape))*cel*np.array([1,plat,1]); s_=s_[s_[:,1]<Y1-Y0+cel]
    if plat<1: k=int(np.ceil((Y1-Y0)/(n_[1]*cel*plat)))+1; s_=np.concatenate([s_+[0,j*n_[1]*cel*plat,0] for j in range(k)]); s_=s_[s_[:,1]<Y1-Y0+cel]
    m_=q.standard_normal(s_.shape); m_/=np.linalg.norm(m_,axis=1)[:,None]; h_=q.uniform(-.5,.5,len(s_)); T_=cKDTree(s_*[1,1/plat,1])
    for a in range(0,len(pres),2000000):
        v=pres[a:a+2000000]; p_=v*P; d,j=T_.query(p_*[1,1/plat,1],k=2,workers=-1); f_=np.einsum('ij,ij->i',p_-s_[j[:,0]],m_[j[:,0]])/cel; t=amp*(f_*1.5+h_[j[:,0]]*.8)+joint*np.clip(1-(d[:,1]-d[:,0])/(.16*cel),0,1); D[v[:,0],v[:,1],v[:,2]]-=(-t*force[v[:,0],v[:,2]]).astype(np.float32)
casser(1.55,.34,-.10,81,.62); casser(.52,.125,-.05,82,.70)
yy_=(pres[:,1]*P+.22*np.sin(pres[:,0]*P*.7)+.18*np.sin(pres[:,2]*P*.55+1)); sc=(yy_*1.55)%1; D[pres[:,0],pres[:,1],pres[:,2]]+=(.085*(sc-.5)*force[pres[:,0],pres[:,2]]).astype(np.float32) # bancs en surplomb
for k,(c,wd,h) in CH.items(): # on passe toujours
    best=np.full_like(gx,1e9); f=np.zeros_like(gx)
    for a,b in zip(c,c[1:]): d,t=sdc(a,b); m=d<best; best[m]=d[m]; f[m]=(a[2]+(b[2]-a[2])*t)[m]
    u=(best/max(.50,wd*.60))[:,None,:]; v=(Yg-(f+h*.45)[:,None,:])/(h*.49); D=np.minimum(D,((u**3+np.abs(v)**3)**(1/3)-1)*.55).astype(np.float32)
# le sol n'est pas un tapis : dalles, cailloux pris dans la terre
q_=np.random.default_rng(90); s2=q_.uniform(0,1,(int(X*Z/.16),2))*[X,Z]; T2=cKDTree(s2); d,j=T2.query(np.stack([gx,gz],-1).reshape(-1,2),k=2,workers=-1); pn=q_.normal(0,.17,(len(s2),2)); hh_=q_.uniform(-.5,.5,len(s2)); pg=np.stack([gx,gz],-1).reshape(-1,2)-s2[j[:,0]]; sol+=((pg*pn[j[:,0]]).sum(1)+hh_[j[:,0]]*.10-.05*np.clip(1-(d[:,1]-d[:,0])/.05,0,1)).reshape(gx.shape)*np.clip(glace_,.3,1)
# colonnes, stalactites et stalagmites (cathédrale, lac), rideaux de glace (salle gelée)
def cone(x,z,y0,y1,r0,r1,k=.18):
    global D; m=r0+.5; i0,i1=int(max(0,(x-m)/P)),int(min(nx,(x+m)/P+1)); k0,k1=int(max(0,(z-m)/P)),int(min(nz,(z+m)/P+1)); a,b=min(y0,y1)-.4,max(y0,y1)+.4; j0,j1=int(max(0,(a-Y0)/P)),int(min(ny,(b-Y0)/P+1)); q=(slice(i0,i1),slice(j0,j1),slice(k0,k1)); yy=ys[j0:j1][None,:,None]; t=np.clip((yy-y0)/(y1-y0),0,1); r=np.hypot(xs[i0:i1][:,None,None]-x,zs[k0:k1][None,None,:]-z); ra=(r0+(r1-r0)*t**.7)*(1+.10*np.sin(yy*9+x*3)); d=r-ra; hors=np.maximum(np.minimum(y0,y1)-yy,yy-np.maximum(y0,y1)); d=np.maximum(d,hors); s=-D[q]; h=np.maximum(k-np.abs(s-d),0)/k; D[q]=-(np.minimum(s,d)-h*h*k*.25)
fl=lambda x,z:float(sol[min(nx-1,int(x/P)),min(nz-1,int(z/P))]); PIL=[]
def haut(x,z): c=D[int(x/P),:,int(z/P)]; j=int((fl(x,z)+1.-Y0)/P); up=np.where(c[j:]>0)[0]; return ys[j+up[0]] if len(up) else Y1
for x,z,r in((20.6,45.2,.55),(27.6,51.0,.48),(22.2,51.6,.36),(38.4,29.4,.62),(25.2,29.0,.44)): f=fl(x,z); h=haut(x,z); m=(f+h)/2; cone(x,z,f-.3,m+.2,r*1.5,r*.62); cone(x,z,h+.3,m-.2,r*1.5,r*.62); PIL.append((x,z,r*1.1))
for salle,n,mx in(('cathedrale',64,2.9),('lac',58,2.3),('glace',26,1.5)):
    cx,cz,f,rx,rz,h=SALLES[salle]
    for _ in range(n):
        a=rng.uniform(0,6.28); q=np.sqrt(rng.uniform(.02,.95)); x,z=cx+rx*q*np.cos(a),cz+rz*q*np.sin(a); hh=haut(x,z); l=min(rng.gamma(2.2,.36)*mx/1.6,hh-fl(x,z)-2.05 if rng.random()<.8 else 1.6)
        if l>.25: cone(x,z,hh+.35,hh-l,.10+.10*l,.02,.14)
        if rng.random()<.42 and salle!='glace' and lac[int(x/P),int(z/P)]>1.12 and q>.45: s=rng.uniform(.25,1.15); cone(x,z,fl(x,z)-.25,fl(x,z)+s,.12+.13*s,.035,.16); PIL.append((x,z,.16+.12*s)) if s>.45 else None
# le puits de lumière de la cathédrale
for a in np.linspace(0,1,14): cone(24.4+1.2*a,47.4-.5*a,9.4+3.8*a,9.7+3.8*a,.62-.12*a,.6,.2) if False else None
r=np.hypot(gx-25.2,gz-46.6)[:,None,:]+.16*bruit3(.5,31); D=np.minimum(D,np.maximum(r-.62,8.2-Yg)).astype(np.float32)
D=np.maximum(D,(sol[:,None,:]-Yg)*.9).astype(np.float32); D=gaussian_filter(D,.42); D[[0,-1]]=1; D[:,[0]]=1; D[:,:,[0,-1]]=1
# sol, plafond, zone praticable
S=np.full((nx,nz),-99.,np.float32); H=np.full((nx,nz),-99.,np.float32); air=D<0
for i in range(nx):
    for k in range(nz):
        j=int((sol[i,k]+.75-Y0)/P); c=D[i,:,k]
        if j>=ny or c[j]>=0: continue
        b=j
        while b>0 and c[b]<0: b-=1
        h=j
        while h<ny-1 and c[h]<0: h+=1
        S[i,k]=ys[b]+P*c[b]/(c[b]-c[b+1]); H[i,k]=ys[h]
lib=S>-50; print('surface praticable',round(lib.sum()*P*P),'m²')
v,f,_,_=measure.marching_cubes(D,0,spacing=(P,)*3); f=f.astype(int); gr=np.stack([map_coordinates(g_,(v/P).T,order=1) for g_ in np.gradient(D)],1); n=-gr/(np.linalg.norm(gr,axis=1)[:,None]+1e-9) # vers l'air
occ=np.zeros(len(v)); 
for d in(.35,.8,1.6): occ+=np.clip(-map_coordinates(D,((v+n*d)/P).T,order=1,mode='nearest')/d,0,1)/3
a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]; fn=np.cross(b-a,c-a); mauvais=(fn*n[f[:,0]]).sum(1).mean()>0 # Godot : face avant en sens horaire
if mauvais: f=f[:,::-1]
v[:,1]+=Y0; dz=lambda cx,cz,rx,rz:np.sqrt(((v[:,0]-cx)/rx)**2+((v[:,2]-cz)/rz)**2); lg=lambda a,b,t:(lambda u:u*u*(3-2*u))(np.clip((t-a)/(b-a),0,1))
glace=1-lg(1.0,1.75,dz(9.5,10.5,5.6,6.8)); humide=np.maximum(1-lg(.95,1.35,dz(31,26,11.5,8.8)),.55*(1-lg(.95,1.3,dz(24,48,7.8,6.8)))); sale=1-lg(1.0,1.5,dz(57,14,6.6,5.0)); col=np.stack([glace,humide,sale,np.clip(occ*1.15,0,1)],1)
T=12.; cle=(np.floor(v[f[:,0],0]/T)*100+np.floor(v[f[:,0],2]/T)).astype(int); out=[]
for q in np.unique(cle):
    ff=f[cle==q]; k,i=np.unique(ff,return_inverse=True); out.append((v[k].astype('<f4'),n[k].astype('<f4'),(col[k]*255).astype('u1'),i.reshape(-1).astype('<u4')))
C=sys.argv[1]; F=open(C+'/grotte.bin','wb'); F.write(struct.pack('<4i3f',nx,nz,len(out),0,P,Y0,0.)); F.write(S.T.astype('<f4').tobytes()); F.write(H.T.astype('<f4').tobytes())
for a,b,c,i in out: F.write(struct.pack('<2i',len(a),len(i))); F.write(a.tobytes()); F.write(b.tobytes()); F.write(c.tobytes()); F.write(i.tobytes())
F.close(); G={'salles':{k:list(map(float,s)) for k,s in SALLES.items()},'chemins':{k:dict(points=[list(map(float,p)) for p in c[::2]]+[list(map(float,c[-1]))],largeur=w,hauteur=h) for k,(c,w,h) in CH.items()},'piliers':[list(map(float,p)) for p in PIL],'eau':-.32,'lac':[33.5,26.4,6.8,5.2]}
json.dump(G,open(C+'/grotte.json','w')); print(len(v),'sommets',len(f),'triangles',len(out),'morceaux; plafond boyau',[round(float((H-S)[int(x/P),int(z/P)]),2) for x,z in((43.6,21.2),(46.4,22.4),(49,19.6))])
np.savez('grotte.npz',D=D[::2,::2,::2],S=S,H=H)
# pierres numérisées : au pied des parois, tombées des plafonds, prises dans les murs
q=np.random.default_rng(14); R=[]; seg=np.concatenate([np.stack([c[:-1,:2],c[1:,:2]],1) for c,_,_ in CH.values()]); larg=np.concatenate([[w]*(len(c)-1) for c,w,_ in CH.values()])
def axe(x,z): a,b=seg[:,0],seg[:,1]; u=b-a; t=np.clip(((x-a[:,0])*u[:,0]+(z-a[:,1])*u[:,1])/((u**2).sum(1)+1e-9),0,1); return np.min(np.hypot(x-a[:,0]-t*u[:,0],z-a[:,1]-t*u[:,1])/larg)
ids=q.permutation(len(v)); pris=[]
for i in ids:
    x,y,z=v[i]; up=n[i,1]; g_=np.sqrt(((x-9.5)/5.6)**2+((z-10.5)/6.8)**2)<1
    if len(R)>=560: break
    if g_ and q.random()<.8: continue
    a_=axe(x,z); 
    if up>.65: # sol : contre les murs
        if occ[i]>.72 or a_<.62 or (y<-.25): continue
        t=float(np.clip(q.gamma(2.,.11),.10,.75)); e=-.25*t
    elif abs(up)<.45 and y<fl(x,z)+1.5: t=float(np.clip(q.gamma(2.,.13),.14,.6)); e=-.45*t
    elif up<-.7 and q.random()<.25 and y>fl(x,z)+2.3: t=float(q.uniform(.25,.7)); e=-.35*t
    else: continue
    if a_<.75 and t>.3 and up>-.5: continue
    if pris and min((x-b[0])**2+(y-b[1])**2+(z-b[2])**2 for b in pris[-140:])<(.45*t+.12)**2: continue
    o=v[i]+n[i]*e; pris.append(o); R.append([*o,t,q.uniform(0,6.28),q.normal(0,.35),q.normal(0,.35),q.integers(0,6)])
np.array(R,'<f4').tofile(C+'/grotte_roches.bin'); print(len(R),'pierres')
import PIL.Image as I; m=np.where(lib,np.clip((H-S)*32,40,255),0).astype('u1').T; I.fromarray(m).resize((nx*2,nz*2)).save('plan.png')
