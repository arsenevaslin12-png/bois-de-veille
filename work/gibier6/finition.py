"""Lissage de la peau, seconde projection de fibres, truffe et vibrisses."""
import numpy as np

def unitaire(a): return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-10)

def peau(a):
    # Même normale de peau de part et d'autre des coutures UV du scan.
    if a.e in ('loup','lievre','cerf','biche'):
        p=a.pts
        uniq,ids=np.unique(p.round(5),axis=0,return_inverse=True)
        ids=ids.flatten()
        f=a.faces
        n=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
        n*=np.where(np.sum(n*a.norm[f].mean(1),axis=1)<0,-1.,1.)[:,None]
        ad=np.zeros_like(uniq)
        for k in range(3):np.add.at(ad,ids[f[:,k]],n)
        nb=unitaire(ad)[ids]
        nb[(nb*a.norm).sum(-1)<0]*=-1.
        t=.79 if a.e in ('loup','lievre') else .53
        a.a['NORMAL'][:]=unitaire(a.norm*(1-t)+nb*t)
        a.norm=a.a['NORMAL']
        a.g['materials'][0]['normalTexture']['scale']=.32
    if a.e in ('loup','lievre'):
        # Tension légère des grands polygones du chanfrein et de l'encolure.
        # Les sommets d'une arête commune conservent les mêmes coordonnées
        # même si leurs UV sont dédoublés.
        p=a.pts
        lim=.29 if a.e=='loup' else .115
        grande=.035 if a.e=='loup' else .017
        f=a.faces.copy()
        pairs=np.stack([f,np.roll(f,-1,1)],axis=-1).reshape(-1,2)
        edges,idx=np.unique(np.sort(pairs,axis=1),axis=0,return_inverse=True)
        idx=idx.reshape(-1,3)
        v=p[edges]
        r=np.linalg.norm(v[:,1]-v[:,0],axis=1)
        selection=(r>grande)&(v[:,:,1].min(1)>lim)
        etiq=np.full(len(edges),-1)
        etiq[selection]=len(p)+np.arange(selection.sum())
        e=edges[selection]
        os=a.joints[e]
        w=a.poids[e]
        m=np.zeros((len(e),len(a.nom)))
        np.add.at(m,(np.arange(len(e))[:,None],os.reshape(len(e),-1)),w.reshape(len(e),-1)*.5)
        joints=np.argsort(-m,axis=1)[:,:4]
        poids=np.take_along_axis(m,joints,axis=1)
        poids/=poids.sum(1,keepdims=True)
        normals=unitaire(ad)[ids[e]]
        d=p[e[:,1]]-p[e[:,0]]
        courbure=((d*normals[:,1]).sum(1,keepdims=True)*normals[:,1]-(d*normals[:,0]).sum(1,keepdims=True)*normals[:,0])*.085
        # Souder les normales de projection sans faire gonfler les pointes des poils.
        courbure*=np.clip((normals[:,0]*normals[:,1]).sum(1,keepdims=True),0,1)
        triangles=[]
        for (u,v,w),(j,k,l) in zip(f,etiq[idx]):
            if j<0 and k<0 and l<0:triangles.append((u,v,w))
            elif min(j,k,l)>=0:triangles.extend([(u,j,l),(v,k,j),(w,l,k),(j,k,l)])
            else:
                for _ in range(3):
                    if j>=0 and l<0:break
                    u,v,w=v,w,u
                    j,k,l=k,l,j
                triangles.append((u,j,w))
                if k<0:triangles.append((j,v,w))
                else:triangles.extend([(j,v,k),(j,k,w)])
        for k,v in a.a.items():
            moy=v[e].mean(1)
            if k=='POSITION': moy+=courbure@a.inv[:3,:3].T
            if k=='NORMAL': moy=unitaire(moy)
            if k=='JOINTS_0': moy=joints
            if k=='WEIGHTS_0': moy=poids
            data=np.vstack((v,moy)).astype(v.dtype)
            a.p['attributes'][k]=a.ajouter(data,'VEC'+str(data.shape[1]))
        assert len(data)<65535
        a.p['indices']=a.ajouter(np.array(triangles,dtype='uint16').flatten(),'SCALAR')
        a.charger(0)
    # La seconde UV est dans la pose de repos, donc les fibres suivent la peau.
    # Sur la tête le champ de pousse épouse le chanfrein, sur le côté il descend.
    x,y,z=a.pts.T
    taille={'cerf':1.32,'biche':1.32,'loup':1.,'renard':.84,'sanglier':1.,'lievre':.45}[a.e]
    centre={'cerf':.11,'biche':.11,'loup':-.036,'renard':.106,'sanglier':0.,'lievre':0.}[a.e]
    u=z+.43*y+.08*x
    v=y-.17*z+.44*np.sqrt((x-centre)**2+.002*taille*taille)
    uv=np.stack([u*.97,v*1.14],1)/taille
    uv[:,1]+=.024*np.sin(uv[:,0]*13+uv[:,1]*3.)
    a.p['attributes']['TEXCOORD_1']=a.ajouter(uv.astype('f'),'VEC2')

