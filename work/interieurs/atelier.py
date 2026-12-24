"""Blender en arrière-plan. Unités métriques, origine au sol et textures intégrées."""
import bpy, json, pathlib, math, sys
from math import sin, cos, pi, exp
from mathutils import Vector
ici=pathlib.Path(__file__).resolve().parent
sortie=ici.parents[1]/'jeu/modeles'
def vide():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def exporter(n):
    bpy.ops.object.select_all(action='SELECT')
    if not bpy.context.object: bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    obj=bpy.context.object
    obj.name='GEO-'+n
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.ops.export_scene.gltf(filepath=str(sortie/('inter_'+n+'.glb')),export_format='GLB',export_apply=True,export_yup=True,export_image_format='JPEG',export_jpeg_quality=87,export_cameras=False,export_lights=False,export_animations=False)
def mat(n,c,r=.56,metal=0):
    m=bpy.data.materials.new(n)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*c,1)
    p.inputs['Roughness'].default_value=r
    p.inputs['Metallic'].default_value=metal
    return m
def actif(m):
    a=bpy.context.object
    a.name='GEO-'+m.name
    a.data.materials.append(m)
    return a
def galbe(p,s,m,b=.02,ang=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    a=actif(m);a.dimensions=s
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    a.rotation_euler.y=ang
    v=a.modifiers.new('Pli de tôle','BEVEL');v.width=b;v.segments=5;v.harden_normals=True
    a.modifiers.new('Normales','WEIGHTED_NORMAL')
    return a
def courbe(points,r,m,fermee=False):
    c=bpy.data.curves.new('Tresse','CURVE'); c.dimensions='3D'; c.bevel_depth=r;c.bevel_resolution=2;c.resolution_u=6
    spline=c.splines.new('BEZIER');spline.bezier_points.add(len(points)-1)
    for pt,xyz in zip(spline.bezier_points,points):
        pt.co=xyz;pt.handle_left_type=pt.handle_right_type='AUTO'
    spline.use_cyclic_u=fermee
    ob=bpy.data.objects.new('GEO-'+m.name,c);bpy.context.collection.objects.link(ob);c.materials.append(m)
def pompe():
    vide()
    rouge=mat('Laque usée',(.38,.033,.016),.37)
    email=mat('Céramique',(.61,.55,.44),.36)
    chrome=mat('Nickel',(.45,.44,.38),.32,1)
    joint=mat('Joint',(.014,.013,.012),.69)
    noir=mat('Fonte',(.048,.053,.058),.56,1)
    fond=mat('Compteur',(.022,.035,.038),.30)
    for z,x,y,h,m,b in [(.062,.80,.55,.124,noir,.045),(.145,.75,.49,.07,chrome,.03),(.635,.698,.436,.98,rouge,.069),(1.095,.74,.50,.058,noir,.022),(1.151,.798,.54,.088,chrome,.032),(1.485,.818,.563,.666,email,.091),(1.818,.81,.548,.079,rouge,.033),(1.861,.76,.5,.031,chrome,.013)]:
        galbe((0,0,z),(x,y,h),m,b)
    for s in (-1,1):
        for y,z,x,h,m,r in [(.221,.63,.528,.792,chrome,.015),(.228,.63,.509,.771,rouge,.011),(.286,1.486,.644,.46,chrome,.015),(.298,1.486,.609,.425,joint,.012),(.31,1.486,.58,.384,email,.009),(.318,1.544,.481,.105,fond,.008),(.318,1.399,.481,.099,fond,.008)]:
            galbe((0,s*y,z),(x,.016,h),m,r)
        for i in range(7):
            galbe((0,s*.242,.349+.025*i),(.331,.018,.011),noir,.005)
        for x in (-.219,.219):
            for z in (.292,.969,1.664):
                bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,radius=.012,location=(x,s*(.241 if z<1 else .32),z))
                actif(chrome)
        for z,txt,size in [(1.549,'0  1  4 , 7',.084),(1.4,'0  2  6 , 3',.082),(1.647,'L I T R E S',.038),(.816,'ALPES',.117),(.71,'SUPER   98',.054)]:
            bpy.ops.object.text_add(location=(0,s*(.329 if z>1 else .244),z),rotation=(pi/2,0,pi if s==1 else 0))
            a=actif(email if z<1.6 else noir);a.data.body=txt;a.data.align_x='CENTER';a.data.align_y='CENTER';a.data.size=size;a.data.extrude=.0015;a.data.bevel_depth=.0005
        for x in (-.306,.306):galbe((x,s*.205,.644),(.022,.036,.92),chrome,.009)
    courbe([(.38,.09,1.54),(.584,.079,1.51),(.72,.03,.87),(.652,-.08,.245),(.439,-.12,.212),(.427,-.14,.644),(.531,-.14,1.04)],.022,joint)
    courbe([(.526,-.14,1.08),(.543,-.14,1.32),(.44,-.14,1.414),(.35,-.14,1.41)],.017,chrome)
    galbe((.51,-.14,1.119),(.073,.092,.271),noir,.026,-.175)
    courbe([(.486,-.14,1.211),(.416,-.14,1.18),(.418,-.14,1.072),(.485,-.14,1.064)],.011,chrome)
    for i in range(6):galbe((.52,-.14,1.04+i*.015),(.088,.097,.007),joint,.003)
    exporter('pompe')
