"""Vérification CPU isolée du GLB réimporté dans Blender. Profil et trois quarts à 2 m."""
import bpy
import math
import sys
from mathutils import Vector
from pathlib import Path

rep=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(rep/'sanglier.glb'))
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=6
scene.cycles.use_denoising=True
scene.render.resolution_x=1100
scene.render.resolution_y=720
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX'
scene.world=bpy.data.worlds.new('Ciel')
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.71,.80,1.,1.)
scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.67
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.0005))
sol=bpy.context.object
sol.name='GEO-Neige'
m=bpy.data.materials.new('MAT-Neige')
m.use_nodes=True
m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.65,.71,.76,1)
sol.data.materials.append(m)
for xyz,force,r in [((1.7,-2.1,3.8),245,1.3),((-.8,1.5,1.6),75,2.)]:
    bpy.ops.object.light_add(type='AREA',location=xyz)
    l=bpy.context.object
    l.data.energy=force; l.data.shape='DISK'; l.data.size=r
    l.rotation_euler=(Vector((0.,0.,.4))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
scene.camera=camera=bpy.context.object
camera.data.lens=38
arm=next(x for x in scene.objects if x.type=='ARMATURE')
print('CLIPS',[(a.name,list(a.frame_range)) for a in bpy.data.actions],flush=True)
print('PISTES',[(x.name,x.mute) for x in arm.animation_data.nla_tracks],flush=True)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for t in arm.animation_data.nla_tracks:
    t.mute=True
if not args: args=['repos']
for arg in args:
    nom,_,temps=arg.partition('=')
    if nom!='repos':
        ac=next(x for x in bpy.data.actions if x.name.startswith(nom))
        arm.animation_data.action=ac
        if ac.slots: arm.animation_data.action_slot=ac.slots[0]
        scene.frame_set(int(float(temps)*scene.render.fps))
    else:
        arm.animation_data.action=None
        scene.frame_set(0)
    for angle,lib in [(0,'profil'),(52,'trois-quarts')]:
        vise=Vector((0,-.092,.452))
        a=math.radians(angle)
        camera.location=vise+Vector((math.cos(a),-math.sin(a),.128)).normalized()*2.
        camera.rotation_euler=(vise-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(rep/'apercus'/(arg+'-'+lib+'.png'))
        bpy.ops.render.render(write_still=True)
