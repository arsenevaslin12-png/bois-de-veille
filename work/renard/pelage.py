"""Reconstruction du pelage et des appuis à partir du renard CC0 livré avec la mission."""
from pathlib import Path
import struct, json, subprocess
import numpy as np
import cv2

rep=Path(__file__).resolve().parent
source=subprocess.check_output(['git','show','8b58f21:jeu/modeles/renard.glb'],cwd=rep)
n=struct.unpack_from('<I',source,12)[0]
g=json.loads(source[20:20+n])
raw=bytearray(source[28+n:])
pr=g['meshes'][0]['primitives'][0]
def donnees(i,n):
    a=g['accessors'][i]
    v=g['bufferViews'][a['bufferView']]
    t=np.dtype({5121:'u1',5123:'<u2',5126:'<f4'}[a['componentType']])
    return np.ndarray((a['count'],n),t,raw,v.get('byteOffset',0)+a.get('byteOffset',0),
                      strides=(v.get('byteStride',n*t.itemsize),t.itemsize)).copy()
def vue(data):
    g['bufferViews'].append(dict(buffer=0,byteOffset=len(raw),byteLength=len(data)))
    raw.extend(data)
    raw.extend(b'\0'*(-len(data)%4))
    return len(g['bufferViews'])-1
def acc(a,code=5126,bornes=False):
    a=np.asarray(a,dtype={5121:'u1',5123:'<u2',5126:'<f4'}[code])
    n=a.shape[1] if a.ndim==2 else 1
    desc=dict(type=['','SCALAR','VEC2','VEC3','VEC4'][n],componentType=code,count=len(a),bufferView=vue(a.tobytes()))
    if bornes: desc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
    g['accessors'].append(desc)
    return len(g['accessors'])-1
def unitaire(x):
    return x/np.maximum(np.linalg.norm(x,axis=1,keepdims=True),1e-10)
def doux(x):
    t=np.clip(x,0.,1.)
    return t*t*(3-2*t)
def moy(a,i,n):
    m=np.zeros((n,a.shape[1]))
    np.add.at(m,i,a)
    return m/np.maximum(1,np.bincount(i,minlength=n)[:,None])
def bords(tr):
    return np.stack((tr,tr[:,[1,2,0]]),axis=2).reshape(-1,2)
def voisins(a,tr):
    e=bords(tr)
    return moy(a[e[:,1]],e[:,0],len(a))
def couleur(c):
    return np.clip(c/255,0,1)**2.2

pts=donnees(165,3).astype(float)
uv=donnees(167,2)
tri=donnees(pr['indices'],1).astype(int).reshape(-1,3)
skin=np.zeros((len(pts),18))
np.add.at(skin,(np.arange(len(pts))[:,None],donnees(162,4)),donnees(164,4))
inv=donnees(g['skins'][0]['inverseBindMatrices'],16)[0].reshape(4,4).T
origine=np.linalg.inv(inv)[:3,3]
echelle=1/inv[0,0]
pos=(pts-origine)/echelle
# Re-souder les sommets scindés aux milliers de coutures UV avant chaque lissage.
_,id0=np.unique(pts.round(5),axis=0,return_inverse=True)
id0=id0.reshape(-1)
nt=int(id0.max())+1
p=moy(pos,id0,nt)
poids=moy(skin,id0,nt)
tr=id0[tri]
angles=uv[tri]
img=g['images'][g['textures'][0]['source']]
v=g['bufferViews'][img['bufferView']]
atlas=cv2.imdecode(np.frombuffer(raw[v['byteOffset']:v['byteOffset']+v['byteLength']],np.uint8),1)[:,:,::-1]
# Prélèvements à l'intérieur des îlots, hors des marges blanches.
ref=(angles*.72+angles.mean(1,keepdims=True)*.28)*np.array([atlas.shape[1],atlas.shape[0]])
u,v=np.clip(ref.astype(int),0,atlas.shape[0]-1).transpose(2,0,1)
rgb=moy(atlas[v,u].reshape(-1,3),tr.flatten(),nt)
rgb=.69*rgb+.31*voisins(rgb,tr)