def tissu():
    vide()
    laine=mat('Laine',(.27,.094,.048),.9); bord=mat('Galon',(.68,.57,.387),.9)
    def drap(n,m,fn,tissus):
        v=[fn(i/n,j/m) for j in range(m+1) for i in range(n+1)]
        faces=[(q,q+1,q+n+2,q+n+1) for j in range(m) for i in range(n) for q in (j*(n+1)+i,)]
        mesh=bpy.data.meshes.new('Drap');mesh.from_pydata(v,[],faces)
        ob=bpy.data.objects.new('GEO-Pli',mesh);bpy.context.collection.objects.link(ob)
        mesh.materials.append(tissus[0]);mesh.materials.append(tissus[1])
        for i,p in enumerate(mesh.polygons):
            p.use_smooth=True;p.material_index=int(i//n in [3,5,6,m-6])
        q=ob.modifiers.new('Ourlet','SOLIDIFY');q.thickness=.013
        q=ob.modifiers.new('Plis','SUBSURF');q.levels=1
        bpy.context.view_layer.objects.active=ob
    def lit(u,v):
        x=u*1.14-.57; y=(v-.5)*1.47+.086*sin(5*u+1)*v**3
        t=max(0,abs(x)-.378)
        z=.075+.019*cos(23*x+sin(7*y))+.018*sin(13*x+11*y)+.037*exp(-((y-.34+.2*x)/.147)**2)+.087*exp(-((y-.56-.095*sin(6*x))/.088)**2)
        return x-math.copysign(t*.74,x),y+.013*sin(30*x),z-1.42*t+.021*sin(14*y+u)*t/.2
    drap(45,52,lit,[laine,bord]);exporter('duvet')
    vide()
    toile=mat('Drap olive',(.075,.103,.08),.86); galon=mat('Couture',(.12,.146,.1),.85)
    def habit(u,v):
        t=u*2*pi;w=.264*(1-v**7)+.073*exp(-((v-.81)/.10)**2)+.034*v
        return (w+.017*sin(17*t+v*5))*cos(t),(.107+.017*sin(t*9+v*6))*sin(t)-.05*(1-v),v*.862+.016*cos(t*4)*(1-v)
    drap(52,36,habit,[toile,galon])
    for s in (-1,1):
        def manche(u,v):
            t=2*pi*u
            r=.083-.014*cos(v*24+t*.8)
            return s*(.355-.108*v+.046*sin(v*4))+r*cos(t),r*sin(t)-.064,.123+.615*v
        drap(24,28,manche,[toile,galon])
    courbe([(0,-.153,.014),(0,-.138,.32),(0,-.119,.61),(0,-.11,.8),(0,0,.864)],.006,galon)
    exporter('veste')
    vide()
    chanvre=mat('Chanvre',(.31,.224,.119),.9)
    for j in range(6):
        courbe([((.137+.008*sin(i*3+j))*cos(i*pi/6),.059*sin(i*pi/6)+.012*j,.207+.202*sin(i*pi/6)+.002*j) for i in range(12)],.009,chanvre,True)
    courbe([(-.06,0,.4),(-.038,-.012,.32),(.092,-.069,.183),(.09,-.086,.034)],.008,chanvre)
    exporter('corde')
def traiter(n):
    vide()
    bpy.ops.import_scene.gltf(filepath=str(ici/'bruts'/n/(n+'.gltf')))
    bpy.context.view_layer.update()
    for a in list(bpy.context.scene.objects):
        if a.type!='MESH':continue
        if n=='rubber_boots' and 'dirt' not in a.name or n=='vintage_suitcase' and '_02' in a.name or n=='binder_notebook' and 'closed' in a.name or n=='throw_pillows_01' and '02' in a.name:
            bpy.data.objects.remove(a,do_unlink=True)
    objets=[q for q in bpy.context.scene.objects if q.type=='MESH']
    for a in objets:
        w=a.matrix_world.copy();a.parent=None;a.matrix_world=w
    for a in list(bpy.context.scene.objects):
        if a.type!='MESH':bpy.data.objects.remove(a,do_unlink=True)
    bpy.context.view_layer.objects.active=objets[0]
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.join()
    ob=bpy.context.object
    # L'orientation des outils à plat dépend du support dans le jeu.
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    v=[Vector(q) for q in ob.bound_box]
    c=(v[0]+v[6])/2;c.z=min(q.z for q in v)
    ob.location=-c
    print('OBJET',n,[round(x,3) for x in ob.dimensions],flush=True)
    if len(ob.data.polygons)>5600:
        q=ob.modifiers.new('Alléger','DECIMATE');q.ratio=max(.18,5400/len(ob.data.polygons))
    exporter(n)
if 'fabrique' in sys.argv:
    pompe();tissu()
else:
    for s in json.loads((ici/'sources.json').read_text(encoding='utf8')):
        n=s['id']
        if (ici/'bruts'/n).exists():traiter(n)
