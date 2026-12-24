# Vêtements de montagne sculptés autour du squelette des trappeurs : doudoune, surpantalon, chaussures, sac, caméra de poitrine.
# python coudre.py -> tenue.npz (sommets, faces, couleur, repère de repos). Devant = -y.
import numpy as np,sys
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter,map_coordinates
H=.0045; lo=np.array([-.60,-.30,-.01],'f4'); hi=np.array([.60,.36,1.64],'f4')
ax=[np.arange(lo[i],hi[i],H,dtype='f4') for i in range(3)]; X,Y,Z=np.meshgrid(*ax,indexing='ij'); print(X.shape,flush=True)
S=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((x-a)/(b-a),0,1))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
rng=np.random.default_rng(7)
def bruit(e,g,a=(1,1,1)): # bruit lisse, étirable
    n=tuple(int(np.ceil((hi[i]-lo[i])*e*a[i]))+3 for i in range(3)); q=np.random.default_rng(g).normal(size=n).astype('f4'); C=[(ax[i]-lo[i])*e*a[i]+.5 for i in range(3)]
    return map_coordinates(q,np.meshgrid(*C,indexing='ij'),order=2,mode='nearest').astype('f4')
B1,B2,B3=bruit(7,1),bruit(16,2),bruit(38,3)
def capsule(a,b,ra,rb): # rayon variable ; renvoie distance et abscisse le long de l'axe
    a,b=np.array(a,'f4'),np.array(b,'f4'); d=b-a; L=float(np.dot(d,d)); t=np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1]+(Z-a[2])*d[2])/L,0,1); return np.sqrt((X-a[0]-d[0]*t)**2+(Y-a[1]-d[1]*t)**2+(Z-a[2]-d[2]*t)**2)-(ra+(rb-ra)*t),t*np.sqrt(L)
def interp(z,p,v): return np.interp(z,p,v).astype('f4')
def boudin(s,pas,h): # le duvet gonfle entre deux coutures
    u=np.abs(np.sin(np.pi*s/pas)); return h*(u**.55-.55),u
COU=np.array([0,0,1.469]); T={}
def torse():
    z=ax[2]; rx=interp(z,[.76,.80,.86,1.0,1.15,1.30,1.40,1.46,1.50],[.186,.189,.192,.178,.186,.204,.196,.150,.095]); ry=interp(z,[.76,.80,.90,1.0,1.15,1.30,1.40,1.46,1.50],[.146,.148,.149,.136,.140,.146,.134,.112,.090]); cy=interp(z,[.76,1.0,1.2,1.4,1.5],[.006,.004,-.004,.004,.008])
    q=np.sqrt((X/rx)**2+((Y-cy)/ry)**2); d=(q-1)*np.minimum(rx,ry); return d.astype('f4')
# ---- doudoune
d=torse(); b,u=boudin(Z-.79+.010*np.sin(X*9)+.006*B1,.066,.0125); d=d-b*S(.795,.83,Z)*(1-S(1.42,1.47,Z)); cout=u.copy()
for s in(1,-1):
    a1,t1=capsule((.165*s,.004,1.405),(.352*s,-.010,1.187),.086,.071); a2,t2=capsule((.352*s,-.010,1.187),(.440*s,-.082,.975),.070,.055)
    b1,u1=boudin(t1+.02+.006*B1,.058,.0100); b2,u2=boudin(t2+.012+.006*B1,.054,.0085); a1=a1-b1; a2=a2-b2*(1-S(.21,.25,t2)); bras=smin(a1,a2,.022); ub=np.where(a1<a2,u1,u2); m=bras<d; cout=np.where(m,ub,cout); d=smin(d,bras,.030)
    poig,_=capsule((.436*s,-.078,.985),(.446*s,-.088,.955),.049,.046); d=smin(d,poig,.008) # poignet serré
