import bpy, pathlib, shutil
base=pathlib.Path(__file__).resolve().parents[2]
f=base/'jeu/modeles/recit_motoneige.glb'
copie=base/'work/interieurs/bruts/motoneige.glb'
if not copie.exists():shutil.copyfile(f,copie)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(copie))
assert any(o.type=='MESH' for o in bpy.context.scene.objects)
bpy.ops.export_scene.gltf(filepath=str(f),export_format='GLB',export_animations=False,export_cameras=False,export_lights=False)
