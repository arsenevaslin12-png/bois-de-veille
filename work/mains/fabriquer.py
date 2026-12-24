import bpy,sys,math,numpy as np
from mathutils import Vector,Matrix,Quaternion
S,T,J=sys.argv[sys.argv.index('--')+1:][:3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=f'{S}/vr_glove_right_model_slim.fbx')
sc=bpy.context.scene
arm=[o for o in sc.objects if o.type=='ARMATURE'][0]; g=[o for o in sc.objects if o.type=='MESH'][0]
for o in list(sc.objects):
    if o not in (arm,g): bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT'); 
for o in (arm,g): o.select_set(True)
bpy.context.view_layer.objects.active=arm
arm.animation_data_clear(); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
arm.name='Main'; g.name='Gant'
# --- matière
def mat(n,col,nor,orm,ech=1.):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']
    def img(f,cs):
        i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(f); i.image.colorspace_settings.name=cs; return i
    t.links.new(img(col,'sRGB').outputs[0],b.inputs['Base Color'])
    nm=t.nodes.new('ShaderNodeNormalMap'); t.links.new(img(nor,'Non-Color').outputs[0],nm.inputs['Color']); t.links.new(nm.outputs[0],b.inputs['Normal'])
    sp=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(img(orm,'Non-Color').outputs[0],sp.inputs[0]); t.links.new(sp.outputs[1],b.inputs['Roughness']); return m
g.data.materials.clear(); g.data.materials.append(mat('Cuir',f'{T}/gant_couleur.jpg',f'{T}/gant_normale.png',f'{T}/gant_orm.jpg'))
for p in g.data.polygons: p.use_smooth=True
# --- manche : le drap et les côtes de laine déjà dans le jeu
av=set(sc.objects); bpy.ops.import_scene.gltf(filepath=f'{J}/arc_vue.glb'); nv=[o for o in sc.objects if o not in av]
src=[o for o in nv if 'PRISE' in o.name and 'arc' in o.name][0]
garder=[i for i,m in enumerate(src.data.materials) if any(k in m.name for k in('Drap','Surjet'))]
me=src.data.copy(); m=bpy.data.objects.new('Manche',me); sc.collection.objects.link(m)
d=Vector((-.42,-.87,-.27)).normalized(); c0=Vector((-.0545,-.0935,-.0165)) # centre du poignet d'origine
import bmesh
bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.transform(bm,matrix=src.matrix_world,verts=bm.verts)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index not in garder or (f.calc_center_median()-c0).dot(d)<.02],context='FACES')
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
R=d.rotation_difference(Vector((0,1,0))).to_matrix().to_4x4()
bmesh.ops.transform(bm,matrix=Matrix.Translation((.014,-.022,.004))@Matrix.Diagonal((1.12,1.,1.12,1))@R@Matrix.Translation(-c0),verts=bm.verts)
bm.to_mesh(me); bm.free()
bpy.context.view_layer.objects.active=m; bpy.ops.object.select_all(action='DESELECT'); m.select_set(True); bpy.ops.object.material_slot_remove_unused()
de=m.modifiers.new('D','DECIMATE'); de.ratio=.42; bpy.ops.object.modifier_apply(modifier='D')
vg=m.vertex_groups.new(name='avant_bras'); vg.add(range(len(me.vertices)),1.,'REPLACE')
for o in nv: bpy.data.objects.remove(o)
# un os de plus : le poignet peut plier sans la manche
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
e=arm.data.edit_bones; w=e['wrist_r']; a=e.new('avant_bras'); a.head=w.head; a.tail=w.head+Vector((0,.1,0)); a.parent=e['Root']
for n in [b.name for b in e if b.name.endswith('_aux')]: e.remove(e[n])
bpy.ops.object.mode_set(mode='OBJECT')
md=m.modifiers.new('A','ARMATURE'); md.object=arm; m.parent=arm
print('MANCHE',len(me.polygons),[round(x,3) for x in m.dimensions],[x.name.encode('ascii','ignore') for x in me.materials])
# --- prises : chaque phalange se ferme jusqu'au contact
DOIGTS=['index','middle','ring','pinky']
G={v.name:v.index for v in g.vertex_groups}
co=np.array([v.co for v in g.data.vertices]); W=np.zeros((len(co),len(G)))
for v in g.data.vertices:
    for q in v.groups: W[v.index,q.group]=q.weight
