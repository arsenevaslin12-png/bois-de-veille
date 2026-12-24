# Grand chalet savoyard : soubassement de pierre, madriers empilés, étage en planches, balcon, toit chargé de neige, trois pièces.
# Repère du jeu : x à droite, y en haut, z vers l'avant. Porte en x=0, seuil en z=0, plancher à y=0.
import bpy,sys,json,base64,math,random
import numpy as np
R=random.Random(7); G={}; OUT=sys.argv[-1]; L2,PR=4.5,8.0; HM=3.5; PENTE=.445; ETAGE=2.62
def g(m): return G.setdefault(m,dict(v=[],f=[],uv=[]))
def poly(m,pts,uvs): d=g(m); n=len(d['v']); d['v']+=[tuple(p) for p in pts]; d['f'].append(tuple(range(n,n+len(pts)))); d['uv']+=uvs
def barre(m,a,b,l,h,haut=(0,1,0),bis=.012,rangs=13,ech=.55,ondul=.0,uvm=None):
    a,b=np.array(a,float),np.array(b,float); d=b-a; lon=np.linalg.norm(d); d/=lon; h0=np.array(haut,float); h0-=d*h0.dot(d); h0/=np.linalg.norm(h0); s=np.cross(h0,d); L,H=l/2,h/2; bi=min(bis,L*.6,H*.6)
    prof=[(-L+bi,-H),(L-bi,-H),(L,-H+bi),(L,H-bi),(L-bi,H),(-L+bi,H),(-L,H-bi),(-L,-H+bi)]; n=max(1,int(lon/1.2)) if ondul else 1; k0=R.randrange(rangs); u0=R.random(); dv=.84/rangs; A=[]
    for i in range(n+1):
        t=i/n; c=a+d*lon*t+(s*R.uniform(-1,1)+h0*R.uniform(-1,1))*ondul*(0<i<n); A.append([c+s*x+h0*y for x,y in prof])
    va=[(k0+.08)/rangs,(k0+.08)/rangs+dv]
    for i in range(n):
        for j in range(8):
            p,q=j,(j+1)%8; gros=j%2==0; v0,v1=(va if gros else(va[0],va[0]+dv*.12)); uo=u0+.37*(j//2); x0,x1=uo+lon*ech*i/n,uo+lon*ech*(i+1)/n
            poly(m,[A[i][p],A[i][q],A[i+1][q],A[i+1][p]],[(x0,v0),(x0,v1),(x1,v1),(x1,v0)])
    for E,o in((A[0],1),(A[-1],-1)): poly(m,E[::-o] if o>0 else E,[(u0+x*.9,va[0]+(y/h+.5)*dv) for x,y in(prof[::-o] if o>0 else prof)])
def bloc(m,x0,x1,y0,y1,z0,z1,e=.5,sans=''):
    P=lambda *q:[np.array(p) for p in q]
    F={'x+':[(x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)],'x-':[(x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)],'z+':[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],'z-':[(x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)],'y+':[(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],'y-':[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)]}
    for k,p in F.items():
        if k in sans.split(','): continue
        uv=[((-q[2] if k[0]=='x' else q[0])*e,(q[1] if k[0]!='y' else q[2])*e) for q in p]; poly(m,p,uv)
def coupe(a,b,y,ouv): # morceaux de [a,b] qui restent à la hauteur y
    s=[(a,b)]
    for x0,x1,y0,y1 in ouv:
        if y0-.02<y<y1+.02: s=[q for p,r in s for q in((p,min(r,x0)),(max(p,x1),r)) if q[1]-q[0]>.06]
    return s

def vrille(m,a,b,r,n=8,r2=None,var=.0,e=.5):
    a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.linalg.norm(d); d/=L; h=np.array((0,1,0.)) if abs(d[1])<.9 else np.array((1,0,0.)); s=np.cross(h,d); s/=np.linalg.norm(s); h=np.cross(d,s); k=max(1,int(L/.5)); r2=r2 or r; A=[]; ph=R.random()*6
    for i in range(k+1): t=i/k; rr=(r+(r2-r)*t)*(1+var*math.sin(i*2.1+ph)); c=a+d*L*t; A.append([c+(s*math.cos(q/n*6.2832)+h*math.sin(q/n*6.2832))*rr*(1+var*math.sin(q*2+ph)) for q in range(n)])
    for i in range(k):
        for q in range(n): w=(q+1)%n; poly(m,[A[i][q],A[i+1][q],A[i+1][w],A[i][w]],[(q/n,i/k*L*e),(q/n,(i+1)/k*L*e),((q+1)/n,(i+1)/k*L*e),((q+1)/n,i/k*L*e)])
    return A
def rondin(a,b,r):
    A=vrille('ECORCE',a,b,r,10,var=.05); d=np.array(b,float)-np.array(a,float); d/=np.linalg.norm(d)
    for E,o in((A[0],1),(A[-1],-1)): c=sum(E)/len(E); u=R.random(); poly('BOUT',E if o>0 else E[::-1],[(u+(p-c)[0]*2+(p-c)[2]*2,(p-c)[1]*2+.5) for p in(E if o>0 else E[::-1])])
objs={}
def fin(nom): objs[nom]=dict(G); G.clear()
# ----- tente de trappeur, toile tendue sur trois perches
W2,HF,HP,LT=1.45,2.0,.62,3.4
def toile(u,v): # u : de gauche à droite en passant par le faîte, v : de l'avant à l'arrière
    z=-v*LT; s=abs(u); sg=1 if u>0 else -1
    if s<.78: t=s/.78; x=t*W2; y=HF+(HP-HF)*t-.10*math.sin(t*math.pi)*math.sin(v*math.pi)**.5-.05*math.sin(v*math.pi)
    else: t=(s-.78)/.22; x=W2+.05*math.sin(t*3.14)+.02*math.sin(v*19); y=HP*(1-t)
    pli=.012*math.sin(v*31+s*4)+.010*math.sin(v*13-s*11)+.006*math.sin(s*47+v*5); return (sg*(x+pli),y+pli*.6,z)
NU,NV=44,30
for i in range(NU):
    for j in range(NV):
        q=[(-1+2*(i+a)/NU,(j+b)/NV) for a,b in((0,0),(1,0),(1,1),(0,1))]; poly('TOILE',[toile(*k) for k in q],[(k[0]*1.4,k[1]*1.4) for k in q])
def pan(z,ouvert):
    n=12
    for s in(-1,1):
        for i in range(n):
            for j in range(8):
                def P(a,b):
                    x=a/n*W2; top=HF+(HP-HF)*(x/W2)-.02; 
                    if ouvert: # pans relevés et attachés sur les côtés
                        k=max(0,1-b/8*1.0); x0=.10+.62*math.sin(b/8*0+0)+(.32*k); x=x0+(W2-x0)*a/n; top=HF+(HP-HF)*(x/W2)-.02
                    y=top*(1-b/8); return (s*x,y,z+(.05*math.sin(a*1.9+b*.3)*(1 if ouvert else .3)))
                p=[P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1)]; poly('TOILE',p if s<0 else p[::-1],[(k[0],k[1]) for k in(p if s<0 else p[::-1])])
