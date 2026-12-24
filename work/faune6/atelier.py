"""Blender 5.2 en mode arrière-plan. Décimation, fermeture, atlas et reprojection.
La BVH garde la correspondance avec les UV et les normales de la photogrammétrie.
Les 3 maillages ont des îlots indépendants afin de conserver les coutures aux LOD.
"""
import bpy,bmesh,numpy as np,sys,time,math,os
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
D=Path(__file__).resolve().parents[1]/'tests'/'faune6'
def unit(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-10)
def dot(a,b):
    return np.einsum('ij,ij->i',a,b)
def mesh(p,t,name):
    # La plupart des GLB ont une copie du sommet par coin de triangle.
    ids=np.rint((p.astype(float)+1)*1.e5).astype('int64')
    k=ids[:,0]*1000000000000+ids[:,1]*1000000+ids[:,2]
    _,ix,inverse=np.unique(k,return_inverse=True,return_index=True)
    t=inverse[t].astype('i4')
    t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
    m=bpy.data.meshes.new('GEO-'+name)
    m.vertices.add(len(ix));m.vertices.foreach_set('co',p[ix].astype('f').ravel())
    m.loops.add(t.size); m.loops.foreach_set('vertex_index',t.ravel())
    m.polygons.add(len(t));m.polygons.foreach_set('loop_start',np.arange(0,t.size,3,dtype='i4'))
    m.update(calc_edges=True); m.validate(verbose=False)
    o=bpy.data.objects.new(m.name,m)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    return o
def simple(o,n):
    if n>=len(o.data.polygons):return
    f=o.modifiers.new('Conserver la silhouette','DECIMATE'); f.ratio=n/len(o.data.polygons)
    f.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=f.name)
def sew(o,name):
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00024)
    bmesh.ops.dissolve_degenerate(bm,dist=.00003,edges=bm.edges[:])
    # Isoler les copeaux du tronc sans supprimer les rémiges individuelles.
    todo=set(bm.verts)
    small=[]
    while todo:
        here=[todo.pop()]
        for v in here:
            for e in v.link_edges:
                u=e.other_vert(v)
                if u in todo:todo.remove(u);here.append(u)
        if len(here)<(55 if name not in ['geai_ailes','chouette_oural_ailes'] else 18):
            small.extend(here)
    if small:bmesh.ops.delete(bm,geom=small,context='VERTS')
    edges=[e for e in bm.edges if e.is_boundary]
    if edges:bmesh.ops.holes_fill(bm,edges=edges,sides=0)
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(o.data);bm.free()
    o.data.update()
def array(seq,attr,count,dtype='f'):
    a=np.empty(count*len(seq),dtype=dtype)
    seq.foreach_get(attr,a)
    return a.reshape(-1,count)
def deplier(o,res):
    b=bpy.ops
    if not o.data.uv_layers:o.data.uv_layers.new(name='Plumage')
    b.object.mode_set(mode='EDIT');b.mesh.select_all(action='SELECT')
    b.uv.smart_project(angle_limit=math.radians(65),island_margin=2./res,margin_method='FRACTION',scale_to_bounds=False)
    b.object.mode_set(mode='OBJECT')
    m=o.data
    m.polygons.foreach_set('use_smooth',np.ones(len(m.polygons),dtype=bool));m.update();m.calc_tangents()
    p=array(m.vertices,'co',3)
    ix=array(m.loops,'vertex_index',1,'i4')[:,0]
    no=array(m.loops,'normal',3)
    uv=array(m.uv_layers.active.data,'uv',2)
    ta=np.hstack([array(m.loops,'tangent',3),array(m.loops,'bitangent_sign',1)])
    k=np.c_[ix,np.rint(uv*1.e6).astype('i'),ta[:,3].astype('i')]
    _,first,inds=np.unique(k,axis=0,return_index=True,return_inverse=True)
    return p[ix[first]],no[first],uv[first],ta[first],inds.reshape(-1,3).astype('i')
