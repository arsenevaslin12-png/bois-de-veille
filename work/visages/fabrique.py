"""Quatre têtes MakeHuman adaptées au squelette reçu de Bois de Veille.
Exécuter depuis la racine de la mission après collecte.py. Ne touche jamais au jeu.
"""
import io, struct, json, zipfile
from PIL import Image
import numpy as np
import cv2
cv2.setNumThreads(2)
from pathlib import Path
from collections import defaultdict
W=Path(__file__).resolve().parent
RACINE=W.parents[1]
def obj(nom):
    v=[];vt=[];f=defaultdict(list);g="defaut"
    for l in (W/nom).read_text(encoding="utf-8").splitlines():
        t=l.split()
        if not t: continue
        if t[0]=="v": v.append(list(map(float,t[1:4])))
        if t[0]=="vt": vt.append([float(t[1]),1-float(t[2])])
        if t[0]=="g": g=t[1]
        if t[0]=="f":
            ids=np.array([[int(a)-1 for a in b.split("/")[:2]] for b in t[1:]])
            for i in range(1,len(ids)-1): f[g].append(ids[[0,i,i+1]])
    return np.array(v),np.array(vt),{g:np.array(q) for g,q in f.items()}

base,uv,groupes=obj("base.obj")
E,eu,eg=obj("low-poly.obj")
oeil=np.array([int(l) for l in (W/"low-poly.mhclo").read_text(encoding="utf8").split("verts 0")[1].strip().splitlines() if l.strip().isdigit()])
def morph(d):
    v=base.copy()
    for nom,t in d.items():
        a=np.loadtxt(W/(nom+".target"))
        if a.size:
            v[a[:,0].astype(int)]+=a[:,1:]*t
    return v

def centre(v,nom):
    return v[np.unique(groupes[nom][:,:,0])].mean(axis=0)

def saturation(q):
    return np.clip(q,0.,1.)


def ease(q,a,b):
    f=saturation((q-a)/(b-a))
    return f*f*(3.-2.*f)


def unitaire(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-10)


def normales(p,f):
    t=p[f]
    n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    out=np.zeros_like(p)
    for i in range(3):np.add.at(out,f[:,i],n)
    return unitaire(out)


def srgb_linear(rgb):
    rgb=saturation(np.array(rgb)/255.)
    return np.where(rgb<.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)


def image_jpg(im,q=94):
    stream=io.BytesIO()
    im.convert("RGB").save(stream,format="JPEG",quality=q,subsampling=0,optimize=True)
    return stream.getvalue()


def charger(source):
    raw=source.read_bytes()
    taille=struct.unpack_from("<I",raw,12)[0]
    return json.loads(raw[20:20+taille]),bytearray(raw[28+taille:])


def table(d,b,i):
    a=d['accessors'][i]
    q=d['bufferViews'][a['bufferView']]
    dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
    dim={'VEC3':3,'VEC4':4,'VEC2':2,'SCALAR':1,'MAT4':16}[a['type']]
    return np.ndarray((a['count'],dim),dt,buffer=b,offset=a.get('byteOffset',0)+q.get('byteOffset',0),strides=(q.get('byteStride',dim*np.dtype(dt).itemsize),np.dtype(dt).itemsize)).copy()


