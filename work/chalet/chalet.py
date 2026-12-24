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
toit=lambda x:HM+(L2-abs(x))*PENTE
# ---------- murs de madriers
AV=[(-.52,.52,0,2.08),(-3.5,-2.1,.85,1.98),(2.4,3.7,.85,1.98)]; AR=[(-3.2,-2.2,.95,1.95),(2.4,3.4,.95,1.95)]; GA=[(-2.9,-1.7,.85,1.98),(-6.4,-5.2,.85,1.98)]; DR=[(-2.6,-1.4,.95,1.95),(-6.6,-5.4,.95,1.95)]; CL=[(-1.75,-.75,0,2.08),(-5.6,-4.6,0,2.08)]
H=.2; ep=.17
for k in range(int(ETAGE/H)):
    y=H*k+H/2; dep=.27+R.uniform(0,.05)
    for z,o in((-ep/2,AV),(-PR+ep/2,AR)):
        for a,b in coupe(-L2-dep,L2+dep,y,o): barre('BOIS',(a,y,z),(b,y,z),ep,H*.985,bis=.028,ondul=.004)
    y2=y+H/2
    for x,o in((-L2+ep/2,GA),(L2-ep/2,DR)):
        for a,b in coupe(-PR-dep,dep,y2,o): barre('BOIS',(x,y2,a),(x,y2,b),ep,H*.985,bis=.028,ondul=.004)
    for a,b in coupe(-PR+.1,-.1,y,CL): barre('BOIS',(1.4,y,a),(1.4,y,b),.12,H*.985,bis=.02)
    if y<2.5: barre('BOIS',(1.4,y,-4.0),(L2-.1,y,-4.0),.12,H*.985,bis=.02)
for k in range(int(ETAGE/H),int(HM/H)+1):
    for x in(-L2+ep/2,L2-ep/2): barre('BOIS',(x,H*k+H,-PR-.25),(x,H*k+H,.25),ep,H*.985,bis=.028)
# ---------- étage : pignons en planches debout
EV=[(-.5,.45,2.72,4.72),(-2.75,-1.65,3.15,4.15),(1.65,2.75,3.15,4.15)]
x=-L2
while x<L2-.02:
    w=min(R.uniform(.15,.21),L2-x); c=x+w/2; top=toit(c)+.06
    for z,o in((-.05,EV),(-PR+.05,[])):
        s=[(ETAGE-.05,top)]
        for x0,x1,y0,y1 in o:
            if x0-.02<c<x1+.02: s=[q for p,r in s for q in((p,min(r,y0)),(max(p,y1),r)) if q[1]-q[0]>.05]
        for a,b in s: barre('PLANCHE',(c,a,z+R.uniform(-.006,.006)),(c,b,z),w*.97,.045,haut=(0,0,1),bis=.006)
    x+=w
# ---------- soubassement, terrasse, escalier
bloc('PIERRE',-L2-.1,L2+.1,-3.2,-.06,-PR-.1,.06); bloc('PIERRE',-L2,-L2+.5,-3.2,-.14,.05,1.75); bloc('PIERRE',L2-.5,L2,-3.2,-.14,.05,1.75); bloc('PIERRE',-1.25,-.85,-3.2,-.14,1.2,1.75); bloc('PIERRE',.85,1.25,-3.2,-.14,1.2,1.75)
for i in range(10): barre('PLANCHER',(-L2,-.035,.12+i*.178),(L2,-.035,.12+i*.178),.17,.06,rangs=13)
for i in range(6): y=-.19*(i+1); z=1.9+.3*i; barre('PLANCHER',(-.8,y-.03,z+.02),(.8,y-.03,z+.02),.32,.06); barre('BOIS',(-.74,y-.15,z),(.74,y-.15,z),.04,.16)
for s in(-1,1): barre('BOIS',(s*.82,-.12,1.75),(s*.82,-1.33,3.65),.07,.3); barre('BOIS',(s*.82,.92,1.75),(s*.82,-.28,3.6),.07,.09); [barre('BOIS',(s*.82,-.25-.63*t*1.9,1.75+1.85*t),(s*.82,.9-1.2*t,1.75+1.85*t),.07,.07,haut=(0,0,1)) for t in(0,.5,1)]
def garde(y,z,trous,x0=-L2,x1=L2,decor=True):
    for a,b in coupe(x0,x1,.5,[(p,q,0,1) for p,q in trous]):
        barre('BOIS',(a,y+.95,z),(b,y+.95,z),.09,.08,bis=.02); barre('BOIS',(a,y+.12,z),(b,y+.12,z),.06,.07)
        n=int((b-a)/.17)
        for i in range(n):
            c=a+(b-a)*(i+.5)/n; l=(b-a)/n*.40 # balustre chantourné
            pr=[(1,.15),(1,.26),(.45,.34),(.45,.42),(1,.53),(.62,.60),(1,.68),(.45,.79),(.45,.84),(1,.92)] if decor else [(1,.12),(1,.92)]
            for f in(1,-1): poly('PLANCHE',[(c+f*l*w,y+h,z+f*.012) for w,h in pr]+[(c-f*l*w,y+h,z+f*.012) for w,h in pr[::-1]],[((c*3+w*l)%9,h*.9) for w,h in pr]+[((c*3-w*l)%9,h*.9) for w,h in pr[::-1]])
