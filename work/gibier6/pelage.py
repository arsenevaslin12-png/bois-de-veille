"""Reproduction depuis la version fusionnée e192aef, dans le dossier du jeu.
Aucune ressource externe. Le rig et les actions d'origine sont conservés.
"""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
import json,struct,io,subprocess,sys
BASE=Path(__file__).resolve().parents[2]
SORTIE=BASE/'work/tests'
FICHIERS=['cerf','biche','loup','renard','sanglier','lievre']
def unitaire(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-10)
class Animal:
    def __init__(self,e):
        self.e=e
        self.path=BASE/'jeu/modeles'/f'{e}.glb'
        data=subprocess.check_output(['git','show','e192aef:jeu/modeles/'+e+'.glb'],cwd=BASE)
        n=20+struct.unpack_from('<I',data,12)[0]
        self.g=g=json.loads(data[20:n])
        self.bin=bytearray(data[n+8:])
        self.primitives=g['meshes'][0]['primitives']
        self.nom=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
        self.offset=self.arr(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        monde={}
        def parcours(i,repere):
            n=g['nodes'][i]
            x,y,z,w=n.get('rotation',[0,0,0,1])
            local=np.eye(4)
            local[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],
             [2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@np.diag(n.get('scale',[1,1,1]))
            local[:3,3]=n.get('translation',[0,0,0])
            monde[i]=repere@local
            for j in n.get('children',[]): parcours(j,monde[i])
        for i in g['scenes'][0]['nodes']: parcours(i,np.eye(4))
        self.matrices=np.stack([monde[i] for i in g['skins'][0]['joints']])@self.offset
        self.mat=self.matrices[0]
        self.inv=np.linalg.inv(self.mat)
        self.rng=np.random.default_rng(311+FICHIERS.index(e))
        self.charger(0)
    def charger(self,index):
        self.p=p=self.primitives[index]
        self.a=a={k:self.arr(j) for k,j in p['attributes'].items()}
        self.faces=self.arr(p['indices']).reshape(-1,3)
        self.pts=a['POSITION']@self.mat[:3,:3].T+self.mat[:3,3]
        self.norm=unitaire(a['NORMAL']@self.mat[:3,:3].T)
        self.joints=a['JOINTS_0']
        self.poids=a['WEIGHTS_0']
        self.dominant=np.take_along_axis(self.joints,np.argmax(self.poids,axis=1)[:,None],axis=1).ravel()
        self.os=np.array(self.nom)[self.dominant]
    def arr(self,j):
        a=self.g['accessors'][j]; b=self.g['bufferViews'][a['bufferView']]
        n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        typ=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        return np.ndarray((a['count'],n),typ,buffer=self.bin,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',typ.itemsize*n),typ.itemsize))
    def ajouter(self,tableau,genre):
        tableau=np.ascontiguousarray(tableau)
        b=bytes(self.bin)
        base=len(b)+(-len(b)%4)
        self.bin=bytearray(b+b'\0'*(-len(b)%4)+tableau.tobytes())
        view={'buffer':0,'byteOffset':base,'byteLength':tableau.nbytes}
        self.g['bufferViews'].append(view)
        acc={'type':genre,'componentType':{'uint8':5121,'uint16':5123,'uint32':5125,'float32':5126}[str(tableau.dtype)],'count':len(tableau),'bufferView':len(self.g['bufferViews'])-1}
        if genre=='VEC3':
            acc.update(min=tableau.min(0).tolist(),max=tableau.max(0).tolist())
        self.g['accessors'].append(acc)
        return len(self.g['accessors'])-1
    def photo(self):
        pbr=self.g['materials'][0]['pbrMetallicRoughness']
        image=self.g['images'][self.g['textures'][pbr['baseColorTexture']['index']]['source']]
        view=self.g['bufferViews'][image['bufferView']]
        data=self.bin[view['byteOffset']:view['byteOffset']+view['byteLength']]
        texture=np.asarray(Image.open(io.BytesIO(data)).convert('RGB'))
        uv=self.a['TEXCOORD_0']
        c=texture[(uv[:,1]*texture.shape[0]).astype(int)%texture.shape[0],(uv[:,0]*texture.shape[1]).astype(int)%texture.shape[1]].astype(float)
        if 'COLOR_0' in self.a:
            v=self.a['COLOR_0'][:,:3].astype(float)
            if np.max(v)>2: v/=65535
            c*=np.power(v.clip(0,1),.45)
        return c
    def diagnostic(self):
        c=self.photo()
        print(self.e,'matrice',self.mat.round(3),'ecart',abs(self.matrices-self.mat).max().round(4),'boîte',self.pts.min(0).round(3),self.pts.max(0).round(3))
        im=Image.new('RGB',(1400,660),(108,116,122));draw=ImageDraw.Draw(im)
        x,y,z=self.pts.T
        iz,iy,largeur={'cerf':(.68,1.43,.93),'biche':(.68,1.43,.93),'loup':(.54,.84,.51),'lievre':(.117,.292,.251),'renard':(.39,.5,.456),'sanglier':(.592,.53,.683)}[self.e]
        for face in [-1,1]:
            ecran=np.stack([(z-iz)*670/largeur+350+(face+1)*350,330-(y-iy)*670/largeur],axis=1)
            f=self.faces
            for t in f[np.argsort(x[f].mean(1)*face)]:
                q=ecran[t]
                if (q[:,1].min()>658 or q[:,1].max()<2 or q[:,0].min()>700+(face+1)*350 or q[:,0].max()<(face+1)*350):continue
                couleur=tuple(np.clip(c[t].mean(0)*1.3,0,255).astype(int))
                draw.polygon([tuple(pt) for pt in q],couleur)
            for k in range(-4,5):
                if k%2!=0:continue
                coord=350+67*k+(face+1)*350
                draw.text((coord,4),str(round(iz+largeur*k/10,3)),fill='white')
                draw.text((7+(face+1)*350,330-67*k),str(round(iy+largeur*k/10,3)),fill='white')
        im.save(SORTIE/(self.e+'-face.png'))
    def sauver(self):
        self.g['buffers'][0]['byteLength']=len(self.bin)
        data=bytes(self.bin)+b'\0'*(-len(self.bin)%4)
        j=json.dumps(self.g,separators=(',',':'),ensure_ascii=False).encode()
        j+=b' '*(-len(j)%4)
        self.path.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(j)+len(data),len(j),0x4e4f534a)+j+struct.pack('<II',len(data),0x004e4942)+data)
if __name__=='__main__' and 'diagnostic' in sys.argv:
    for e in FICHIERS:
        a=Animal(e)
        a.diagnostic()

def retoucher_appuis(a):
    # La plante d'un pied de lièvre peut être liée aux DEUX pattes ou à la
    # queue par l'ancien auto-rig. Garder les articulations au-dessus du tarse.
    seuil={'cerf':.046,'biche':.046,'loup':.036,'lievre':.023}.get(a.e)
    if not seuil: return
    y=a.pts[:,1]
    for nom in np.unique(a.os[y<seuil*1.9]):
        if nom.startswith(('front','rear')):
            suffixe=nom[-2:]
            os='frontHorselink' if nom.startswith('front') and a.e=='loup' else ('frontFoot' if nom.startswith('front') else 'rearFoot')
            cible=a.nom.index(os+suffixe)
        elif nom.startswith('pied'): cible=a.nom.index(nom)
        else: continue
        masque=(a.os==nom)&(y<seuil*1.9)
        for k in np.flatnonzero(masque):
            t=np.clip((y[k]/seuil-1.)/.9,0,1)
            t=t*t*(3-2*t)
            masse=np.zeros(len(a.nom))
            np.add.at(masse,a.joints[k],a.poids[k]*t)
            masse[cible]+=1-t
            ids=np.argsort(-masse)[:4]
            a.joints[k]=ids
            a.poids[k]=masse[ids]/masse[ids].sum()
    # La queue de la pose assise ne doit pas traîner sous le bassin au bond.
    if a.e=='lievre':
        pos=a.a['POSITION']
        poids=(a.poids*(a.joints==a.nom.index('queue'))).sum(1)
        pos[:,1]+=.15*poids
        a.g['accessors'][a.p['attributes']['POSITION']]['max']=pos.max(0).tolist()
        a.charger(0)

def surface(a,nom,xyz,norm,couleurs,os,masse,faces,rugosite,uv=None):
    points=xyz@a.inv[:3,:3].T+a.inv[:3,3]
    donnees={'POSITION':a.ajouter(points.astype('f'),'VEC3'),'NORMAL':a.ajouter(unitaire(norm).astype('f'),'VEC3'),
        'COLOR_0':a.ajouter(np.clip(couleurs,0,1).astype('f'),'VEC3'),'JOINTS_0':a.ajouter(os.astype('uint8'),'VEC4'),
        'WEIGHTS_0':a.ajouter(masse.astype('f'),'VEC4')}
    mat={'name':nom,'doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0.,'roughnessFactor':rugosite}}
    if uv is not None:
        donnees['TEXCOORD_0']=a.ajouter(uv.astype('f'),'VEC2')
        mat['pbrMetallicRoughness']['baseColorTexture']=a.g['materials'][0]['pbrMetallicRoughness']['baseColorTexture']
    a.g['materials'].append(mat)
    a.primitives.append(dict(attributes=donnees,indices=a.ajouter(faces.flatten().astype('uint16'),'SCALAR'),mode=4,material=len(a.g['materials'])-1))

def meches(a):
    quantite,mm,hauteur,limite,limite_y={
        'cerf':(3600,35,.54,.734,1.58),'biche':(2280,16,.54,.59,1.36),
        'loup':(3510,22,.201,.527,.96),'lievre':(1850,12,.052,.11,.342),
        'renard':(3890,24,.135,.38,.627),'sanglier':(3100,39,.235,.545,.83)}[a.e]
    rng=a.rng
    p=a.pts[a.faces]
    centre=p.mean(1)
    aire=np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1)
    selection=(centre[:,1]>hauteur)&(centre[:,1]<limite_y)&(centre[:,2]<limite)
    proba=aire*selection*(1.+.62*(centre[:,1]>hauteur*1.8))
    f=a.faces[rng.choice(len(proba),quantite,p=proba/proba.sum())]
    coef=rng.exponential(size=(quantite,3));coef/=coef.sum(1,keepdims=True)
    def interp(data): return (data[f]*coef[:,:,None]).sum(1)
    n=unitaire(interp(a.norm));racine=interp(a.pts)
    # Cou et fanon poussent vers le bas. Le long du dos et des flancs,
    # les poils s'inclinent vers la croupe. Les sous-poils sont plus courts.
    sens=rng.normal(0,.15,(quantite,3))+np.array([.0,-.52,-.96])
    sens[racine[:,2]>limite*.57,1]-=.75
    sens[racine[:,2]<-.04,2]-=.33
    tangent=unitaire(sens-n*(sens*n).sum(1,keepdims=True))
    lateral=unitaire(np.cross(tangent,n))
    longueur=rng.uniform(.55,1.42,(quantite,1))*mm*.001
    largeur=longueur*rng.uniform(.035,.099,(quantite,1))
    cote=rng.uniform(-.42,.42,(quantite,1))
    bord=lateral*largeur+n*cote*largeur
    base=racine-n*longueur*.04
    sommet=racine+longueur*(tangent*.88+n*rng.uniform(.23,.52,(quantite,1)))
    xyz=np.stack([base-bord,base+bord,sommet],1).reshape(-1,3)
    normale=np.stack([n-lateral*.16,n+lateral*.16,n+tangent*.19],1).reshape(-1,3)
    uv=interp(a.a['TEXCOORD_0'])
    tex=np.stack([uv+[-.0005,0],uv+[.0005,0],uv+[0,.002]],1).reshape(-1,2)
    couleur=np.ones((quantite,3))
    if 'COLOR_0' in a.a:
        col=a.a['COLOR_0'][:,:3].astype(float)
        if col.max()>2: col/=65535.
        couleur*=interp(col)
    couleur*=np.array(a.g['materials'][0]['pbrMetallicRoughness'].get('baseColorFactor',[1,1,1]))[:3]
    couleur*=rng.uniform(.68,1.11,(quantite,1))
    couleurs=np.stack([couleur*.65,couleur*.8,couleur*1.26],1).reshape(-1,3)
    # Reconstituer les quatre principales influences à la racine.
    w=np.zeros((quantite,len(a.nom)))
    for i in range(3):
        np.add.at(w,(np.arange(quantite)[:,None],a.joints[f[:,i]]),a.poids[f[:,i]]*coef[:,i,None])
    os=np.argsort(-w,1)[:,:4]; masse=np.take_along_axis(w,os,axis=1)
    masse/=masse.sum(1,keepdims=True)
    surface(a,'Jarres-hiver',xyz,normale,couleurs,os.repeat(3,0),masse.repeat(3,0),np.arange(quantite*3),.95,tex)

def yeux(a):
    # Mesures prises dans le plan tangent au crâne à partir des deux profils
    # projetés et texturés avec les UV d'origine. Le chanfrein est asymétrique.
    profils={
        'cerf':([([.04025,1.565,.84325],[-.81,.06,.579]),([.23207,1.56125,.7645],[.944,.03,.325])],.021,.013,[.103,.046,.017],.81,.32),
        'loup':([([-.0901,.876,.6435],[-.582,.02,.809]),([.0084,.8805,.645],[.562,.04,.822])],.016,.009,[.132,.063,.023],.435,.628),
        'lievre':([([-.03098,.31835,.16098],[-.93,.11,.34]),([.03155,.31694,.16346],[.86,.11,.49])],.0116,.0093,[.059,.028,.011],.62,.65),
        'renard':([([.0666,.5673,.5336],[-.19,.15,.97]),([.0117,.5586,.4872],[-.98,.11,.14])],.0105,.0067,[.085,.024,.009],.34,.731),
        'sanglier':([([s*.107,.569,.526],[s*.89,.13,.43]) for s in (-1,1)],.014,.011,[.119,.057,.024],.42,.59)}
    liste,rx,ry,brun,px,py=profils['cerf' if a.e=='biche' else a.e]
    pts=[];normales=[];couleurs=[];triangles=[];joints=[];poids=[]
    for centre,direction in liste:
        n=unitaire(np.array(direction)); lat=unitaire(np.cross([0,1,0],n));haut=np.cross(n,lat)
        p=np.array(centre)+n*{'sanglier':.018,'renard':.005,'lievre':.0003,'loup':.0010}.get(a.e,.0015)
        f=a.faces
        tri=a.pts[f]
        origine=np.array(centre)
        centre_plan=(tri-origine)@np.column_stack([lat,haut])
        v0,v1,v2=centre_plan.transpose(1,0,2)
        def det(x,y):return x[:,0]*y[:,1]-x[:,1]*y[:,0]
        d=det(v1-v0,v2-v0)
        id_ok=abs(d)>1e-10
        d[~id_ok]=1
        bary=np.stack([det(v1,v2),det(v2,v0),det(v0,v1)],1)/d[:,None]
        distance=((tri-origine)@n*bary).sum(1)
        index=np.argmin(np.where(id_ok&(bary.min(1)>-1.e-5),abs(distance),np.inf))
        influence=np.zeros(len(a.nom))
        for k in range(3):
            j=f[index,k]
            np.add.at(influence,a.joints[j],a.poids[j]*bary[index,k])
        if a.e=='sanglier':
            influence[:]=0;influence[a.nom.index('tete')]=1.
        ids=np.argsort(-influence)[:4]; poids_loc=influence[ids]/influence[ids].sum()
        # Dôme cornéen, anneau limbique et pupille orientée par espèce.
        count=28
        for ring,r in enumerate([.001,.25,.5,.75,.9,1.,1.15]):
            dep=len(pts)
            for k in range(count):
                theta=2*np.pi*k/count
                xx=np.cos(theta);yy=np.sin(theta)
                if ring<3:
                    t=.002 if ring==0 else .97 if ring==1 else 1.07
                    x=xx*t*px;y=yy*t*py
                else:
                    x=xx*r;y=yy*r*(1.-abs(xx)*.17)
                d=x*x+y*y
                courbe=(1.-d)*ry*.54
                if ring==6: courbe=-ry*.71
                pts.append(p+lat*rx*x+haut*ry*y+n*courbe)
                normales.append(unitaire(n+lat*x*.59+haut*y*.88))
                c=np.array(brun)*(.83+.222*np.sin(k*17.31)) if ring in [2,3] else np.array([.008,.005,.003])
                couleurs.append(c)
                joints.append(ids);poids.append(poids_loc)
                if ring:
                    j=dep+k;h=dep+(k+1)%count
                    triangles.extend([(j-count,j,h),(j-count,h,h-count)])
    surface(a,'Cornee-humide',np.array(pts),np.array(normales),np.array(couleurs),np.array(joints),np.array(poids),np.array(triangles),.134)

if __name__=='__main__' and ('produire' in sys.argv or 'verifier' in sys.argv):
    from finition import peau,museau
    from anatomie import modeler,membres
    for e in FICHIERS:
        a=Animal(e)
        retoucher_appuis(a)
        modeler(a)
        peau(a)
        meches(a)
        yeux(a)
        museau(a,surface)
        membres(a,surface)
        if 'produire' in sys.argv and (len(sys.argv)==2 or e in sys.argv): a.sauver()
        for p in a.primitives:
            pos=a.arr(p['attributes']['POSITION'])
            assert a.arr(p['indices']).max()<len(pos)
            assert all(len(a.arr(k))==len(pos) and np.isfinite(a.arr(k)).all() for k in p['attributes'].values())
            assert np.max(abs(a.arr(p['attributes']['WEIGHTS_0']).sum(1)-1.))<.001
        print(e, len(a.bin), 'octets de données')
        print(e, len(a.primitives), a.path.stat().st_size)
