import os,bpy,sys,mathutils as M,math
n=sys.argv[-1]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'bruts/{n}.glb')
O=[o for o in bpy.data.objects if o.type=='MESH']; mi=M.Vector((1e9,)*3); ma=-mi
for o in O:
    for c in o.bound_box: v=o.matrix_world@M.Vector(c); mi=M.Vector(map(min,mi,v)); ma=M.Vector(map(max,ma,v))
d=ma-mi; print('BOITE',n,[round(x,2) for x in d],len(O),'objets',[m.name for m in bpy.data.materials][:20])
s=bpy.context.scene; s.render.engine='BLENDER_WORKBENCH'; s.display.shading.light='STUDIO'; s.display.shading.color_type='TEXTURE'; s.render.resolution_x=640; s.render.resolution_y=400
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.clip_start=.001*d.length; c.data.clip_end=100*d.length
L=max(d.x,d.y); ax=M.Vector((1,0,0)) if d.x>d.y else M.Vector((0,1,0)); la=M.Vector((0,1,0)) if d.x>d.y else M.Vector((1,0,0)); ce=(mi+ma)/2
def vue(p,q,f,k): c.location=p; c.rotation_euler=(q-p).to_track_quat('-Z','Y').to_euler(); c.data.lens=f; s.render.filepath=os.path.abspath(f'../tests/van-{n}-{k}.png'); bpy.ops.render.render(write_still=True)
vue(ce+ax*L*1.1+la*L*.8+M.Vector((0,0,L*.35)),ce,35,0)
for k,sg in ((1,1),(2,-1)): p=ce+ax*sg*L*.12+la*min(d.x,d.y)*.0+M.Vector((0,0,d.z*.22)); vue(p,p+ax*sg*L-M.Vector((0,0,L*.12)),18,k)