garde(0,1.72,[(-.85,.85)])
for s in(-1,1): barre('BOIS',(s*(L2-.05),.95,.1),(s*(L2-.05),.95,1.75),.08,.08); [barre('PLANCHE',(s*(L2-.05),.1,.25+i*.2),(s*(L2-.05),.93,.25+i*.2),.12,.024,haut=(1,0,0)) for i in range(8)]
for x in(-L2+.12,-1.05,1.05,L2-.12): barre('BOIS',(x,-.05,1.62),(x,ETAGE+.06,1.62),.17,.17,haut=(0,0,1),bis=.03); [barre('BOIS',(x,ETAGE-.62,1.62),(x+d*.55,ETAGE+.0,1.62),.09,.11,haut=(0,0,1)) for d in(-1,1) if abs(x+d*.55)<L2]
# ---------- balcon
barre('BOIS',(-L2-.2,ETAGE+.02,1.62),(L2+.2,ETAGE+.02,1.62),.17,.19,bis=.03)
for i in range(9): x=-L2+.15+i*(2*L2-.3)/8; barre('BOIS',(x,ETAGE+.02,-.1),(x,ETAGE+.02,1.8),.11,.15,bis=.02)
for i in range(10): barre('PLANCHER',(-L2-.05,ETAGE+.13,.09+i*.175),(L2+.05,ETAGE+.13,.09+i*.175),.168,.04)
garde(ETAGE+.14,1.72,[]); [barre('BOIS',(x,ETAGE+.1,1.72),(x,ETAGE+1.16,1.72),.1,.1,haut=(0,0,1)) for x in np.linspace(-L2,L2,6)]
# ---------- toit
ZA,ZR,XB=1.95,-PR-.9,L2+1.05; yb=lambda x:HM+.12+(L2-abs(x))*PENTE
for x in(0,-2.2,2.2,-L2+.08,L2-.08): barre('BOIS',(x,yb(x)-.13,ZR+.1),(x,yb(x)-.13,ZA-.1),.21,.23,bis=.05)
for i in range(14):
    z=ZR+.15+i*(ZA-ZR-.3)/13
    for s in(-1,1): barre('BOIS',(0,yb(0)+.03,z),(s*XB,yb(XB)+.03,z),.1,.12)
for s in(-1,1):
    for i in range(30): x0=s*XB*i/30; x1=s*XB*(i+1)/30; a,b=yb(x0)+.105,yb(x1)+.105; barre('PLANCHE',((x0+x1)/2,(a+b)/2,ZR),((x0+x1)/2,(a+b)/2,ZA),abs(x1-x0)*1.08,.025,haut=(-s*-PENTE*-1 if 0 else s*PENTE,1,0),bis=.003)
    for z in(ZA+.02,ZR-.02): barre('BOIS',(0,yb(0)+.02,z),(s*(XB+.05),yb(XB)+.0,z),.04,.27)
def hn(x,z): # neige : épaisse, ronde au bord, creusée par le vent
    d=min(XB+.10-abs(x),ZA+.12-z,z-ZR+.12); e=max(0,min(1,d/.42)); e=math.sqrt(1-(1-e)**2); b=.30+.07*math.sin(x*1.1+z*.7)+.05*math.sin(x*2.3-z*1.7+1)+.03*math.sin(z*4.1+x*3); r=math.sqrt(x*x+.12); return HM+.12+(L2-r)*PENTE+.13+b*e
