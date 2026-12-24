"""Diagnostic et extraction des scènes GLB muséales. Aucune dépendance glTF externe."""
import json, struct, os, sys
from pathlib import Path
import cv2, numpy as np
W=Path(__file__).resolve().parents[1]
OUT=W/'tests'/'faune6'
OUT.mkdir(exist_ok=True,parents=True)
def unit(q):
    return q/np.maximum(np.linalg.norm(q,axis=-1,keepdims=True),1.e-10)
def read(n):
    path=W/'scans'/(n+'.glb')
    if not path.exists():path=OUT/(n+'.glb')
    with path.open('rb') as f:
        f.seek(12)
        size,tag=struct.unpack('II',f.read(8))
        g=json.loads(f.read(size))
        f.read(8); raw=f.read()
    def view(k):
        v=g['bufferViews'][k]
        start=v.get('byteOffset',0)
        return memoryview(raw)[start:start+v['byteLength']]
    def accessor(i):
        a=g['accessors'][i]; data=view(a['bufferView'])
        d=np.dtype({5123:'u2',5125:'u4',5126:'f4',5121:'u1'}[a['componentType']])
        dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        return np.ndarray((a['count'],dim),dtype=d,buffer=data,offset=a.get('byteOffset',0),strides=(g['bufferViews'][a['bufferView']].get('byteStride',dim*d.itemsize),d.itemsize))
    pos=[]; tex=[]; tris=[]; norm=[]
    def visit(i,mat):
        node=g['nodes'][i]; l=np.eye(4)
        if 'matrix' in node: l=np.array(node['matrix']).reshape(4,4).T
        else:
            x,y,z,w=node.get('rotation',(0,0,0,1))
            s=np.diag(node.get('scale',(1,1,1)))
            l[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@s
            l[:3,3]=node.get('translation',(0,0,0))
        mat=mat@l
        if 'mesh' in node:
            for prim in g['meshes'][node['mesh']]['primitives']:
                a=prim['attributes']
                if 'NORMAL' not in a:continue
                t=accessor(prim['indices']).astype(np.int32).reshape(-1,3)
                tris.append(t+sum(len(v) for v in pos))
                pos.append((accessor(a['POSITION'])@mat[:3,:3].T+mat[:3,3]).astype('f'))
                norm.append(unit(accessor(a['NORMAL'])@np.linalg.inv(mat[:3,:3])).astype('f'))
                tex.append(accessor(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else np.zeros((len(pos[-1]),2),dtype='f'))
        for j in node.get('children',[]):visit(j,mat)
    for i in g['scenes'][g.get('scene',0)]['nodes']:visit(i,np.eye(4))
    p,t,uv,no=map(np.concatenate,(pos,tris,tex,norm))
    if not g.get('textures'):
        p-=p.min(0); p/=np.ptp(p,axis=0).max()
        return p,t,uv,no,np.full((8,8,3),170,np.uint8)
    im=g['textures'][0]['source']
    rgb=cv2.imdecode(np.frombuffer(view(g['images'][im]['bufferView']),np.uint8),1)
    p-=p.min(0); p/=np.ptp(p,axis=0).max()
    print(n,len(p),len(t),p.max(0).round(3),rgb.shape,uv.min(0),uv.max(0),flush=True)
    return p,t,uv,no,rgb
def display(p,t,uv,no,rgb,name,dim=460):
    rng=np.random.default_rng(42)
    a,b,c=np.split(p[t],3,1)
    areas=np.linalg.norm(np.cross((b-a)[:,0],(c-a)[:,0]),axis=-1)
    q=rng.choice(len(t),min(1600000,dim*dim*8),p=areas/areas.sum())
    r=rng.random((len(q),2),dtype=np.float32)
    r=np.where(r.sum(1,keepdims=True)>1,1-r,r); r=np.column_stack((r,1-r.sum(1)))
    def samples(x):return np.einsum('ij,ijk->ik',r,x[t[q]])
    v=samples(p); n=unit(samples(no)); s=samples(uv)%1
    color=rgb[(s[:,1]*(rgb.shape[0]-1)).astype(int),(s[:,0]*(rgb.shape[1]-1)).astype(int)]
    color=np.clip(color*(.85+.22*n[:,1:2]),0,255).astype('u1')
    cols=[]
    for i,j,k,sgn in ((0,1,2,1),(2,1,0,1),(0,2,1,1),(0,1,2,-1)):
        order=np.argsort(v[:,k]*sgn)
        loc=(v[order][:,[i,j]]*dim).astype(int).clip(0,dim-1)
        pic=np.full((dim,dim,3),[66,61,57],np.uint8)
        pic[dim-1-loc[:,1],loc[:,0]]=color[order]
        for x in range(0,dim,dim//10):
            cv2.line(pic,(x,0),(x,dim),(105,89,82),1)
            cv2.line(pic,(0,dim-x-1),(dim,dim-x-1),(105,89,82),1)
        cv2.putText(pic,'%s %s%s %+d'%(name,'xyz'[i],'xyz'[j],sgn),(4,18),0,.46,(220,245,255),1,cv2.LINE_AA)
        cols.append(pic)
    cv2.imwrite(str(OUT/(name+'.jpg')),np.hstack(cols))
if __name__=='__main__':
    for name in sys.argv[1:]:
        data=read(name)
        np.savez(OUT/(name+'.npz'),p=data[0],t=data[1],uv=data[2],no=data[3])
        cv2.imwrite(str(OUT/(name+'.png')),data[4])
        display(*data,name)



