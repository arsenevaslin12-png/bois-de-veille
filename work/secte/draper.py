# blender -b -P draper.py : capes simulées sur le corps du trappeur, capuche, pelisse, long manteau, masques en crâne.
# Tout est ramené dans la pose de repos du squelette, puis exporté dans jeu/modeles/secte_habits.glb.
import bpy,bmesh,math,sys,numpy as np
from mathutils import Vector,Matrix,Quaternion,noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
J='C:/Users/maxva/Projets/Agents-IA/Claude Code/bois-de-veille-voix/work/jeu/modeles/'
W2='C:/Users/maxva/Projets/Agents-IA/Claude Code/bois-de-veille-unreal/work/wendigo2/'
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; bpy.ops.import_scene.gltf(filepath=J+'trappeur_2.glb')
AR=next(o for o in bpy.data.objects if o.type=='ARMATURE'); CO=next(o for o in bpy.data.objects if o.type=='MESH' and 'Trappeur' in o.name)
for o in list(bpy.data.objects):
    if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
os_=[b.name for b in AR.data.bones]
# --- bras le long du corps pour que le tissu tombe juste
def tourner(n,axe,deg):
    b=AR.pose.bones[n]; b.rotation_mode='QUATERNION'; R=Quaternion(axe,math.radians(deg)); L=b.bone.matrix_local.to_quaternion(); b.rotation_quaternion=(L.inverted()@R@L)@b.rotation_quaternion
for s,g in(('l',1),('r',-1)): tourner('upperarm_'+s,(0,1,0),g*33); tourner('lowerarm_'+s,(1,0,0),-14)
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
def evalue(o): m=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); m.transform(o.matrix_world); return m
corps=evalue(CO); V=np.array([v.co for v in corps.vertices]); print('corps',V.min(0).round(2),V.max(0).round(2))
gi={g.index:g.name for g in CO.vertex_groups}; PW=np.zeros((len(V),len(os_)))
for v in CO.data.vertices:
    for g in v.groups:
        if gi[g.group] in os_: PW[v.index,os_.index(gi[g.group])]=g.weight
PW/=np.maximum(PW.sum(1,keepdims=True),1e-6)
MA=np.array([np.array(AR.matrix_world@AR.pose.bones[n].matrix@AR.data.bones[n].matrix_local.inverted()@AR.matrix_world.inverted()) for n in os_]) # repos -> pose
# --- obstacle : une enveloppe lisse du corps
ob=bpy.data.objects.new('obstacle',corps.copy()); sc.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; r=ob.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=.017; s=ob.modifiers.new('s','SMOOTH'); s.iterations=6; bpy.context.view_layer.update(); m=bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data=m; ob.modifiers.new('c','COLLISION'); ob.collision.thickness_outer=.012; ob.collision.cloth_friction=14.; print('obstacle',len(m.vertices))
def objet(nom,v,f,uv=None):
    me=bpy.data.meshes.new(nom); me.from_pydata([tuple(p) for p in v],[],[tuple(map(int,q)) for q in f]); me.update(); o=bpy.data.objects.new(nom,me); sc.collection.objects.link(o)
    if uv is not None:
        l=me.uv_layers.new(name='UVMap');
        for p in me.polygons:
            for k in p.loop_indices: l.data[k].uv=uv[me.loops[k].vertex_index]
    return o
def disque(nom,r0,r1,na,nr,ouvert,z0,cone,cy=-.0): # rond de tissu fendu devant (-y)
    a=np.linspace(-math.pi/2+ouvert,1.5*math.pi-ouvert,na); t=np.linspace(0,1,nr); v=[];uv=[]
    for j in t:
        q=r0+(r1-r0)*j
        for i in a: v.append((q*math.cos(i)*(1.12 if j<.2 else 1.),q*math.sin(i)+cy,z0-cone*q+.05*j*math.sin(i*7+3*j)*j)); uv.append((i*q*1.1,q*1.6))
    f=[(j*na+i,j*na+i+1,(j+1)*na+i+1,(j+1)*na+i) for j in range(nr-1) for i in range(na-1)]; return objet(nom,v,f,uv),na,nr
def simuler(o,epingles,images,masse=.45,raide=18.,plie=1.4):
    g=o.vertex_groups.new(name='epingle'); g.add(epingles,1.,'REPLACE'); c=o.modifiers.new('t','CLOTH'); q=c.settings; q.quality=9; q.mass=masse; q.tension_stiffness=raide; q.compression_stiffness=raide; q.shear_stiffness=raide*.4; q.bending_stiffness=plie; q.air_damping=1.6; q.vertex_group_mass='epingle'; k=c.collision_settings; k.distance_min=.012; k.use_self_collision=True; k.self_distance_min=.008; k.collision_quality=4; c.point_cache.frame_end=images; sc.frame_end=images
    for i in range(1,images+1): sc.frame_set(i)
    d=bpy.context.evaluated_depsgraph_get(); m=bpy.data.meshes.new_from_object(o.evaluated_get(d)); o.modifiers.clear(); o.data=m; print(o.name,'tombé',np.array([v.co for v in m.vertices]).min(0).round(2),np.array([v.co for v in m.vertices]).max(0).round(2),flush=True)