NX,NZ=52,50; Xs=[(-XB-.10)+(2*XB+.2)*i/NX for i in range(NX+1)]; Zs=[ZR-.12+(ZA-ZR+.24)*j/NZ for j in range(NZ+1)]; d=g('NEIGE'); n0=len(d['v'])
for z in Zs:
    for x in Xs: d['v'].append((x,hn(x,z),z))
for j in range(NZ):
    for i in range(NX): a=n0+j*(NX+1)+i; d['f'].append((a,a+NX+1,a+NX+2,a+1)); d['uv']+=[(Xs[i]*.3,Zs[j]*.3),(Xs[i]*.3,Zs[j+1]*.3),(Xs[i+1]*.3,Zs[j+1]*.3),(Xs[i+1]*.3,Zs[j]*.3)]
bord=[(Xs[i],Zs[0]) for i in range(NX+1)]+[(Xs[-1],z) for z in Zs[1:]]+[(Xs[i],Zs[-1]) for i in range(NX-1,-1,-1)]+[(Xs[0],z) for z in Zs[-2:0:-1]]
for (a,b),(c,e) in zip(bord,bord[1:]+bord[:1]): poly('NEIGE',[(a,hn(a,b),b),(c,hn(c,e),e),(c*.985,hn(c,e)-.16,e),(a*.985,hn(a,b)-.16,b)],[(0,0),(.1,0),(.1,.1),(0,.1)])
def glacon(x,y,z,l,r):
    for i in range(5): a,b=i*1.2566,(i+1)*1.2566; poly('GLACE',[(x+math.cos(a)*r,y,z+math.sin(a)*r),(x+math.cos(b)*r,y,z+math.sin(b)*r),(x,y-l,z)],[(0,0),(1,0),(.5,1)])
for s in(-1,1):
    for i in range(62):
        if R.random()<.72: z=ZR+.1+(ZA-ZR-.2)*(i+R.random())/62; glacon(s*(XB+.03),yb(XB)+.07,z,R.uniform(.08,.55)*R.random()+.08,R.uniform(.012,.028))
# cheminée
bloc('PIERRE',-1.75,-1.05,3.6,7.0,-7.35,-6.65); bloc('PIERRE',-1.85,-.95,7.0,7.12,-7.45,-6.55); [bloc('PIERRE',x,x+.12,7.12,7.36,z,z+.12) for x in(-1.8,-1.12) for z in(-7.4,-6.72)]; bloc('PIERRE',-1.9,-.9,7.36,7.44,-7.5,-6.5); d=g('NEIGE'); bloc('NEIGE',-1.88,-.92,7.44,7.62,-7.48,-6.52)
# ---------- intérieur : plancher, plafond, poutres
for i in range(46): z=-.1-i*.172; barre('PLANCHER',(-L2+.1,-.03,z),(L2-.1,-.03,z),.168,.05)
for i in range(46): z=-.1-i*.172; barre('PLANCHE',(-L2+.1,ETAGE-.02,z),(L2-.1,ETAGE-.02,z),.17,.03)
for i in range(7): z=-1.0-i*1.02; barre('BOIS',(-L2+.1,ETAGE-.15,z),(L2-.1,ETAGE-.15,z),.17,.21,bis=.03)
# ---------- fenêtres, volets, portes
def fenetre(axe,p,a,b,y0,y1,sens,volets=True,etage=False):
    T=(lambda u,y,w:(u,y,p+w*sens)) if axe=='z' else(lambda u,y,w:(p+w*sens,y,u)); e=.07; hz=(0,0,1) if axe=='z' else(1,0,0)
    for y in(y0,y1): barre('CADRE',T(a-.06,y,.03),T(b+.06,y,.03),.2 if y==y0 else .12,e)
    for u in(a,b): barre('CADRE',T(u,y0,.03),T(u,y1,.03),e,.13,haut=hz)
    barre('CADRE',T((a+b)/2,y0,-.02),T((a+b)/2,y1,-.02),.06,.05,haut=hz)
    for y in((y0*2+y1)/3,(y0+y1*2)/3): barre('CADRE',T(a,y,-.02),T(b,y,-.02),.03,.03)
    q=[T(a,y0,-.03),T(b,y0,-.03),T(b,y1,-.03),T(a,y1,-.03)]; uv=[(0,0),(1,0),(1,1),(0,1)]; dr=(axe=='z')==(sens>0); poly('VITRE_HAUT' if etage else 'VITRE',q if dr else q[::-1],uv if dr else uv[::-1]); q=[T(a,y0,-.05),T(b,y0,-.05),T(b,y1,-.05),T(a,y1,-.05)]; poly('VERRE',q[::-1] if dr else q,uv)
    if not volets: return
    w=(b-a)/2
    for s,u in((-1,a-.05),(1,b+.05)):
        n=4
        for i in range(n): c=u+s*(i+.5)*w/n; barre('VOLET',T(c,y0-.03,.115),T(c,y1+.03,.115),w/n*.96,.028,haut=hz,bis=.004)
        for y in(y0+.18,y1-.18): barre('VOLET',T(u+s*.03,y,.14),T(u+s*(w-.03),y,.14),.024,.09)
    if y0>.5: bloc('NEIGE',*((a-.1,b+.1,y0+.035,y0+.10,p+.05*sens,p+.16*sens) if axe=='z' and sens>0 else (0,0,0,0,0,0)))
