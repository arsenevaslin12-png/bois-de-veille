"""Reconstruit dans work/sanglier le sanglier complet (mètres, Y haut, Z avant).
Python 3, numpy, opencv. Aucun téléchargement ni lecture d'un autre modèle.
"""
from pathlib import Path
from math import sin,cos,pi,sqrt,exp,acos,atan2
import numpy as np
import cv2
from armature import Os, GLB, lisser, unitaire

DOSSIER=Path(__file__).resolve().parent
os=Os()
alea=np.random.default_rng(411)


def fourrure():
    """Atlas de soies en couches. U suit l'axe du poil, V le tour du tronc.
    Les flancs ont une ondulation plus longue que le chanfrein et les joues.
    """
    w,h=2048,1024
    j,i=np.mgrid[:h,:w].astype(np.float32)
    u,v=i/w,j/h
    def bruit(x,y):
        return cv2.resize(alea.normal(size=(y,x)).astype('f'),(w,h),interpolation=cv2.INTER_CUBIC)
    # Champ de direction continu de la nuque vers la croupe, descendant aux épaules.
    flux=(j-335*u-21*np.sin(10*u+3*v)-18*np.cos(18*u-8*v)*np.sin(pi*v)
          +14*bruit(9,8)+2.5*bruit(26,42))
    poil=np.zeros((h,w),'f')
    for L,amplitude,contraste in [(9,2,14),(30,6,12),(78,11,9),(137,17,5)]:
        noise=alea.normal(size=(h,w)).astype('f')
        # Peigne les fibres par couches de longueurs et de courbures différentes.
        vals=cv2.blur(noise,(L,1))*sqrt(L)
        poil+=contraste*cv2.remap(vals,i,(flux+amplitude*bruit(7,10)).astype('f'),cv2.INTER_LINEAR,
                                  borderMode=cv2.BORDER_REFLECT)
    poil+=10*bruit(20,25)+6*bruit(90,85)+6*bruit(850,740)
    base=np.clip(127+poil*1.32,38,245)
    rgb=np.stack([base*1.103+2,base*.932-1,base*.782-2],axis=2).clip(0,255).astype('uint8')
    return cv2.imencode('.jpg',rgb[:,:,::-1],[cv2.IMWRITE_JPEG_QUALITY,95])[1].tobytes()


def couleur(rgb):
    a=np.clip(np.array(rgb,dtype=float)/255,0,1)
    return np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4)


def spline(points,n):
    """Interpolation Catmull-Rom interpolant réellement les sections cotées."""
    p=np.asarray([points[0]]+list(points)+[points[-1]],dtype=float)
    for k in range(len(points)-1):
        a,b,c,d=p[k:k+4]
        for t in np.arange(n)/n:
            yield .5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
    yield p[-1]


class Piece:
    def __init__(self):
        self.xyz=[]; self.rgb=[]; self.joints=[]; self.poids=[]; self.uv=[]; self.tris=[]
        self.normales={}

    def pt(self,p,rgb,ossature,uv=(0,0),normale=None):
        i=len(self.xyz)
        if normale is not None:
            self.normales[i]=normale
        self.xyz.append(p); self.rgb.append(couleur(rgb)); self.uv.append(uv)
        if isinstance(ossature,str):
            ossature={ossature:1}
        po=sorted(ossature.items(),key=lambda x:-x[1])[:4]
        s=sum(b for _,b in po)
        self.joints.append([os.noms.index(a) for a,b in po]+[0]*(4-len(po)))
        self.poids.append([max(0,b/s) for a,b in po]+[0]*(4-len(po)))
        return i

    def peau(self,grille,fermee=True,sens=1):
        for l,r in zip(grille,grille[1:]):
            for j in range(len(l) if fermee else len(l)-1):
                k=(j+1)%len(l)
                a,b,c,d=l[j],l[k],r[k],r[j]
                self.tris.extend([(a,b,c),(a,c,d)] if sens>0 else [(a,c,b),(a,d,c)])

    def surface(self,g,mat):
        pos=np.asarray(self.xyz)
        tr=np.asarray(self.tris)
        a,b,c=pos[tr[:,0]],pos[tr[:,1]],pos[tr[:,2]]
        ns=np.cross(b-a,c-a)
        v=np.zeros_like(pos)
        for j in range(3): np.add.at(v,tr[:,j],ns)
        for k,n in self.normales.items(): v[k]=n
        v/=np.maximum(1e-14,np.linalg.norm(v,axis=1)[:,None])
        if mat==0:
            raccorder(pos,v)
        assert np.isfinite(pos).all() and (np.linalg.norm(v,axis=1)>.99).all()
        attrs={'POSITION':g.acc(pos,bornes=True),'NORMAL':g.acc(v),
               'JOINTS_0':g.acc(self.joints,5121),'WEIGHTS_0':g.acc(self.poids),
               'COLOR_0':g.acc(np.rint(np.asarray(self.rgb)*65535),5123,norm=True)}
        if mat==0: attrs['TEXCOORD_0']=g.acc(self.uv)
        print('Surface',mat,len(pos),'sommets,',len(tr),'triangles')
        return dict(attributes=attrs,indices=g.acc(tr.reshape(-1),5123),material=mat)