def eval_verts():
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); o=g.evaluated_get(dg); n=len(o.data.vertices); a=np.empty(n*3); o.data.vertices.foreach_get('co',a); return a.reshape(-1,3)
def neutre():
    for b in arm.pose.bones: b.rotation_mode='QUATERNION'; b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
def tourner(nom,axe,ang): # axe dans l'espace de l'armature, au repos
    b=arm.pose.bones[nom]; q=(b.bone.matrix_local.to_quaternion().inverted()@Quaternion(axe,ang)@b.bone.matrix_local.to_quaternion()); b.rotation_quaternion=b.rotation_quaternion@q
def tete(n): return arm.data.bones[n].head_local.copy()
def charniere(f):
    a,b,c=[tete(f'finger_{f}_{k}_r') for k in(0,1,2)]; u=(b-a).normalized(); n=Vector((1,0,0)); return u.cross(n).normalized()
def fermer(sdf,maxi=(80,95,60),ecart=.0012,stop={}):
    for f in DOIGTS:
        ax=charniere(f); idx=[G[f'finger_{f}_{k}_r'] for k in(0,1,2)]
        for k in(0,1,2):
            lim=stop.get(f,maxi)[k]; pris=W[:,idx[k:]].sum(1)>.55
            pas=4.; tot=0.
            while tot<lim:
                av=arm.pose.bones[f'finger_{f}_{k}_r'].rotation_quaternion.copy(); tourner(f'finger_{f}_{k}_r',ax,math.radians(pas)); p=eval_verts()[pris]
                if sdf(p).min()<ecart:
                    arm.pose.bones[f'finger_{f}_{k}_r'].rotation_quaternion=av
                    if pas<=1: break
                    pas/=2
                else: tot+=pas
def pouce(sdf,oppose=46,plis=(45,50),ecart=.0012):
    tourner('finger_thumb_0_r',Vector((0,-1,0)),math.radians(oppose*.55)); tourner('finger_thumb_0_r',Vector((0,0,1)),math.radians(-oppose*.25))
    for k in(1,2):
        n=f'finger_thumb_{k}_r'; u=(tete('finger_thumb_2_r')-tete('finger_thumb_1_r')).normalized(); ax=u.cross(Vector((.55,0,-.83))).normalized(); idx=[G[f'finger_thumb_{j}_r'] for j in range(k,3)]; pris=W[:,idx].sum(1)>.55; pas=4.; tot=0.
        while tot<plis[k-1]:
            av=arm.pose.bones[n].rotation_quaternion.copy(); tourner(n,ax,math.radians(pas)); p=eval_verts()[pris]
            if sdf(p).min()<ecart:
                arm.pose.bones[n].rotation_quaternion=av
                if pas<=1: break
                pas/=2
            else: tot+=pas
def cylindre(o,a,r):
    o=np.array(o); a=np.array(Vector(a).normalized())
    return lambda p: np.linalg.norm((p-o)-np.outer((p-o)@a,a),axis=1)-r
def boite(o,demi,rot,r=.006):
    M=np.array(rot.to_matrix()); o=np.array(o); h=np.array(demi)-r
    def f(p):
        q=np.abs((p-o)@M)-h; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
    return f
# plan de la paume, côté +X, mesuré sous la base des doigts
pa=co[(co[:,1]<-.055)&(co[:,1]>-.082)&(np.abs(co[:,2])<.03)]; PX=float(np.percentile(pa[:,0],97)); print('PAUME',round(PX,4))
def axe_prise(r,y=-.081,incl=14): # l'axe d'un manche, en travers de la paume, un peu en biais
    return (PX+r+.0015,y,0.),(0.,-math.sin(math.radians(incl)),math.cos(math.radians(incl)))
POSES={}
def noter(n):
    POSES[n]={b.name:tuple(b.rotation_quaternion) for b in arm.pose.bones if b.name.startswith('finger')}
objets={}
def essai(n,sdf,pc=True,**k):
    neutre(); fermer(sdf,**k); 
    if pc: pouce(sdf)
    noter(n)
for n,r,y,i in[('lampe',.0215,-.083,12),('arc',.0185,-.083,14),('pompe',.0245,-.087,40)]:
    o,a=axe_prise(r,y,i); essai(n,cylindre(o,a,r)); objets[n]=(o,a,r)
