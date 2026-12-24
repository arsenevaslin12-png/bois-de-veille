# Bâtiments vus de loin : sans les petits objets, puis réduits. Mêmes matières, dans le même ordre.
import bpy,sys,bmesh
from mathutils import Vector
S,O,*N=sys.argv[sys.argv.index('--')+1:]
for n in N:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{S}/{n}.glb')
    ms=[o for o in bpy.context.scene.objects if o.type=='MESH']; a=sum(len(o.data.polygons) for o in ms)
    for o in ms:
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004); vus=set(); jeter=[]
        for f in bm.faces:
            if f in vus: continue
            ile=[f]; vus.add(f); k=0
            while k<len(ile):
                for e in ile[k].edges:
                    for g in e.link_faces:
                        if g not in vus: vus.add(g); ile.append(g)
                k+=1
            p=[o.matrix_world@v.co for g in ile for v in g.verts]; d=Vector((max(q[i] for q in p)-min(q[i] for q in p) for i in range(3)))
            if max(d)<.42: jeter+=ile
        bmesh.ops.delete(bm,geom=jeter,context='FACES'); bm.to_mesh(o.data); bm.free()
        for l in list(o.data.uv_layers)[1:]: o.data.uv_layers.remove(l)
        bpy.context.view_layer.objects.active=o; m=o.modifiers.new('p','DECIMATE'); m.decimate_type='DISSOLVE'; m.angle_limit=.12; bpy.ops.object.modifier_apply(modifier='p')
        c=sum(len(p.vertices)-2 for p in o.data.polygons); cible=9000
        if c>cible: m=o.modifiers.new('d','DECIMATE'); m.ratio=cible/c; bpy.ops.object.modifier_apply(modifier='d')
    for i in bpy.data.images: i.scale(4,4) if i.size[0] else None
    b=sum(len(p.vertices)-2 for o in ms for p in o.data.polygons); print('LOIN',n,a,'->',b,[len(o.data.materials) for o in ms])
    for m in bpy.data.materials:
        if m.use_nodes:
            for x in [x for x in m.node_tree.nodes if x.type=='TEX_IMAGE']: m.node_tree.nodes.remove(x)
    bpy.ops.export_scene.gltf(filepath=f'{O}/{n}_loin.glb',export_format='GLB',export_materials='EXPORT')