for a,b,y0,y1 in AV[1:]: fenetre('z',0,a,b,y0,y1,1)
for a,b,y0,y1 in AR: fenetre('z',-PR,a,b,y0,y1,-1)
for a,b,y0,y1 in GA: fenetre('x',-L2,a,b,y0,y1,-1)
for a,b,y0,y1 in DR: fenetre('x',L2,a,b,y0,y1,1)
for a,b,y0,y1 in EV: fenetre('z',0,a,b,y0,y1,1,etage=True,volets=y0>3)
for x in(-.56,.56): barre('CADRE',(x,0,-.08),(x,2.14,-.08),.1,.24,haut=(0,0,1))
barre('CADRE',(-.66,2.14,-.08),(.66,2.14,-.08),.26,.13)
for z0,z1 in((-1.75,-.75),(-5.6,-4.6)):
    for z in(z0,z1): barre('CADRE',(1.4,0,z),(1.4,2.12,z),.08,.17,haut=(1,0,0))
    barre('CADRE',(1.4,2.12,z0-.05),(1.4,2.12,z1+.05),.18,.1)
def porte(cx,cz,ang,l=1.0):
    c,s=math.cos(ang),math.sin(ang); n=6
    for i in range(n): u=(i+.5)*l/n; barre('PORTE',(cx+c*u,.03,cz+s*u),(cx+c*u,2.04,cz+s*u),l/n*.97,.045,haut=(-s,0,c),bis=.006)
    for y in(.35,1.05,1.75): barre('PORTE',(cx+c*.05-s*.04,y,cz+s*.05+c*.04),(cx+c*(l-.05)-s*.04,y,cz+s*(l-.05)+c*.04),.03,.13)
    for f in(1,-1): barre('METAL',(cx+c*(l-.1)-s*.05*f,1.0,cz+s*(l-.1)+c*.05*f),(cx+c*(l-.24)-s*.05*f,1.0,cz+s*(l-.24)+c*.05*f),.025,.025)
porte(-.5,-.17,-1.75); porte(1.47,-.78,-.15,.94); porte(1.47,-4.63,-.12,.94)
# lampe de porte, tapis, tas de bois, banc, skis, étagère de cuisine, plan de travail, râtelier
barre('METAL',(.85,2.0,0),(.85,2.12,.22),.03,.03); bloc('METAL',.78,.92,1.88,1.91,.15,.29); bloc('METAL',.77,.93,2.09,2.12,.14,.30); bloc('LAMPE',.80,.90,1.91,2.09,.17,.27)
for i in range(3): bloc('TISSU',-3.6+i*0,-1.5,.0,.012,-3.9,-2.3,1.2) if i==0 else None
for r in range(6):
    for i in range(11-(r%2)):
        x=-4.2+.09*(r%2)+i*.175+R.uniform(-.01,.01); y=.09+r*.155; ra=R.uniform(.07,.088); z0=.12+R.uniform(0,.05); z1=.55+R.uniform(0,.06); P=[(x+math.cos(q*.785)*ra,y+math.sin(q*.785)*ra) for q in range(8)]
        for q in range(8): a,b=P[q],P[(q+1)%8]; poly('ECORCE',[(*a,z1),(*b,z1),(*b,z0),(*a,z0)][::-1],[(q*.1,0),(q*.1+.1,0),(q*.1+.1,.4),(q*.1,.4)])
        u=R.random(); poly('BOUT',[(a,b,z1) for a,b in P],[(u+(a-x)*2,u+(b-y)*2) for a,b in P])