# Subdivision 1 vers 4. Les deux côtés d'une couture partagent les mêmes
# points médians et le même poids des os mais chacun garde ses coordonnées UV.
ed,ind=np.unique(np.sort(bords(tr),axis=1),axis=0,return_inverse=True)
ab,bc,ca=(ind.reshape(-1,3)+nt).T
a,b,c=tr.T
tr=np.vstack([np.c_[a,ab,ca],np.c_[ab,b,bc],np.c_[ca,bc,c],np.c_[ab,bc,ca]])
def prolonger(x): return np.vstack([x,x[ed].mean(1)])
def paire(a,b,c): return np.stack([a,b,c],axis=1)
a,b,c=angles.transpose(1,0,2)
ab,bc,ca=(a+b)*.5,(b+c)*.5,(c+a)*.5
angles=np.vstack([paire(a,ab,ca),paire(ab,b,bc),paire(ca,bc,c),paire(ab,bc,ca)])
p,poids,rgb=map(prolonger,(p,poids,rgb))
origine_p=p.copy()
vmin,vmax=p.min(0),p.max(0)
for facteur in [.46,.38,.28]:
    coefficient=np.where((p[:,2]>.297)&(p[:,1]>.40),.42,1.)
    coefficient*=np.where(p[:,1]<.155,1.22,1.)
    p+=facteur*coefficient[:,None]*(voisins(p,tr)-p)
# Les repères de pose, l'enveloppe extérieure et les contacts ne changent pas.
p=(p-p.min(0))/(p.max(0)-p.min(0))*(vmax-vmin)+vmin
p[:,1]=np.where(origine_p[:,1]<.014,origine_p[:,1],p[:,1])
# Position des quatre contacts de la version de jeu et axe du canon.
appuis=[(.122,.251,-.21),(.269,.231,.22),(.018,-.198,.04),(.224,-.245,.19)]
def courbe(y,centre,rayon):
    return np.exp(-((y-centre)/rayon)**2)

# Modifier la silhouette de la chair sans repousser les coussinets ni déplacer les os.
# Le carpe se détache du coude. Le jarret pointe à l'inverse de l'articulation du genou.
for k,(cx,cz,angle) in enumerate(appuis):
    os=np.arange(3)+[11,14,2,5][k]
    h=p[:,1]
    influence=(poids[:,os].sum(1)*doux((h-.018)/.047)*(1-doux((h-.232)/.077)))
    influence*=doux((p[:,2]+.347)/.039)
    if k<2:
        # L'avant-bras s'amincit sous le coude puis se gonfle au poignet.
        axe_x,axe_z=[(.131,.211),(.254,.193)][k]
        retrait=-.021* courbe(h,.249,.05)
        avance=.013*courbe(h,.108,.042)+.005*courbe(h,.06,.040)
        largeur=1.-.24*courbe(h,.163,.047)-.21*courbe(h,.069,.023)+.06*courbe(h,.106,.017)
        flexion=retrait+avance
        axe_x+=.003*(-1 if k==0 else 1)*courbe(h,.085,.044)
    else:
        axe_x,axe_z=[(.033,-.239),(.195,-.285)][k-2]
        # Deux cassures douces dans le profil, de part et d'autre du jarret.
        flexion=-.027*courbe(h,.143,.034)+.020*courbe(h,.227,.044)+.008*courbe(h,.065,.028)
        largeur=1.-.22*courbe(h,.091,.037)+.08*courbe(h,.144,.017)-.10*courbe(h,.184,.023)
    p[:,0]+=(p[:,0]-axe_x)*(largeur-1)*influence
    p[:,2]+=((p[:,2]-axe_z)*(largeur-1)+flexion)*influence
    # Creux entre le carpe ou le tarse et la base des doigts.
    p[:,0]+=(.004 if k%2 else -.004)*influence*courbe(h,.13,.073)
rgb=.78*rgb+.22*voisins(rgb,tr)
x,y,z=p.T
corps=tr.copy()
no=np.zeros_like(p)
normales=np.cross(p[tr[:,1]]-p[tr[:,0]],p[tr[:,2]]-p[tr[:,0]])
for j in range(3): np.add.at(no,tr[:,j],normales)
no=unitaire(no)
for _ in range(3):
    no=unitaire(no*.49+voisins(no,tr)*.51)
no[np.linalg.norm(no,axis=1)<.5]=[0.,1.,0.]

