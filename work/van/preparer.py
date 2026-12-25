# Le van : échelle réelle, pièces mobiles séparées, sigle retiré. Avant = -Y ici, +Z dans le jeu.
import bpy,mathutils as M,os
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='bruts/ducato.glb')
O=[o for o in bpy.data.objects if o.type=='MESH']
for o in O:
    m=o.matrix_world.copy(); o.parent=None; o.data.transform(M.Matrix.Scale(.0108,4)@m); o.matrix_world=M.Matrix()
for o in [o for o in bpy.data.objects if o.type!='MESH']: bpy.data.objects.remove(o)
G={}
for o in O:
    n=o.name
    k='volant' if 'driving_wheel' in n else next(('roue_'+w for w in('FL','FR','BL','BR') if w+'_wheel' in n),None) or ('vitres' if 'exterior_glass' in n else 'dedans' if 'interior' in n else 'dehors')
    G.setdefault(k,[]).append(o)
for k,l in G.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in l: o.select_set(True)
    bpy.context.view_layer.objects.active=l[0]; bpy.ops.object.join(); o=l[0]; o.name=k; o.data.name=k
    if k=='volant' or k.startswith('roue'):
        V=[v.co for v in o.data.vertices]; c=sum(V,M.Vector())/len(V); o.data.transform(M.Matrix.Translation(-c)); o.location=c
    for p in o.data.polygons: p.use_smooth=True
    print('PIECE',k,len(o.data.polygons),[round(x,2) for x in o.location],[m.name for m in o.data.materials])
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.shade_auto_smooth(angle=.6) if hasattr(bpy.ops.object,'shade_auto_smooth') else None
bpy.ops.export_scene.gltf(filepath=os.path.abspath('../../jeu/modeles/van.glb'),export_apply=True,export_animations=False,export_yup=True)