barre('PLANCHER',(1.6,.45,.35),(3.4,.45,.35),.36,.05); [barre('BOIS',(x,0,.35),(x,.43,.35),.3,.07,haut=(1,0,0)) for x in(1.8,3.2)]
for i,x in enumerate((-1.75,-1.58)): barre('SKI',(x,.0,.18),(x+.02,1.85,.06),.09,.02,haut=(0,0,1))
bloc('PORTE',1.6,4.2,0,.86,-3.92,-3.36,.8); barre('PLANCHER',(1.52,.885,-3.62),(4.28,.885,-3.62),.66,.05); [barre('PLANCHER',(1.7,y,-3.82),(4.1,y,-3.82),.24,.035) for y in(1.42,1.78)]
barre('PORTE',(-4.24,1.62,-4.0),(-4.24,1.62,-4.95),.05,.12); barre('PORTE',(-4.24,1.25,-4.0),(-4.24,1.25,-4.95),.05,.12); [barre('METAL',(-4.22,y,z),(-4.12,y+.03,z),.02,.02) for y in(1.62,1.25) for z in(-4.12,-4.82)]
# ---------- maille Blender
S=bpy.context.scene; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; tri=0
for m,d in G.items():
    me=bpy.data.meshes.new(m); me.from_pydata([(x,-z,y) for x,y,z in d['v']],[],d['f']); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',np.array(d['uv'],np.float32).ravel()); me.materials.append(bpy.data.materials.new(m)); me.validate(); me.update()
    o=bpy.data.objects.new(m,me); S.collection.objects.link(o); tri+=sum(len(f)-2 for f in d['f']); me.shade_smooth() if m in('NEIGE','ECORCE') else None
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT+'/b/chalet.glb',export_format='GLB',export_yup=True,use_selection=True)
# ---------- meubles et plan au sol
T=json.load(open(OUT+'/b/tailles.json')); M=[('scandinavian_masonry_heater',-1.4,-7.35,0,1,0),('painted_wooden_sofa',-3.55,-3.1,1.571,1,0),('wooden_table_02',-.15,-3.9,0,1.25,0),('WoodenChair_01',-.75,-4.75,.25,.5,0),('WoodenChair_01',.45,-3.1,3.4,.5,0),('Rockingchair_01',-2.9,-6.2,.7,1,-.1),('painted_wooden_cabinet',.72,-7.55,0,1,0),('vintage_grandfather_clock_01',-4.1,-7.6,0,1,0),('wooden_bookshelf_worn',-3.9,-.45,3.1416,.9,0),
('old_bed_frame',3.75,-6.7,0,1,0),('vintage_day_bed',3.3,-4.55,0,.95,0),('wooden_bucket_01',1.8,-3.0,.4,.7,0),('wicker_basket_01',3.6,-3.6,.3,1,.91),('pot_enamel_01',2.1,-3.6,.8,1,.91),('brass_pan_01',2.75,-3.55,1.9,1,.91),('russian_food_cans_01',3.05,-3.82,0,1,1.44),('modified_thermos',.1,-3.8,.5,1,1.0),('wooden_bowl_01',-.45,-3.95,0,.8,1.0),('bull_head',-1.4,-7.88,0,1.2,2.05) if 0 else('hanging_picture_frame_02',-3.75,-7.8,0,1,1.6),('hanging_picture_frame_02',1.31,-3.2,-1.571,1,1.5),('lantern_chandelier_01',-1.6,-3.6,.4,1,2.42),('wooden_crate_02',4.0,-1.0,0,1,0),('book_encyclopedia_set_01',.45,-7.5,0,1,1.18),('ammo_box',-.6,-7.55+.1,.3,1,0) if 0 else('vintage_oil_lamp',.95,-7.5,0,.6,1.18)]
P,X0,Z0,W,HH=.1,-7.0,-10.5,140,150; mur=np.zeros((HH,W),np.uint8); sol=np.zeros((HH,W),np.uint8); xx=X0+(np.arange(W)+.5)*P; zz=Z0+(np.arange(HH)+.5)*P; XX,ZZ=np.meshgrid(xx,zz)
def pose(x0,x1,z0,z1,y=None):
    k=(XX>=x0)&(XX<=x1)&(ZZ>=z0)&(ZZ<=z1)
    if y is None: mur[k]=1
    else: sol[k]=round((y+2)*80)