robe=Piece()
details=Piece()


def raccorder(pos,norm):
    """Projette la naissance des pattes sur les côtes du tronc.
    Une bande de transition partage les normales, la couleur et le peignage du dos.
    Les poids des articulations restent indépendants pour la course.
    """
    anneaux=robe.buste
    z_tronc=pos[anneaux[:,0],2]
    for k in range(anneaux.size,robe.fin_pattes):
        x,y,z=pos[k]
        if y<.21: continue
        i=int(np.searchsorted(z_tronc,z))-1
        f=(z-z_tronc[i])/(z_tronc[i+1]-z_tronc[i])
        indices=anneaux[i:i+2,:]
        courbe=pos[indices[0,:31],1]*(1-f)+pos[indices[1,:31],1]*f
        frac=np.interp(y,courbe[::-1],np.arange(30,-1,-1))
        j=min(29,int(frac))
        t=frac-j
        d=1 if x>0 else -1
        a,b,c,e=indices[:,[j*d,(j+1)*d]].flatten()
        def proj(q):
            return (q[a]*(1-t)+q[b]*t)*(1-f)+(q[c]*(1-t)+q[e]*t)*f
        p=proj(pos)
        proximite=1-lisser((np.linalg.norm(pos[k]-p)-.007)/.072)
        # Réserver toute la face interne de la patte aux normales d'origine.
        alpha=proximite*lisser((abs(x)-.096)/.052)*lisser((y-.24)/.11)
        norm[k]=unitaire(norm[k]*(1-alpha)+proj(norm)*alpha)
        robe.rgb[k]=robe.rgb[k]*(1-alpha)+proj(robe.rgb)*alpha
        u,v=robe.uv[k]
        peigne=lisser((y-.214)/.171)
        robe.uv[k]=(u*(1-peigne)+peigne*(.899-z)/1.63,
                    v*(1-peigne)+peigne*(.02+.963*frac/30))


def axe(centre,rayons,teinte,os,rotation=None,n=16,m=9):
    mat=np.eye(3) if rotation is None else rotation
    grille=[]
    for a in np.linspace(-pi/2+.001,pi/2-.001,m+1):
        ligne=[]
        for t in np.arange(n)*2*pi/n:
            v=np.array([sin(t)*cos(a),sin(a),cos(t)*cos(a)])
            ligne.append(details.pt(np.array(centre)+mat@(v*rayons),teinte,os,
                                    normale=unitaire(mat@(v/rayons))))
        grille.append(ligne)
    details.peau(grille)


