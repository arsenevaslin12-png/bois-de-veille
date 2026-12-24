"""Squelette compatible avec l'ancienne scène de Bois de Veille, dans les axes de Godot."""
from math import sin, cos, pi, sqrt, atan2, acos
import json
import struct
import numpy as np


def unitaire(v):
    return v / max(np.linalg.norm(v), 1e-10)


def quat(x=0., y=0., z=0.):
    a,b,c,d,e,f = sin(x/2),cos(x/2),sin(y/2),cos(y/2),sin(z/2),cos(z/2)
    return np.array([a*d*f+b*c*e, b*c*f-a*d*e, b*d*e+a*c*f, b*d*f-a*c*e])


def produit(a, b):
    return np.r_[a[3]*b[:3]+b[3]*a[:3]+np.cross(a[:3], b[:3]), a[3]*b[3]-a[:3]@b[:3]]


def inv(a):
    return a * (-1.,-1.,-1.,1.)


def rotation(q):
    x,y,z,w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                     [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])


def lisser(x):
    x=min(1.,max(0.,x))
    return x*x*(3-2*x)


class Os:
    def __init__(self):
        self.noms, self.parent, self.pt, self.axes = [], {}, {}, {}
        self.ajout('root',None,[0,0,0])
        self.ajout('bassin','root',[0,.570,-.496],[0,.70710678,.70710678,0])
        self.ajout('dos','bassin',[0,.570,-.010],self.axes['bassin'])
        self.ajout('cou','dos',[0,.570,.208],quat(1.1131))
        self.ajout('tete','cou',[0,.6497,.370],quat(1.2228))
        self.ajout('queue','bassin',[0,.570,-.614],quat(-1.9034))
        for i in range(4):
            x=(-1 if i%2==0 else 1)*.119
            z=.208 if i<2 else -.496
            self.ajout('cuisse'+str(i),'dos' if i<2 else 'bassin',[x,.5415,z],quat(-pi+.05576))
            self.ajout('jambe'+str(i),'cuisse'+str(i),[x,.2907,z-.014],quat(-pi-.06505))
            self.ajout('pied'+str(i),'jambe'+str(i),[x,.0758,z],quat(-pi-.705))
        for i,s in enumerate((-1,1)):
            self.ajout('oreille'+str(i),'tete',[s*.112,.691,.378])
        self.ajout('machoire','tete',[0,.485,.464])

    def ajout(self,n,p,x,q=None):
        self.noms.append(n)
        self.parent[n]=p
        self.pt[n]=np.array(x,dtype=float)
        self.axes[n]=unitaire(quat() if q is None else np.asarray(q,dtype=float))

    def local(self,n,pos,axes):
        p=self.parent[n]
        if not p:
            return pos[n],axes[n]
        return rotation(axes[p]).T @ (pos[n]-pos[p]), produit(inv(axes[p]),axes[n])

    def pose(self,nom,cycle):
        """Pistes posturales. Les pieds décrivent l'appui puis le retour en l'air.
        Les deux flexions des membres sont calculées dans le plan sagittal.
        """
        a = cycle * 2*pi
        course = nom=='fuite'
        marche = nom=='marche'
        actif = course or marche
        fouille = nom=='fouille'
        pitch=.006*sin(a)
        roulis=0
        souffle=.005*sin(a)
        abaisse=0.
        cou=.014*sin(a)
        lacet=.062*sin(a)
        tete=.04*sin(2*a+.2)
        machoire=.013+.008*cos(4*a)
        if actif:
            souffle=(.047*cos(a-.3)+.011*cos(2*a) if course else .011*cos(2*a+.7))
            abaisse=.032 if course else .019
            pitch=.055*sin(a-.8) if course else .012*sin(2*a)
            roulis=(.012 if course else .034)*sin(a)
            cou=(-.17+.13*sin(a+1.5)) if course else (.07+.026*sin(2*a))
            lacet=.034*sin(a)
            tete=-cou*.32
        elif nom=='alerte':
            cou=-.265+.025*cos(2*a)
            lacet=.312*sin(a)+.11*sin(2*a+.8)
            tete=-.048+.036*sin(2*a+.4)
        elif nom=='attaque':
            cou=.13+.33*sin(a-.8)
            tete=-.17-.09*sin(a+.7)
            machoire=.08+.07*sin(a-.7)
            pitch=.043*sin(a)
        elif fouille:
            # L'animal balaie le sol puis arrache deux mottes avant de se redresser.
            f=lisser(cycle/.185)*lisser((1-cycle)/.19)
            coup=sin(5*a+.72)*.5+.5
            pitch=.024*f
            abaisse=.017*f
            cou=.439*f-.078*f*coup**3
            tete=f*(.157-.093*coup**2)
            lacet=.235*f*sin(a*2)+.052*sin(5*a)*f
            machoire=.081*f*(1-coup)+.016
        pos,axes={},{}
        for n in self.noms:
            p=self.parent[n]
            loc,rot = self.local(n,self.pt,self.axes)
            pos[n]=pos[p]+rotation(axes[p])@loc if p else loc
            axes[n]=produit(axes[p],rot) if p else rot
            if n=='bassin':
                pos[n]=pos[n]+[.008*sin(a) if actif else 0.,souffle-abaisse,0.]
                axes[n]=produit(quat(pitch,0,roulis),axes[n])
            if n=='dos':
                axes[n]=produit(quat(-.52*pitch,.015*sin(a) if actif else 0.,-.5*roulis),axes[n])
            if n=='cou':
                axes[n]=produit(quat(cou,lacet,.014*sin(a)),axes[n])
            if n=='tete':
                axes[n]=produit(quat(tete,lacet*.32,.037*sin(2*a)),axes[n])
            if n=='machoire':
                axes[n]=produit(quat(machoire),axes[n])
            if n=='queue':
                axes[n]=produit(quat(.14*sin(2*a)+(.64 if course else 0),.38*sin(a)+.12*sin(3*a)),axes[n])
            if 'oreille' in n:
                s=1 if n[-1]=='1' else -1
                twitch=max(0.,cos(a+s*.85))**28
                axes[n]=produit(quat(-.4 if course else -.12*twitch,s*.16*twitch,-s*.2*twitch),axes[n])
        for i in range(4):
            u,m,b=('cuisse'+str(i),'jambe'+str(i),'pied'+str(i))
            phase=(cycle+([.08,.22,.59,.72] if course else [0,.5,.75,.25])[i])%1.
            appui=.30 if course else .62
            span=.54 if course else .453
            lift=angle=avance=0.
            if actif:
                if phase<appui:
                    avance=(.5-phase/appui)*span
                else:
                    f=(phase-appui)/(1-appui)
                    avance=(lisser(f)-.5)*span
                    lift=(.176 if course else .072)*sin(pi*f)**1.35
                    angle=(.91 if course else .53)*sin(pi*f)*cos(pi*f-.41)
            cible=self.pt[b]+[0,lift,avance]
            vect=cible-pos[u]
            d=np.linalg.norm(vect[1:])
            # Les articulations peuvent s'étendre de quelques cm en bout de foulée.
            l1,l2=.2512,.21535
            alpha=atan2(-vect[2],-vect[1])
            flex=acos(np.clip((l1*l1+d*d-l2*l2)/(2*l1*d),-1,1))
            direction=1 if i<2 else -1
            k=alpha+flex*direction*(.64 if i<2 else .8)
            pos[m]=pos[u]+np.array([vect[0]*.54,-l1*cos(k),-l1*sin(k)])
            pos[b]=cible
            axes[u]=quat(-pi+k)
            axes[m]=quat(-pi+atan2(pos[m][2]-cible[2],pos[m][1]-cible[1]))
            axes[b]=produit(quat(angle),self.axes[b])
        return {n:self.local(n,pos,axes) for n in self.noms}


