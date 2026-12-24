"""Sculptures paramétriques originales. Les pièces pivotent dans Godot.

Convention : Y haut, avant vers -Z. Les oiseaux sont décrits en fractions de
leur longueur bec-queue, les rongeurs en fractions de leur longueur sans queue.
L'export utilise NumPy et OpenCV. Aucun modèle importé, aucune texture externe.
"""
import json
import math
from pathlib import Path
import numpy as np
import cv2

root = Path(__file__).resolve().parents[2]/'jeu'
dst = root/'bosquet'
dst.mkdir(exist_ok=True)
rng = np.random.default_rng(411)

def unitaire(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-10)

def teinte(code):
    if isinstance(code,str):
        return np.array([int(code[i:i+2],16)/255 for i in [0,2,4]])
    return np.asarray(code)

class Piece:
    def __init__(self,point=(0.,0.,0.)):
        self.point = np.array(point,dtype=float)
        self.p, self.n, self.c, self.i, self.uv = [],[],[],[],[]

    def fuseau(self,chemin,rayons,couleur,n=10,grain=.045,plat=None):
        # Sections elliptiques le long de la courbe : une plume, une oreille,
        # un profil anatomique, une griffe. Tangentes lissées entre deux coupes.
        axe=np.array(chemin,float)
        v=unitaire(np.gradient(axe,axis=0))
        guide=plat if plat is not None else ([0,1,0] if abs(np.mean(v[:,1]))<.80 else [0,0,1])
        a=unitaire(np.cross(guide,v))
        b=unitaire(np.cross(v,a))
        t=np.arange(n)*math.tau/n
        x=np.cos(t)[None,:,None]
        y=np.sin(t)[None,:,None]
        r=np.maximum(np.array(rayons,float),.0002)
        if r.ndim==1: r=np.column_stack((r,r))
        deplacement=a[:,None,:]*x*r[:,None,:1]+b[:,None,:]*y*r[:,None,1:]
        p=axe[:,None,:]+deplacement
        normal=unitaire(np.cross(np.roll(p,-1,axis=1)-np.roll(p,1,axis=1),np.gradient(p,axis=0)))
        normal=np.where((normal*deplacement).sum(-1,keepdims=True)<0,-normal,normal)
        if callable(couleur): c=couleur(p,deplacement,normal)
        else: c=teinte(couleur)
        c=np.clip(c*(1+rng.normal(0,grain,(*p.shape[:2],1))),0,1)
        base=len(self.p)
        # Dérouler chaque profil sans coudre les deux côtés de la même UV.
        # La direction V suit le sens de pousse des poils et des plumes.
        longueur=np.r_[0,np.cumsum(np.linalg.norm(np.diff(axe,axis=0),axis=-1))]
        u=np.linspace(0,max(.08,min(2,r.max()*9.2)),n+1)
        uv=np.stack(np.meshgrid(u,longueur*1.76),axis=-1)
        if grain<.02: uv[:]=0.
        else: uv+=np.array([(base*.013137)%1,(base*.078091)%1])
        self.uv.extend(uv.reshape(-1,2))
        for arr,out in ((p,self.p),(normal,self.n),(c,self.c)):
            out.extend(np.concatenate([arr,arr[:,:1]],axis=1).reshape(-1,3))
        for j in range(len(axe)-1):
            for k in range(n):
                q=base+j*(n+1)+k
                s=q+1
                self.i.extend([q,q+n+1,s,s,q+n+1,s+n+1])

    def ovale(self,centre,rayons,couleur,n=12,m=8,grain=.04):
        x,y,z=centre
        rx,ry,rz=rayons
        a=np.linspace(0,np.pi,m+1)
        self.fuseau([(x,y,z-rz*math.cos(v)) for v in a],
                    [(rx*math.sin(v),ry*math.sin(v)) for v in a],couleur,n,grain)

    def plume(self,debut,fin,largeur,epais,couleur,courbe=0.,n=6):
        a=np.array(debut); b=np.array(fin)
        self.fuseau([a*(1-t)+b*t+[0,math.sin(t*math.pi)*courbe,0] for t in (0.,.26,.66,.92,1.)],
                    [(largeur*f,epais*f) for f in (.1,.86,1.,.75,.012)],couleur,n,.025)

    def exporter(self,flux,taille):
        depart=flux.tell()
        flux.write(((np.array(self.p)-self.point)*taille).astype('<f4').tobytes())
        flux.write(np.array(self.n,dtype='<f4').tobytes())
        # L'albédo est fourni en sRGB ; la conversion vers le linéaire a lieu
        # ici, avant l'export, pour le matériau standard de Godot.
        rgb=np.array(self.c)
        rgb=np.where(rgb<.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
        flux.write(np.column_stack([np.minimum(1.,rgb*1.52),np.ones(len(rgb))]).astype('<f4').tobytes())
        flux.write(np.array(self.uv,dtype='<f4').tobytes())
        flux.write(np.asarray(self.i,dtype='<i4').tobytes())
        return [depart,len(self.p),len(self.i),(self.point*taille).tolist()]

# Longueur, demi-envergure relative, manteau, plastron, rémiges, couvre-ailes,
# calotte, bec, pattes. Variation des profils selon l'espèce.
palette={
 'mesange':(.159,.813,'858346','e7c743','35465a','65778a','181f26','222327','5b5c5b'),
 'corneille':(.491,1.005,'3a3b43','2f2c30','24262b','373a44','262831','36343a','2e2a2d'),
 'pic':(.242,.853,'25252b','e9e3ce','1c1c23','292a31','202126','464448','5d5a5b'),
 'chouette':(.426,1.19,'76604d','d0b596','4a3831','927962','876957','ae9b69','8a7057'),
 'rapace':(.535,1.235,'593c2e','c5ad82','342921','6d4c32','776048','cfaa54','deb446')
}

def oiseau(nom):
    L,S,dos,ventre,plume,bras,crane,bec,patte=palette[nom]
    c=Piece()
    chouette=nom=='chouette'
    pic=nom=='pic'
    mes=nom=='mesange'
    noir=nom=='corneille'
    rap=nom=='rapace'
    ep=1.16 if chouette else 1. if not pic else .87
    hauteur=.236 if chouette else .203
    centre=np.array([0.,.345 if chouette else .3 if mes else .291,-.241 if chouette else -.243 if noir else -.259])
    tete=Piece(centre)
    queue=Piece((0,.169,.146))
    repli=Piece()
    parts=dict(corps=c,tete=tete,queue=queue,repli=repli)
    def robe(p,disp,normal):
        tang=normal[:,:,1]
        color=np.where((tang<-.055)[:,:,None],teinte(ventre),teinte(dos))
        if mes:
            bavette=(abs(p[:,:,0])<.034+.18*np.maximum(-p[:,:,2],0)) & (tang<-.22)
            color[bavette]=teinte('232128')
        if pic: color[(tang<-.25)&(p[:,:,2]>.065)]=teinte('bc3032')
        if rap or chouette:
            tache=(np.cos(240*p[:,:,0]+18*p[:,:,2])>.25)&(tang<0.)
            color[tache]*=.62
        return color
    profil=[(-.294,.245,.001,.001),(-.272,.24,.065,.078),(-.225,.227,.107,.116),(-.157,.217,.138,.139),
            (-.055,.199,.15,.142),(.037,.193,.137,.121),(.128,.187,.109,.089),(.218,.178,.065,.052),(.285,.171,.005,.006)]
    c.fuseau([(0,y+hauteur-.203,z) for z,y,x,h in profil],[(x*ep,h*ep) for z,y,x,h in profil],robe,22,.074)
    # Rectrices divergentes et superposées, queue cunéiforme du pic.
    for k in range(-4,5):
        e=k/4
        queue.plume((e*.035,.195,.107),(e*(.142 if rap else .086),.137-.018*abs(e),.521-abs(e)*(.082 if pic else .036)),
                    .034 if rap else .024,.008,teinte(plume)*(1+.065*(k%3)),.016)
    rad=.161 if chouette else .106 if mes else .099 if not pic else .094
    tete.ovale(centre,(rad*.99,rad*.97,rad*1.11),crane,20,13,.065)
    for signe in (-1,1):
        if mes or pic:
            tete.ovale(centre+[signe*rad*.72,-rad*.15,-rad*.16],(rad*.31,rad*.5,rad*.78),
                       'eae8d8',14,8,.032)
            if pic:
                tete.plume(centre+[signe*.082,-.015,-.077],centre+[signe*.072,-.07,.062],.015,.014,'16151a')
        if chouette:
            tete.ovale(centre+[signe*.069,.0,-.116],(.086,.119,.052),'5e473b',14,9)
            tete.ovale(centre+[signe*.068,.0,-.127],(.077,.106,.049),'c4a17e',14,9,.108)
        oeil=centre+np.array((signe*(.065 if chouette else rad*(.93 if mes or pic else .844)),.017 if chouette else .024,
                             -.172 if chouette else -.041))
        r=.034 if chouette else .013 if mes else .011
        tete.ovale(oeil,(r,r,r),'221914' if chouette else '121217',10,7,.01)
        tete.ovale(oeil+[signe*.55*r,.39*r,-.73*r],(r*.19,)*3,'d9e3e3',6,4,.02)
        # Tarses, doigts antérieurs, doigt postérieur et griffes.
        ox=.053*signe
        c.fuseau([(ox,.116,.0),(ox,.067,.042),(ox,.015,.013)], [.017,.011,.008],patte,7)
        for f in [-1,0,1,2]:
            arriere = f==2 or (pic and f==1)
            toe=(ox+(0 if f==2 else .037*f),.007,.085 if arriere else -.061+.015*abs(f))
            c.fuseau([(ox,.015,.013),toe,(toe[0],-.008,toe[2]+(.012 if arriere else -.012))],
                     [.009,.005,.0004],patte,5)
        # Couvertures superposées et rémiges serrées des ailes refermées.
        repli.fuseau([(signe*ep*x,y+hauteur-.203,z) for x,y,z in [(.08,.229,-.173),(.114,.23,-.097),(.125,.22,.022),
                    (.099,.195,.154),(.07,.17,.266),(.054,.16,.343)]],
                    [(.013,.01),(.043,.079),(.04,.101),(.029,.063),(.014,.028),(.002,.003)],bras,12,.082)
        for k in range(7):
            u=k/6
            repli.plume((signe*.151*ep,.167+.117*u+hauteur-.203,-.084),
                        (signe*(.072+.035*u)*ep,.125+.065*u+hauteur-.203,.37-.113*u),.023,.014,
                        teinte(plume if k<5 else bras)*(1+.06*(k%3)),.007)
        if mes or pic:
            for z in ([.006,.095,.16] if pic else [.033]):
                repli.ovale((signe*(.165-z*.17)*ep,.223-z*.27,z),(.009,.051,.021),'e9e8d7',8,6)
        # Les rémiges primaires sont individualisées jusqu'à leur extrémité.
        aile=Piece((signe*.083,.249,-.081))
        parts['droite' if signe>0 else 'gauche']=aile
        aile.fuseau([(signe*S*x,.249+y,z) for x,y,z in [(.03,.0,-.045),(.17,.032,-.039),(.38,.057,-.061),
                      (.56,.049,-.094),(.66,.029,-.089),(.77,.015,-.072),(.93,-.001,-.034)]],
                      [(.104,.045),(.165,.049),(.177,.037),(.144,.031),(.119,.022),(.071,.014),(.002,.001)],bras,12,.06)
        for k in range(15):
            u=k/14
            a=k/6
            x=.10+u*.53
            w=math.sin(min(u*1.23,1)*math.pi*.5)
            z=.245-.1*u-.30*max(0,(u-.53)/.47)**1.39
            tip=.19+.84*w**1.52
            if k>=11: tip-=(k-11)*.016
            if chouette: z+=.032
            aile.plume((signe*S*x,.28,-.018-.145*u),
                      (signe*S*tip,.208+.016*math.cos(a),z),(.055 if k<10 else .034)*S,.012,
                      teinte(plume)*(.96+.085*(k%3)),.045)
        for k in range(9):
            u=k/8
            aile.plume((signe*S*(.08+.54*u),.312,-.079-.061*u),
                        (signe*S*(.18+.64*u),.266,.175-.234*u),.058*S,.013,
                        ('e7e1d1' if pic and k<6 else teinte(bras)*(.98+.072*(k%3))),.012)
    if pic: tete.ovale(centre+[0,.045,.066],(.063,.036,.035),'c52628')
    if chouette or rap:
        tete.fuseau([centre+[0,-.026,-rad*.87],centre+[0,-.032,-rad*1.33],centre+[0,-.086,-rad*1.35]],
                    [(.037,.04),(.028,.028),(.001,.002)],bec,10,plat=[0,1,0])
    else:
        avant=.253 if noir or pic else .18
        tete.fuseau([centre+[0,-.002,-.071],centre+[0,-.005,-.123],centre+[0,-.017,-avant*.86],centre+[0,-.029,-avant]],
                    [(.048,.033),(.034,.024),(.017,.015),(.001,.001)],bec,10)
    return L,parts

def grimpeur(parts):
    """Pose propre à l'écureuil : bassin relevé, jarrets fléchis et doigts
    écartés sur une surface convexe. L'axe Y correspond à la normale du tronc."""
    # Ce détail supplémentaire ne doit modifier ni les cartes de matière ni les
    # séquences de variation du pelage des autres animaux.
    etat=rng.bit_generator.state
    dos=parts['corps']
    thorax=np.array(dos.p)
    z=thorax[:,2]
    thorax[:,1]+=.069+.050*np.exp(-((z+.205)/.20)**2)+.026*np.exp(-((z-.238)/.18)**2)
    thorax[:,0]*=1.-.15*np.exp(-((z-.058)/.155)**2)
    dos.p=list(thorax)
    # Plus de contraste le long de la colonne et sous le poitrail.
    dos.c=list(np.clip(np.array(dos.c)*(1.-.22*np.exp(-(thorax[:,0:1]/.078)**2)
                                      +.15*np.exp(-((thorax[:,1:2]-.236)/.082)**2)),0,1))
    tete=parts['tete']
    tete.p=list(np.array(tete.p)+[0.,.122,-.009])
    tete.point += [0.,.122,-.009]
    # Pommettes, vibrisses et collerette rejoignent la nuque quand elle pivote.
    for s in (-1,1):
        tete.ovale((s*.062,.306,-.348),(.071,.064,.108),'a85b32',11,7,.074)
        tete.ovale((s*.040,.285,-.412),(.045,.037,.081),'dbbf96',9,6,.067)
        for i in range(13):
            v=i/12
            x=.069+.063*math.sin(math.pi*v)
            y=.311+.09*v
            tete.fuseau([(s*x,y,-.329),(s*(x+.013),y-.006,-.262),
                         (s*(x+.009),y+.008,-.199-rng.uniform(.0,.04))],
                        [.011,.008,.0003],teinte('ba7445')*rng.uniform(.73,1.04),4)
    queue=parts['queue']
    queue.p=list(np.array(queue.p)+[0.,.086,0.])
    queue.point += [0.,.086,0.]
    for s in (-1,1):
        # Les mains ne sont pas au même niveau. Elles dépassent de part et
        # d'autre du poitrail, même quand on observe l'animal depuis le dos.
        for arriere in (False,True):
            avance= s*(.023 if arriere else -.032)
            z=(.229 if arriere else -.157)+avance
            os=Piece((s*.117,.278 if arriere else .301,z))
            parts[('pied' if arriere else 'main')+('d' if s>0 else 'g')]=os
            def pt(x,y,dz):
                return (s*x,y,z+dz)
            if arriere:
                # De la hanche au genou puis au jarret. Le talon est nettement
                # détaché du ventre et la cuisse accompagne l'extension du pied.
                os.fuseau([pt(.086,.346,.069),pt(.136,.314,.048),pt(.158,.255,-.005),
                           pt(.175,.203,-.048),pt(.174,.157,-.072),pt(.177,.14,-.066)],
                          [(.035,.05),(.086,.106),(.101,.123),(.091,.111),(.062,.066),(.033,.035)],
                          '914826',13,.092,plat=[1,0,0])
                os.fuseau([pt(.171,.173,-.067),pt(.192,.135,-.018),pt(.199,.103,.071),
                           pt(.209,.077,.115),pt(.216,.048,.124)],
                          [.065,.056,.046,.034,.023],'a45630',10,.067,plat=[1,0,0])
                os.fuseau([pt(.212,.062,.109),pt(.222,.043,.066),pt(.237,.034,-.012),
                           pt(.248,.027,-.079),pt(.256,.025,-.103)],
                          [(.028,.03),(.029,.025),(.032,.024),(.046,.022),(.028,.019)],
                          '914825',11,.061)
                base=.248
                depart=-.077
                nb=5
            else:
                # Omoplate, bras replié vers l'arrière et avant-bras plus clair.
                os.fuseau([pt(.082,.334,-.04),pt(.122,.307,-.021),pt(.151,.265,.022),
                           pt(.177,.23,.070),pt(.188,.197,.082),pt(.188,.181,.076)],
                          [.042,.066,.059,.046,.042,.032],'924525',12,.08,plat=[1,0,0])
                os.fuseau([pt(.184,.207,.077),pt(.196,.175,.057),pt(.211,.143,.018),
                           pt(.222,.109,-.026),pt(.229,.071,-.065),pt(.242,.047,-.089)],
                          [.038,.045,.042,.036,.027,.02],'bd6b3b',10,.074,plat=[1,0,0])
                os.fuseau([pt(.227,.085,-.061),pt(.237,.057,-.083),
                           pt(.243,.042,-.112),pt(.245,.035,-.14),pt(.249,.028,-.153)],
                          [(.022,.02),(.027,.02),(.04,.023),(.042,.02),(.027,.013)],'95512e',10,.058)
                base=.245
                depart=-.126
                nb=4
            # Phalanges en éventail et griffes recourbées vers le tronc.
            # La face externe des doigts rejoint l'écorce plus loin que le pouce.
            for k in range(nb):
                f=(k-(nb-1)*.5)/((nb-1)*.5)
                u=base+.041*f
                p=depart-.057+.016*abs(f)
                h=.007-.013*f
                os.fuseau([pt(base+.023*f,.038,depart+.014),pt(base+.029*f,.033,depart-.014),
                           pt(u-.006*f,h+.030,p+.026),pt(u,h+.025,p),pt(u,h+.013,p-.011)],
                          [.014,.015,.013,.011,.008],'794125',7,.05)
                os.fuseau([pt(u,h+.026,p+.008),pt(u+.002,h+.024,p-.008),
                           pt(u+.003,h+.016,p-.024),pt(u+.004,h-.001,p-.021),
                           pt(u+.005,h-.021,p-.018),pt(u+.004,h-.037,p-.013)],
                          [.009,.010,.008,.006,.003,.0004],'483024',7,.018,plat=[1,0,0])
    rng.bit_generator.state=etat

def rongeur(souris):
    L=.107 if souris else .263
    brun='746250' if souris else '934727'
    clair='b9977e' if souris else 'b9683e'
    peau='bb8a77' if souris else '512e21'
    ventre='d2c2a8' if souris else 'e6d3b1'
    c=Piece()
    tete=Piece((0,.238,-.277))
    queue=Piece((0,.19,.382))
    parts=dict(corps=c,tete=tete,queue=queue)
    def robe(p,d,n):
        base=np.where((n[:,:,1]<-.56)[:,:,None],teinte(ventre),teinte(brun))
        if not souris:
            base*=1.-.21*np.maximum(n[:,:,1:],0.)[:,:,:1]**2
            base+=np.array([.062,.043,.027])*np.sin(p[:,:,2:]*10.1)**2
        return base
    c.fuseau([(0,y,z) for y,z in [(.2,-.323),(.215,-.237),(.206,-.12),(.193,.01),(.198,.13),(.206,.241),(.206,.365),(.214,.432)]],
             [(.025,.02),(.12,.111),(.136,.134),(.159,.15),(.17,.17),(.178,.169),(.129,.128),(.011,.013)],robe,18,.105)
    tete.fuseau([(0,y,z) for y,z in [(.161,-.544),(.173,-.504),(.21,-.433),(.232,-.37),(.243,-.297),(.246,-.218),(.236,-.15)]],
                [(.011,.014),(.045,.044),(.097,.097),(.121,.122),(.132,.133),(.102,.097),(.01,.01)],robe,16,.077)
    tete.ovale((0,.171,-.536),(.031,.024,.021),'966865' if souris else '372426',10,6)
    for s in (-1,1):
        if souris:
            tete.ovale((s*.105,.328,-.27),(.089,.103,.034),brun,12,8)
            tete.ovale((s*.105,.331,-.278),(.074,.088,.031),'ba8e80',12,7)
        else:
            tete.fuseau([(s*.086,.289,-.286),(s*.099,.366,-.267),(s*.105,.422,-.241),(s*.116,.486,-.213)],
                        [(.045,.048),(.057,.039),(.032,.023),(.001,.001)],brun,10)
            tete.ovale((s*.103,.368,-.286),(.039,.042,.023),'66362b',8,5)
            for k in range(7):
                dx=.075+.009*k
                tete.fuseau([(s*dx,.39,-.248),(s*dx,.45,-.225),(s*(dx+.003),.482+.04*math.sin(k*.46),-.19)],
                            [.01,.005,.0002], '68301c',4)
        tete.ovale((s*.109,.264,-.395),(.017,.032,.029),'ad8059',10,7)
        tete.ovale((s*.115,.266,-.398),(.022,.026,.026),'171413',10,7,.01)
        tete.ovale((s*.13,.277,-.406),(.005,.005,.005),'ebebe1',6,4)
        for k in range(3):
            tete.fuseau([(s*.031,.157,-.497),(s*.103,.164,-.514+k*.02),(s*.199,.15+.019*k,-.546+k*.041)],
                        [.002,.0014,.0002], 'a59075',4)
        for arriere in (False,True):
            z=.231 if arriere else -.151
            x=.121*s
            patte=Piece((x,.2,z))
            parts[('pied' if arriere else 'main')+('d' if s>0 else 'g')]=patte
            if arriere: patte.ovale((x,.151,z),(.093,.131,.128),brun,12,8,.10)
            patte.fuseau([(x,.21,z),(x*1.13,.124,z+.05),(x*1.23,.037,z-.013),(x*1.23,.022,z-.117)],
                         [.063,.049,.025,.009],clair,8)
            for k in range(-1,2):
                patte.fuseau([(x*1.23,.026,z-.069),(x*1.23+k*.017,.013,z-.131),(x*1.23+k*.019,.006,z-.154+abs(k)*.017)],
                             [.013,.008,.001],peau,5)
    if souris:
        queue.fuseau([(0,.185,.367),(.03,.095,.482),(.077,.046,.638),(.12,.021,.78),(.074,.018,.914),
                       (-.013,.018,1.056),(-.075,.012,1.213),(-.041,.012,1.32)],
                      [.024,.022,.019,.016,.014,.012,.007,.001],'ac7765',8)
    else:
        ligne=np.array([(0,.182,.284),(0,.176,.47),(0,.22,.637),(0,.33,.787),(0,.459,.872),
                        (0,.596,.905),(0,.698,.855),(0,.749,.733),(0,.73,.604),(0,.685,.507)])
        rayon=np.array([.049,.079,.107,.128,.139,.149,.136,.112,.080,.003])
        queue.fuseau(ligne,rayon,brun,16,.132,plat=[1,0,0])
        for k in range(420):
            j=rng.integers(1,len(ligne)-2)
            a=rng.uniform(0,math.tau)
            tangent=unitaire(ligne[j+1]-ligne[j-1])
            normal=np.array([math.cos(a),0,0])+np.cross([1,0,0],tangent)*math.sin(a)
            debut=ligne[j]+normal*rayon[j]*.64
            fin=ligne[j]+normal*rayon[j]*rng.uniform(.97,1.14)+tangent*rng.uniform(.065,.141)
            queue.fuseau([debut,(debut+fin)*.5,fin],[.012,.007,.0003],
                          teinte(clair if rng.random()<.23 else brun)*rng.uniform(.65,1.18),4)
        grimpeur(parts)
    return L,parts

def perchoirs():
    # Les branches du niveau proche alternent des rubans de 3 sommets de large
    # et des rideaux verticaux de 2. La composante verte recommence à 0 au pied.
    arbres=json.loads((root/'arbres'/'arbres.json').read_text())
    resultat=[]
    for nom in json.loads((root/'carte'/'carte.json').read_text())['especes']:
        tronc,feuilles=arbres[nom][0]
        f=np.fromfile(root/'arbres'/feuilles['f'],dtype='<f4')
        n=feuilles['nv']
        p=f[:3*n].reshape(-1,3); c=f[8*n:12*n].reshape(-1,4)
        ia=np.flatnonzero((c[:,1]==0)&(np.roll(c[:,1],1)!=0))
        perches=[]
        for start,end in zip(ia,[*ia[1:],n]):
            if c[start+2,1]!=0 or (end-start)%3: continue
            axe=p[start+1:end:3]
            i=max(1,round((len(axe)-1)*.76))
            pt=axe[i]*.64+axe[min(len(axe)-1,i+1)]*.36
            if .86<pt[1]<7.8 and .35<np.linalg.norm(pt[[0,2]])<3.:
                perches.append(pt.round(5).tolist())
        largeur=11 if nom in ('bouleau','chandelle') else 13
        fut=np.fromfile(root/'arbres'/tronc['f'],dtype='<f4')[:tronc['nv']*3].reshape(-1,largeur,3)[:,:-1]
        centre=fut.mean(axis=1)
        rayons=np.linalg.norm(fut-centre[:,None,:],axis=2)
        resultat.append(dict(perches=perches,fut=np.column_stack((centre,rayons.mean(axis=1))).round(6).tolist(),
                             rayons=rayons.round(6).tolist()))
        print(nom,len(perches),'perchoirs')
    return resultat

def rameau():
    # Armature des perchoirs. Elle reste visible de profil, même si les
    # aiguilles en transparence sont vues par la tranche ou très près du joueur.
    r=Piece()
    tronc=[]
    for k in range(15):
        t=k/12
        tronc.append(np.array([.018*math.sin(9*t)+rng.normal(0,.005),-.036*math.sin(4*t)+rng.normal(0,.008),-t]))
    tronc[11:14]=[np.array([0.,.002,-11/12]),np.array([0.,0.,-1.]),np.array([-.004,.0,-13/12])]
    r.fuseau(tronc,[.022,.019,.018,.02,.018,.015,.013,.012,.014,.011,.010,.009,.009,.007,.0005],
             '583e2f',9,.19)
    for k in (1,3,4,6,7,9,10,13):
        a=tronc[k]
        x=rng.choice([-1,1])*rng.uniform(.058,.21)
        y=rng.uniform(-.128,.14)
        z=-rng.uniform(.12,.29)
        b=a+[x*.48,y*.34,z*.27]
        c=a+[x*.80,y*.61,z*.62]
        d=a+[x,y,z]
        r.fuseau([a,b,c,d],[.0075,.005,.0028,.0006],'654631',6,.15)
        for i in range(3):
            debut=b+(c-b)*rng.random()
            fin=debut+[x*rng.uniform(-.25,.68),rng.uniform(-.058,.061),-.074]
            r.fuseau([debut,fin],[.0024,.0002],'65402a',5,.13)
        if rng.random()<.57:
            for i in range(65):
                u=rng.random()
                depart=c*u+b*(1-u)
                fin=depart+[rng.uniform(-.044,.045),rng.uniform(-.039,.021),rng.uniform(-.067,-.024)]
                r.fuseau([depart,fin],[.0017,.0002],teinte('384728')*rng.uniform(.68,1.45),3)
    for k in [3,4,5,8,9]:
        r.fuseau([tronc[k]+[0,.011,0],(tronc[k]+tronc[k+1])*.5+[0,.014,0],tronc[k+1]+[0,.012,0]],
                 [(0.,0.),(.016,.01),(.008,.003)],'c3cdd5',7,.06)
    return r

def textures():
    # Cartes de détail répétables, construites à la résolution finale. Les
    # mèches et les barbes sont guidées par les UV de chaque section, et non
    # projetées en coordonnées du monde sur les pièces animées.
    n=512
    y,x=np.mgrid[:n,:n].astype(np.float32)
    phase=2*math.pi/n
    for nom in ['duvet','pelage','bois']:
        bruit=rng.standard_normal((n,n)).astype(np.float32)
        def lisser(sx,sy):
            pad=int(max(sx,sy)*3+1)
            b=cv2.GaussianBlur(np.pad(bruit,pad,mode='wrap'),(0,0),sx,sigmaY=sy)
            b=b[pad:pad+n,pad:pad+n]
            return b/np.std(b)
        sens=x+4.*np.sin(y*phase*3.+x*.032)+1.4*np.sin(y*phase*6.-x*.019)
        if nom=='pelage':
            detail=16.*lisser(.41,5.)+12.*lisser(1.63,13.)+8.*lisser(4.,22.)+5.*bruit
            sens+=7.*np.sin(y*phase*2.+np.sin(x*phase*3.))
        elif nom=='duvet':
            detail=10.*lisser(.51,4.)+8.*lisser(2.,11.)+5.*bruit
            # Couvertures imbriquées à bord clair, rachis plus sombre.
            for j in range(8):
                for i in range(16):
                    a=i*32+(j%2)*16
                    u=((x-a+256)%512)-256
                    v=((y-j*64+256)%512)-256
                    bout=v+u*u*.072
                    masque=(abs(u)<16)&(bout<1)&(bout>-60)
                    detail[masque]+=np.clip((10*np.cos(u*math.pi/16)+17*np.exp(-bout**2*.13)
                        -23*np.exp(-u*u*.5)+7*np.cos((v-abs(u)*.6)*2.1))[masque],-20,25)
        else:
            detail=14.*lisser(.55,4.)+16.*lisser(2.,12.)+10.*lisser(6.,31.)+8.*bruit
        valeur=cv2.remap(detail,sens,y,cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
        ton=np.clip(207+valeur,86,255).astype('uint8')
        ton[0,0]=212
        (dst/(nom+'.bin')).write_bytes(ton.tobytes())

if __name__=='__main__':
    description={}
    with (dst/'anatomie.bin').open('wb') as flux:
        for nom in [*palette,'ecureuil','souris']:
            L,pieces=oiseau(nom) if nom in palette else rongeur(nom=='souris')
            description[nom]={k:v.exporter(flux,L) for k,v in pieces.items()}
            print(nom, sum(len(v.i) for v in pieces.values())//3, 'triangles toutes poses comprises')
        for i in range(3): description[f'rameau{i}']={'corps':rameau().exporter(flux,1.)}
    (dst/'anatomie.json').write_text(json.dumps(description,separators=(',',':')))
    (dst/'perchoirs.json').write_text(json.dumps(perchoirs(),separators=(',',':')))
    textures()