def conduit(courbe,os,rgb,n=9,sub=2):
    """Tube d'axe libre, section horizontale rayon r et éventuel aplatissement local."""
    pts=list(spline(courbe,sub))
    grille=[]
    u=np.array([1.,0.,0.])
    for k,ligne in enumerate(pts):
        p=ligne[:3]
        d=unitaire(pts[min(k+1,len(pts)-1)][:3]-pts[max(k-1,0)][:3])
        if abs(u@d)>.97: u=np.array([0.,0.,1.])
        v=unitaire(np.cross(d,u)); u=np.cross(v,d)
        a=k/(len(pts)-1)
        teinte=rgb(a) if callable(rgb) else rgb
        bones=os(a) if callable(os) else os
        r=max(.00013,ligne[3]); r2=r if len(ligne)==4 else max(.0001,ligne[4])
        grille.append([details.pt(p+r*cos(t)*u+r2*sin(t)*v,teinte,bones) for t in np.arange(n)*2*pi/n])
    details.peau(grille)


def corps_os(z):
    if z<.07:
        u=lisser((z+.475)/.48)
        return {'bassin':1-u,'dos':u}
    if z<.288:
        u=lisser((z-.07)/.218)
        return {'dos':1-u,'cou':u}
    u=lisser((z-.288)/.147)
    return {'cou':1-u,'tete':u}


def tache(y,z,yy,zz,ry,rz):
    return exp(-((y-yy)/ry)**2-((z-zz)/rz)**2)


# Sections de la croupe au boutoir. Axe, dessus, dessous, demi-largeur, hauteur du maître-couple.
profils=[
    (-.700,.551,.549,.001,.50),(-.676,.642,.452,.089,.49),(-.622,.707,.377,.144,.49),
    (-.531,.755,.325,.186,.52),(-.423,.782,.315,.200,.54),(-.292,.819,.293,.200,.54),
    (-.147,.849,.285,.216,.56),(.010,.868,.286,.232,.56),(.129,.876,.272,.236,.53),
    (.214,.855,.275,.218,.50),(.296,.798,.316,.188,.47),(.354,.764,.336,.167,.46),
    (.410,.731,.342,.162,.46),(.466,.702,.340,.156,.46),(.515,.671,.342,.147,.46),
    (.553,.634,.344,.130,.46),(.594,.592,.347,.113,.48),(.647,.548,.349,.096,.48),
    (.702,.508,.349,.086,.51),(.756,.479,.348,.077,.55),(.800,.460,.348,.073,.55),
    (.836,.452,.344,.072,.53),(.855,.440,.350,.068,.49),(.864,.392,.391,.001,.50)]


def buste():
    grille=[]
    for z,haut,bas,rayon,centre in spline(profils,4):
        ligne=[]
        for t in np.arange(60)*2*pi/60:
            c,s=cos(t),sin(t)
            y=bas+(haut-bas)*(centre+(1-centre if c>0 else centre)*c)
            flanc=1+.22*tache(y,z,.57,.194,.112,.09)-.065*tache(y,z,.59,-.34,.12,.08)
            flanc-=.165*tache(y,z,.571,.525,.031,.034)
            flanc+=.109*tache(y,z,.61,.504,.023,.049)
            flanc+=.115*tache(y,z,.475,.495,.046,.09)
            flanc+=.043*tache(y,z,.41,.72,.035,.057)
            flanc-=.094*tache(y,z,.367,.696,.009,.095)
            # La crête de l'échine est anguleuse, la joue s'aplatit vers le chanfrein.
            x=rayon*s*flanc*(1-.18*max(0,c)**2 if z<.35 else 1-.13*max(0,c))
            y+=.022*max(0,c)**13*exp(-((z-.045)/.38)**2)
            v=acos(c)/pi
            # Ombres du ventre, du collier, de l'orbite et bandes plus claires aux joues.
            l=156+18*sin(12*z+.4)+8*cos(8*t+2*z)
            l-=60*exp(-((v-.055)/.195)**2)
            l-=50*lisser((v-.62)/.30)
            l-=53*tache(y,z,.57,.27,.235,.133)
            l+=91*tache(y,z,.492,.509,.045,.089)
            l-=87*tache(y,z,.57,.522,.041,.067)
            l+=44*tache(y,z,.609,.514,.017,.05)
            l-=55*tache(y,z,.391,.809,.107,.136)
            l-=43*tache(y,z,.563,.565,.016,.073)
            l+=39*tache(y,z,.541,.601,.023,.061)
            l-=71*tache(y,z,.360,.715,.015,.11)
            l+=27*tache(y,z,.551,.615,.027,.063)
            ligne.append(robe.pt((x,y,z),(l,l*.985,l*.948),corps_os(z),((.899-z)/1.63,.02+.963*v)))
        grille.append(ligne)
    # Les sections se succèdent le long de +Z, angle croissant du haut vers la droite.
    robe.peau(grille,sens=-1)
    robe.buste=np.array(grille)
    soies(grille)


