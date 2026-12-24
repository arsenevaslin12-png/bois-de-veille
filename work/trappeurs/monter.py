# blender -b -P monter.py : allège, pose les poids du corps, exporte jeu/modeles/tenue.glb et rend un aperçu
import bpy,numpy as np,math
from mathutils.kdtree import KDTree
J='C:/Users/maxva/Projets/Agents-IA/Claude Code/bois-de-veille-voix/work/jeu/modeles/'; D=np.load('tenue.npz')
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=J+'trappeur_1.glb')
AR=next(o for o in bpy.data.objects if o.type=='ARMATURE'); CO=next(o for o in bpy.data.objects if o.type=='MESH' and 'Trappeur' in o.name)
for o in list(bpy.data.objects):
    if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
os_=[b.name for b in AR.data.bones]; gi={g.index:g.name for g in CO.vertex_groups}; V=np.array([CO.matrix_world@v.co for v in CO.data.vertices]); PW=np.zeros((len(V),len(os_)))
mg=[m.name for m in CO.data.materials]; garde=np.ones(len(V),bool)
for p in CO.data.polygons:
    if mg[p.material_index].startswith('BV_'): garde[list(p.vertices)]=False
for v in CO.data.vertices:
    for g in v.groups:
        if gi[g.group] in os_: PW[v.index,os_.index(gi[g.group])]=g.weight
PW/=np.maximum(PW.sum(1,keepdims=True),1e-6); idx=np.flatnonzero(garde); kd=KDTree(len(idx)); [kd.insert(V[i],int(i)) for i in idx]; kd.balance()
s3=lambda x:(lambda u:u*u*(3-2*u))(np.clip(x,0,1)); CIBLE={'veste':30000,'pantalon':15000,'bottes':11000,'sac':21000}
def poids(n,P):
    W=np.zeros((len(P),len(os_)))
    if n=='sac':
        d=P[:,1]>.10; W[:,os_.index('spine_03')]=1; k=s3((1.12-P[:,2])/.16)*.5; W[:,os_.index('spine_02')]=k; W[:,os_.index('spine_03')]=1-k; b=(~d)&(P[:,2]<1.02); W[b]=0; W[b,os_.index('spine_01')]=1; return W
    if n=='bottes':
        g=P[:,0]>0
        for c,m in(('l',g),('r',~g)):
            b=s3((-.095-P[:,1])/.05)*(P[:,2]<.10); h=s3((P[:,2]-.17)/.07)*.75; W[m,os_.index('ball_'+c)]=b[m]; W[m,os_.index('calf_'+c)]=((1-b)*h)[m]; W[m,os_.index('foot_'+c)]=((1-b)*(1-h))[m]
        return W
    for i,p in enumerate(P):
        for q,k,d in kd.find_n(p,8): W[i]+=PW[k]/(d+.012)**2
    W/=W.sum(1,keepdims=True)
    if n=='veste':
        for b in os_:
            if any(x in b for x in('hand','thumb','index','middle','ring','pinky')): i=os_.index(b); W[:,os_.index('lowerarm_'+b[-1])]+=W[:,i]; W[:,i]=0
        b=s3((.96-P[:,2])/.10)*(np.abs(P[:,0])<.24)*.8; g_=s3((P[:,0]+.10)/.20); W*=(1-b)[:,None]; W[:,os_.index('pelvis')]+=b*.80; W[:,os_.index('thigh_l')]+=b*.20*g_; W[:,os_.index('thigh_r')]+=b*.20*(1-g_)
        c=s3((P[:,2]-1.515)/.07)*(np.abs(P[:,0])<.15)*(P[:,1]<.11); i=os_.index('neck_01'); W*=(1-.55*c)[:,None]; W[:,i]+=.55*c; cap=(P[:,1]>.085)&(P[:,2]>1.38); W[cap]=0; W[cap,os_.index('spine_03')]=1
    return W
