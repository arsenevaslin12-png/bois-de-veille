# Planche de branches d'épicéa composée à partir de rameaux photographiés (Poly Haven, CC0).
import numpy as np,cv2,math,sys; from PIL import Image
W='C:/Users/maxva/Projets/Agents-IA/Claude Code/bois-de-veille-jouable/work/'; rng=np.random.default_rng(5)
A=np.array(Image.open(W+'b/aiguilles.webp').convert('RGBA')).astype(np.float32); n=A.shape[0]
N=np.array(Image.open(W+'ph/fir_sapling_medium/textures/fir_sapling_medium_twigs_nor_gl_1k.jpg').convert('RGB').resize((n,n))).astype(np.float32)
k=n/500 # cadres repérés sur la planche (x0,y0,x1,y1, pied x,y), en px de l'aperçu
R=[(95,22,210,160,153,155),(325,20,472,188,404,184),(152,200,322,390,240,386),(316,226,478,418,394,414),(268,48,296,114,279,111),(244,128,316,202,270,198)]
T=[]
for x0,y0,x1,y1,px,py in R:
    a,b,c,d=[int(v*k) for v in(x0,y0,x1,y1)]; q_,lab,st,_=cv2.connectedComponentsWithStats((A[b:d,a:c,3]>30).astype(np.uint8)); A[b:d,a:c,3]*=(lab==1+st[1:,4].argmax()); T.append((A[b:d,a:c].copy(),N[b:d,a:c].copy(),((px-x0)*k,(py-y0)*k),(d-b)))
G=2048; col=np.zeros((G,G,3),np.float32); nor=np.zeros((G,G,3),np.float32); nor[:]=(128,128,255); al=np.zeros((G,G),np.float32)
def pose(i,x,y,ang,ech,lum=1.,miroir=False): # ang : 0 = vers le haut de l'image
    im,nm,(px,py),h=T[i]; im=im.copy(); nm=nm.copy()
    if miroir: im=im[:,::-1]; nm=nm[:,::-1]; nm[...,0]=255-nm[...,0]; px=im.shape[1]-px
    s=ech/h; c,si=math.cos(ang)*s,math.sin(ang)*s; M=np.array([[c,-si,x-c*px+si*py],[si,c,y-si*px-c*py]],np.float32)
    r=int(ech*1.35)+4; x0,y0=max(0,int(x-r)),max(0,int(y-r)); x1,y1=min(G,int(x+r)),min(G,int(y+r)); M[0,2]-=x0; M[1,2]-=y0
    if x1<=x0 or y1<=y0: return
    pm=im.copy(); pm[...,:3]*=im[...,3:]/255; w=cv2.warpAffine(pm,M,(x1-x0,y1-y0),flags=cv2.INTER_AREA if s<1 else cv2.INTER_LINEAR); a=w[...,3:]/255; q=np.divide(w[...,:3],np.maximum(a,1e-3))
    nn=cv2.warpAffine(nm,M,(x1-x0,y1-y0),flags=cv2.INTER_LINEAR)-128; nx=nn[...,0]*math.cos(ang)+nn[...,1]*math.sin(ang)*1; ny=-nn[...,0]*math.sin(ang)+nn[...,1]*math.cos(ang); nn=np.dstack([nx,ny,nn[...,2]])+128
    S=np.s_[y0:y1,x0:x1]; col[S]=col[S]*(1-a)+q*lum*a; nor[S]=nor[S]*(1-a)+nn*a; al[S]=al[S]*(1-a[...,0])+a[...,0]*255
def bois(p,q,e0,e1,c=(74,58,44)):
    n=max(2,int(math.hypot(q[0]-p[0],q[1]-p[1])/3))
    for i in range(n+1): t=i/n; x,y=p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t; r=max(1,(e0+(e1-e0)*t)/2); f=.8+.35*rng.random(); cv2.circle(col,(int(x),int(y)),int(round(r)),tuple(v*f for v in c),-1,cv2.LINE_AA); cv2.circle(al,(int(x),int(y)),int(round(r)),255,-1,cv2.LINE_AA)