def museau(a,surface):
    if a.e=='sanglier':return
    p,n,rx,ry,rz={
        'loup':([-.041,.792,.753],[.034,.23,.973],.036,.022,.021),
        'cerf':([.204,1.431,1.045],[.29,.12,.95],.047,.031,.023),
        'biche':([.204,1.431,1.045],[.29,.12,.95],.047,.031,.023),
        'renard':([-.008,.508,.55],[-.68,.125,.721],.015,.0099,.0135),
        'lievre':([.0,.2795,.214],[.009,.12,.99],.0093,.0049,.0055)}[a.e]
    p=np.asarray(p);n=unitaire(np.asarray(n))
    lat=unitaire(np.cross([0,1,0],n));haut=np.cross(n,lat)
    # Truffe continue, petites ailes de la narine et sillon médian.
    points=[];couleurs=[];triangles=[];normales=[];joints=[];poids=[]
    ent=a.pts-p
    ids=np.linalg.norm(ent,axis=1).argsort()[:6]
    masse=np.zeros(len(a.nom))
    for k in ids:np.add.at(masse,a.joints[k],a.poids[k])
    os=np.argsort(-masse)[:4];m=masse[os];m/=m.sum()
    def point(q,c):
        points.append(q);couleurs.append(c);joints.append(os);poids.append(m)
    cols=40
    base=np.array([.026,.018,.016])
    if a.e in ['cerf','biche']:base=np.array([.063,.036,.028])
    if a.e=='lievre':base=np.array([.182,.096,.073])
    for i,angle in enumerate(np.linspace(-1.56,1.56,21)):
        for j,t in enumerate(np.arange(cols)*np.pi*2/cols):
            x=np.sin(t)*np.cos(angle)
            y=np.sin(angle)
            z=np.cos(t)*np.cos(angle)
            fosse=np.exp(-((abs(x)-.53)/.22)**2-((y-.111-.28*(abs(x)-.5))/.232)**2) if z>0 else 0
            sillon=np.exp(-(x/.089)**2)*np.clip(-y*2.,0,1) if z>0 else 0
            q=p+lat*rx*x*(1.+.204*y)+haut*ry*(y-.084*(1.-abs(x)))+n*rz*(z-fosse*.38-.092*sillon)
            point(q,base*(1.-.895*fosse-.432*sillon)*a.rng.uniform(.78,1.16))
            if i:
                u=i*cols+j; v=i*cols+(j+1)%cols
                triangles.extend([(u-cols,v-cols,v),(u-cols,v,u)])
    # Vibrisses de section décroissante, implantées sur le bord du museau.
    v0=len(points)
    for s in (-1,1):
        for j in range(12):
            frac=j/11.
            origine=p+s*lat*rx*.66-n*rz*a.rng.uniform(.72,1.39)-haut*ry*(.23+frac*.58)
            longueur=rx*a.rng.uniform(1.33,2.38)*(2.1 if a.e=='lievre' else 1.)
            axe=s*lat*longueur+n*longueur*(frac-.36)*.65
            dep=len(points)
            nuance=[.24,.19,.15] if j%3==0 else [.061,.049,.043]
            for k,t in enumerate([0.,.39,.74,1.]):
                pos=origine+axe*t-haut*longueur*(.106*t*t+(frac-.5)*t*.47)
                for signe in (-1,1):
                    point(pos+haut*rx*.008*(1.-.93*t)*signe,nuance)
                if k:
                    u=dep+2*k
                    triangles.extend([(u-2,u-1,u),(u,u-1,u+1)])
    xyz=np.array(points);f=np.array(triangles);normales=np.zeros_like(xyz)
    normales_f=np.cross(xyz[f[:,1]]-xyz[f[:,0]],xyz[f[:,2]]-xyz[f[:,0]])
    for j in range(3):np.add.at(normales,f[:,j],normales_f)
    normales[v0:]=n
    surface(a,'Truffe',xyz,normales,np.array(couleurs),np.array(joints),np.array(poids),f,.369)