for n in CIBLE:
    P,F,C=D[n+'_v'],D[n+'_f'],D[n+'_c']; me=bpy.data.meshes.new(n); me.vertices.add(len(P)); me.vertices.foreach_set('co',P.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,3)); me.update(); me.validate()
    o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.zeros((len(C),1)),np.ones((len(C),1))].astype('f4').ravel())
    m=o.modifiers.new('d','DECIMATE'); m.ratio=CIBLE[n]*2/len(F) if CIBLE[n]*2<len(F) else 1; dg=bpy.context.evaluated_depsgraph_get(); q=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=q; me=q
    N=len(me.vertices); P=np.zeros(N*3,'f4'); me.vertices.foreach_get('co',P); P=P.reshape(-1,3); W=poids(n,P); e=np.zeros(len(me.edges)*2,'i4'); me.edges.foreach_get('vertices',e); e=e.reshape(-1,2); dg_=np.bincount(e.ravel(),minlength=N)[:,None]
    for _ in range(14 if n in('veste','pantalon') else 2): s=np.zeros_like(W); np.add.at(s,e[:,0],W[e[:,1]]); np.add.at(s,e[:,1],W[e[:,0]]); W=.45*W+.55*s/np.maximum(dg_,1)
    q=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,q,1); w/=w.sum(1,keepdims=True)
    for b in os_: o.vertex_groups.new(name=b)
    for i in range(N):
        for k in range(4):
            if w[i,k]>.004: o.vertex_groups[os_[q[i,k]]].add([i],float(w[i,k]),'REPLACE')
    for nom,(a_,b_) in{'UVMap':(0,1),'Repos':(2,None)}.items(): # la pose de repos voyage dans les UV : la matière ne glisse pas quand le corps plie
        l=me.uv_layers.new(name=nom); li=np.zeros(len(me.loops),'i4'); me.loops.foreach_get('vertex_index',li); uv=np.zeros((len(li),2),'f4'); uv[:,0]=P[li,a_]; uv[:,1]=P[li,b_] if b_ is not None else 0; l.data.foreach_set('uv',uv.ravel())
    m=o.modifiers.new('a','ARMATURE'); m.object=AR; o.parent=AR; me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); mt=bpy.data.materials.new(n); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value={'veste':(.35,.12,.03,1),'pantalon':(.05,.055,.065,1),'bottes':(.07,.05,.035,1),'sac':(.06,.09,.08,1)}[n]; mt.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.55; me.materials.append(mt); print(n,N,'sommets',len(me.polygons),'faces',flush=True)
# aperçu
for i,m in enumerate(CO.data.materials):
    pass
b=__import__('bmesh').new(); b.from_mesh(CO.data); vire=[f for f in b.faces if not(mg[f.material_index].startswith('BV_') or mg[f.material_index] in('TR_Mains','TR_Ongle'))]; __import__('bmesh').ops.delete(b,geom=vire,context='FACES'); CO2=CO.copy(); CO2.data=CO.data.copy(); b.to_mesh(CO2.data); sc.collection.objects.link(CO2); CO.hide_render=True
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.render.resolution_x=1500; sc.render.resolution_y=1000; w_=bpy.data.worlds.new('w'); sc.world=w_; w_.use_nodes=True; w_.node_tree.nodes['Background'].inputs[0].default_value=(.6,.7,.85,1); w_.node_tree.nodes['Background'].inputs[1].default_value=.6
su=bpy.data.lights.new('s','SUN'); su.energy=3.; so=bpy.data.objects.new('s',su); so.rotation_euler=(.9,.2,.6); sc.collection.objects.link(so)
import sys
from mathutils import Matrix,Vector
grp=[o for o in sc.objects if o.type=='MESH' and o!=CO]; ca=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',ca); sc.collection.objects.link(co); sc.camera=co; ca.lens=60
for i,ang in enumerate((-.35,.9,2.7)):
    d=Vector((math.sin(ang)*3.2,-math.cos(ang)*3.2,1.15)); co.location=d; co.rotation_euler=(Vector((0,0,.92))-d).to_track_quat('-Z','Y').to_euler(); sc.render.resolution_x=640; sc.render.resolution_y=1000; sc.render.filepath=f'//apercu{i}.png'; sc.render.filepath=__import__('os').getcwd()+f'/apercu{i}.png'; bpy.ops.render.render(write_still=True)
bpy.data.objects.remove(CO2); bpy.data.objects.remove(CO); bpy.data.objects.remove(so); bpy.data.objects.remove(co)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=J+'tenue.glb',export_format='GLB',export_animations=False,export_skins=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
