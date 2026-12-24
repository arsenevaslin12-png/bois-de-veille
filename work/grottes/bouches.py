# Trois bouches de grotte (rocher percé) et des ossements, en fichiers binaires lus par le jeu.
import numpy as np,struct,sys; from skimage import measure; from scipy.ndimage import gaussian_filter,zoom,map_coordinates
C=sys.argv[1]
def smin(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def ecrire(nom,L): # liste de (sommets, normales, couleur, indices)
    F=open(f'{C}/{nom}.bin','wb'); F.write(struct.pack('<i',len(L)))
    for v,n,c,f in L: F.write(struct.pack('<2i',len(v),f.size)); F.write(v.astype('<f4').tobytes()); F.write(n.astype('<f4').tobytes()); F.write((np.clip(c,0,1)*255).astype('u1').tobytes()); F.write(f.reshape(-1).astype('<u4').tobytes())
    F.close(); print(nom,[len(l[0]) for l in L])
def mailler(D,P,lo,dedans=True):
    v,f,_,_=measure.marching_cubes(D,0,spacing=(P,)*3); gr=np.stack([map_coordinates(g,(v/P).T,order=1) for g in np.gradient(D)],1); n=gr/(np.linalg.norm(gr,axis=1)[:,None]+1e-9); f=f.astype(int); a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]
    if (np.cross(b-a,c-a)*n[f[:,0]]).sum(1).mean()>0: f=f[:,::-1]
    occ=sum(np.clip(map_coordinates(D,((v+n*d)/P).T,order=1,mode='nearest')/d,0,1) for d in(.25,.6,1.2))/3; return v+lo,n,f,occ
B=[]
for g in range(3):
    rng=np.random.default_rng(40+g); P=.085; lo=np.array([-4.6,-1.6,-4.6]); N=(np.array([9.2,6.4,7.6])/P).astype(int); X,Y,Z=np.meshgrid(*[np.arange(n)*P+l for n,l in zip(N,lo)],indexing='ij'); D=np.full(N,9.)
    for c,r in [((0,.9,-1.9),(3.3,2.7,2.5)),((-2.2,.5,-1.0),(1.7,1.9,1.7)),((2.1,.6,-.9),(1.8,2.1,1.7)),((.3,2.4,-1.4),(2.2,1.2,1.9))]+[((rng.uniform(-3.2,3.2),rng.uniform(-.2,1.2),rng.uniform(-2.6,.3)),(rng.uniform(.7,1.3),)*3) for _ in range(5)]:
        q=np.sqrt(sum(((A-a)/b)**2 for A,a,b in zip((X,Y,Z),c,r))); D=smin(D,(q-1)*min(r),.35)
    def br(e,s): b=rng.standard_normal([n//3+2 for n in N]); b=gaussian_filter(b,e/(P*3)); b/=b.std(); return zoom(b,3,order=1)[:N[0],:N[1],:N[2]]
    q=br(.34,1); D+=.20*br(.8,0)+.10*np.abs(q)+.035*br(.16,2)+.045*np.sin((Y+.35*br(1.2,3)+.12*X)*9.5)
    l,h=((.92,2.05),(.98,1.45),(1.02,2.20))[g]; u=np.sqrt((np.abs(X+.10*np.sin(Y*2+g))/l)**2.4+(np.abs(Y-h*.42)/(h*.60))**2.4)**(2/2.4); t=np.maximum(u-1,0)*0+(u-1)*l*.75; t=np.maximum(t,-(Z+2.15)); D=np.maximum(D,-t-.05*q); D=gaussian_filter(D,.6)
    v,n,f,o=mailler(D,P,lo); B.append((v,n,np.stack([np.full(len(v),1. if g==0 else 0.)*(v[:,2]<1.2)*(np.abs(v[:,0])<1.6)*(n[:,1]<.4),np.full(len(v),.25),np.zeros(len(v)),o],1),f))
ecrire('grotte_bouches',B)
# ossements : fémur, côte, vertèbre, crâne de cerf (relevé réel, allégé)
def os_(L,P=.006,k=.012):
    p=np.concatenate([np.array(s[0]) for s in L]); m=max(max(s[1]) for s in L)+.03; lo=p.min(0)-m; N=((p.max(0)+m-lo)/P).astype(int)+1; X=np.meshgrid(*[np.arange(n)*P+l for n,l in zip(N,lo)],indexing='ij'); D=np.full(N,9.)
    for pts,rs in L:
        for a,b,ra,rb in zip(pts,pts[1:],rs,rs[1:]): a,b=np.array(a,float),np.array(b,float); u=b-a; t=np.clip(sum((X[i]-a[i])*u[i] for i in range(3))/(u@u+1e-9),0,1); D=smin(D,np.sqrt(sum((X[i]-a[i]-t*u[i])**2 for i in range(3)))-(ra+(rb-ra)*t),k)
    v,n,f,o=mailler(D,P,lo); return v,n,np.stack([np.zeros(len(v)),np.zeros(len(v)),np.ones(len(v)),o],1),f
fem=os_([([(0,0,-.17),(.006,0,0),(0,0,.17)],[.016,.013,.017]),([(-.018,0,.185),(-.018,0,.19)],[.022,.020]),([(.020,0,.185),(.020,0,.19)],[.023,.020]),([(0,0,-.17),(.03,0,-.195)],[.015,.020]),([(-.016,0,-.18),(-.018,0,-.20)],[.016,.012])])
a=np.linspace(0,2.5,12); cote=os_([([(.17*np.sin(q),.02*q,.17*np.cos(q)) for q in a],np.linspace(.0105,.0065,12))],.005,.006)
ver=os_([([(0,0,-.02),(0,0,.02)],[.026,.026]),([(0,.02,0),(0,.085,-.02)],[.014,.007]),([(.02,.01,0),(.075,.015,0)],[.012,.006]),([(-.02,.01,0),(-.075,.015,0)],[.012,.006])],.005,.012)
z=np.load('../../../../bois-de-veille-unreal/work/wendigo2/crane.npz')
q=np.round(z['v']/.030).astype(int); _,ix,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); f=inv[z['f'].astype(int)]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]; v=z['v'][ix].astype(float); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n=np.zeros_like(v); [np.add.at(n,f[:,i],fn) for i in range(3)]; n/=np.linalg.norm(n,axis=1)[:,None]+1e-9; v=v*.34
v=np.stack([v[:,0],v[:,2],-v[:,1]],1); n=np.stack([n[:,0],n[:,2],-n[:,1]],1); a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]; f=f[:,::-1] if (np.cross(b-a,c-a)*n[f[:,0]]).sum(1).mean()>0 else f
ecrire('grotte_os',[fem,cote,ver,(v-[0,v[:,1].min(),0],n,np.tile([0,0,1,.8],(len(v),1)),f)])
