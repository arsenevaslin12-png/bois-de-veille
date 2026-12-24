"""Vues de contrôle CPU du fichier final réimporté dans Blender."""
from pathlib import Path
import bpy
from mathutils import Vector

rep=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(rep/'renard.glb'))
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4
scene.cycles.use_denoising=True
scene.render.resolution_x=850
scene.render.resolution_y=630
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('Sous-bois')
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.71,.80,1.,1.)
scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.67
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.0005))
sol=bpy.context.object
sol.name='GEO-Neige'
bpy.ops.object.light_add(type='AREA',location=(-1.5,-1.7,3.8))
l=bpy.context.object
l.data.energy=265
l.data.size=1.6
l.rotation_euler=(Vector((0.,0.,.4))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
scene.camera=camera=bpy.context.object
camera.data.lens=48
arm=next(x for x in scene.objects if x.type=='ARMATURE')
for t in arm.animation_data.nla_tracks: t.mute=True
arm.animation_data.action=None
scene.frame_set(0)
for nom,xyz,point in [('profil',(-1.72,.085,.64),(.11,.0,.35)),('face',(-.15,-1.31,.86),(.125,-.09,.34))]:
    camera.location=xyz
    camera.rotation_euler=(Vector(point)-camera.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(rep/'images'/(nom+'.png'))
    bpy.ops.render.render(write_still=True)