pan(0,True); pan(-LT,False)
for z in(.12,-LT-.12): vrille('PERCHE',(-.42,-.1,z),(.10,HF+.42,z),.035,7); vrille('PERCHE',(.42,-.1,z),(-.10,HF+.38,z),.035,7)
vrille('PERCHE',(0,HF+.045,.5),(0,HF+.045,-LT-.5),.034,7)
for s in(-1,1):
    for v in(.03,.5,.97): p=toile(s*.78,v); vrille('CORDE',p,(s*(W2+1.05),0,p[2]+(.25 if v<.1 else -.25 if v>.9 else 0)),.006,4); vrille('PERCHE',(s*(W2+1.0),-.1,p[2]),(s*(W2+1.14),.24,p[2]),.018,5)
for s in(-1,1): # neige retenue par la toile
    for i in range(8):
        for j in range(14):
            def Q(a,b): u=s*(.42+.36*a/8); v=.04+.92*b/14; x,y,z=toile(u,v); e=math.sin(a/8*3.14)*math.sin(b/14*3.14); return (x+s*.05*e,y+.09*max(0,e)**.6*(.7+.4*math.sin(b*1.3+a))-.004,z)
            p=[Q(i,j),Q(i+1,j),Q(i+1,j+1),Q(i,j+1)]; poly('NEIGE',p if s>0 else p[::-1],[(k[2]*.4,k[0]*.4) for k in(p if s>0 else p[::-1])])
