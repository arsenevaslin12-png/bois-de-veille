# Skis de randonnée en frêne, fixation à câble, bâton en noisetier. Mètres, ski le long de -Y, spatule vers -Y.
import bpy,sys,math,bmesh
from mathutils import Vector
T,O=sys.argv[sys.argv.index('--')+1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n,c,r=.6,tex=None,m=0.,ech=1.):
    x=bpy.data.materials.new(n); x.use_nodes=True; b=x.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    if tex:
        t=x.node_tree; i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(f'{T}/{tex}.jpg'); i.image.scale(512,512); mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(*c,1); t.links.new(i.outputs[0],b.inputs['Base Color'])
        if n!='Bois': t.links.new(i.outputs[0],b.inputs['Base Color'])
    return x
bois=mat('Bois',(.55,.33,.16),.45,'planches'); rouge=mat('Laque',(.36,.045,.03),.38); cuir=mat('Cuir',(.13,.07,.035),.7); fer=mat('Fer',(.42,.43,.44),.36,m=1.); semelle=mat('Semelle',(.05,.045,.04),.35)
L=1.86
def profil(t): # t 0 talon -> 1 spatule : hauteur, demi-largeur, épaisseur
    z=.035*max(0,(.07-t)/.07)**1.6+ .185*max(0,(t-.83)/.17)**2.05+.012*math.sin(math.pi*min(1,t/.83))
    w=.036+.0095*abs(t-.46)*1.7; w*=1-.93*max(0,(t-.90)/.10)**2.4; w*=1-.22*max(0,(.03-t)/.03)
    return z,w,.0065+.015*max(0,1-abs(t-.45)/.42)**1.2
bm=bmesh.new(); uv=bm.loops.layers.uv.new('UV'); N=72; R=[]
for i in range(N+1):
    t=i/N; z,w,e=profil(t); y=.80-L*t; r=.0035
    R.append([bm.verts.new((x,y,h)) for x,h in((-w,z),(-w,z+e*.55),(-w+r*1.4,z+e),(-w*.28,z+e+.0012),(w*.28,z+e+.0012),(w-r*1.4,z+e),(w,z+e*.55),(w,z))])
for i in range(N):
    for k in range(8):
        a,b=R[i],R[i+1]; f=bm.faces.new((a[k],a[(k+1)%8],b[(k+1)%8],b[k])); f.smooth=k in(1,2,3,4,5); f.material_index=1 if k==7 else 2 if k==3 else 0
        for l in f.loops: l[uv].uv=(l.vert.co.x*3.1+.5,l.vert.co.y*.55)
for q in(R[0],R[-1]): bm.faces.new(q)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new('Ski'); bm.to_mesh(me); bm.free(); ski=bpy.data.objects.new('Ski',me); bpy.context.collection.objects.link(ski)
for m in(bois,semelle,rouge): me.materials.append(m)
def boite(o,t,m,rot=(0,0,0),bis=.002):
    bpy.ops.mesh.primitive_cube_add(size=1,location=o,rotation=rot); b=bpy.context.object; b.scale=t; bpy.ops.object.transform_apply(scale=True); x=b.modifiers.new('b','BEVEL'); x.width=bis; x.segments=2; bpy.ops.object.modifier_apply(modifier='b'); b.data.materials.append(m); return b
def tube(p,r,m,n=8):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; s=c.splines.new('POLY'); s.points.add(len(p)-1)
    for q,x in zip(s.points,p): q.co=(*x,1)
    c.bevel_depth=r; c.bevel_resolution=2; o=bpy.data.objects.new('t',c); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.convert(target='MESH'); o.data.materials.append(m); return o
h=.032; P=[ski]
P+=[boite((0,-.05,h+.002),(.066,.13,.006),fer),boite((-.043,-.075,h+.016),(.004,.075,.030),fer),boite((.043,-.075,h+.016),(.004,.075,.030),fer),boite((0,.115,h+.003),(.070,.075,.008),cuir)]
P+=[tube([(math.sin(a)*.047,-.075+.002*math.cos(a),h+.022+math.cos(a)*.052) for a in [x*math.pi/12-math.pi/2 for x in range(13)]],.0045,cuir)]
P+=[tube([(-.043,-.05,h+.018),(-.046,.06,h+.022),(-.040,.185,h+.034),(0,.215,h+.040),(.040,.185,h+.034),(.046,.06,h+.022),(.043,-.05,h+.018)],.0024,fer),boite((0,-.165,h+.010),(.018,.035,.016),fer)]
bpy.ops.object.select_all(action='DESELECT')
for o in P: o.select_set(True)
bpy.context.view_layer.objects.active=ski; bpy.ops.object.join()
# bâton : poignée à l'origine, pointe vers -Z
C=[tube([(0,0,.06),(.002,.001,-.35),(-.002,.002,-.75),(0,0,-1.16)],.0088,bois,10),tube([(0,0,.075),(0,0,-.075)],.0135,cuir,12),tube([(0,0,-1.15),(0,0,-1.215)],.0042,fer)]
bpy.ops.mesh.primitive_torus_add(major_radius=.062,minor_radius=.0042,major_segments=26,minor_segments=6,location=(0,0,-1.09)); t=bpy.context.object; t.data.materials.append(bois); C.append(t)
for a in range(4): v=Vector((math.cos(a*math.pi/2),math.sin(a*math.pi/2),0)); C.append(tube([(0,0,-1.075),tuple(v*.060+Vector((0,0,-1.09)))],.0022,cuir))
C.append(tube([(.0,.013,.066),(.0,.05,.03),(.01,.055,-.05),(0,.014,-.02)],.003,cuir))
bpy.ops.object.select_all(action='DESELECT')
for o in C: o.select_set(True)
bpy.context.view_layer.objects.active=C[0]; bpy.ops.object.join(); C[0].name='Baton'
for n,o in(('ski',ski),('baton',C[0])):
    for f in o.data.polygons: f.use_smooth=True
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.export_scene.gltf(filepath=f'{O}/{n}.glb',use_selection=True,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=85); print('FAIT',n,len(o.data.polygons),[round(x,3) for x in o.dimensions])
s=bpy.context.scene; s.render.engine='BLENDER_EEVEE'; s.render.resolution_x=1200; s.render.resolution_y=520; s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.6,.65,.72,1)
C[0].location=(.25,-.2,.05); C[0].rotation_euler=(math.pi/2,0,.1)
su=bpy.data.objects.new('S',bpy.data.lights.new('S','SUN')); su.data.energy=3; su.rotation_euler=(.7,.4,0); s.collection.objects.link(su); cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera=cam
d=Vector((1,-.55,.75)).normalized(); cam.location=Vector((0,-.15,0))+d*2.2; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); s.render.filepath=O+'/../../../travail/ski.png'; bpy.ops.render.render(write_still=True)
