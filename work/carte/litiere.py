"""Précalcul du manteau neigeux et du sol forestier. Après carte6.py, avant l'export."""
from pathlib import Path
import numpy as np
import cv2, json

base=Path(__file__).resolve().parents[2]/'jeu'/'carte'
c=json.loads((base/'carte.json').read_text(encoding='utf-8'))
H=np.fromfile(base/'sol.bin','<f4')
N=int(round(np.sqrt(H.size)))
H=H.reshape(N,N)
r=(N-1)/420.
V=np.fromfile(base/'voie.bin','<f4').reshape(N,N,4)
A=np.fromfile(base/'arbres.bin','<f4').reshape(-1,6)[:int(c['narbres'])]
# Champs à 25 cm. Un texel = épaisseur, occlusion, humidité/mousse, roche.
M=1681
def fine(t):
    return cv2.resize(t,(M,M),interpolation=cv2.INTER_LINEAR)
def smooth(t):
    a=np.clip(t,0.,1.)
    return a*a*(3.-2.*a)
def bruit(pas,graine):
    n=int(420/pas)+2
    return cv2.resize(np.random.default_rng(graine).standard_normal((n,n),dtype='f'),(M,M),interpolation=cv2.INTER_CUBIC)
z,x=np.mgrid[-210:210.1:.25,-210:210.1:.25].astype('f')
route,piste,berge,couv=map(fine,V.transpose(2,0,1))
route=np.abs(route)
gz,gx=np.gradient(H,1./r)
pe=fine(np.hypot(gx,gz))
expo=fine((gx*.55+gz*.84)/np.sqrt(1.+gx*gx+gz*gz))
rel=fine(np.clip((cv2.GaussianBlur(H,(0,0),2.*r)-H)*1.25,-1.,1.))
abri=np.zeros((M,M),np.float32)
for ax,_,az,echelle,_,idx in A:
    h=c['hauteurs'][int(idx)]*echelle
    i,j=round((az+210)*4),round((ax+210)*4)
    if 0<=i<M and 0<=j<M: abri[i,j]=min(1.3,.15+h*.05)
pieds=np.minimum(1.,cv2.GaussianBlur(abri,(0,0),3.7)*103.)
vent=bruit(7.5,141)
depots=bruit(2.15,81)
taches=bruit(.77,72)
grain=bruit(.32,8)
# Petites îles de végétation humide à l'abri des rochers et le long de l'eau.
humide=smooth(.4+.26*vent-.24*expo+.27*rel+.12*depots+.33*(1.-smooth(berge/4.)))
pierre=smooth((pe-.50+.10*depots+.08*taches+.05*grain)/.52)
ombre=np.clip(.99-.28*couv-.3*pieds-.23*np.maximum(0.,rel)-.08*pierre,.31,1.)
# Fonte sur les versants ensoleillés, trouées de litière près des troncs, congères côté abrité.
fonte=.315-.208*couv-.160*pieds-.074*expo-.105*smooth((pe-.20)/.63)
fonte+=.057*vent+.066*depots+.046*taches+.018*grain+.04*rel
neige=smooth((fonte+.018)/.25)*(.256+.042*depots+.027*vent+.015*taches+.04*rel)
neige*=1.-pierre
# Les ornières suivent la ligne médiane, aussi dans les virages.
orniere=1.-smooth((np.abs(route-.91)-.115)/.21)
large=smooth((3.45-route+.13*taches+.20*depots)/.9)
neige=neige*(1.-large)+large*np.clip(.038-.037*orniere+.025*depots+.018*taches+.012*grain,0.,.11)
neige+=.23*smooth(1.-np.abs(route-3.85)/1.1)*np.clip(.76+.23*depots,.25,1.35)
terre=smooth((.90-piste+.09*taches+.15*depots)/.58)
neige=neige*(1.-terre)+terre*np.clip(.024+.035*depots+.018*taches+.023*grain,0.,.135)
neige*=smooth((berge+.14+.12*taches)/.85)
for k,(a,b) in c['sites'].items():
    d=np.hypot(x-a,z-b)
    if k=='camp':
        # Terre noircie au feu et sentes piétinées entre les deux tentes.
        usure=smooth((2.55-d+.25*depots+.21*taches)/1.35)
        for ax,az in [(-3.9,-2.2),(3.6,-3.4),(-2.7,1.1),(1.2,5.5)]:
            p=np.clip(((x-a)*ax+(z-b)*az)/(ax*ax+az*az),0,1)
            dist=np.hypot(x-a-p*ax,z-b-p*az)
            usure=np.maximum(usure,smooth((1.45-dist+.19*depots+.12*taches)/1.1))
        neige*=1.-usure
        ombre*=1.-.30*smooth((1.65-d+.14*taches)/.9)
    elif k!='feux':
        neige*=1.-.99*smooth((c['rayons'][k]*.79-d+depots*.6+taches*.3)/3.4)
neige=np.clip(neige,0.,.48)
sol=np.stack([neige/.50,ombre,humide,pierre],axis=-1)
np.rint(sol*255.).clip(0,255).astype('u1').tofile(base/'litiere.bin')
print('Sol',M,'x',M,'hors neige %.1f %% | neige > 10 cm %.1f %% | moyenne %.1f cm'%(100*(neige<.02).mean(),100*(neige>.1).mean(),100*neige.mean()))
