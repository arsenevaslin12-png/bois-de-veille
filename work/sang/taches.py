# Sang sur la neige : éclaboussures simulées goutte à goutte, bord rosé qui diffuse, surface mouillée (relief et brillance).
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G,distance_transform_edt as D
N=1024; T='../../jeu/tex/'; yy,xx=np.mgrid[0:N,0:N]/N*2-1
def goutte(h,x,y,r,a=0.,l=1.): # disque irrégulier, étiré dans le sens du jet
    c,s=np.cos(a),np.sin(a); m=int(r*l*N*.75)+4; i,j=int((y+1)/2*N),int((x+1)/2*N); u=slice(max(0,i-m),min(N,i+m)),slice(max(0,j-m),min(N,j+m)); X,Y=xx[u]-x,yy[u]-y; p=(X*c+Y*s)/(r*l); q=(-X*s+Y*c)/r; t=np.arctan2(q,p); b=1+.10*np.sin(3*t+x*40)+.07*np.sin(7*t+y*55)+.05*np.sin(13*t+r*900); v=np.clip(1-(np.hypot(p,q)/b)**2,0,1); h[u]=np.maximum(h[u],np.sqrt(v)*r*1.6)
def rendre(nom,h,diff=9,seche=0.):
    a=h>.0009; d=G(a.astype(float),1.1); ep=np.clip(G(h,1.2)/.045,0,1); halo=np.clip(G(a.astype(float),diff)*1.25,0,1)**1.5; r=np.random.default_rng(len(nom)); br=G(r.normal(size=(N,N)),2.2); br/=br.std(); br2=G(r.normal(size=(N,N)),9); br2/=br2.std()
    al=np.clip(np.maximum(np.clip(d*1.02,0,1)*(.80+.20*ep),halo*(.50+.10*br)*(1-.2*seche)),0,1); w=d[...,None]; coeur=np.stack([.30-.20*ep,.012-.008*ep,.010-.006*ep],-1)*(1+.10*br2[...,None]); bord=np.array([.56,.115,.105])*(1+.05*br[...,None]); c=np.clip(bord*(1-w)+coeur*w,0,1); c=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
    m=np.clip((1-np.maximum(abs(xx),abs(yy)))*12,0,1); Image.fromarray((np.dstack([np.clip(c,0,1),al*m])*255).astype('u1')).resize((512,512),Image.LANCZOS).save(T+nom+'.png')
    z=G(h,2.2)*N*.30-G(a.astype(float),5)*1.2; gy,gx=np.gradient(z); n=np.dstack([-gx,gy,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=2,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype('u1')).resize((512,512),Image.LANCZOS).save(T+nom+'_n.png')
    ro=.92*(1-d)+d*(.26+.22*(1-ep)); Image.fromarray((np.dstack([np.ones_like(ro),ro,0*ro])*255).astype('u1')).resize((512,512),Image.LANCZOS).save(T+nom+'_orm.png')
def eclat(g): # un impact : masse centrale, bras, gouttes projetées qui s'étirent avec la distance
    r=np.random.default_rng(g); h=np.zeros((N,N)); [goutte(h,*r.normal(0,.075,2),r.uniform(.05,.13)) for _ in range(16)]
    for _ in range(26):
        a=r.uniform(0,2*np.pi); L=r.gamma(3.,.13); w=r.uniform(.008,.026)
        for t in np.linspace(.1,1,int(26*L)+4): goutte(h,np.cos(a)*L*t,np.sin(a)*L*t,w*(1.15-t*.9)*(1+.3*np.sin(t*19+a)),a,1.7)
        goutte(h,np.cos(a)*L*1.04,np.sin(a)*L*1.04,w*1.15,a,1.6)
    for _ in range(420): a=r.uniform(0,2*np.pi); L=.12+r.gamma(2.6,.15); goutte(h,np.cos(a)*L,np.sin(a)*L,r.lognormal(-5.0,.55),a,1+L*2.2)
    return h
def jet(g): # une artère : vagues successives le long d'un axe
    r=np.random.default_rng(g); h=np.zeros((N,N))
    for k in range(5):
        x0=-.80+k*.36+r.normal(0,.03)
        for _ in range(95): u=r.uniform(-1,1); goutte(h,x0+.10*(1-u*u)+r.normal(0,.03),u*(.10+.05*k)*1.4+.05*np.sin(k*2.1)+r.normal(0,.02),r.lognormal(-4.35-.10*k,.5),r.normal(0,.25),r.uniform(1.4,3.6))
    return h
def flaque(g):
    r=np.random.default_rng(g); f=sum(G(r.normal(size=(N,N)),s)*s*w for s,w in((90,1.),(38,.5),(14,.22))); f/=f.std(); d=.50-np.hypot(xx,yy)+f*.085; h=np.clip(d,0,.12)**.5*.13; [goutte(h,*(np.array([np.cos(a),np.sin(a)])*l),r.lognormal(-4.7,.5)) for a,l in zip(r.uniform(0,6.3,60),r.uniform(.5,.85,60))]; return h
def trainee(g): # un corps tiré : bandes parallèles, frottées
    r=np.random.default_rng(g); s=G(r.normal(size=(N,N)),(1.6,60)); s/=s.std(); s2=G(r.normal(size=(N,N)),(14,90)); s2/=s2.std(); m=np.clip(1-(abs(yy)/.42)**2.5,0,1); h=np.clip((s*.55+s2*.8+.25)*m,0,1.4)*.020; return h*(np.hypot(0*xx,yy)<.6)
for i in range(4): rendre(f'sang_e{i+1}',eclat(10+i))
for i in range(2): rendre(f'sang_j{i+1}',jet(30+i),6)
for i in range(2): rendre(f'sang_f{i+1}',flaque(50+i),16)
rendre('sang_t1',trainee(70),7,.4)
# plume de duvet
r=np.random.default_rng(5); n=128; Y,X=np.mgrid[0:n,0:n]/n*2-1; A=np.zeros((n,n))
for _ in range(260):
    t=r.uniform(-.8,.75); s=r.choice([-1,1]); L=r.uniform(.2,.62)*(1-abs(t)*.6); k=np.linspace(0,1,60); px=s*L*k; py=t-.45*L*k**1.5+.03*np.sin(k*9+t*20); [A.__setitem__((np.clip(((py+1)/2*n).astype(int),0,n-1),np.clip(((px+1)/2*n).astype(int),0,n-1)),1.)]
A=np.clip(G(A,.8)*1.5+G(A,3)*.5,0,1)*np.clip((1-np.hypot(X*1.2,Y))*4,0,1); Image.fromarray((np.dstack([np.full((n,n),.93),np.full((n,n),.91),np.full((n,n),.87),A])*255).astype('u1')).save(T+'plume.png')
I=Image.new('RGB',(2048,1024),(205,212,222))
for k,f in enumerate(['sang_e1','sang_e2','sang_e3','sang_j1','sang_f1','sang_f2','sang_t1','plume']): q=Image.open(T+f+'.png').resize((512,512)); I.paste(q,(512*(k%4),512*(k//4)),q)
I.save('apercu.jpg')
