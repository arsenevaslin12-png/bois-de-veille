# Un vrai feu simulé (Mantaflow), intégré dans la profondeur, puis rangé en planche de 64 images qui boucle.
import bpy,sys,numpy as np,math,os
O=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.frame_start=1; s.frame_end=122; s.render.fps=30
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,.80)); d=bpy.context.object; d.scale=(.80,.80,1.62); bpy.ops.object.transform_apply(scale=True)
m=d.modifiers.new('F','FLUID'); m.fluid_type='DOMAIN'; D=m.domain_settings; D.domain_type='GAS'; D.resolution_max=168; D.use_adaptive_domain=False; D.cache_directory=O+'/cache'; D.cache_type='ALL'; D.cache_frame_start=1; D.cache_frame_end=122
D.vorticity=.55; D.burning_rate=.40; D.flame_smoke=.35; D.flame_vorticity=1.0; D.flame_max_temp=2.6; D.flame_ignition=1.25; D.alpha=1.6; D.beta=5.2; D.use_noise=False; D.time_scale=1.15; D.use_dissolve_smoke=True; D.dissolve_speed=28
for b in('use_collision_border_front','use_collision_border_back','use_collision_border_left','use_collision_border_right','use_collision_border_top'): setattr(D,b,False)
rng=np.random.default_rng(3)
for i in range(9):
    a=i*2.4; r=.052*math.sqrt(i); bpy.ops.mesh.primitive_uv_sphere_add(radius=.026+.016*rng.random(),location=(math.cos(a)*r,math.sin(a)*r,.11+.03*rng.random())); e=bpy.context.object; f=e.modifiers.new('F','FLUID'); f.fluid_type='FLOW'; q=f.flow_settings; q.flow_type='FIRE'; q.flow_behavior='INFLOW'; q.fuel_amount=.95; q.surface_distance=1.; q.use_initial_velocity=True; q.velocity_coord=(0,0,2.1)
    for t in range(1,122,6): q.fuel_amount=.4+2.2*rng.random(); q.keyframe_insert('fuel_amount',frame=t)
for a in(0,1): # souffles d'air qui font danser
    bpy.ops.object.effector_add(type='TURBULENCE',location=(0,0,.6)); t=bpy.context.object; t.field.strength=3.4; t.field.size=.19; t.field.flow=.4; t.field.noise=1.
bpy.context.view_layer.objects.active=d; d.select_set(True)
with bpy.context.temp_override(object=d,active_object=d,selected_objects=[d]): bpy.ops.fluid.bake_all()
im=[]
for f in range(1,123):
    s.frame_set(f); g=d.evaluated_get(bpy.context.evaluated_depsgraph_get()).modifiers['F'].domain_settings; n=tuple(g.domain_resolution)
    if f<38: continue
    a=np.empty(n[0]*n[1]*n[2],dtype='f4')
    fl=np.array(g.flame_grid[:],dtype='f4'); de=np.array(g.density_grid[:],dtype='f4')
    if fl.size!=a.size: print('taille',fl.size,n); continue
    fl=fl.reshape(n[2],n[1],n[0]); de=de.reshape(n[2],n[1],n[0]); im.append(np.stack([fl.sum(1)/n[1],fl.max(1)],2)[::-1])
im=np.array(im); print('IMAGES',im.shape,im[...,0].max(),im[...,1].max()); np.save(O+'/feu.npy',im)
