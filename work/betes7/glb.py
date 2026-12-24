# Lecture et écriture directe d'un GLB : positions, normales, os et poids, sans passer par Blender.
import json,struct,numpy as np
TY={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s,f):
        d=open(f,'rb').read(); n=struct.unpack_from('<I',d,12)[0]; s.g=json.loads(d[20:20+n]); s.b=bytearray(d[28+n:]); g=s.g
        s.nom=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]; s.off=s.arr(g['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); W={}; s.pere={}
        def loc(n):
            if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
            x,y,z,w=n.get('rotation',[0,0,0,1]); M=np.eye(4); M[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@np.diag(n.get('scale',[1,1,1])); M[:3,3]=n.get('translation',[0,0,0]); return M
        def p(i,R,q):
            W[i]=R@loc(g['nodes'][i]); s.pere[i]=q
            for j in g['nodes'][i].get('children',[]): p(j,W[i],i)
        for i in g['scenes'][0]['nodes']: p(i,np.eye(4),-1)
        s.W=W; s.J=g['skins'][0]['joints']; s.repos=np.stack([W[i] for i in s.J]); s.M=s.repos@s.off; s.IX={n:i for i,n in enumerate(s.nom)}
    def arr(s,j):
        a=s.g['accessors'][j]; b=s.g['bufferViews'][a['bufferView']]; n=NC[a['type']]; t=np.dtype(TY[a['componentType']]); return np.ndarray((a['count'],n),t,buffer=s.b,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',t.itemsize*n),t.itemsize))
    def prims(s): return [(m.get('name','?'),k,p) for m in s.g['meshes'] for k,p in enumerate(m['primitives'])]
    def attr(s,p,n): return s.arr(p['attributes'][n])
    def monde(s,p): v=s.attr(p,'POSITION').astype(float); M=s.M[0]; return v@M[:3,:3].T+M[:3,3]
    def local(s,v): M=np.linalg.inv(s.M[0]); return v@M[:3,:3].T+M[:3,3]
    def ecrire(s,f):
        for p in s.prims(): a=s.g['accessors'][p[2]['attributes']['POSITION']]; v=s.arr(p[2]['attributes']['POSITION']); a['min']=v.min(0).astype(float).tolist(); a['max']=v.max(0).astype(float).tolist()
        s.g['buffers'][0]['byteLength']=len(s.b); j=json.dumps(s.g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); b=bytes(s.b); b+=b'\0'*(-len(b)%4); open(f,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(b))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(b),b'BIN\0')+b)