class Trappeur:
    def __init__(self,index):
        self.idx=index
        self.d,self.b=charger(RACINE/"jeu/modeles/trappeur.glb")
        d=self.d
        self.os=[d["nodes"][i]["name"] for i in d["skins"][0]["joints"]]
        self.head,self.neck=[self.os.index(q) for q in ["head","neck_01"]]
        self.inv=table(d,self.b,d["skins"][0]["inverseBindMatrices"]).reshape((-1,4,4)).transpose(0,2,1)
        self.pose=np.linalg.inv(self.inv[self.head])
        # Supprimer seulement les triangles de l'ancienne tête. Certains
        # matériaux (cuir, laiton) sont partagés entre la veste et la toque.
        self.primitives=[]
        for a in d['meshes'][0]['primitives']:
            ix=table(d,self.b,a["indices"]).reshape((-1,3))
            joints=table(d,self.b,a["attributes"]["JOINTS_0"])
            ancien=np.isin(joints[:,0],[self.head,self.neck])
            if ancien.all():continue
            if ancien.any():
                ix=ix[~ancien[ix].any(axis=1)]
                if not len(ix):continue
                a['indices']=self.donnee(ix.ravel().astype("<u2"),"SCALAR",True)
            self.primitives.append(a)
        d["meshes"][0]["primitives"]=self.primitives
        d["meshes"][0]["name"]=f"Trappeur_{index+1}"
        d["asset"]["copyright"]="Bois de Veille. Visage dérivé de données MakeHuman CC0"
        self.textures={}
        # Noms propres aux GLB pour que l'import Godot n'écrase aucun voisin.
        for im in d["images"]: im["name"]=f"BV{index+1}_"+im.get("name","Tissu")

    def paquets(self,raw):
        self.b+=b"\x00"*(-len(self.b)%4)
        q=dict(buffer=0,byteOffset=len(self.b),byteLength=len(raw))
        self.b+=raw
        self.d["bufferViews"].append(q)
        return len(self.d["bufferViews"])-1

    def donnee(self,arr,typ,bornes=False):
        a=np.ascontiguousarray(arr)
        c={"uint16":5123,"float32":5126,"uint8":5121,"uint32":5125}[str(a.dtype)]
        el=dict(bufferView=self.paquets(a.tobytes()),type=typ,componentType=c,count=len(a))
        if bornes:
            el['min']=np.atleast_1d(np.min(a,axis=0)).tolist()
            el['max']=np.atleast_1d(np.max(a,axis=0)).tolist()
        self.d["accessors"].append(el)
        return len(self.d["accessors"])-1

    def texture(self,nom,im):
        if nom in self.textures:return self.textures[nom]
        raw=image_jpg(im) if isinstance(im,Image.Image) else im
        img=dict(name=f"BV{self.idx+1}_{nom}",bufferView=self.paquets(raw),mimeType="image/jpeg")
        self.d["images"].append(img)
        self.d["textures"].append(dict(source=len(self.d["images"])-1))
        self.textures[nom]=len(self.d["textures"])-1
        return self.textures[nom]

    def mat(self,nom,rgb=(255,255,255),tex=None,normal=None,rug=.84,deux=False):
        pbr=dict(baseColorFactor=[*srgb_linear(rgb).tolist(),1.],metallicFactor=.0,roughnessFactor=rug)
        if tex is not None:pbr["baseColorTexture"]=dict(index=tex)
        m=dict(name="BV_"+nom,pbrMetallicRoughness=pbr,doubleSided=deux)
        if normal is not None:m["normalTexture"]=dict(index=normal,scale=.48)
        self.d['materials'].append(m)
        return len(self.d['materials'])-1

    def ajouter(self,p,f,mat,uv=None,n=None,c=None,cou=False,ancrage=None):
        p=np.array(p)
        n=normales(p,f) if n is None else np.array(n)
        n[np.linalg.norm(n,axis=1)<1.e-7]=[0.,1.,0.]
        # La dernière couronne se referme sur un seul pôle.
        t=p[f]
        f=f[np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)>1.e-13]
        poids=np.zeros((len(p),4),dtype="<f4")
        # Reprise progressive par neck_01 derrière les oreilles, pivot du
        # menton conservé. Le cache-cou suit la base de la nuque.
        k=(1.-ease(p[:,1],-.085,.027))*(1.-ease(p[:,2],.01,.066)) if cou else np.zeros(len(p))
        if ancrage is not None:k=np.full(len(p),ancrage)
        poids[:,0]=1.-k
        poids[:,1]=k
        joints=np.tile([self.head,self.neck,0,0],(len(p),1))
        v=p@self.pose[:3,:3].T+self.pose[:3,3]
        att=dict(POSITION=self.donnee(v.astype("<f4"),"VEC3",True),
                 NORMAL=self.donnee(unitaire(n).astype("<f4"),"VEC3"),
                 WEIGHTS_0=self.donnee(poids,"VEC4"),
                 JOINTS_0=self.donnee(joints.astype("u1"),"VEC4"))
        if uv is not None:att["TEXCOORD_0"]=self.donnee(uv.astype("<f4"),"VEC2")
        if c is not None:att["COLOR_0"]=self.donnee(saturation(c).astype("<f4"),"VEC3")
        assert len(p)<65536 and len(p)>np.max(f)
        self.primitives.append(dict(attributes=att,material=mat,indices=self.donnee(f.ravel().astype('<u2'),"SCALAR",True),mode=4))

    def sauver(self):
        self.b+=b"\x00"*(-len(self.b)%4)
        self.d["buffers"][0]["byteLength"]=len(self.b)
        data=json.dumps(self.d,ensure_ascii=False,separators=(',',':')).encode("utf-8")
        data+=b" "*(-len(data)%4)
        raw=struct.pack("<4sIII4s",b"glTF",2,28+len(data)+len(self.b),len(data),b"JSON")+data+struct.pack("<I4s",len(self.b),b"BIN\0")+self.b
        chemin=W/f"trappeur_{self.idx+1}.glb"
        chemin.write_bytes(raw)
        print(chemin.name,len(self.os),"os",sum(self.d['accessors'][q['indices']]['count']//3 for q in self.primitives),"triangles",len(raw),"octets")


pak=zipfile.ZipFile(W/'skins02.zip')
def texture(nom):
    f=next(a for a in pak.namelist() if a.endswith(".png") and nom in a.split('/')[-1])
    return Image.open(io.BytesIO(pak.read(f))).convert('RGB')
def atlas_peau(uv,source):
    # Seuls les îlots UV visibles de la tête et du haut du cou sont embarqués.
    atlas=Image.new("RGB",(1024,1536),(85,48,31))
    atlas.paste(source.crop((1300,360,2048,1764)),(0,0))
    atlas.paste(source.crop((450,35,1110,345)).resize((525,248)).transpose(Image.Transpose.ROTATE_270),(763,475))
    atlas.paste(source.crop((5,730,324,950)).resize((235,162)),(770,0))
    atlas.paste(source.crop((1530,1748,1920,2040)).resize((224,168)),(777,240))
    p=uv.copy()*2048
    for where,src,dst,k in [
        (uv[:,0]>.63,(1300,360),(0,0),(1,1)),
        (uv[:,0]<.16,(5,730),(770,0),(235/319,162/220)),

        (uv[:,1]>.86,(1530,1748),(777,240),(224/390,168/292))]:
        p[where]=(uv[where]*2048.-src)*k+dst
    cou=(uv[:,0]>.17)&(uv[:,0]<.63)
    q=uv[cou]*2048.-[450,35]
    p[cou]=np.stack([1011.-q[:,1]*248./310.,475.+q[:,0]*525./660.],axis=1)
    return p/[1024,1536],atlas

profils=[
    ("Jartur_old",{"caucasian-male-young":.18,"caucasian-male-old":.82,"head-rectangular":.7,
                   "nose-curve-convex":.53,"nose-point-down":.34,"chin-width-incr":.4,"eyebrows-angle-down":.17}),
    ("african_middleage.png",{"african-male-young":.6,"african-male-old":.4,"head-square":.68,
                             "chin-prominent-incr":.23,"head-fat-incr":.19,"eyebrows-angle-up":.11}),
    ("old_eurasian",{"asian-male-young":.52,"asian-male-old":.38,"caucasian-male-old":.10,
                    "head-diamond":.56,"chin-height-incr":.19,"nose-scale-horiz-incr":.14,"head-fat-decr":.25}),
    ("_Ginger",{"caucasian-male-young":.94,"caucasian-male-old":.06,"head-round":.57,
                "chin-prominent-incr":.38,"nose-scale-horiz-incr":.24,"head-fat-incr":.33})
]


def coupe(modele,p,tri,uv,mat,cou=False,teinte=None):
    f=tri[:,:,0]
    n=normales(p,f)
    ids,ix=np.unique(tri.reshape((-1,2)),axis=0,return_inverse=True)
    q=p[ids[:,0]]
    col=None if teinte is None else teinte[ids[:,0]]
    modele.ajouter(q,ix.reshape((-1,3)),mat,uv[ids[:,1]],n[ids[:,0]],col,cou=cou)


def visage(m):
    i=m.idx
    nom,cibles=profils[i]
    v=morph(cibles)
    e=centre(v,"joint-l-eye")
    p=(v-[0,*e[1:]])*[.104,.103,.101]+[0,.101,.078]
    # Retenir les cheveux sous le revers. Les sourcils restent intacts.
    cap=ease(p[:,1],.125,.147)
    p[:,2]*=1.-.085*cap
    p[:,0]*=1.-.039*cap
    if i in (0,2): p[:,0]*=1.-.135*ease(np.abs(p[:,0]),.071,.085)*(1.-ease(p[:,2],.013,.051))
    g=groupes['body']
    f=g[(p[g[:,:,0],1].max(axis=1)>-.087)&(np.abs(p[g[:,:,0],0]).max(axis=1)<.11)]
    # Cintrer les épaules cachées à l'intérieur du col du manteau.
    sous=1.-ease(p[:,1],-.077,-.007)
    p[:,0]*=1.-.39*sous
    p[:,2]=p[:,2]*(1.-.31*sous)-.006*sous
    t,atlas=atlas_peau(uv,texture(nom))
    normal=m.texture("Derme",atlas_peau(uv,texture("african_middleage_NRM"))[1]) if i==1 else None
    visage=m.mat("Visage",[(246,238,232),(255,253,250),(248,234,225),(245,227,217)][i],m.texture("Peau",atlas),normal,.59)
    x,y,z=p.T
    # Ombres de contact de la laine, des paupières et du pli sous la lèvre.
    s=.99-.35*ease(y,.117,.157)-.44*(1.-ease(y,-.062,.003))
    s-=.28*np.exp(-((np.abs(x)-.03)/.022)**2-((y-.102)/.012)**2)*ease(z,.065,.09)
    s-=.17*np.exp(-((y-.046)/.004)**2-((x/.014)**2))*ease(z,.090,.105)
    col=np.repeat(s[:,None],3,axis=1)
    froid=np.exp(-((np.abs(x)-.04)/.021)**2-((y-.071)/.023)**2)*ease(z,.05,.083)
    col[:,1]-=.12*froid
    col[:,2]-=.075*froid
    # Pilosité de fond : pigment diffus dans les zones d'implantation.
    k=densite_barbe(p,i)
    col*=1.-k[:,None]*np.array([[.49,.47,.47],[.85,.85,.85],[.82,.82,.82],[.22,.31,.36]])[i]
    p[:,1]-=k*[.009,.003,.002,.0005][i]
    p[:,2]+=k*ease(z,.05,.083)*[.004,.003,.001,0.][i]
    coupe(m,p,f,t,visage,True,col)
    # Les yeux suivent les points de contrôle de la géométrie déformée.
    iris=m.texture("Iris",iris_fibres(i))
    oeilmat=m.mat("Cornée",(235,229,220),iris,rug=.21)
    coupe(m,p[oeil],eg["defaut"],eu,oeilmat)
    return p,f[:,:,0]

def densite_barbe(p,i):
    xx,y,z=p.T
    x=np.abs(xx)
    ligne=.011+.043*ease(x,.022,.069)+.057*ease(x,.061,.071)*(1.-ease(z,.025,.060))
    ligne+=.002*np.sin(61.*xx+3.)
    if i==2: ligne=.011+.033*ease(x,.018,.071)
    if i==3: ligne-=.008
    k=ease(ligne-y,-.003,.009)*ease(y,-.036,-.007)*ease(z,.014,.038)
    k*=np.maximum(ease(z,.050,.072),ease(x,.026,.057))
    k*=1.-ease(x,.070,.080)
    k*=np.maximum(ease(x,.020,.030),1.-ease(y,.010,.016))
    return k

def iris_fibres(index):
    # Iris procéduraux de 11 mm placés sur les UV des deux globes oculaires.
    gen=np.random.default_rng(16+index)
    y,x=np.mgrid[:512,:512].astype("f4")
    centre=np.where(x>y,.705,.293)
    dx,dy=(x/512.-centre)/.102,(y/512.-(1.-centre))/.102
    r=np.hypot(dx,dy)
    angle=np.arctan2(dy,dx)
    gris=gen.normal(0.,2.2,r.shape)
    fibre=gen.normal(0.,.9,512)
    d=np.mod(angle+.033*np.sin(angle*26.)*(1-r),np.pi*2)*512./(2*np.pi)
    v=fibre[d.astype(int)%512]+.29*gris
    tons=np.array([(71,91,99),(79,56,36),(60,48,32),(95,104,75)])[index]
    occult=1.-.24*ease(-dy,-.45,1.3)
    pigment=tons[None,None,:]*(1.+v[:,:,None]*.16)
    pigment*=((.77+.22*np.cos((r-.61)*5.))*occult)[:,:,None]
    pigment+=np.exp(-((r-.5)/.14)**2)[:,:,None]*[24.,14.,.0]
    pigment*=1.-.72*ease(r,.81,.99)[:,:,None]
    pigment=7.+(pigment-7.)*ease(r,.365,.414)[:,:,None]
    tissu=np.array([185.,179.,167.])[None,None,:]-(np.minimum(r,2.)-1)[:,:,None]*33.
    blanc=(tissu+gris[:,:,None])*occult[:,:,None]
    surface=pigment+(blanc-pigment)*ease(r,.985,1.07)[:,:,None]
    reflet=np.exp(-((dx+.255)**2+(dy+.31)**2)/.012)*168.+np.exp(-((dx+.08)**2+(dy+.35)**2)/.0027)*78.
    return Image.fromarray(np.uint8(np.clip(surface+reflet[:,:,None],0.,255.)))


def quadrillage(n,m):
    i=np.arange(n*m).reshape((n,m))[:-1,:-1].ravel()
    return np.vstack([np.stack([i,i+1,i+m],1),np.stack([i+1,i+1+m,i+m],1)])


class Textile:
    def __init__(self):
        self.p=[];self.uv=[];self.ix=[];self.c=[];self.n=[];self.nb=0

    def ajouter(self,p,t,c,dir):
        n,m,_=p.shape
        f=quadrillage(n,m)
        pts=p.reshape((-1,3))
        if (normales(pts,f)*dir.reshape((-1,3))).sum()<0:f=f[:,::-1]
        norm=normales(pts,f)
        self.n.append(norm)
        self.p.append(pts)
        self.ix.append(f+self.nb)
        self.c.append(c.reshape((-1,3)))
        self.uv.append(t.reshape((-1,2)))
        self.nb+=len(pts)

    def couronne(self,L,couleur,forme="laine",div=104):
        # Profil en millimètres, Y, largeur, profondeur, recul, puis lacet.
        profils=np.array(L)
        y,x,z,ar,penche=profils.T[:,:,None]
        angle=np.linspace(-np.pi,np.pi,div+1)[None]
        u=np.sin(angle);v=np.cos(angle)
        d=27 if forme=='laine' else 13
        plis=(.58*np.cos(d*angle)+.25*np.cos(2*d*angle))*(1. if forme=='laine' else .4)
        plis=plis+1.05*np.sin(7*angle+y*.054)+.48*np.sin(13*angle-y*.075)
        if forme=='echarpe':
            plis=2.15*np.sin(5*angle+y*.14)+1.2*np.sin(12*angle-y*.026)
        if forme=='fourrure':
            plis+=1.55*np.sin(37*angle+y*.21)+1.*np.cos(21*angle-y*.22)
        amplitude=np.minimum(1.,x/20.)
        if forme=="echarpe":
            yy=y+5.*np.sin(angle+y*.052)+2.5*np.sin(3.*angle+y*.014)
        else:
            yy=y+(4.+v*12.+.8*np.sin(2.*angle+.4)+.75*np.sin(4*angle+y*.03))*amplitude
        xx=penche+(x+plis*amplitude)*u
        zz=ar+(z+plis*amplitude)*v
        p=np.stack([xx,yy,zz],2)*.001
        if forme=="laine":k=.81+.12*np.cos(d*angle)+.055*np.cos(2*d*angle)+.03*np.sin(7*angle+y*.05)
        else:k=.93+.055*np.cos(d*angle)+.035*np.sin(9*angle+y*.13)
        c=srgb_linear(couleur)[None,None,:]*k[:,:,None]
        uv=np.stack([angle*(.56 if forme=='fourrure' else .37)+yy*.00017,yy*(.008 if forme=='fourrure' else .0052)],2)
        dir=np.stack([xx,yy*0.,zz-ar],2)
        self.ajouter(p,uv,c,dir)

    def oreille(self,s,couleur,bas,delta,poils=False):
        h,angle=np.mgrid[0.:1.:20j,-np.pi:np.pi:53j]
        t=np.cos(angle)
        d=np.sin(angle)
        epaisseur=np.minimum(1.,np.sqrt((1.-h)*12.))
        x=s*(82.+14.*d*epaisseur+3.7*np.sin(h*4.)-t*t*5.-h**3*3.5)
        y=165.-h*(165.-bas)+h**2*20.*np.abs(t)**3+4.*t
        z=-9.+t*(57.-14.*h)+delta-6.*h
        x*=1.-.065*ease(y,140.,165.)
        p=np.stack([x,y,z],2)*.001
        if poils:
            p[:,:,0]+=s*.0012*np.sin(h*38.+t*21.)+s*.0006*np.cos(12.*t-h*5.)
        c=srgb_linear(couleur)[None,None,:]*(.83+.14*np.sin(5*t+.44*h))[:,:,None]
        if poils:
            doublure=(1.-ease(t,.78,.96))*ease(d,.23,.55)*(1.-ease(h,.87,.94))
            c=c*(1.-doublure[:,:,None])+srgb_linear((82,88,68))[None,None,:]*doublure[:,:,None]
        u=np.stack([angle*.23,y*.0072],2)
        self.ajouter(p,u,c,np.stack([s*d,d*0.,t],2))

    def visiere(self,couleur):
        u,t=np.mgrid[-1.:1.:49j,0.:1.:9j]
        a=u*1.04
        x=np.sin(a)*(.088+.010*t)
        y=.146-.015*u*u-.015*t+.002*np.cos(3.*a)
        z=.002+.095*np.cos(a)+(.071-.055*u*u)*t
        p=np.stack([x,y,z],2)
        c=srgb_linear(couleur)[None,None,:]*(.82+ .17*ease(t,.78,1.))[:,:,None]
        self.ajouter(p,np.stack([x*4.,z*4.],2),c,np.array([0.,1.,0.]))
        p[:,:,1]-=.0032
        self.ajouter(p,np.stack([x*4.,z*4.],2),c*.5,np.array([0.,-1.,0.]))
        b=np.concatenate([p[:,-1:, :],p[:,-1:, :]+[0.,.0032,0.]],axis=1)
        self.ajouter(b,b[:,:,[0,1]]*6.,np.repeat(c[:,-1:,:],2,axis=1),np.array([0.,0.,1.]))

    def fronton(self,couleur):
        a,b=np.mgrid[-1.02:1.02:55j,0.:1.:15j]
        amplitude=2.6*np.sin(a*19.+b*6.)+1.1*np.cos(27.*a-13.*b)
        x=(103.*np.sin(a)+amplitude)*.001
        y=(139.+b*(64.-14.*a*a)-6.*a*a+amplitude)*.001
        z=((129.-12.*b*b+4.*np.sin(b*np.pi))*np.cos(a)+amplitude)*.001
        p=np.stack([x,y,z],2)
        c=srgb_linear(couleur)[None,None,:]*(.76+.18*np.sin(a*31.+b*5.)+.06*np.cos(8*a*b))[:,:,None]
        self.ajouter(p,np.stack([a*.49,y*10.],2),c,np.array([0.,0.,1.]))

    def finir(self,m,tissu,ancrage):
        m.ajouter(np.vstack(self.p),np.vstack(self.ix),tissu,np.vstack(self.uv),np.vstack(self.n),
                  np.vstack(self.c),ancrage=ancrage)


def vetements(m):
    i=m.idx
    laine=m.texture("Laine",Image.open(RACINE/"jeu/tex/laine.jpg").resize((384,384),Image.Resampling.LANCZOS))
    grain=m.texture("Tricot",Image.open(RACINE/"jeu/tex/laine_n.jpg").resize((384,384),Image.Resampling.LANCZOS))
    textile=m.mat("Tricot",tex=laine,normal=grain,rug=.94,deux=True)
    col=Textile()
    ton=[(105,90,78),(57,64,69),(90,72,61),(128,93,64)][i]
    col.couronne([(-116,93,92,-14,0),(-107,109,107,-13,0),(-95,115,112,-13,0),(-84,111,105,-17,0),
                  (-76,101,103,-13,2),(-71,106,108,-13,2),(-61,105,107,-14,3),
                  (-55,93,92,-13,1),(-51,94,96,-12,1),(-41,87,91,-12,-1),(-38,84,86,-10,-1),
                  (-32,86,87,-8,0),(-22,81,76,-10,0),(-20,67,61,-9,0),(-23,46,49,-6,0),
                  (-37,31,34,-8,0)],ton,"echarpe",72)
    col.finir(m,textile,.81)
    h=Textile()
    if i==0:
        kaki=(80,88,68);feutre=(127,108,88)
        h.couronne([(116,67,86,-4,0),(116,84,115,-4,0),(124,90,117,-6,0),(153,93,115,-5,1),(190,92,111,-6,1),
                    (213,81,91,-9,-3),(226,63,69,-6,-2),(232,26,34,-9,0),(230,0,0,-12,0)],kaki,"toile")
        h.fronton(feutre)
        for s in [-1,1]:
            h.oreille(s,feutre,1,1,True)

    elif i in [1,3]:
        ton=[None,(178,113,51),None,(61,79,103)][i]
        hau=0 if i==1 else 21
        h.couronne([(119,77,103,-2,0),(131,86,114,-4,0),(157,86,113,-5,0),
                    (175,84,108,-8,0),(189,80,102,-9,0),(206,72,91,-11,2),
                    (222+hau*.33,55,70,-15,3),(231+hau*.7,39,47,-18,6),(237+hau*.8,22,25,-20,11),
                    (241+hau,11,11,-22,13),(240+hau,0,0,-23,14)],ton,"laine",128)
        h.couronne([(117,66,85,-3,0),(117,85,114,-4,0),(124,91,117,-5,0),
                    (142,91,116,-6,0),(155,91,115,-6,0),(161,88,114,-6,0),(161,83,109,-6,0)],
                   np.array(ton)*1.12,"laine",144)
        if i==3:
            h.couronne([(137,91,116,-6,0),(138,92,117,-6,0),(141,92,117,-6,0),(142,91,116,-6,0)],
                       (167,148,118),"laine",128)
    else:
        ton=(125,57,44)
        h.couronne([(113,69,86,-4,0),(113,85,114,-4,0),(119,88,116,-3,0),(141,89,116,-4,1),
                    (169,87,108,-6,1),(202,79,94,-9,0),(216,66,79,-10,0),(222,43,53,-6,0),
                    (226,17,19,-7,0),(227,0,0,-6,0)],ton,"toile")
        h.visiere((104,51,39))
        for s in [-1,1]: h.oreille(s,(73,63,53),36,1)
    h.finir(m,textile,0.)

# Les sourcils et les moustaches suivent le vrai relief de chaque visage.
# La projection avant ne dépend ni d'un numéro de sommet ni d'un UV précis.
def surface_frontale(p,f):
    tri=p[f]
    centros=tri.mean(axis=1)
    tri=tri[(centros[:,2]>.055)&(centros[:,1]>.005)&(centros[:,1]<.155)].copy()
    tri[:,:,:2]=(tri[:,:,:2]+[.09,0])*2500.
    mini=np.floor(tri[:,:,:2].min(axis=1)).astype(int)
    maxi=np.ceil(tri[:,:,:2].max(axis=1)).astype(int)
    limites=np.clip(np.array([mini,maxi]),[0.,0.],[449.,419.]).astype(int)
    a,b=limites
    n=np.prod((b-a+1),axis=1)
    idx=np.repeat(np.arange(len(tri)),n)
    k=np.arange(len(idx))-np.repeat(n.cumsum()-n,n)
    y,x=np.divmod(k,b[idx,0]-a[idx,0]+1)
    y+=a[idx,1]; x+=a[idx,0]
    A=tri[idx,0];U=tri[idx,1]-A;V=tri[idx,2]-A
    den=U[:,0]*V[:,1]-V[:,0]*U[:,1]
    den=np.where(np.abs(den)<1.e-9,1.e-9,den)
    dx=x-A[:,0];dy=y-A[:,1]
    h=(dx*V[:,1]-dy*V[:,0])/den
    j=(dy*U[:,0]-dx*U[:,1])/den
    bon=(h>=-.0001)&(j>=-.0001)&(h+j<=1.0001)
    z=A[:,2]+h*U[:,2]+j*V[:,2]
    hauteur=np.zeros((420,450))
    np.maximum.at(hauteur,(y[bon],x[bon]),z[bon])
    def proj(x,y):
        return cv2.remap(hauteur,((x+.09)*2500.).astype("f4").reshape((-1,1)),(y*2500.).astype("f4").reshape((-1,1)),cv2.INTER_LINEAR).reshape(x.shape)
    return proj


def poils(m,p,f):
    i=m.idx
    rng=np.random.default_rng(42+31*i)
    couleur=np.array([(91,82,73),(39,29,25),(55,44,37),(150,89,61)])[i]
    sourcil=np.array([(73,65,59),(38,30,27),(55,43,33),(121,75,47)])[i]
    proj=surface_frontale(p,f)
    points=[];tons=[];faces=[];norms=[]
    debut=0

    def brins(root,fin,largeur,normal,rgb,bombe):
        nonlocal debut
        n=len(root)
        milieu=(root+fin)*.5+normal*bombe[:,None]
        lat=unitaire(np.cross(fin-root,normal))*largeur[:,None]
        pts=np.stack([root-lat*.53,root+lat*.53,milieu-lat*.39,milieu+lat*.39,fin],axis=1)
        ix=np.array([[0,1,2],[2,1,3],[2,3,4]])+np.arange(n)[:,None,None]*5+debut
        points.append(pts.reshape((-1,3)));faces.append(ix.reshape((-1,3)))
        col=srgb_linear(rgb)[:,None,:]*np.array([.56,.64,.98,1.,1.18])[None,:,None]
        tons.append(col.reshape((-1,3)))
        norms.append(np.repeat(normal,5,axis=0))
        debut+=n*5

    # Un fin duvet au contact de la peau comble les intervalles entre les
    # mèches. L'épaisseur décroît progressivement vers les tempes.
    def duvet(x,y,ton,niveau):
        nonlocal debut
        z=proj(x,y)+.00031
        pts=np.stack([x,y,z],2)
        f=quadrillage(*x.shape)
        q=pts.reshape((-1,3))
        f=f[(q[f,2].min(axis=1)>.058)&(np.ptp(q[f,2],axis=1)<.007)]
        nr=unitaire(np.stack([x*11.,y*0.+.05,z*0.+1.],2).reshape((-1,3)))
        rgb=ton[None,None,:]*(1.+rng.normal(0.,.11,x.shape))[:,:,None]
        # Le bord du duvet s'éclaircit vers la teinte naturelle de la peau.
        peau=np.array([(180.,148.,125.),(92.,55.,43.),(193.,139.,104.),(207.,146.,110.)])[i]
        rgb=rgb*niveau[:,:,None]+peau*(1.-niveau[:,:,None])
        points.append(q);faces.append(f+debut);norms.append(nr);tons.append(srgb_linear(rgb.reshape((-1,3))))
        debut+=len(q)

    for s in [-1,1]:
        t,b=np.mgrid[.01:.99:28j,-1.:1.:6j]
        x=s*(.008+.044*t)*[1.04,1.,.96,1.][i]
        y=.116+[.0015,.0005,.001,.001][i]+[.005,.006,.003,.006][i]*np.sin(t*np.pi)
        y+=.003*(t-.3) if i==0 else .0
        y+=b*.0045*(.95-.52*t)+.00065*np.sin(21.*t+.8*s)
        duvet(x,y,sourcil,(1.-b*b*.65)*ease(t,.0,.10)*(1.-ease(t,.87,1.)))
        if i!=3:
            t,b=np.mgrid[.01:.99:24j,-1.:1.:7j]
            x=s*(.00032+t*.025)
            y=[.041,.039,.040,.044][i]-.009*t*t+b*.004*(1.-.55*t)
            duvet(x,y,couleur,(1.-b*b*.52)*(.69+.26*np.sin(np.pi*t)))

    for s in [-1,1]:
        count=290
        t=rng.random(count)
        a=[.005,.006,.003,.006][i]
        x=s*(.008+.044*t)*[1.04,1.,.96,1.][i]
        y=.116+[.0015,.0005,.001,.001][i]+a*np.sin(t*np.pi)+(.003*(t-.3) if i==0 else .0)
        y+=rng.normal(0.,.0024,count)*(.91-.39*t)
        z=proj(x,y)+.00085
        r=np.stack([x,y,z],1)
        xx=x+s*rng.uniform(.0028,.0065,count)
        yy=y+rng.uniform(-.0014,.0023,count)+.004*(1.-2.*t)
        zz=proj(xx,yy)+.0012
        q=np.stack([xx,yy,zz],1)
        good=(z>.058)&(zz>.058)&(np.abs(zz-z)<.013)
        normal=unitaire(np.stack([x*9.,y*0.+.13,z*0.+1.],1))
        rgb=sourcil*rng.uniform(.79,1.20,(count,1))
        if i==0:rgb+=rng.choice([0,65],size=(count,1),p=[.85,.15])
        brins(r[good],q[good],rng.uniform(.00039,.00092,count)[good],
              normal[good],rgb[good],rng.uniform(.0002,.0013,count)[good])

    # Duvet du menton et des joues. Échantillonnage uniforme par aire, pas
    # par nombre de triangles, afin d'éviter les paquets au bord des lèvres.
    tri=p[f]
    a,b,c=tri.transpose(1,0,2)
    nn=np.cross(b-a,c-a)
    surf=np.linalg.norm(nn,axis=1)
    n=unitaire(nn)
    center=tri.mean(axis=1)
    x,y,z=center.T
    zone=(y<.113)&(y>-.039)&(z>.012)&(np.abs(x)<.082)&(n[:,2]>-.31)&(n[:,1]<.58)
    zone&=(z>.071)|(np.abs(x)>.041)
    poids=surf*zone
    ids=rng.choice(len(f),21000,p=poids/poids.sum())
    r=rng.random((len(ids),2))
    r[r.sum(axis=1)>1]=1.-r[r.sum(axis=1)>1]
    dep=a[ids]+r[:,:1]*(b[ids]-a[ids])+r[:,1:]*(c[ids]-a[ids])
    nor=n[ids]
    x,y,z=dep.T
    xx=np.abs(x)
    haut=.011+.043*ease(xx,.022,.069)+.057*ease(xx,.061,.071)*(1.-ease(z,.025,.060))
    haut+=.004*np.sin(61.*x+3.)+.0018*rng.normal(size=len(ids))
    if i==2: haut=.011+.033*ease(xx,.018,.071)
    if i==3: haut-=.008
    actif=(y<haut)&(y>-.025)&(z>.014)&(xx<.079)
    actif&=(z>.069)|(xx>.039)
    actif&=(xx>.028)|(y<.014)
    actif&=(z>.046)|(xx>.058)

    if i==2: actif&=(z>.058-.008*rng.normal(size=len(ids)))
    nb=[4300,2450,2700,2600][i]
    masque=rng.choice(np.flatnonzero(actif),nb,replace=actif.sum()<nb)
    dep,nor=dep[masque],nor[masque]
    x,y,z=dep.T
    fmax=ease(haut[masque]-y,0.,.015)
    ext=[.026,.007,.008,.0022][i]
    l=ext*(.34+.67*fmax)*rng.uniform(.55,1.14,nb)
    l*=1.-.56*ease(y,.008,.077)
    l*=1.-.32*ease(abs(x),.008,.065)
    sens=unitaire(np.stack([x*(-4.)+.11*rng.normal(size=nb),-.92+0.*y,.16+.16*rng.normal(size=nb)],1)
                  +nor*(.45 if i<3 else .61))
    rgb=couleur*rng.uniform(.71,1.27,(nb,1))
    if i==0:
        rgb+=rng.choice([0.,41.,78.],size=(nb,1),p=[.50,.36,.14])
    if i==2:rgb+=rng.choice([0.,60.],size=(nb,1),p=[.75,.25])
    brins(dep+nor*.00032,dep+sens*l[:,None],rng.uniform(.0005,.00132,nb)*[1.44,.95,1.08,.54][i],
          nor,rgb,np.minimum(.0032,.13*l))
    # Moustaches aux pointes tombantes, avec une raie irrégulière sous le nez.
    for s in [-1,1]:
        k=[470,240,490,165][i]
        t=rng.random(k)
        x=s*(.00032+t*.025)
        y=[.043,.041,.042,.044][i]-.009*t*t+rng.normal(0.,.00185,k)
        z=proj(x,y)+.0007
        root=np.stack([x,y,z],1)
        course=[.010,.005,.007,.002][i]*rng.uniform(.43,1.1,k)
        xx=x+s*course*(.86-.48*t)
        yy=y-course*(.34+t*.63)
        zz=np.maximum(z-.003,proj(xx,yy))+.0015
        fin=np.stack([xx,yy,zz],1)
        normal=unitaire(np.stack([x*14.,y*0.,z*0.+1.],1))
        rgb=couleur*rng.uniform(.71,1.32,(k,1))
        if i==0:rgb+=rng.choice([0,63,90],size=(k,1),p=[.51,.34,.15])
        ok=(z>.074)&(zz>.074)&(np.abs(z-zz)<.009)
        brins(root[ok],fin[ok],rng.uniform(.00042,.00111,k)[ok]*[1.25,.84,.85,.52][i],
              normal[ok],rgb[ok],(.135*course)[ok])
    mat=m.mat("Pilosité",rug=.90,deux=True)
    m.ajouter(np.vstack(points),np.vstack(faces),mat,n=np.vstack(norms),c=np.vstack(tons))
if __name__=="__main__":
    for i in range(4):
        m=Trappeur(i)
        p,f=visage(m)
        vetements(m)
        poils(m,p,f)
        m.sauver()
