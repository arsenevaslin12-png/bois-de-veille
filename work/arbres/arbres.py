# Arbres de jeu : tronc à racines, verticilles de branches retombantes, 3 niveaux de détail. Une unité = un mètre.
import numpy as np,json,math
from pathlib import Path
D=str(Path(__file__).resolve().parents[2]/'jeu'/'arbres')+'/'
class M: # maille : surface 0 = écorce, 1 = branches
    def __init__(s): s.s=[dict(p=[],n=[],u=[],c=[],i=[]) for _ in range(2)]
    def add(s,k,p,n,u,c,i): o=s.s[k]; b=len(o['p']); o['p']+=p; o['n']+=n; o['u']+=u; o['c']+=c; o['i']+=[b+q for q in i]
def tronc(m,H,R,cotes,seg,rng,flare=1.,courbe=.012,top=.012):
    ph=rng.uniform(0,6.28,3); axe=lambda h:np.array([math.sin(h*.21+ph[0])*courbe*h,h,math.cos(h*.17+ph[1])*courbe*h]); hs=np.r_[-.45,0,.12,.35,.8,np.linspace(1.6,H,seg)] if seg>3 else np.array([-.45,.5,H*.5,H]); P,N,U,C=[],[],[],[]
    for h in hs:
        r=max(top,R*(1-max(h,0)/H)**.85); f=flare*.9*math.exp(-max(h,-.1)*3.2); c=axe(h)
        for j in range(cotes+1): a=j/cotes*2*math.pi; q=r*(1+f*(.45+.55*max(0,math.cos(a*4+ph[2]))**2)+.05*math.sin(a*3+h*1.7)); d=np.array([math.cos(a),0,math.sin(a)]); P.append((c+d*q).tolist()); N.append(d.tolist()); U.append([j/cotes*max(1,round(R*6.28/.8)),h/1.6]); C.append([.55+.45*min(1,max(0,h)/1.2),0,0,1])
    I=[]
    for k in range(len(hs)-1):
        for j in range(cotes): a=k*(cotes+1)+j; b=a+cotes+1; I+=[a,a+1,b,a+1,b+1,b]
    m.add(0,P,N,U,C,I); return axe
CASE=[(0,0),(.5,0),(0,.5),(.5,.5)]; LCASE=[.84,.6,.7,.55]; HC=[.955,.97,.86,.97] # demi-largeur utile et hauteur utile par case
OMBRE=False
def dentee(m,base,az,L,a0,chute,case,rng,larg): # branche pleine et dentelée, seulement pour l'ombre portée
    d=np.array([math.cos(az),0,math.sin(az)]); s=np.array([-math.sin(az),0,math.cos(az)]); w=L*LCASE[case]*larg*.40; p=np.array(base,float); an=a0; ax=[]
    for k in range(5): ax.append(p.copy()); an-=chute/4*(1.5-k/4) if k<3 else -chute*.2; p=p+(d*math.cos(an)+np.array([0,1,0])*math.sin(an))*L/4
    lar=[.10,.80,1.,.72,.0]; P=[]; I=[]
    if case==3: P=[(base+s*.02).tolist(),(base-s*.02).tolist(),ax[4].tolist()]; I=[0,1,2]
    else:
        for k in range(4): # deux dents par segment
            a,b=ax[k],ax[k+1]; n=len(P); u=lar[k+1]; av=(b-a)*.55; P+=[a.tolist(),(a+s*w*u*rng.uniform(.85,1.1)+av).tolist(),b.tolist(),(a-s*w*u*rng.uniform(.85,1.1)+av).tolist()]; I+=[n,n+1,n+2,n,n+2,n+3]
    m.add(1,P,[[0,1,0]]*len(P),[[0,0]]*len(P),[[1,0,0,1]]*len(P),I)
def branche(m,base,az,L,a0,chute,case,seg,rng,R,Hc,larg=1.,plis=.18,double=True,ao=.35):
    if OMBRE: return dentee(m,base,az,L,a0,chute,case,rng,larg)
    d=np.array([math.cos(az),0,math.sin(az)]); s=np.array([-math.sin(az),0,math.cos(az)]); cu,cv=CASE[case]; w=L*LCASE[case]*larg*.5; roul=rng.uniform(-.25,.25)
    pts=[]; p=np.array(base,float); an=a0
    for k in range(seg+1): pts.append((p.copy(),an)); an-=chute/seg*(1.5-k/seg) if k<seg*.7 else -chute*.55/seg; p=p+(d*math.cos(an)+np.array([0,1,0])*math.sin(an))*L/seg
    P,N,U,C,I=[],[],[],[],[]
    uw=.5*LCASE[case]*.5/ .5 # la largeur utile centrée dans la case
    for k,(q,an) in enumerate(pts):
        t=k/seg; hau=np.array([0,1,0])*math.cos(an)-d*math.sin(an); cote=s*math.cos(roul)+hau*math.sin(roul)
        for x in(-1,0,1):
            v=q+cote*w*x-hau*abs(x)*w*plis*2; P.append(v.tolist()); e=v-np.array([0,v[1]-R*.15,0]); e=e/ (np.linalg.norm(e)+1e-6); n=hau*.75+e*.55+np.array([0,.25,0]); n/=np.linalg.norm(n); N.append(n.tolist())
            U.append([cu+.25+x*.5*LCASE[case]*.5,cv+.5-.5*(.012+t*HC[case])]); C.append([ao+(1-ao)*min(1,(t*.9+.1)),t,rng.random() if x==0 and k==0 else .5,1])
    for k in range(seg):
        for x in(0,1): a=k*3+x; b=a+3; I+=[a,b,a+1,a+1,b,b+1]
    m.add(1,P,N,U,C,I)
    if double: # rideau vertical : épaisseur quand on regarde la branche de profil
        P,N,U,C,I=[],[],[],[],[]
        for k,(q,an) in enumerate(pts):
            t=k/seg; hau=np.array([0,1,0])*math.cos(an)-d*math.sin(an)
            for x in(0,1): v=q-hau*w*x*.8; P.append(v.tolist()); e=d*.4+s*(.6 if rng.random()<.5 else -.6)+np.array([0,.5,0]); N.append((e/np.linalg.norm(e)).tolist()); U.append([cu+.25+x*.25*LCASE[case],cv+.5-.5*(.012+t*HC[case])]); C.append([ao*.8+(1-ao)*.8*t,t,.5,1])
        for k in range(seg): a=k*2; I+=[a,a+2,a+1,a+1,a+2,a+3]
        m.add(1,P,N,U,C,I)