# plis de tension : aisselles, coudes, taille
pl=bruit(20,5,(1,1,.35)); coude=sum(np.exp(-((X-s*.352)**2+(Y+.01)**2+(Z-1.187)**2)/.0065) for s in(1,-1)); ais=sum(np.exp(-((X-s*.20)**2+(Z-1.30)**2)/.006) for s in(1,-1)); fr=bruit(30,21,(1,1,.28)); d+=(.0080*pl*(coude+ais*.8)+.0030*B2+.0016*B3+.0026*fr*(1-.6*cout)).astype('f4')
d=np.maximum(d,.782+.006*B1-Z) # ourlet
our=np.sqrt((np.sqrt((X/.190)**2+((Y-.006)/.150)**2)-1)**2*.0225+(Z-.797)**2)-.0125; d=smin(d,our,.006)
# col montant, ouvert devant, et capuche rabattue
q=np.sqrt(X**2+((Y-.004)*1.02)**2); col=np.maximum(np.abs(q-(.088+.10*(1.535-Z)*(Z<1.535)))-.012-.004*np.abs(np.sin(np.pi*(Z-1.46)/.034)),np.abs(Z-1.510)-.058); col=smax(col,-(np.abs(X)-.004-.10*S(1.50,1.58,Z)+S(-.02,.02,Y)*1.),.006); d=smin(d,col,.010)
cap=np.sqrt((X/.150)**2+((Y-.118)/.066)**2+((Z-1.462+.25*X**2*6)/.082)**2)-1; cap=cap*.066+.005*B2+.004*pl; cap=smax(cap,-((np.sqrt((X/.105)**2+((Y-.092)/.030)**2+((Z-1.525)/.060)**2)-1)*.03),.010); d=smin(d,cap,.012)
rab=np.maximum(np.abs(X-.006)-.017,np.maximum(Y-0.,np.abs(Z-1.15)-.37)); d=np.where(rab<0,d-.0035*S(0.,.006,-rab),d) # patte de la fermeture
for s in(1,-1): # poches
    p=np.maximum(np.maximum(np.abs((X-s*.118)*.94-(Z-.93)*.16*s)-.010,np.abs(Z-.935)-.082),Y); d=np.where(p<.004,d+.005*S(.004,-.004,p),d)
ecran=d-.0
corps_vide=np.minimum(torse()+.030,9.); V={}
V['veste']=(ecran,cout)
# ---- surpantalon
def jambe(s):
    a,ta=capsule((.080*s,.010,.90),(.120*s,-.018,.535),.094,.080); b_,tb=capsule((.120*s,-.018,.535),(.142*s,.004,.150),.081,.094); return smin(a,b_,.03),ta,tb
z=ax[2]; bas=(np.sqrt((X/.156)**2+((Y-.010)/.122)**2+((Z-.90)/.125)**2)-1)*.125; g_,ga,gb=jambe(1); r_,ra,rb=jambe(-1); dp=smin(smin(g_,bas,.03),smin(r_,bas,.03),.012)
pli=bruit(15,8,(.55,.55,1.6)); gen=sum(np.exp(-((X-s*.12)**2+(Z-.52)**2*.55)/.010) for s in(1,-1)); chev=S(.36,.17,Z); fourche=np.exp(-((X)**2+(Z-.80)**2)/.010)
pn=1-2*np.abs(np.clip(bruit(13,31,(.6,.6,1.9)),-1,1)); dp+=(.0060*pn*(.35+gen+chev*1.2+fourche*.8)+.0060*pli*(.30+gen+chev*1.1+fourche)+.0025*B2+.0009*B3).astype('f4')
ren=sum(np.where(np.maximum(np.maximum(np.abs(X-s*.122)-.062,np.abs(Z-.51)-.105),Y+.02)<0,1.,0.) for s in(1,-1)).astype('f4'); dp-=.0035*gaussian_filter(ren,1.0)
for s in(1,-1): po=np.maximum(np.maximum(np.abs(Y+.0)-.058,np.abs(Z-.70)-.075),-(s*X)+.12); dp-=.010*gaussian_filter((po<0).astype('f4'),1.3)
dp+=.040*S(.745,.83,Z); dp=np.maximum(dp,Z-.845); dp=np.maximum(dp,.112+.010*B1-Z); V['pantalon']=(dp,1-.8*ren*(np.abs(gaussian_filter(ren,1.2)-.5)<.32))
# ---- chaussures
dc=np.full_like(X,9.)
for s in(1,-1):
    cx=.147*s; tz,_=capsule((.143*s,.014,.20),(.145*s,.012,.085),.047,.050); pied,_=capsule((cx,.030,.062),(.154*s,-.150,.050),.046,.044); bout=np.sqrt(((X-.155*s)/.049)**2+((Y+.165)/.055)**2+((Z-.046)/.040)**2)-1; c=smin(smin(tz,pied,.035),bout*.040,.02); c+=.0016*B2
    lac=np.exp(-((X-.150*s)**2)/.00045)*(Y<-.02)*S(.06,.09,Z)*S(.21,.18,Z); c-=.0045*lac*(np.sin((Z-Y*.8)*230)>.0)
    sem=np.maximum(smin(np.sqrt((X-cx)**2+(Y-.032)**2)-.050,np.maximum(np.abs(X-(.150*s))-.045-.010*np.exp(-(Y+.12)**2/.004),np.maximum(Y-.03,-.185-Y)),.012),np.abs(Z-.014)-.016); sem+=.006*(np.maximum(np.sin(Y*190),np.sin(X*210))>.55)*(Z<.010); dc=np.minimum(dc,smin(np.maximum(c,.016-Z),sem,.004))