def bruit(p,e): return noise.noise(Vector(p)*e)
# 1. la cape, jusqu'aux mollets
cape,na,nr=disque('cape',.105,1.36,200,86,.24,1.61,.42,.012); simuler(cape,list(range(na*2)),92,1.1,14.,.35)
# 2. les pans du long manteau, de la ceinture aux genoux
pans,nb,_=disque('pans',.182,.40,120,34,.07,1.315,1.75,.0); simuler(pans,list(range(nb*2)),50,.8,20.,1.2)
bpy.data.objects.remove(ob)
def ourlet(o,na,nr,debut,force): # bas déchiré, rongé, jamais droit
    b=bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); mort=[f for f in b.faces if all((v.index//na)/(nr-1)>debut+force*(.5+bruit((v.index%na*.11,o.name.__len__(),0),1.)*.9+.35*bruit((v.index%na*.43,3,1),1.)) for v in f.verts)]; bmesh.ops.delete(b,geom=mort,context='FACES'); b.to_mesh(o.data); b.free()
# 3. la pelisse : la peau de loup jetée sur les épaules, prise dans la cape
me=cape.data; Vc=np.array([v.co for v in me.vertices]); Nc=np.array([v.normal for v in me.vertices]); sens=np.sign((Nc*(Vc-[0,0,1.2])).sum(1).mean()); lim=[int(nr*(.25+.045*math.sin(i*.21)+.05*bruit((i*.13,1,5),1.))) for i in range(na)]
v=[];f=[];uv=[];n2=26
for j in range(n2):
    for i in range(na): k=min(nr-1,int(round(j/(n2-1)*lim[i])))*na+i; v.append(Vc[k]+Nc[k]*sens*.014); uv.append((i/na*2.,j/n2*.6))
f=[(j*na+i,j*na+i+1,(j+1)*na+i+1,(j+1)*na+i) for j in range(n2-1) for i in range(na-1)]; peau=objet('pelisse',v,f,uv)
ourlet(cape,na,nr,.90,.12); ourlet(pans,nb,34,.90,.12)
# 4. la capuche : enveloppe de la tête, plis de la nuque, bord roulé
T=np.array(AR.matrix_world@AR.data.bones['head'].head_local); C=T+[0,.004,.085]; v=[];f=[];uv=[];nu,nv=72,46
for j in range(nv):
    s=j/(nv-1)
    for i in range(nu):
        a=-math.pi+2*math.pi*i/(nu-1); lat=math.pi*(.02+.98*s) # du front vers la nuque, puis sur les épaules
        # s : 0 au bord avant, 1 à l'arrière ; a : tour de tête
        ouv=.62+.38*min(1,s*2.2); cx=math.sin(a); cz=math.cos(a); y=-.128+.285*s**.9; rx=.128*(.90+.22*math.sin(math.pi*min(1,s*1.02))**.8); rz=.158*(.93+.18*math.sin(math.pi*min(1,s))**.8)
        if s>.80: k=(s-.80)/.20; rx*=1-.93*k**1.6; rz*=1-.93*k**1.6
        x=cx*rx; z=cz*rz*(1. if cz>0 else 1.34)+.018; w=.010*math.sin(a*5+s*9)*(cz<.4)+.008*bruit((x*9,y*9,z*9),1.)+.013*max(0,-cz)*math.sin(s*17+a*2)
        if s<.05: x*=1.05; z*=1.04; y+=.006
        bas=max(0,-cz-.35); x*=1+1.25*bas; y+=.03*bas
        v.append(C+[x*(1+w*6),y+.012,z*(1+w*5)]); uv.append((a*.35,s*.7))
f=[(j*nu+i,j*nu+i+1,(j+1)*nu+i+1,(j+1)*nu+i) for j in range(nv-1) for i in range(nu-1)]; cap=objet('capuche',v,f,uv)
# 5. le masque : un crâne de biche scié à la nuque, posé sur le visage ; les bois du meneur
def reduit(nom,fich,cible):
    d=np.load(W2+fich); v_,f_=d['v'],d['f'].astype(int); par=np.arange(len(v_)) # on ne garde que le gros morceau
    for _ in range(60):
        m=np.minimum.reduce([par[f_[:,k]] for k in range(f_.shape[1])]); q=par.copy(); [np.minimum.at(q,f_[:,k],m) for k in range(f_.shape[1])]; q=q[q]
        if (q==par).all(): break
        par=q
    lab=par[f_[:,0]]; u,n_=np.unique(lab,return_counts=True); print(nom,'morceaux',sorted(n_.tolist())[-6:]); f_=f_[np.isin(lab,u[n_>n_.max()*.2])]; ut,inv=np.unique(f_,return_inverse=True); v_=v_[ut]; f_=inv.reshape(f_.shape); o=objet(nom,v_,f_); m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,cible/len(d['f'])); g=bpy.context.evaluated_depsgraph_get(); q=bpy.data.meshes.new_from_object(o.evaluated_get(g)); o.modifiers.clear(); o.data=q; return o
crane=reduit('masque','crane.npz',15000); bois=reduit('bois','bois.npz',9000); Vm=np.array([v.co for v in crane.data.vertices]); print('crane',Vm.min(0).round(3),Vm.max(0).round(3)); Vb=np.array([v.co for v in bois.data.vertices]); print('bois',Vb.min(0).round(3),Vb.max(0).round(3))
lo,hi=Vm.min(0),Vm.max(0); e=.40/(hi[1]-lo[1]); print('largeur crane',(hi[0]-lo[0])*e); rot=np.array(Matrix.Rotation(math.radians(52),3,'X')); piv=np.array([0,hi[1],(lo[2]+hi[2])/2])
LARG=.205/((hi[0]-lo[0])*e)
def poser(o,e2=1.):
    P=np.array([v.co for v in o.data.vertices]); P=(P-piv)*e*[LARG,1,1.12]; P=P@rot.T+T+[0,-.105,.190]
    for v,p in zip(o.data.vertices,P): v.co=p
poser(crane); poser(bois)
P=np.array([v.co for v in crane.data.vertices]); print('masque posé',P.min(0).round(3),P.max(0).round(3),'tete',T.round(3))
# --- poids et retour à la pose de repos
kd=KDTree(len(V)); [kd.insert(p,i) for i,p in enumerate(V)]; kd.balance()
def lier(o,regle):
    n=len(o.data.vertices); P=np.array([v.co for v in o.data.vertices]); Wt=np.zeros((n,len(os_)))
    for i,p in enumerate(P):
        for q,k,d in kd.find_n(p,10): Wt[i]+=PW[k]/(d+.02)**2
    Wt/=Wt.sum(1,keepdims=True)
    for nom,w in regle(P).items(): # w : poids imposé (0 à 1) vers un os
        w=w[:,None]; c=np.zeros((1,len(os_))); c[0,os_.index(nom)]=1; Wt=Wt*(1-w)+c*w
    # doigts et avant-bras ne tirent pas le tissu
    for b in os_:
        if any(x in b for x in('hand','thumb','index','middle','ring','pinky')): i=os_.index(b); Wt[:,os_.index('lowerarm_'+b[-1])]+=Wt[:,i]; Wt[:,i]=0
    e=np.array([list(x.vertices) for x in o.data.edges]); dg_=np.bincount(e.ravel(),minlength=n)[:,None]
    for _ in range(18 if o.name in('cape','pelisse','pans') else 4): s=np.zeros_like(Wt); np.add.at(s,e[:,0],Wt[e[:,1]]); np.add.at(s,e[:,1],Wt[e[:,0]]); Wt=.4*Wt+.6*s/np.maximum(dg_,1)
    q=np.argsort(-Wt,1)[:,:4]; w=np.take_along_axis(Wt,q,1); w/=w.sum(1,keepdims=True); M=np.einsum('ik,ikab->iab',w,MA[q]); P2=np.einsum('iab,ib->ia',np.linalg.inv(M),np.c_[P,np.ones(n)])[:,:3]
    for v,p in zip(o.data.vertices,P2): v.co=p
    for b in os_: o.vertex_groups.new(name=b)
    for i in range(n):
        for k in range(4):
            if w[i,k]>.004: o.vertex_groups[os_[q[i,k]]].add([i],float(w[i,k]),'REPLACE')
    m=o.modifiers.new('a','ARMATURE'); m.object=AR; o.parent=AR; [setattr(p,'use_smooth',True) for p in o.data.polygons]
s3=lambda x:(lambda u:u*u*(3-2*u))(np.clip(x,0,1))
def r_cape(P): b=s3((1.12-P[:,2])/.40); g=s3((P[:,0]+.12)/.24); return {'pelvis':b*.97,'thigh_l':b*g*.30,'thigh_r':b*(1-g)*.30}
def r_pans(P): b=s3((1.0-P[:,2])/.40); g=s3((P[:,0]+.10)/.20); return {'pelvis':np.ones(len(P)),'thigh_l':b*g*.62,'thigh_r':b*(1-g)*.62}
def r_capuche(P): b=s3((P[:,2]-(T[2]-.10))/.12); return {'spine_03':1-b,'head':b}
tete=lambda P:{'head':np.ones(len(P))}
for n in os_: AR.pose.bones[n].rotation_quaternion=(1,0,0,0)
lier(cape,r_cape); lier(pans,r_pans); lier(peau,r_cape); lier(cap,r_capuche); lier(crane,tete); lier(bois,tete)
bpy.context.view_layer.update(); bpy.data.objects.remove(CO)
for o in (cape,pans,peau,cap,crane,bois): m=bpy.data.materials.new(o.name); o.data.materials.append(m); print(o.name,len(o.data.vertices),'sommets',len(o.data.polygons),'faces')
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=J+'secte_habits.glb',export_format='GLB',export_animations=False,export_skins=True,export_yup=True)