def epicea(H,Rc,base,seed,lod,serre=.42,mortes=True,R=None):
    m=M(); rng=np.random.default_rng(seed); R=R or .012*H+.03; axe=tronc(m,H,R,(12,7,3)[lod],(9,5,2)[lod],rng,top=.008)
    h=base*H; pas=(serre,serre*1.9,serre*4.6)[lod]; seg=(3,2,1)[lod]; g=(1.,1.28,2.35)[lod]; az=rng.uniform(0,6)
    while h<H*.985:
        t=(h-base*H)/(H*(1-base)); L=Rc*((1-t)**.78)*(1.0 if t>.06 else .75+4*t)+.16; nb=(6,5,3)[lod] if t<.8 else(5,4,2)[lod]; az+=2.4
        for j in range(nb):
            a=az+j/nb*6.283+rng.uniform(-.28,.28); l=L*rng.uniform(.61,1.17)*(1.04 if lod else 1); a0=.62*t**1.5-.08*(1-t)+rng.uniform(-.1,.1); ch=.75*(1-t)**.8+.1; c=int(rng.choice([0,1,2],p=[.45,.3,.25])) if t<.86 else 1
            branche(m,axe(h+rng.uniform(-.5,.5)*pas*.8),a,l,a0,ch,c,seg,rng,Rc,H,larg=g*(.93 if t<.9 else .72),double=lod<2 and t<.88 and j%2==0,ao=.30+.25*t)
        h+=pas*(1-.45*t)*rng.uniform(.85,1.15)
    if lod<2:
        for q in range(3 if lod==0 else 2): branche(m,axe(H*.955),q*2.1,H*.05+.28,1.40,.05,1,1,rng,Rc,H,larg=.55,double=False,ao=.6)
    if mortes and base>.08 and lod<2: # bas du tronc : branches sèches, comme dans toute forêt serrée
        for h in np.arange(1.1,base*H,.34 if lod==0 else .8): branche(m,axe(h),rng.uniform(0,6.28),Rc*rng.uniform(.25,.6),rng.uniform(-.25,.12),.25,3,1,rng,Rc,H,larg=1.1,double=False,ao=.7)
    return m
def feuillu(H,seed,lod,R): # bouleau ou mélèze nu : charpente fine
    m=M(); rng=np.random.default_rng(seed); axe=tronc(m,H,R,(10,6,4)[lod],(9,5,2)[lod],rng,flare=.5,courbe=.022)
    for h in np.arange(H*.28,H*.97,(.30,.62,1.5)[lod]): t=h/H; branche(m,axe(h),rng.uniform(0,6.28),H*.26*(1.15-t)*rng.uniform(.7,1.2),.75+rng.uniform(-.2,.25),.35,3,(2,1,1)[lod],rng,3,H,larg=(1.5,1.8,2.6)[lod],double=lod<1,ao=.8)
    return m
L={'epicea_a':lambda l:epicea(19,2.85,.29,1,l,.40),'epicea_b':lambda l:epicea(23,2.75,.34,2,l,.44),'epicea_c':lambda l:epicea(15,2.30,.26,3,l,.38),'epicea_d':lambda l:epicea(21,2.55,.47,4,l,.42),'jeune_a':lambda l:epicea(5.4,1.23,.105,5,l,.26,False,.06),'jeune_b':lambda l:epicea(3.1,.87,.09,6,l,.20,False,.04),'jeune_c':lambda l:epicea(8.5,1.62,.15,7,l,.30,False,.10),'bouleau':lambda l:feuillu(14,8,l,.13),'chandelle':lambda l:feuillu(7,9,l,.19)}
out={}
for nom,f in L.items():
    out[nom]=[]
    for l in(0,1,2,3,4):
        OMBRE=l>2; m=f((0,1,2,1,2)[l]); fs=[]
        for k,s in enumerate(m.s):
            a=dict(nv=len(s['p']),ni=len(s['i'])); fn=f'{nom}_{l}_{k}.bin'; open(D+fn,'wb').write(np.array(s['p'],'<f4').tobytes()+np.array(s['n'],'<f4').tobytes()+np.array(s['u'],'<f4').tobytes()+np.array(s['c'],'<f4').tobytes()+np.array(s['i'],'<i4').tobytes()); fs.append(dict(f=fn,**a))
        out[nom].append(fs)
    print(nom,[sum(s['ni'] for s in l)//3 for l in out[nom]],'triangles')
json.dump(out,open(D+'arbres.json','w'))