def duvet(x):
    for i in range(16):
        for j in range(8):
            def P(a,b): t=a/16; an=b/8*3.1416; w=.33*(1-.25*(t>.0)*max(0,t-.6)); return (x-math.cos(an)*w,.05+math.sin(an)*(.15+.03*math.sin(a*2.6))*(1 if t>.12 else .6),-.7-t*1.95)
            p=[P(i,j),P(i,j+1),P(i+1,j+1),P(i+1,j)]; poly('DUVET',p,[(k[0]*1.5,k[2]*1.5) for k in p])
duvet(-.75); duvet(.72); fin('tente')
# ----- bancs, trépied, bûches, étendoir
rondin((-.95,.2,1.75),(.95,.22,1.85),.19); rondin((-1.95,.19,-.8),(-1.6,.21,.95),.18); rondin((1.75,.2,.9),(2.05,.18,-.75),.2)
for a in(0,2.1,4.2): vrille('PERCHE',(math.sin(a)*.72,-.05,math.cos(a)*.72),(math.sin(a+3.1)*.08,1.72,math.cos(a+3.1)*.08),.022,6)
vrille('METAL',(0,1.6,0),(0,.86,0),.006,5)
for i in range(4): a=i*1.57+.3; rondin((math.sin(a)*.42,.13,math.cos(a)*.42),(math.sin(a+3.1)*.12,.30,math.cos(a+3.1)*.12),.055)
for r in range(4):
    for i in range(7-r): rondin((2.9+i*.17+r*.085,.09+r*.145,-2.2),(2.9+i*.17+r*.085,.09+r*.145,-1.75+R.uniform(-.04,.04)),.082)
for x in(-3.6,-2.2): vrille('PERCHE',(x,-.1,-2.6),(x+.03,1.7,-2.6),.03,6)
vrille('PERCHE',(-3.8,1.6,-2.6),(-2.0,1.62,-2.6),.026,6)
fin('feu')
# ----- passerelle
for x in(-.62,.62): rondin((x,-.05,-2.9),(x,-.05,2.9),.16)
for i in range(30): barre('PLANCHER',(-.8+R.uniform(-.03,.03),.12+R.uniform(-.006,.006),-2.8+i*.193),(.8+R.uniform(-.03,.03),.12,-2.8+i*.193),.178,.05)
for x in(-.78,.78):
    for z in(-2.6,0,2.6): vrille('PERCHE',(x,-.3,z),(x,1.08,z),.042,7)
    vrille('PERCHE',(x,1.02,-2.85),(x,1.0,2.85),.038,7,var=.04); vrille('PERCHE',(x,.58,-2.8),(x,.56,2.8),.028,6)
fin('pont')
S=bpy.context.scene; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
for nom,GG in objs.items():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    tri=0
    for m,d in GG.items():
        me=bpy.data.meshes.new(m); me.from_pydata([(x,-z,y) for x,y,z in d['v']],[],d['f']); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',np.array(d['uv'],np.float32).ravel()); mt=bpy.data.materials.get(m) or bpy.data.materials.new(m); mt.use_nodes=True; mt.use_backface_culling=m not in('TOILE','DUVET'); me.materials.append(mt)
        import bmesh; b=bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b,verts=b.verts,dist=.0004); b.to_mesh(me); b.free()
        if m not in('BOUT','PLANCHER'): me.shade_smooth()
        o=bpy.data.objects.new(m,me); S.collection.objects.link(o); tri+=sum(len(p.vertices)-2 for p in me.polygons)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT+f'/b/{nom}.glb',export_format='GLB',export_yup=True,use_selection=True); print('CAMP',nom,tri)
    if nom=='tente':
        S.render.engine='BLENDER_WORKBENCH'; S.display.shading.light='STUDIO'; S.display.shading.color_type='MATERIAL'; S.render.resolution_x=900; S.render.resolution_y=620
        C={'TOILE':(.62,.55,.42),'NEIGE':(.85,.9,1),'DUVET':(.2,.3,.2),'PERCHE':(.35,.24,.15)}
        for m in bpy.data.materials: m.diffuse_color=(*C.get(m.name,(.2,.2,.2)),1)
        import mathutils; k=bpy.data.cameras.new('c'); k.lens=32; o=bpy.data.objects.new('c',k); S.collection.objects.link(o); o.location=(3.4,-4.6,1.9); o.rotation_euler=(mathutils.Vector((0,1.2,.8))-o.location).to_track_quat('-Z','Y').to_euler(); S.camera=o; S.render.filepath=OUT+'/mais/t.png'; bpy.ops.render.render(write_still=True)