class GLB:
    def __init__(self,os):
        self.os=os
        self.data=bytearray()
        self.g=dict(asset={'version':'2.0','generator':'Bois de Veille / anatomie.py'},
                    scenes=[{'nodes':[0]}],scene=0,bufferViews=[],accessors=[],animations=[],
                    nodes=[dict(name='SK-Sanglier',children=[1,len(os.noms)+1])],meshes=[],
                    materials=[],textures=[],images=[])
        ids={n:i+1 for i,n in enumerate(os.noms)}
        bind=[]
        for n in os.noms:
            loc,rot=os.local(n,os.pt,os.axes)
            node=dict(name=n,translation=loc.tolist(),rotation=rot.tolist())
            ch=[ids[c] for c in os.noms if os.parent[c]==n]
            if ch: node['children']=ch
            self.g['nodes'].append(node)
            mat=np.eye(4)
            mat[:3,:3]=rotation(os.axes[n])
            mat[:3,3]=os.pt[n]
            bind.append(np.linalg.inv(mat).T.flatten())
        self.g['nodes'].append(dict(name='GEO-Sanglier',mesh=0,skin=0))
        self.g['skins']=[dict(name='SK-Sanglier',joints=list(ids.values()),skeleton=1,
                             inverseBindMatrices=self.acc(bind))]

    def vue(self,b):
        self.g['bufferViews'].append(dict(buffer=0,byteOffset=len(self.data),byteLength=len(b)))
        self.data.extend(b)
        self.data.extend(b'\0'*(-len(b)%4))
        return len(self.g['bufferViews'])-1

    def acc(self,x,code=5126,bornes=False,norm=False):
        arr=np.array(x,dtype={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[code])
        n=1 if arr.ndim==1 else arr.shape[1]
        a=dict(bufferView=self.vue(arr.tobytes()),componentType=code,count=len(arr),
               type={1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[n])
        if bornes:
            a.update(min=arr.reshape(-1,n).min(0).tolist(),max=arr.reshape(-1,n).max(0).tolist())
        if norm: a['normalized']=True
        self.g['accessors'].append(a)
        return len(self.g['accessors'])-1

    def anim(self):
        for nom,temps in [('idle',3.6),('fouille',5.),('alerte',2.55),('marche',.73),('fuite',.382),('attaque',.87)]:
            count=max(22,int(temps*22))
            dates=self.acc(np.linspace(0,temps,count+1),bornes=True)
            poses=[self.os.pose(nom,t) for t in np.linspace(0,1,count+1)]
            clip=dict(name=nom,channels=[],samplers=[])
            for i,n in enumerate(self.os.noms):
                for j,path in enumerate(['translation','rotation']):
                    valeurs=np.array([p[n][j] for p in poses])
                    if j:
                        for k in range(1,len(valeurs)):
                            if valeurs[k-1]@valeurs[k]<0:
                                valeurs[k]*=-1
                    if np.abs(valeurs-self.os.local(n,self.os.pt,self.os.axes)[j]).max()<1e-6:
                        continue
                    clip['channels'].append(dict(sampler=len(clip['samplers']),target=dict(node=i+1,path=path)))
                    clip['samplers'].append(dict(input=dates,output=self.acc(valeurs),interpolation='LINEAR'))
            self.g['animations'].append(clip)

    def ecrire(self,dest):
        self.g['buffers']=[dict(byteLength=len(self.data))]
        j=json.dumps(self.g,separators=(',',':')).encode('utf-8')
        j+=b' '*(-len(j)%4)
        dest.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(j)+len(self.data),len(j),0x4e4f534a)+j+
                         struct.pack('<II',len(self.data),0x004e4942)+self.data)