pose(-L2-.1,L2+.1,-PR-.1,1.85,0)
for i in range(6): pose(-.85,.85,1.85+.3*i,2.15+.3*i,-.19*(i+1))
for a,b in((-L2-.1,-.5),(.5,L2+.1)): pose(a,b,-.2,.04)
pose(-L2-.1,L2+.1,-PR-.1,-PR+.2); pose(-L2-.12,-L2+.2,-PR,0); pose(L2-.2,L2+.12,-PR,0)
for a,b in((-PR,-5.62),(-4.58,-1.77),(-.73,0)): pose(1.32,1.48,a,b)
pose(1.4,L2,-4.08,-3.3); pose(-L2,-.86,1.64,1.86); pose(.86,L2,1.64,1.86); pose(-L2-.1,-L2+.06,0,1.8); pose(L2-.06,L2+.1,0,1.8); pose(-4.4,-2.2,.05,.62); pose(1.6,3.4,.1,.55)
for s in(-1,1): pose(s*.9-.08,s*.9+.08,1.7,3.5)
for x in(-1.05,1.05): pose(x-.1,x+.1,1.5,1.75)
for n,x,z,a,e,y in M:
    if y>.3: continue
    t=T[n]; c,s=math.cos(a),math.sin(a); cx,cz=(t['min'][0]+t['max'][0])/2*e,(t['min'][2]+t['max'][2])/2*e; hx,hz=(t['max'][0]-t['min'][0])/2*e,(t['max'][2]-t['min'][2])/2*e; dx,dz=XX-x,ZZ-z; lx=dx*c-dz*s-cx; lz=dx*s+dz*c-cz; mur[(abs(lx)<hx)&(abs(lz)<hz)]=1
json.dump(dict(P=P,X0=X0,Z0=Z0,W=W,H=HH,mur=base64.b64encode(mur.tobytes()).decode(),sol=base64.b64encode(sol.tobytes()).decode(),meubles=M,bx=L2-.1,bz=-PR+.1),open(OUT+'/b/chalet.json','w'))
print('CHALET',tri,'triangles',{k:len(v['f']) for k,v in G.items()})
# ---------- aperçu
import mathutils
S.render.engine='BLENDER_WORKBENCH'; S.display.shading.light='STUDIO'; S.display.shading.color_type='MATERIAL'; S.display.shading.show_cavity=True; S.render.resolution_x=900; S.render.resolution_y=620
C={'BOIS':(.30,.17,.09),'PLANCHE':(.36,.22,.12),'PIERRE':(.42,.40,.37),'PLANCHER':(.33,.24,.16),'NEIGE':(.85,.9,1),'VOLET':(.32,.06,.05),'VITRE':(1,.65,.2),'VITRE_HAUT':(1,.6,.2),'PORTE':(.24,.12,.06),'CADRE':(.45,.30,.18),'TISSU':(.4,.08,.08),'SKI':(.6,.1,.1),'BOUT':(.7,.52,.32)}
for m in bpy.data.materials: m.diffuse_color=(*C.get(m.name,(.2,.2,.2)),1)
def vue(nom,p,c,f=28):
    k=bpy.data.cameras.new('c'); k.lens=f; o=bpy.data.objects.new('c',k); S.collection.objects.link(o); o.location=(p[0],-p[2],p[1]); c=mathutils.Vector((c[0],-c[2],c[1])); o.rotation_euler=(c-o.location).to_track_quat('-Z','Y').to_euler(); S.camera=o; S.render.filepath=OUT+f'/mais/{nom}.png'; bpy.ops.render.render(write_still=True)
vue('v1',(8.5,2.2,11),(0,1.9,-2)); vue('v2',(-1,.9,8.5),(0,2,0),24); vue('v3',(-10,3.5,-13),(0,1.5,-3)); vue('v4',(.9,1.6,-.6),(-2.6,1.0,-6),18)