def soies(grille):
    """Touffes effilées de silhouette et poils de garde, mêlés au fond texturé.
    Leur normale suit celle de l'épiderme. Les pointes reprennent le poids de la racine.
    """
    verts=np.array(robe.xyz)[np.array(grille)]
    for _ in range(4850):
        i=alea.integers(3,65)
        angle=alea.uniform(-1,1)
        if alea.random()<.39: angle*=.185
        j=int(angle*30)
        fd,ft=alea.uniform(size=2)
        k=(j+1)%60
        a,b,c,d=verts[i,j],verts[i+1,j],verts[i+1,k],verts[i,k]
        p=(a*(1-ft)+d*ft)*(1-fd)+(b*(1-ft)+c*ft)*fd
        n=unitaire(np.cross(b-a,d-a))
        if n[0]*p[0]<0: n=-n
        x,y,z=p
        h=exp(-(abs(angle)/.15)**2)*exp(-((z-.053)/.36)**2)
        if z>.417 and y>.535: continue
        longueur=alea.uniform(.021,.061)*(.72+.99*h)
        if z>.32: longueur*=.6
        # Sur les flancs, la direction est caudale et descendante. La crête se relève à la nuque.
        f=np.array([alea.uniform(-.13,.13),-.52+.54*h+alea.uniform(-.22,.25),-1.])
        f=unitaire(f-n*(n@f))
        cote=unitaire(np.cross(n,f))
        largeur=alea.uniform(.00055,.00185)*(1+.47*h)
        bout=p+longueur*(f+n*(.105+.32*h+alea.uniform(-.035,.10)))
        base=p-n*.00085
        l=alea.uniform(49,111)*(1-.28*h)*(1-.21*(abs(angle)>.72))
        rgb=np.array([l,l*.86,l*.705])
        g=corps_os(z)
        ia=details.pt(base+cote*largeur,rgb*.79,g,normale=n)
        ib=details.pt(base-cote*largeur,rgb*.79,g,normale=n)
        ic=details.pt(bout,rgb*alea.uniform(1.,1.44),g,normale=n)
        details.tris.append((ia,ib,ic))


