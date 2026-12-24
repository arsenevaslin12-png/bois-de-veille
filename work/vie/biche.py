"""Variante sans bois du cerf CC0. Conserve la peau, le rig et les actions."""
import json,struct,pathlib,numpy as np
b=bytearray(pathlib.Path('jeu/modeles/cerf.glb').read_bytes())
off=20+struct.unpack_from('<I',b,12)[0]
d=json.loads(b[20:off])
def arr(a):
 k=d['accessors'][a]; u=d['bufferViews'][k['bufferView']];return np.frombuffer(b,dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[k['componentType']],count=k['count']*{'SCALAR':1,'VEC3':3}[k['type']],offset=off+8+k.get('byteOffset',0)+u.get('byteOffset',0))
p=d['meshes'][0]['primitives'][0];v=np.ndarray((21226,3),'<f4',buffer=b,offset=off+8+200376+20,strides=(52,4));f=arr(p['indices']).reshape(-1,3)
vv,ii=np.unique(v.round(5),axis=0,return_inverse=True)
ff=ii.reshape(-1)[f]

# À cette coupe, les deux bois se séparent du crâne et des oreilles.
g=ff[vv[ff,1].min(1)>.48]
ids=np.arange(len(vv))
for _ in range(90):
 np.minimum.at(ids,g.ravel(),ids[np.roll(g,1,1).ravel()])
 ids=ids[ids]
bois=np.unique(ids[vv[:,1]>.8])
assert len(bois)==2
indices=ids[ii.reshape(-1)]
for groupe in bois:
 masque=indices==groupe
 pied=v[masque & (v[:,1]<.50)].mean(axis=0)
 pied[1]=.472
 v[masque]=pied
# Fermer les deux ellipses à la racine en repliant leur collerette vers un sommet commun.
valid=(np.linalg.norm(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]),axis=1)>1.e-9)
n=int(valid.sum())
f[:n]=f[valid]
d['accessors'][p['indices']]['count']=3*n
d['accessors'][p['attributes']['POSITION']]['max']=v.max(0).tolist()
d['accessors'][p['attributes']['POSITION']]['min']=v.min(0).tolist()
d['materials'][0]['pbrMetallicRoughness']['baseColorFactor']=[.76,.83,.88,1.]
d['nodes'][-1]['extras']['variant']='Biche · Bois de Veille'
meta=json.dumps(d,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
res=b[:8]+struct.pack('<II',20+len(meta)+len(b)-off,len(meta))+b'JSON'+meta+b[off:]
pathlib.Path('jeu/modeles/biche.glb').write_bytes(res)
print('Biche :', n, 'triangles,',len(d['animations']),'animations')