V['bottes']=(dc,np.where(Z<.032,.25,1.).astype('f4'))
# ---- sac à dos, bretelles, tapis roulé, caméra de poitrine
def pave(c,h_,r): q=[np.abs(A-c[i])-(h_[i]-r) for i,A in enumerate((X,Y,Z))]; return np.sqrt(sum(np.maximum(k,0)**2 for k in q))+np.minimum(np.maximum(np.maximum(q[0],q[1]),q[2]),0)-r
sac=pave((0,.222,1.175),(.148,.074,.225),.055)+.004*B1+.0045*bruit(18,9)*.7; sac=smin(sac,pave((0,.226,1.405),(.150,.084,.045),.035)+.004*B2,.010); sac=smin(sac,pave((0,.305,1.10),(.104,.026,.110),.022)+.003*B2,.008)
for s in(1,-1): sac=smin(sac,pave((.158*s,.225,1.05),(.030,.052,.105),.026)+.002*B2,.008)
tap=np.sqrt((Y-.228)**2+(Z-.905)**2); ro=np.maximum(tap-.058-.003*np.sin(np.arctan2(Z-.905,Y-.228)*1.+tap*420),np.abs(X)-.205); sac=np.minimum(sac,ro)
for s in(1,-1):
    sac=np.minimum(sac,np.maximum(np.abs(tap-.0615)-.003,np.abs(X-s*.10)-.012)); co=np.maximum(np.abs(sac)-.0035,np.maximum(np.abs(X-s*.075)-.011,1.0-Z)); sac=np.minimum(sac,np.maximum(co,.17-Y))
dt_=torse(); br=np.full_like(X,9.)
for s in(1,-1): xb=.098-.018*S(1.25,1.42,Z)+.03*S(1.15,.98,Z); b_=np.maximum(np.maximum(np.abs(np.abs(X)-xb)-.021,np.abs(np.maximum(ecran,dt_-.022)-.007)-.0065),np.maximum(np.maximum(1.01-Z,np.where(Y>.02,Z-1.60,Z-1.46-.35*np.maximum(Y+.06,0))),-(s*X))); br=np.minimum(br,b_)
st=np.maximum(np.maximum(np.abs(Z-1.265)-.010,np.abs(ecran-.006)-.004),np.maximum(np.abs(X)-.10,Y)); ce=np.maximum(np.maximum(np.abs(Z-.965)-.015,np.abs(ecran-.007)-.005),np.maximum(np.abs(X)-.212,Y-.12)); br=np.minimum(np.minimum(br,st),ce)
cam=pave((0,-.182,1.292),(.027,.017,.021),.006); obj=np.maximum(np.sqrt((X+.008)**2+(Z-1.294)**2)-.0115,np.abs(Y+.203)-.007); cam=np.minimum(cam,np.maximum(obj,-(np.maximum(np.sqrt((X+.008)**2+(Z-1.294)**2)-.0085,-.206-Y+0.*Z+.004)))) ; so=np.minimum(np.minimum(sac,br),cam)
idd=np.where(cam<np.minimum(sac,br)+.0005,.0,np.where(br<sac,.35,np.where(ro<sac+.0008,.7,1.))).astype('f4'); V['sac']=(so,idd)
out={}
for n,(f,c) in V.items():
    f=gaussian_filter(f.astype('f4'),.55); v,t,_,_=marching_cubes(f,0.); C=[v[:,i] for i in range(3)]; col=map_coordinates(c,C,order=1); # creux : la distance lissée moins la distance donne l'ombre des plis
    g=gaussian_filter(f,3.2); creux=np.clip(.5-(map_coordinates(g,C,order=1))/.012,0,1); P=v*H+lo; out[n+'_v']=P.astype('f4'); out[n+'_f']=t[:,::-1].astype('i4'); out[n+'_c']=np.c_[creux,col].astype('f4'); print(n,len(v),P.min(0).round(3),P.max(0).round(3),'creux',creux.mean().round(2),flush=True)
np.savez_compressed('tenue.npz',**out)