def pixels(tri,uv,res):
    # Rasterisation des îlots par lots de boîtes comparables.
    u=uv[tri]*res-.5
    lo=np.ceil(u.min(1)).astype(int).clip(0,res-1)
    hi=np.floor(u.max(1)).astype(int).clip(0,res-1)
    size=hi-lo+1
    keys=np.ceil(np.log2(size.clip(1))).astype(int)
    pix=[];ids=[];barys=[]
    for a,b in np.unique(keys,axis=0):
        m=np.flatnonzero((keys[:,0]==a)&(keys[:,1]==b))
        xy=np.indices((1<<int(a),1<<int(b))).reshape(2,-1).T
        points=lo[m,None,:]+xy
        p,q,r=u[m].transpose(1,0,2);j=q-p;k=r-p
        det=j[:,0]*k[:,1]-j[:,1]*k[:,0]
        d=points-p[:,None,:]; f=np.where(abs(det)<1.e-8,1.e-8,det)[:,None]
        v=(k[:,1,None]*d[:,:,0]-k[:,0,None]*d[:,:,1])/f
        w=(j[:,0,None]*d[:,:,1]-j[:,1,None]*d[:,:,0])/f
        good=(v>=0)&(w>=0)&(v+w<=1)&(abs(det[:,None])>1.e-8)&(points[:,:,0]<res)&(points[:,:,1]<res)
        pix.append(points[good]); ids.append(m[np.nonzero(good)[0]])
        barys.append(np.stack((1.-v-w,v,w),axis=-1)[good])
    return np.concatenate(pix),tri[np.concatenate(ids)],np.concatenate(barys).astype('f')
def bake(o,bvh,hp,ht,huv,hno,name,lod,res):
    p,no,uv,ta,t=deplier(o,res)
    xy,faces,w=pixels(t,uv,res)
    def interpolate(q):return np.einsum('ij,ijk->ik',w,q[faces])
    pt=interpolate(p); n=unit(interpolate(no)); tang=interpolate(ta)
    # Sur la surface d'origine, retracer la texture par coordonnées barycentriques.
    find=bvh.find_nearest
    hi=np.fromiter((find(v)[2] for v in pt.tolist()),dtype='i4',count=len(pt))
    tri=ht[hi]
    a,b,c=hp[tri].transpose(1,0,2);j=b-a;k=c-a;d=pt-a
    jj=dot(j,j);kk=dot(k,k);jk=dot(j,k);dj=dot(d,j);dk=dot(d,k)
    fac=1./np.maximum(jj*kk-jk*jk,1.e-22)
    v=(kk*dj-jk*dk)*fac;w1=(jj*dk-jk*dj)*fac
    ww=np.clip(np.stack((1.-v-w1,v,w1),axis=1),0.,1.);ww/=np.maximum(ww.sum(1,keepdims=True),1.e-7)
    texel=np.einsum('ij,ijk->ik',ww,huv[tri]); hn=unit(np.einsum('ij,ijk->ik',ww,hno[tri]))
    tangent=unit(tang[:,:3]); bitan=unit(np.cross(n,tangent))*tang[:,3:4]
    nm=np.stack([dot(tangent,hn),dot(bitan,hn),dot(n,hn)],1)
    nm[nm[:,2]<.1]=[0,0,1]
    # Occlusion locale, 9 directions en hémisphère sur chaque sommet. Interpoler
    # sur la surface plutôt que rééchantillonner une ombre dans l'albédo.
    ao=np.zeros(len(p),dtype='f')
    dmax=np.ptp(p,axis=0).max()*.159
    for i,point in enumerate(p):
        nn=Vector(no[i]); ax=nn.orthogonal().normalized(); ay=nn.cross(ax)
        origin=Vector(point)+nn*(dmax*.009)
        for k in range(9):
            theta=k*2.399963;z=(k+.55)/9.;rad=math.sqrt(1-z*z)
            ray=nn*z+ax*(rad*math.cos(theta))+ay*(rad*math.sin(theta))
            dist=bvh.ray_cast(origin,ray,dmax)[3]
            if dist is not None:ao[i]+=1.-dist/dmax
    occ=1.-interpolate((ao/9.)[:,None])[:,0]
    print('ATLAS',name,lod,len(p),len(t),res,len(xy),'pixels',flush=True)
    np.savez(D/(name+'-%d.npz'%lod),p=p,n=no,uv=uv,ta=ta,t=t,pt=pt,xy=xy,texel=texel,occ=occ,nm=nm,res=res)
def make(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    u=np.load(D/('pur-'+name+'.npz'))
    hp=u['p']; ht=u['t']; huv=u['uv']; hno=u['no']
    start=time.monotonic(); print('DEBUT',name,len(ht),flush=True)
    bvh=BVHTree.FromPolygons(hp.tolist(),ht.tolist(),all_triangles=True)
    o=mesh(hp,ht,name)
    wing='ailes' in name
    simple(o,20700 if not wing else 7100);sew(o,name)
    for i,(nf,res) in enumerate([(12000,768),(3500,384),(800,192)] if not wing else [(2300,512),(780,256),(195,128)]):
        simple(o,nf)
        bake(o,bvh,hp,ht,huv,hno,name,i,res)
    print('DUREE',name,round(time.monotonic()-start,1),flush=True)
for nom in sys.argv[sys.argv.index('--')+1:]:make(nom)