def membre(i):
    avant=i<2
    s=-1 if i%2==0 else 1
    z=.208 if avant else -.496
    section=[ # hauteur, décalage longitudinal, demi-largeur, demi-profondeur, écart latéral.
        (.722,-.048,.023,.039,.092),(.652,-.038,.056,.092,.105),
        (.57,-.013,.073,.105,.116),(.457,-.013,.090,.120,.124),(.358,-.028,.076,.095,.124),
        (.289,-.032,.053,.064,.125),(.228,-.017,.041,.051,.119),(.184,-.010,.041,.043,.118),
        (.149,-.008,.032,.038,.119),(.097,-.006,.025,.030,.119),(.064,.002,.033,.037,.119),
        (.041,.015,.033,.039,.119),(.028,.024,.020,.025,.119)] if avant else [
        (.68,.031,.040,.045,.082),(.59,.024,.072,.097,.097),(.49,.023,.083,.132,.111),
        (.40,.026,.084,.121,.116),(.334,.042,.068,.094,.117),(.29,.034,.057,.063,.121),
        (.232,-.008,.046,.066,.122),(.188,-.040,.038,.047,.121),(.160,-.044,.034,.037,.119),
        (.117,-.027,.025,.032,.119),(.073,-.006,.026,.034,.119),(.048,.011,.035,.037,.119),
        (.025,.025,.021,.022,.119)]
    def membre_os(y):
        tronc=lisser((y-.312)/.34)
        pied=1-lisser((y-.054)/.066)
        haut=lisser((y-.236)/.114)
        return {'bassin' if i>=2 else 'dos':tronc,'cuisse'+str(i):haut*(1-tronc),
                'jambe'+str(i):(1-haut)*(1-pied),'pied'+str(i):pied}
    grille=[]
    for y,dz,rx,rz,x in spline(section,3):
        ligne=[]
        for t in np.arange(24)*2*pi/24:
            l=81+57*lisser((y-.09)/.34)+10*cos(3*t+y*7)
            if avant: l-=21*lisser((y-.23)/.25)
            l-=14*max(0.,-cos(t))
            ligne.append(robe.pt((s*x+rx*sin(t),y,z+dz+rz*cos(t)),(l,l*.95,l*.90),
                                 membre_os(y),((.899-z)/1.63+(.34-y)*.416,
                                              .714+.131*acos(cos(t))/pi+.06*(.34-y))))
        grille.append(ligne)
    robe.peau(grille,sens=-1)
    for a in (-1,1):
        # Deux onglons porteurs, talons courts et pinces longues devant.
        grille=[]
        for yy,dz,rx,rz in [(0,.032,.014,.042),(.009,.034,.018,.048),(.024,.029,.019,.045),
                            (.051,.015,.017,.032),(.060,.008,.014,.024),(.068,.004,.004,.011)]:
            ligne=[]
            for t in np.arange(14)*2*pi/14:
                l=30+yy*510+6*cos(3*t)
                ligne.append(details.pt((s*.119+a*(.016+.004*cos(t))+rx*sin(t),yy,z+dz+rz*cos(t)),
                                        (l,l*.88,l*.73),'pied'+str(i)))
            grille.append(ligne)
        details.peau(grille)
        # La sole devient visible sur le flanc et pendant le retour de la foulée.
        # Séparer les normales de la paroi pour garder l'arête vive de la corne.
        centre=details.pt((s*.119+a*.016,0.,z+.032),(37,31,26),'pied'+str(i),normale=(0.,-1.,0.))
        sole=[details.pt(details.xyz[idx],(31,26,22),'pied'+str(i),normale=(0.,-1.,0.))
              for idx in grille[0]]
        for j in range(len(sole)):
            details.tris.append((centre,sole[(j+1)%len(sole)],sole[j]))
        conduit([(s*.119+a*.018,.09,z-.022,.009),(s*.119+a*.02,.072,z-.044,.009),
                 (s*.119+a*.021,.057,z-.043,.0002)],'pied'+str(i),(51,42,37))


def oreille(s):
    """Conque inclinée vers l'extérieur avec hélix replié et une face bistre."""
    nom='oreille0' if s<0 else 'oreille1'
    grille=[]
    for t in np.linspace(0,1,16):
        x=.089+.112*t-.015*sin(pi*t)
        y=.651+.185*t+.014*sin(pi*t)
        z=.407-.093*t-.022*sin(t*pi)
        large=.044*(1-t)+.043*sin(pi*t)**.75+.0004
        os={nom:lisser((t-.05)/.36),'tete':1-lisser((t-.05)/.36)}
        ligne=[]
        for a in np.arange(24)*2*pi/24:
            lat=cos(a)
            ep=sin(a)
            bosse=sin(t*pi)**.75
            p=lat*large
            prof=(.006+.008*bosse)*ep+.032*lat*lat*bosse-.024*bosse
            xx=x+p*.76+prof*.48
            yy=y-p*.54+prof*.12
            zz=z-p*.47+prof*.89
            l=39+28*max(0.,ep)**1.5*bosse+25*lat**6+11*t+alea.normal(0,5)
            rgb=(l,l*.715,l*.59) if ep>0 else (l,l*.88,l*.73)
            ligne.append(details.pt((s*xx,yy,zz),rgb,os))
        grille.append(ligne)
    details.peau(grille,sens=-s)
    for idx in (0,12):
        arcs=[list(details.xyz[q[idx]])+[.0045*(1-j/17)+.0004] for j,q in enumerate(grille)]
        conduit(arcs,lambda t:{nom:lisser((t-.05)/.36),'tete':1-lisser((t-.05)/.36)},
                (94,78,59),n=6,sub=1)
    for _ in range(170):
        j=alea.integers(1,14)
        i=alea.choice([0,1,2,3,9,10,11,12])
        a=np.array(details.xyz[grille[j][i]])
        a=a+alea.normal(0,.002,3)
        b=a+np.array([.008*s*(1 if i<2 else -1),.017,.002])*alea.uniform(.3,1.3)
        d=np.array([.001,.0008,.0006])
        gris=alea.uniform(61,131)
        teinte=(gris,gris*.84,gris*.71)
        o={nom:lisser((j/15-.05)/.36),'tete':1-lisser((j/15-.05)/.36)}
        details.tris.append(tuple(details.pt(p,teinte,o,normale=(s*.55,.08,.834)) for p in (a-d,a+d,b)))


