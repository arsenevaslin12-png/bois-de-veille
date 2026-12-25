import bpy,mathutils as M
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='bruts/ducato.glb')
for o in bpy.data.objects:
    if o.type!='MESH': continue
    V=[o.matrix_world@M.Vector(c) for c in o.bound_box]; a=[min(v[i] for v in V) for i in range(3)]; b=[max(v[i] for v in V) for i in range(3)]
    print('OB',o.name[:26],len(o.data.polygons),[round(x) for x in a],[round(x) for x in b],[m.name for m in o.data.materials])
for m in bpy.data.materials: 
    n=[x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED']; print('MA',m.name,[round(v,2) for v in n[0].inputs['Base Color'].default_value] if n else '', [x.image.name for x in m.node_tree.nodes if x.type=='TEX_IMAGE'])