def branche(cx,cy,larg,long,dens,pend): # pied en bas de la case, pointe en haut
    x0,y0=cx,cy; axe=[(x0+math.sin(t*2.3+pend)*larg*.05*t,y0-long*t) for t in np.linspace(0,1,40)]
    for passe,(lum,ec) in enumerate(((.52,1.12),(.78,1.0),(1.02,.9))): # du fond vers le dessus : sombre, moyen, clair
        for s in(-1,1):
            for t in np.arange(.10+.02*passe,.97,1/dens):
                i=min(38,int(t*39)); x,y=axe[i]; prof=math.sin(min(1,(t*1.18+.10))**.8*math.pi)**.75; l=larg*.5*max(.18,prof)*rng.uniform(.8,1.08)*ec; an=s*(rng.uniform(.80,1.08)-.30*t)
                nb=max(1,int(l/(larg*.115)))
                if passe==0: bois((x,y),(x+math.sin(an)*l*.8,y-math.cos(an)*l*.8),5,2)
                for j in range(nb):
                    u=(j+.2)/nb; px,py=x+math.sin(an)*l*u*.78,y-math.cos(an)*l*u*.78; pose(int(rng.choice([2,3,1,0],p=[.4,.3,.2,.1])),px,py,an*(1-.12*u)+rng.uniform(-.28,.28),larg*rng.uniform(.25,.34)*(1-.25*u),lum*rng.uniform(.86,1.1),rng.random()<.5)
    bois(axe[0],axe[24],13,6); 
    for t in np.linspace(.4,1,9): x,y=axe[min(39,int(t*39))]; pose(int(rng.choice([1,2,3])),x,y+long*.03,rng.uniform(-.2,.2),larg*.36,rng.uniform(.9,1.05))
C=1024
branche(C*.5,C-14,C*.84,C*.84,15,0); branche(C*1.5,C-14,C*.58,C*.86,17,1.4); branche(C*.5,2*C-14,C*.66,C*.72,14,2.6)
def morte(x,y,an,l,e,niv):
    q=(x+math.sin(an)*l,y-math.cos(an)*l); bois((x,y),q,e,e*.45,(96,84,72))
    if niv==0: return
    for t in np.arange(.2,.98,.085 if niv==2 else .16): morte(x+(q[0]-x)*t,y+(q[1]-y)*t,an+rng.choice([-1,1])*rng.uniform(.5,1.0),l*rng.uniform(.18,.42)*(1.1-t*.6),e*.42,niv-1)
for d in(0,): morte(C*1.5,2*C-14,.03,C*.92,15,2)
# on bouche la couleur sous la transparence, sinon un halo noir borde chaque aiguille
m=(al>24).astype(np.uint8); f=col.copy(); 
for _ in range(7):
    b=cv2.blur(f*m[...,None],(9,9)); w=cv2.blur(m.astype(np.float32),(9,9)); f=np.where(m[...,None]>0,f,b/np.maximum(w,1e-3)[...,None]); m=((m>0)|(w>.02)).astype(np.uint8)
f=np.where(m[...,None]>0,f,(38,44,26)); D='C:/Users/maxva/Projets/Agents-IA/Codex/Bois-de-Veille-Godot-2026-12-22/'
Image.fromarray(np.dstack([np.clip(f,0,255),al]).astype(np.uint8)).save(D+'jeu/arbres/branches.png'); Image.fromarray(np.clip(nor,0,255).astype(np.uint8)).save(D+'jeu/arbres/branches_n.png')
v=np.full((G,G,3),(150,170,195),np.float32); a=al[...,None]/255; Image.fromarray((v*(1-a)+f*a).astype(np.uint8)).resize((1000,1000)).save(D+'work/arbres/branches.jpg'); print('couverture',(al>100).mean().round(3))