def regard(s):
    # L'iris se place sur la tangente de la joue, le canthus interne vers l'avant du crâne.
    n=unitaire(np.array([s*.89,.13,.43]))
    t=unitaire(np.cross([0,1.,0],n))
    up=np.cross(n,t)
    mat=np.column_stack([t,up,n])
    p=np.array([s*.107,.569,.526])
    axe(p,[.029,.019,.016],(38,28,21),'tete',mat)
    axe(p+n*.008,[.022,.014,.014],(21,17,14),'tete',mat)
    axe(p+n*.015,[.012,.011,.008],(91,56,31),'tete',mat)
    axe(p+n*.0195,[.008,.008,.004],(13,11,10),'tete',mat)
    axe(p+n*.0235+up*.003-t*.003,[.0019,.0015,.0009],(225,227,215),'tete',mat,n=8,m=5)
    for k in (-1,1):
        courbe=[]
        for a in np.linspace(0,pi,9):
            pt=p+t*(cos(a)*.026)+up*(k*sin(a)*.011+cos(a)*s*.005)+n*(.011+.006*sin(a))
            courbe.append([*pt,.0018+(.004 if k>0 else .0012)*sin(a)])
        conduit(courbe,'tete',(51,38,28) if k>0 else (93,73,58),n=7,sub=1)