# Grisonner les jarres, assombrir les bas de pattes, préserver le plastron.
gris=rgb.mean(1,keepdims=True)
rgb=(.75*rgb+.25*gris)*[.88,.97,1.04]+[5.,4.,5.]
bas=(1-doux((y-.104)/.112))*doux((z+.36)/.056)
rgb=rgb*(1-bas[:,None])+bas[:,None]*([41.,34.,32.]+.12*gris)
orbites=[([.0666,.5673,.5336],[-.19,.15,.97]),([.0117,.5586,.4872],[-.98,.11,.14])]
for centre,direction in orbites:
    rayon=np.linalg.norm((p-centre)/[.035,.021,.033],axis=1)
    rgb*=1-.56*np.exp(-rayon**2)[:,None]
rgb*=1-.76*np.exp(-np.linalg.norm((p-[-.009,.51,.555])/[.027,.023,.024],axis=1)**2)[:,None]
teinte=couleur(rgb*1.20)
fourrure=np.c_[.5-z*.76+x*.138,.95-y*1.13-.25*x-.19*z]
# Enveloppe des quatre coussinets et doigts. Même influence squelettique que la patte.
nouveaux=[]
for k,(cx,cz,angle) in enumerate(appuis):
    d=np.array([np.sin(angle),0,np.cos(angle)])
    lat=np.array([np.cos(angle),0,-np.sin(angle)])
    centre=np.array([cx,.023,cz])
    po=poids[np.argmin(np.linalg.norm(p-centre,axis=1))]
    # Le dessus de la patte descend en pente continue depuis l'arrière du métacarpe.
    # Les doigts centraux portent plus en avant, les latéraux sont plus courts.
    formes=[(-.008,.036,.0,.029,.024,.044,.41,[58.,49.,43.]),
            (-.002,.015,.0,.026,.008,.032,.0,[33.,28.,26.])]
    for doigt in [-1.5,-.5,.5,1.5]:
        central=abs(doigt)<1.
        formes.append((.026 if central else .019,.022 if central else .021,doigt*.0143,
                       .0099,.016 if central else .014,.022 if central else .019,.15,[52.,44.,40.]))
        formes.append((.032 if central else .025,.0108,doigt*.0143,
                       .0086,.0048,.012,.0,[32.,27.,26.]))
    for avant,hauteur,cote,rx,ry,rz,pente,base in formes:
        r=centre+d*avant+lat*cote
        r[1]=hauteur
        taille=np.array([rx,ry,rz])
        dep=len(p)+len(nouveaux)
        for i,beta in enumerate(np.linspace(-1.54,1.54,7)):
            for j,theta in enumerate(np.arange(10)*np.pi/5):
                q=np.array([np.cos(beta)*np.sin(theta),np.sin(beta),np.cos(beta)*np.cos(theta)])
                vertical=np.array([0.,1.,0.])
                mat=np.column_stack([lat,vertical*np.cos(pente)+d*np.sin(pente),d*np.cos(pente)-vertical*np.sin(pente)])
                pt=r+mat@(taille*q)
                pt[1]=max(.007,pt[1])
                n=mat@(q/taille); n/=np.linalg.norm(n)
                nouveaux.append((pt,n,po,couleur(np.array(base)*(1+.12*q[1])),[.5-pt[2]*.75,.91-pt[1]]))
                if i:
                    a=dep+i*10+j; b=dep+i*10+(j+1)%10
                    corps=np.vstack([corps,[a-10,b-10,b],[a-10,b,a]])
def detail(centre,axe,taille,teinte):
    global corps
    axe=np.array(axe,dtype=float); axe/=np.linalg.norm(axe)
    lat=np.cross([0,1.,0],axe); lat/=np.linalg.norm(lat)
    mat=np.column_stack([lat,np.cross(axe,lat),axe])
    po=poids[np.argmin(np.linalg.norm(p-centre,axis=1))]
    dep=len(p)+len(nouveaux)
    faces=[]
    for i,beta in enumerate(np.linspace(-1.565,1.565,9)):
        for j,theta in enumerate(np.arange(14)*np.pi/7):
            q=np.array([np.cos(beta)*np.sin(theta),np.sin(beta),np.cos(beta)*np.cos(theta)])
            pt=centre+mat@(taille*q)
            n=mat@(q/taille); n/=np.linalg.norm(n)
            nouveaux.append((pt,n,po,couleur(np.array(teinte,dtype=float)),[.22,.47]))
            if i:
                a=dep+i*14+j; b=dep+i*14+(j+1)%14
                faces.extend([[a-14,b-14,b],[a-14,b,a]])
    corps=np.vstack([corps,faces])
