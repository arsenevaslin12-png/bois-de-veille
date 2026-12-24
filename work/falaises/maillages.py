"""Convertit trois scans CC0 de Poly Haven en barres fermées, maillages de jeu et collisions.
Utilisation depuis la mission
  python work/falaises/collecte.py namaqualand_cliff_01 namaqualand_cliff_02 coastal_cliff_01
  python work/falaises/maillages.py
Les parois regardent l'axe +Z. Le socle est centré et repose à y = 0.
"""
import json, struct, pathlib, shutil
import numpy as np

DOSSIER = pathlib.Path(__file__).parent
JEU = DOSSIER.parents[1] / 'jeu'
MODELES = JEU / 'modeles'
COLLISIONS = JEU / 'carte'
def normaliser(p):
    return p / np.maximum(1e-10,np.linalg.norm(p,axis=1,keepdims=True))

def lire(nom):
    doc=json.loads((DOSSIER/(nom+'.gltf')).read_text())
    buf=(DOSSIER/(nom+'.bin')).read_bytes()
    def attribut(i):
        a=doc['accessors'][i]; v=doc['bufferViews'][a['bufferView']]
        k={'VEC3':3, 'VEC2':2, 'SCALAR':1}[a['type']]
        t={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
        return np.frombuffer(buf,dtype=t,count=a['count']*k,offset=v.get('byteOffset',0)).reshape(-1,k)
    face=doc['meshes'][0]['primitives'][0]; ats=face['attributes']
    v,n,u=(attribut(ats[k]).copy() for k in ('POSITION','NORMAL','TEXCOORD_0'))
    return v,n,u,attribut(face['indices']).reshape(-1,3).astype('i4')

def reduire(v,n,u,ix,pas):
    # Même déplacement de chaque côté des coutures UV, mais normales et UV distinctes.
    coord=np.floor(v/pas+.371).astype('i8')
    code=coord @ np.array([1,10000,100000000],dtype='i8')
    _,idp=np.unique(code,return_inverse=True)
    idp=idp.ravel()
    def moyen(a,ind):
        return np.column_stack([np.bincount(ind,x) for x in a.T])/np.bincount(ind)[:,None]
    p=moyen(v,idp)
    a=np.floor(u*28.).astype('i8')
    groupes=idp*10000+(a[:,0]*100+a[:,1])
    _,remap,idv=np.unique(groupes,return_index=True,return_inverse=True)
    idv=idv.ravel()
    norm=normaliser(moyen(n,idv)); uv=moyen(u,idv)
    f=idv[ix]
    tri=idp[remap][f]
    actif=(tri[:,0]!=tri[:,1])&(tri[:,0]!=tri[:,2])&(tri[:,2]!=tri[:,1])
    tri=tri[actif]; f=f[actif]
    # Les plis trop minces peuvent produire deux triangles superposés.
    cle=np.sort(tri,axis=1)
    _,g,c=np.unique(cle,axis=0,return_index=True,return_counts=True)
    f=f[g[c==1]]
    vals,f=np.unique(f,return_inverse=True)
    return p[idp[remap[vals]]],norm[vals],uv[vals],f.reshape(-1,3)

def fermer(v,n,u,f):
    """Prolonger les contours nus derrière le scan. Le dos reçoit la roche triplanaire."""
    pos,ind=np.unique(v,axis=0,return_inverse=True)
    tri=ind.ravel()[f]
    # On compte les arêtes orientées. Les paires opposées se compensent exactement.
    ed=np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    noms,indices,comptes=np.unique(np.sort(ed,axis=1),axis=0,return_index=True,return_counts=True)
    bord=ed[indices[comptes==1]]
    mi=pos.min(0); ma=pos.max(0); w,h,d=ma-mi
    centre=(ma+mi)*.5
    sommet=pos[bord.ravel()]
    # Les trous isolés du scan sont traités sur place, sans relier la façade au dos.
    grp={}
    for i,j in bord:
        grp.setdefault(i,[]).append(j);grp.setdefault(j,[]).append(i)
    composantes=[]
    while grp:
        pile=[next(iter(grp))]; points=[]
        while pile:
            k=pile.pop()
            if k not in grp: continue
            points.append(k); pile.extend(grp.pop(k))
        composantes.append(points)
    composantes.sort(key=len,reverse=True)
    a=[v]; b=[n]; c=[u]; couleur=[np.ones((len(v),3))]; faces=[f]; taille=len(v)
    for liste in composantes:
        edges=bord[np.isin(bord[:,0],liste)]
        ids,ij=np.unique(edges,return_inverse=True); ij=ij.reshape(-1,2)
        p0=pos[ids]; nt=len(p0)
        if nt<3:continue
        grande=np.ptp(p0[:,0])>.4*w or np.ptp(p0[:,1])>.65*h
        couches=[p0]
        if grande:
            x,y,z=p0.T; q=(x-centre[0])/(w*.5); s=(y-centre[1])/(h*.5)
            # Lèvre irrégulière sur le dessus, talon plus large en bas et vers l'amont.
            t=np.clip((y-mi[1])/h,0,1)
            bruit=np.sin(x*1.35+z*.91)+.4*np.sin(y*.57+x*3.-z*2.7)
            for k,ray in ((.22,1.02),(.51,.91),(.79,.69),(.94,.38)):
                ext=(1.+.045*bruit*k)*ray
                xx=centre[0]+(x-centre[0])*ext
                yy=centre[1]+(y-centre[1])*ext-h*k*(.19+.13*t)+.035*h*bruit*k
                zz=z*(1-k)+(mi[2]-.16*d)*k+d*(.05*bruit-.10)*np.sin(k*np.pi)
                couches.append(np.c_[xx,yy,zz])
            coeur=[centre[0],mi[1]+h*.22,mi[2]-.17*d]
        else:
            coeur=p0.mean(0)
        bouts=[]
        i,j=ij.T
        for k in range(len(couches)-1):
            aa=i+k*nt; bb=j+k*nt
            bouts.extend((np.c_[bb,aa,aa+nt],np.c_[bb,aa+nt,bb+nt]))
        aa=i+(len(couches)-1)*nt; bb=j+(len(couches)-1)*nt
        bouts.append(np.c_[bb,aa,np.full(len(aa),nt*len(couches))])
        points=np.vstack([*couches,coeur]); con=np.vstack(bouts)
        norm=np.zeros_like(points)
        xi,xj,xk=points[con].transpose(1,0,2)
        moy=np.cross(xj-xi,xk-xi)
        for k in range(3):np.add.at(norm,con[:,k],moy)
        norm=normaliser(norm)
        norm[np.linalg.norm(norm,axis=1)<.01]=[0,0,-1]
        a.append(points);b.append(norm);c.append(np.c_[points[:,0]+.31*points[:,2],points[:,1]+.45*points[:,2]]*.23)
        couleur.append(np.zeros_like(points)); faces.append(con+taille);taille+=len(points)
    return np.vstack(a), np.vstack(b), np.vstack(c), np.vstack(couleur), np.vstack(faces)

def ecrire(nom, sommet, normale, uv, couleurs, faces):
    # GLB sans textures embarquées. Les mêmes cartes peuvent être partagées entre instances.
    scene={'asset':{'version':'2.0','generator':'Bois de Veille / relief'}, 'scene':0,
           'scenes':[{'nodes':[0]}], 'nodes':[{'mesh':0,'name':nom}],
           'bufferViews':[],'accessors':[], 'meshes':[{'name':nom,'primitives':[{
               'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2,'COLOR_0':3}, 'indices':4}]}]}
    blob=bytearray()
    for i,arr in enumerate((sommet,normale,uv,couleurs,faces.reshape(-1,1))):
        x=arr.astype('<f4' if i!=4 else '<u4')
        acc={'bufferView':i,'count':int(len(x)),'componentType':5126 if i!=4 else 5125,
             'type':{3:'VEC3',2:'VEC2',1:'SCALAR'}[x.shape[1]]}
        if i==0:acc.update(min=x.min(0).tolist(),max=x.max(0).tolist())
        scene['accessors'].append(acc)
        scene['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':x.nbytes,'target':34963 if i==4 else 34962})
        blob.extend(x.tobytes())
    scene.update(buffers=[{'byteLength':len(blob)}])
    entete=json.dumps(scene,separators=(',',':')).encode(); entete+=b' '*(-len(entete)%4)
    fichier=struct.pack('<4sIIII',b'glTF',2,28+len(entete)+len(blob),len(entete),0x4e4f534a)+entete+struct.pack('<II',len(blob),0x004e4942)+blob
    (MODELES/(nom+'.glb')).write_bytes(fichier)

def traiter(source,nom,pas,deb=None,fin=None):
    v,n,u,f=lire(source)
    if deb is not None:
        x=v[f,0].mean(1)
        f=f[(x>deb)&(x<fin)]
        ids,f=np.unique(f,return_inverse=True);f=f.reshape(-1,3)
        v,n,u=v[ids],n[ids],u[ids]
    centre=(v.max(0)+v.min(0))*.5
    v[:,0]-=centre[0];v[:,2]-=centre[2];v[:,1]-=v[:,1].min()
    # Arrondir les arêtes de découpe du scan. Le revers se raccorde au flanc de montagne.
    w,h,d=np.ptp(v,0)
    x,y,z=v.T
    flanc=np.clip((np.abs(x)/(.5*w)-.64)/.36,0,1)**2
    v[:,2]-=flanc*d*(.37+.08*np.sin(y*1.13+x*.71))
    v[:,1]-=flanc*h*.23
    v[:,1]+=np.sin(x*.88+z*.53)*.045*h*(y/h)**2
    if source.startswith('coastal'):
        v[:,2]+=.36*(y-.45*h)
    V,N,U,C,I=fermer(*reduire(v,n,u,f,pas))
    milieu=(V.min(0)+V.max(0))*.5;milieu[1]=0
    V-=milieu
    ecrire(nom,V,N,U,C,I)
    # Maillage physique distinct conservant les creux et surplombs concaves.
    P,_,_,_,F=fermer(*reduire(v,n,u,f,pas*4.5))
    P-=milieu
    P[F[:,::-1]].astype('<f4').tofile(COLLISIONS/(nom+'.bin'))
    print(nom,'triangles',len(I),'collision',len(F),'min',np.round(V.min(0),2),'max',np.round(V.max(0),2),'dos',np.sum(C[:,0]==0))
    for nature,suffixe in [('diff',''),('nor_gl','_n')]:
        shutil.copyfile(DOSSIER/(source+'_'+nature+'_2k.jpg'),JEU/'tex'/(nom+suffixe+'.jpg'))

if __name__=='__main__':
    traiter('namaqualand_cliff_01','falaise_granit',.092)
    traiter('namaqualand_cliff_02','falaise_dalles',.16)
    traiter('coastal_cliff_01','falaise_strates',.19,-32.5,-8.5)