def museau():
    # Boutoir en forme de rein, incliné, les narines sont enfoncées et bordées d'un bourrelet.
    grille=[]
    for z,rx,ry,l in [(.823,.073,.053,65),(.842,.074,.054,57),(.859,.077,.055,61),
                      (.872,.076,.054,71),(.878,.071,.050,88),(.881,.066,.046,73),
                      (.884,.055,.041,69),(.886,.045,.033,64),(.885,.031,.023,65),
                      (.884,.012,.011,66),(.883,.0002,.0002,68)]:
        ligne=[]
        for a in np.arange(44)*2*pi/44:
            x=rx*sin(a)
            dy=ry*cos(a)*(1-.088*exp(-((x/.012)**2)))
            c=l+alea.normal(0,3)
            ligne.append(details.pt((x,.397+dy,z+.26*dy),(c,c*.87,c*.82),'tete'))
        grille.append(ligne)
    details.peau(grille,sens=-1)
    for s in (-1,1):
        grille=[]
        for dep,rx,ry,l in [(-.004,.024,.028,68),(.001,.018,.023,78),(.002,.015,.020,58),
                            (.001,.013,.018,21),(.0001,.009,.014,13),(.0001,.0002,.0002,12)]:
            ligne=[]
            for a in np.arange(18)*2*pi/18:
                dy=ry*cos(a)
                x=s*.032+rx*sin(a)+s*dy*.23
                ligne.append(details.pt((x,.401+dy,.887+dep+.26*dy),(l,l*.875,l*.78),'tete'))
            grille.append(ligne)
        details.peau(grille,sens=-1)
        # Lèvre supérieure et commissure sombre au-dessus de la mandibule.
        conduit([(s*.108,.383,.548,.0003),(s*.102,.368,.575,.0034),
                 (s*.085,.353,.625,.0047),(s*.077,.351,.695,.0046),
                 (s*.062,.356,.759,.004),(s*.041,.357,.816,.001)],'tete',(34,24,17),n=8,sub=3)
        # Défenses inférieures et grès supérieurs, ivoire plus foncé au contact de la gencive.
        conduit([(s*.060,.324,.678,.013),(s*.083,.330,.697,.0155),
                 (s*.103,.346,.711,.014),(s*.118,.369,.715,.0105),
                 (s*.125,.393,.710,.007),(s*.125,.411,.699,.004),
                 (s*.122,.426,.682,.0002)],'machoire',
                lambda t:np.array([231,218,191])*(.55+.45*lisser(t*2.7)),n=12,sub=3)
        conduit([(s*.071,.399,.683,.012),(s*.086,.381,.689,.012),
                 (s*.100,.370,.683,.008),(s*.115,.369,.661,.0003)],'tete',
                lambda t:np.array([207,186,153])*(.63+.37*t),n=10,sub=3)
        for _ in range(29):
            z=alea.uniform(.702,.815)
            a=np.array([s*(.084-(z-.7)*.14),alea.uniform(.37,.413),z])
            b=a+[.022*s,alea.uniform(-.026,.002),alea.uniform(-.027,-.004)]
            teinte=alea.uniform(67,144)*np.array([1.,.86,.71])
            details.tris.append(tuple(details.pt(v,teinte,'tete',normale=(s*.94,-.21,.268))
                                      for v in (a,a+[0,.0013,0],b)))
    # Mâchoire inférieure, distincte pour pouvoir mâcher.
    grille=[]
    for z,y,rx,ry in spline([(.419,.411,.055,.05),(.521,.391,.108,.061),
                             (.596,.361,.094,.046),(.662,.351,.079,.038),
                             (.716,.348,.068,.033),(.772,.348,.05,.026),
                             (.803,.35,.033,.020),(.815,.35,.0004,.0004)],3):
        ligne=[]
        for a in np.arange(24)*2*pi/24:
            l=128+38*exp(-((z-.595)/.10)**2)-64*max(0,cos(a))
            ligne.append(robe.pt((rx*sin(a),y+ry*cos(a),z),(l,l*.915,l*.84),'machoire',
                                 ((.89-z)/1.63,.67+.153*acos(cos(a))/pi)))
        grille.append(ligne)
    robe.peau(grille,sens=-1)


def queue():
    q=[(0,.614,-.618,.023),(.007,.593,-.690,.017),(.016,.527,-.727,.013),
       (.012,.449,-.732,.011),(.009,.395,-.74,.013),(.017,.359,-.746,.019),(.028,.314,-.755,.0002)]
    conduit(q,lambda t:{'bassin':1-lisser(t*2.6),'queue':lisser(t*2.6)},
            lambda t:np.array([99,82,63])*(1-.53*t),n=12,sub=3)
    for _ in range(39):
        x=.015+alea.normal(0,.009)
        z=-.742+alea.normal(0,.007)
        conduit([(x,.383,z,.0018),(x+.005,.354,z-.006,.003),
                 (x+alea.uniform(.001,.032),alea.uniform(.293,.349),z-alea.uniform(0,.035),.0001)],
                'queue',(53,43,32),n=3,sub=1)


def construire():
    buste()
    for i in range(4): membre(i)
    robe.fin_pattes=len(robe.xyz)
    for s in (-1,1):
        oreille(s)
        regard(s)
    museau()
    queue()
    g=GLB(os)
    g.g['images']=[dict(name='SanglierSoies',mimeType='image/jpeg',bufferView=g.vue(fourrure()))]
    g.g['textures']=[dict(source=0)]
    g.g['materials']=[dict(name='MAT-Soies',doubleSided=False,pbrMetallicRoughness={
        'baseColorTexture':{'index':0},'metallicFactor':0.,'roughnessFactor':.91}),
        dict(name='MAT-Groin',doubleSided=True,pbrMetallicRoughness={'metallicFactor':0.,'roughnessFactor':.76})]
    g.g['meshes']=[dict(name='GEO-Sanglier',primitives=[robe.surface(g,0),details.surface(g,1)])]
    g.anim()
    g.ecrire(DOSSIER/'sanglier.glb')


if __name__=='__main__':
    construire()