o,a=axe_prise(.0205,-.082,16); essai('crosse',cylindre(o,a,.0205),stop={'index':(12,42,22)}); objets['crosse']=(o,a,.0205)
# la corde : trois doigts en crochet, l'auriculaire replié
neutre(); 
for f,q in{'index':(18,62,38),'middle':(22,66,40),'ring':(26,66,40),'pinky':(46,74,44)}.items():
    for k in(0,1,2): tourner(f'finger_{f}_{k}_r',charniere(f),math.radians(q[k]))
tourner('finger_thumb_0_r',Vector((0,-1,0)),math.radians(12)); tourner('finger_thumb_1_r',Vector((0,0,-1)),math.radians(14)); noter('corde')
bpy.context.view_layer.update(); cc=sum((arm.pose.bones[f'finger_{f}_{k}_r'].head for f in('index','middle','ring') for k in('1','2')),Vector())/6; cd=sum((arm.pose.bones[f'finger_{f}_r_end'].head for f in('index','middle','ring')),Vector())/3
objets['corde']=(tuple((cc*.62+cd*.38)),(0.,0.,1.),.004)
R=Quaternion((1,0,0),math.radians(48)); oo=(PX+.0165,-.088,.006); sd=boite(oo,(.0150,.0300,.075),R); neutre(); fermer(sd,maxi=(70,85,50)); pouce(sd,oppose=8,plis=(18,22)); noter('talkie'); objets['talkie']=(oo,R,None)
neutre()
for f,q in{'index':(8,14,8),'middle':(12,18,10),'ring':(15,20,10),'pinky':(18,22,12)}.items():
    for k in(0,1,2): tourner(f'finger_{f}_{k}_r',charniere(f),math.radians(q[k]))
noter('repos')
# --- une animation d'une image par prise
arm.animation_data_create()
for n,P in POSES.items():
    ac=bpy.data.actions.new(n); arm.animation_data.action=ac
    for b,q in P.items():
        arm.pose.bones[b].rotation_quaternion=q
        for t in(1,2): arm.pose.bones[b].keyframe_insert('rotation_quaternion',frame=t)
    tr=arm.animation_data.nla_tracks.new(); tr.name=n; tr.strips.new(n,1,ac); tr.mute=True
arm.animation_data.action=None
import json; json.dump({n:[list(o),list(a) if r else list(a),r] for n,(o,a,r) in objets.items()},open(f'{T}/prises.json','w'))
bpy.ops.wm.save_as_mainfile(filepath=f'{T}/main.blend')
bpy.ops.object.select_all(action='DESELECT')
neutre()
for o in(arm,g,m): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{T}/main.glb',use_selection=True,export_format='GLB',export_animation_mode='NLA_TRACKS',export_image_format='JPEG',export_jpeg_quality=90,export_tangents=True)
# --- planche de contrôle
s=sc; s.render.engine='BLENDER_EEVEE'; s.render.resolution_x=s.render.resolution_y=420; s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.62,1); s.world.node_tree.nodes['Background'].inputs[1].default_value=.7
su=bpy.data.objects.new('S',bpy.data.lights.new('S','SUN')); su.data.energy=3; su.rotation_euler=(.7,.3,.5); s.collection.objects.link(su)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=.27; cam.data.clip_start=.001
gm=bpy.data.materials.new('o'); gm.diffuse_color=(.6,.1,.05,1); gm.use_nodes=True; gm.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(.5,.08,.04,1)
for n in POSES:
    neutre()
    for b,q in POSES[n].items(): arm.pose.bones[b].rotation_quaternion=q
    ob=None
    if n in objets:
        o,a,r=objets[n]
        if r: bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=.22,location=o,vertices=40); ob=bpy.context.object; ob.rotation_euler=Vector(a).to_track_quat('Z','Y').to_euler()
        else: bpy.ops.mesh.primitive_cube_add(size=1,location=o); ob=bpy.context.object; ob.scale=(.030,.060,.150); ob.rotation_mode='QUATERNION'; ob.rotation_quaternion=a
        ob.data.materials.append(gm)
    for i,dv in enumerate([(1,-.35,.25),(-1,-.3,.35),(.2,-.3,1)]):
        dv=Vector(dv).normalized(); cam.location=Vector((.01,-.05,0))+dv*.6; cam.rotation_euler=dv.to_track_quat('Z','Y').to_euler(); s.render.filepath=f'{T}/v-{n}-{i}.png'; bpy.ops.render.render(write_still=True)
    if ob: bpy.data.objects.remove(ob)