for cen,ax in orbites:
    cen=np.asarray(cen); ax=np.asarray(ax)
    detail(cen,ax,[.0135,.0078,.006],[38,24,17])
    detail(cen+ax*.003,ax,[.007,.0065,.0048],[154,89,29])
    detail(cen+ax*.006,ax,[.0034,.005,.0028],[13,10,9])
    detail(cen+ax*.008+[0,.002,0],ax,[.0013,.0012,.0012],[255,255,255])
detail(np.array([-.008,.508,.549]),[-.7,.1,.7],[.014,.011,.011],[32,26,24])
p,no,poids,teinte,fourrure=[np.vstack([u,np.array(v)]) for u,v in zip((p,no,poids,teinte,fourrure),zip(*nouveaux))]
assert np.allclose(p.min(0),vmin) and np.allclose(p.max(0),vmax)
assert np.isfinite(p).all()

def surface(ids,tr,tex,couleurs,mt):
    pp=p[ids]*echelle+origine
    ordre=np.argsort(-poids[ids],axis=1)[:,:4]
    w=np.take_along_axis(poids[ids],ordre,axis=1)
    w/=np.maximum(1e-10,w.sum(1,keepdims=True))
    assert np.min(w.sum(1))>.999
    at=dict(POSITION=acc(pp,bornes=True),NORMAL=acc(no[ids]),JOINTS_0=acc(ordre,5121),
            WEIGHTS_0=acc(w),COLOR_0=acc(couleurs),TEXCOORD_0=acc(tex))
    return dict(attributes=at,indices=acc(tr.flatten(),5123),mode=4,material=mt)

# Un seul échantillonnage de la texture de pelage sur l'ensemble de la peau.
# Pas de normal map de l'ancienne décimation, qui réintroduirait ses facettes.
rng=np.random.default_rng(864)
h,w=1024,1536
j,i=np.mgrid[:h,:w].astype('f')
def bruit(a,b):
    return cv2.resize(rng.standard_normal((b,a)).astype('f'),(w,h),interpolation=cv2.INTER_CUBIC)
flux=j-.21*i+9*bruit(7,7)+2.3*bruit(19,20)
poil=np.full((h,w),205.,'f')
for taille,contraste in [(9,15),(28,13),(55,9)]:
    m=cv2.blur(rng.standard_normal((h,w)).astype('f'),(taille,1))*np.sqrt(taille)
    poil+=contraste*cv2.remap(m,i,flux+5*bruit(8,7),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
poil+=9*bruit(29,21)+7*bruit(122,68)
jpg=cv2.imencode('.jpg',np.clip(poil,74,255).astype('uint8'),[cv2.IMWRITE_JPEG_QUALITY,94])[1].tobytes()
g['images'].append(dict(name='PelageHiver',mimeType='image/jpeg',bufferView=vue(jpg)))
g['textures'].append(dict(source=len(g['images'])-1,sampler=0))
g['materials']=[dict(name='Renard-'+nom,doubleSided=True,pbrMetallicRoughness={
    'baseColorTexture':{'index':index},'metallicFactor':0.,'roughnessFactor':.91})
    for nom,index in [('Soies',len(g['textures'])-1)]]
corps_id,corps_index=np.unique(corps,return_inverse=True)
g['meshes'][0]['primitives']=[
    surface(corps_id,corps_index,fourrure[corps_id],teinte[corps_id],0)]
g['buffers'][0]['byteLength']=len(raw)
texte=json.dumps(g,separators=(',',':')).encode('utf-8')
texte+=b' '*(-len(texte)%4)
(rep/'renard.glb').write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(texte)+len(raw),len(texte),0x4e4f534a)+texte+
                               struct.pack('<II',len(raw),0x004e4942)+raw)
print('Triangles',len(corps),'bornes',p.min(0),p.max(0))
