"""Costumes des six habitants du camp. Depuis la racine : python -B work/secte/patrons.py
Les coordonnées sont en mètres dans les repères head et spine_03 du trappeur.
La coupe est faite hors jeu. Trois patrons par personne, sans matériau externe.
"""
from pathlib import Path
import zlib, struct
from collections import defaultdict
import numpy as np
from numpy import pi, cos, sin, exp

DEST = Path(__file__).resolve().parents[2] / "jeu/modeles"
LAINE, BOIS, CUIR, FIBRE, FER = range(5)
TETE, DOS, SAC = range(3)
TISSUS = [(57,66,56),(115,77,52),(74,70,78),(49,66,75),(106,40,36),(112,104,89)]
DOUBLURES = [(133,95,61),(77,63,51),(119,68,49),(94,76,53),(54,53,58),(67,75,71)]
PELAGES = [(107,96,79),(69,58,50),(88,82,66),(102,89,75),(146,134,115),(111,95,76)]
BOISERIES = [(145,119,91),(85,58,43),(143,126,104),(69,60,55),(188,165,128),(121,83,56)]
FIL=[170,139,92]
PEAU=[80,51,37]
BOUCLE=[150,128,86]

def vec(*v):
    return np.stack(np.broadcast_arrays(*v),axis=-1)

def unit(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-9)

def grad(x,a,b):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def color(c,k=1.):
    return np.array(c)*np.asarray(k)[...,None]

def melange(a,b,k):
    return a+(np.array(b)-a)*np.asarray(k)[...,None]

def grille(h,w):
    return np.meshgrid(np.linspace(0,1,h),np.linspace(0,1,w),indexing='ij')

class Coupe:
    def __init__(self,i,lod):
        self.i=i
        self.l=lod
        self.rng=np.random.default_rng(8149+i)
        self.s=defaultdict(list)
        self.g=TETE
        self.teinte=np.array(TISSUS[i])
        self.doublure=np.array(DOUBLURES[i])
        self.fourrure=np.array(PELAGES[i])
        self.main=[1,-1,1,-1,1,-1][i]

    def panneau(self,m,p,c,uv=None,orientation=None):
        h,w=p.shape[:2]
        ids=np.arange(w*h).reshape((h,w))[:-1,:-1].ravel()
        f=np.vstack([vec(ids,ids+1,ids+w),vec(ids+1,ids+w+1,ids+w)])
        if uv is None:
            v,u=grille(h,w)
            uv=vec(u,v)
        if orientation is not None:
            # Les normales sont évaluées sur chaque morceau avant assemblage.
            if (np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0))*orientation).sum()<0:f=f[:,::-1]
        self.piece(m,p,f,c,uv)

    def piece(self,m,p,f,c,uv):
        co=np.broadcast_to(c,p.shape).reshape(-1,3)
        p=p.reshape(-1,3)
        f=f.reshape(-1,3)
        uv=uv.reshape(-1,2)
        self.s[self.g,m].append((p,f,co,uv))

    def lacet(self,m,points,r,c,n=5):
        points=np.array(points)
        v=unit(np.gradient(points,axis=0))
        ref=np.eye(3)[np.argmin(np.max(abs(v),axis=0))]
        a=unit(np.cross(v,ref))
        b=np.cross(v,a)
        t,u=grille(len(points),n+1)
        d=a[:,None]*cos(u[...,None]*2*pi)+b[:,None]*sin(u[...,None]*2*pi)
        p=points[:,None]+d*np.broadcast_to(r,(len(points),))[:,None,None]
        self.panneau(m,p,c,vec(u*.09,t*.43),d)

    def masque(self):
        # Chaque moitié part de l'orbite et rejoint le contour. Aucune face
        # peinte en noir sur les yeux : le regard reste celui du modèle animé.
        i=self.i
        teint=BOISERIES[i]
        large=[.094,.099,.09,.092,.096,.088][i]
        long=[.036,.011,.078,.052,.025,.007][i]
        bas=[.033,.013,-.012,.021,-.015,.057][i]
        haut=[.171,.168,.157,.174,.173,.153][i]
        pente=[.087,-.098,.041,.108,.022,-.033][i]
        for signe in (-1,1):
            n=(26,12,5)[self.l]
            # Bord extérieur défini sur les quatre côtés du demi-patron,
            # avec les mêmes sommets de part et d'autre du nez.
            line=np.arange(n)/n
            X=np.r_[line,np.ones(n),1-line,np.zeros(n),0.]
            Y=np.r_[np.zeros(n),line,np.ones(n),1-line,0.]
            x=X*large
            y=bas+(haut-bas)*Y
            t=np.linspace(0,1,(20,8,4)[self.l])[:,None]
            a=np.arctan2((y-.101)*1.53,x-.0315)
            oeil=[.021,.022,.020,.021,.021,.023][i]
            rx=.0315+oeil*cos(a)
            ry=(.103 if i in (2,3,5) else .101)+(.0092 if i!=4 else .0094)*sin(a)*(.92+.08*sin(a)**2)+pente*(rx-.0315)
            # Cornes de chouette, pommettes ou front de bouquetin, chaque
            # variante garde une asymétrie issue de la taille au couteau.
            y+=np.array([.037,.007,.006,.02,.025,.001])[i]*X**3*Y**4
            y+=([.017,.026,.067,.025,.036,.008][i]*X**1.5-.008*sin(X*pi))*(1-Y)**4
            y+=.009*cos(3*pi*X+i)*Y**5+.004*signe*X*sin(10*Y+i)
            x*=1.-.52*(1-Y)**3-.13*Y**4+.032*sin(8*Y+i)
            x=rx+(x-rx)*t
            y=ry+(y-ry)*t
            u=x/large
            amid=exp(-((y-.076)/.047)**2)
            ridge=np.maximum(0.,1-x/(.023+.008*amid))**1.35
            z=.124-.055*u*u-.015*u**5+.0044*sin(u*7+i)
            z+=ridge*(.015+long*exp(-((y-bas-.017)/.056)**2)+.012*amid)
            z+=.009*exp(-((y-.124-x*pente)/.01)**2)-.012*exp(-((y-.102)/.012)**2-((x-.032)/.019)**2)
            z+=.0013*cos(x*407+y*37+signe*i)+.00085*sin(x*784-y*20)
            # Plan des joues légèrement biseauté et ébréché, creux des yeux patinés.
            z-=.009*(1-grad(t,0,.135))+.004*grad(t,.963,1.)
            # Le bord du bois passe devant les sourcils des quatre morphologies.
            # L'orbite reste creuse, y compris au niveau de la paupière haute.
            z+=.009*exp(-((y-.102)/.026)**2-((x-.034)/.035)**4)
            z+=.005*exp(-((y-.054)/.052)**2-((x-.05)/.024)**2)
            brulure=.29+.71*grad(t,.01,.36)
            stries=.93+.079*cos(x*406+y*37+signe*i)+.037*sin(x*765-y*20)+.038*sin(y*190+x*250)
            c=color(teint,brulure*stries*(.84+.16*grad(y,.038,.102)))
            peinture=grad(cos(128*x+18*y+i),.63,.88)*grad(t,.16,.25)*grad(.1-y,.004,.03)
            c=melange(c,[72,38,25] if i!=3 else [202,179,133],peinture*.80)
            c=melange(c,[61,43,32],.65*grad(np.abs(x-.036),.023,.008)*(1-grad(t,.1,.33)))
            c=melange(c,[224,191,131],.41*grad(t,.9,.98))
            p=vec(signe*x,y,z)
            self.panneau(BOIS,p,c,vec(y*3.23,(x+.003*sin(y*30))*3.13),[0,0,1])
            for k,depth in [(0,.012),(-1,.008)]:
                q=p[k]
                # L'ouverture s'évase dans le bois. Un bord droit masquerait
                # tout le regard dès que le spectateur s'écarte de face.
                fond=q-[0,0,depth]
                if k==0:
                    fond[:,0]=(q[:,0]-signe*.0315)*1.12+signe*.0315
                    fond[:,1]=(q[:,1]-.101)*1.15+.101
                self.panneau(BOIS,np.stack((q,fond)),color(c[k],.49),orientation=[0,1,0])
            if self.l<2:
                # Clous de cuivre et brides au-dessus des tempes.
                for hauteur in [.38,.68]:
                    pt=p[-1,n+int(n*hauteur)]
                    self.lacet(FER,[pt,pt+[signe*.003,0,.003],pt+[signe*.004,0,.004]],np.array([.0035,.0031,.0013]),BOUCLE,7)
                    self.lacet(CUIR,[pt,pt+[signe*.012,-.003,-.014],[signe*.104,.097,-.037]],.0048,PEAU)
            if i in (0,3,4) and self.l<2:
                pt=p[-1,2*n+n//5]
                u=np.linspace(0,1,11)
                h=[.048,0,0,.062,.098,0][i]
                q=pt+vec(signe*(.012*u+.015*sin(pi*u)),h*u,.039*sin(3*u)-.013*u**2)
                self.lacet(BOIS,q,.011*(1.-u**1.6)+.0006,color(teint,.84),9)


    def poils(self,q,nombre,hauteur,largeur,teinte,dos=False):
        if self.l==2:return
        rng=self.rng
        n=nombre if self.l==0 else nombre//6
        idx=rng.integers(len(q)-1,size=n)
        root=q[idx]+(q[idx+1]-q[idx])*rng.random((n,1))
        rad=unit(root*[1,0,1])
        if not dos: rad=unit(root*[1,0,0]+[0,.01,.063])
        root=root+rad*rng.uniform(-.005,.009,(n,1))
        tang=unit(np.cross(rad,[0,1,0]))
        h=hauteur*rng.uniform(.39,1.19,(n,1))
        w=largeur*rng.uniform(.28,1.23,(n,1))
        tip=root+h*(rad*rng.uniform(.16,.68,(n,1))+tang*rng.normal(.0,.19,(n,1))+[0,-1.,0])
        mid=.57*root+.43*tip+rad*h*.16
        p=np.stack([root-tang*w,root+tang*w,mid-tang*w*.74,mid+tang*w*.74,tip],axis=1)
        f=np.array([[0,1,2],[1,3,2],[2,3,4]])+np.arange(n)[:,None,None]*5
        col=color(teinte,rng.uniform(.60,1.36,(n,1))*np.array([.52,.52,.79,.79,1.02])[None,:])
        uv=np.broadcast_to([[0.,0.],[.05,0.],[0.,.1],[.05,.1],[.035,.13]],(n,5,2))
        self.piece(FIBRE,p,f,col,uv)

    def capuche(self):
        i=self.i
        h,u=grille((31,16,8)[self.l],(76,38,20)[self.l])
        # Une seule pièce, ouverte devant de la nuque au sommet. Le revers
        # en relief épouse le front et redescend jusqu'à la clavicule.
        y=-.111+h*.385
        trou=.686*grad(h,.133,.398)*(1.-grad(h,.675,.83))
        a=trou+u*(2*pi-2*trou)
        # Calotte elliptique, sans pointe ni contraction du tissage au sommet.
        sommet=np.clip((h-.765)/.235,0.,1.)
        r=np.sqrt(np.maximum(0.,1.-sommet**2))
        calme=1.-grad(h,.78,.997)
        lateral=[.119,.126,.118,.123,.123,.116][i]
        pli=.005*sin(a*7+h*4+i)+.003*cos(a*13-h*6)+.008*sin(a*3+9*h)
        x=sin(a)*r*(lateral+.046*(1-h)**3+pli*calme)-.017*sin(1.7*i)*grad(h,.6,1.)
        z=cos(a)*r*(.155+.011*h+pli*calme+.015*cos(a)**6*calme)-.013-.024*grad(h,.74,1.)
        y+=(.013*sin(3*a+1.5*i)*(1-h)-.037*(1-cos(a))*h**4*(1-h)+.007*cos(a*2)*h**2)*calme
        y-=.018*h**4
        y-=.018*grad(h,.84,1.)*float(i in (1,3,5))
        q=vec(x,y,z)
        teinte=color(self.teinte,.92+(.089*sin(a*7+h*4+i)+.062*cos(13*a-h*6))*calme)
        teinte=melange(teinte,[167,170,165],grad(h,.785,.99)*(.21+.094*sin(a*27)*calme))
        # Une couture réunit les coordonnées du bonnet et celles des pans.
        bord=int(np.searchsorted(h[:,0],.85))
        self.panneau(LAINE,q[:bord+1],teinte[:bord+1],vec(u*2.43,h*1.35)[:bord+1],vec(x,(h-.66)*.21,z)[:bord+1])
        self.panneau(LAINE,q[bord:],teinte[bord:],vec(x*3.1,z*3.1)[bord:],[0,1,0])

        for cote in (0,-1):
            ligne=q[:,cote]
            ligne=ligne[(ligne[:,1]>-.046)&(ligne[:,1]<.218)]
            self.lacet(LAINE,ligne,.012,self.doublure,8)
            if self.i in (0,1,3,4):
                self.poils(ligne,360,.023,.0025,self.fourrure)
        # Extrémité repliée de l'écharpe, sur la partie inférieure de la cagoule.
        h,u=grille((17,9,5)[self.l],(64,29,18)[self.l])
        a=u*2*pi
        y=-.133+.108*h+.014*cos(2*a+i)+.013*sin(3*a+i+h*1.8)
        r=.171+.023*cos(.6+h*2.1)+.006*sin(h*17.+a*2.)+.006*cos(a*6-h*7.)
        p=vec(sin(a)*r,y,cos(a)*(r+.023)+.006)
        self.panneau(LAINE,p,color(self.doublure,.72+.17*sin(h*21+a*2)),vec(a*.33,h*.41),p*[1,0,1])
        if i in (2,3,4):
            # Un cache-cou montant passe sous le bas du masque. Il occulte
            # la découpe des joues quand le pisteur baisse la tête.
            h,u=grille(15 if self.l<2 else 6,60 if self.l<2 else 22)
            a=u*2*pi
            ondulation=.003*cos(17*h+4*a+i)+.0016*sin(a*8+9*h)
            r=.102+ondulation+.008*(1.-h)
            y=-.083+h*(.128+.004*sin(a*4+i)+.016*sin(a)**2)
            p=vec(r*sin(a),y,cos(a)*(r+.006)-.004)
            self.panneau(LAINE,p,color(self.teinte,.48+.081*cos(17*h+4*a+i)),vec(a*.28,h*.5),p*[1,0,1])
        # Une coiffe sous la laine couvre les tempes entre le masque et le revers.
        h,u=grille(11 if self.l<2 else 4,48 if self.l<2 else 19)
        a=u*2*pi
        rayon=(1-grad(h,.32,1.)**1.5)**.5
        p=vec(.089*rayon*sin(a),.143+h*.081+.004*sin(a*3+i),.107*rayon*cos(a)-.005)
        self.panneau(LAINE,p,color(self.doublure,.48+.079*sin(a*26)),vec(a*.45,h*.52),p*[1,0,1])


    def cape(self):
        i=self.i
        self.g=DOS
        h,u=grille((43,22,10)[self.l],(111,51,25)[self.l])
        coupes=[.605,.515,.68,.452,.71,.466]
        cote=self.main
        # La cape s'écarte devant les jambes. Le plastron croise le buste.
        def drape(h,u,ouverture=True,debord=0.):
            a=u*2*pi
            if ouverture:
                fente=grad(h,.47,1.)*(.26 if i not in (2,4) else .18)
                a=fente+u*(2*pi-fente*2)
            k=cos(a)
            cible=coupes[i]*(1.-.162*k-.142*cote*sin(a))+.057*cos(3*a+i)+.026*sin(7*a+h)
            y=.197-(cible+.197)*h
            y+=.022*sin(a*2+h*6+i)+.018*cos(5*a+i)*h**2+.007*cos(19*a+.2)*h**5
            w=np.interp(y,[-1.,-.51,-.26,-.1,.063,.118,.169,.207],[.34,.31,.272,.267,.308,.283,.227,.157])
            d=np.interp(y,[-1.,-.57,-.25,-.12,.071,.168,.21],[.34,.283,.222,.21,.206,.158,.146])
            plis=.012*sin(10*a+h*2+i)+.007*cos(16*a-h*4.)+.0038*sin(25*a+h*5+i)+.004*sin(39*a+h*4)
            plis+=.008*sin(a*4.-h*9+i)+.005*cos(6*a+h*14)
            plis*=.6+.5*h
            x=sin(a)*(w+plis+debord)
            z=k*(d+plis+debord)-.058*np.clip(h,0,1)**1.6+.004
            return vec(x,y,z)
        p=drape(h,u)
        a=u*2*pi
        co=color(self.teinte,1.+.117*sin(a*10+h*2+i)+.071*cos(a*16-h*4))
        co=melange(co,[67,52,36],grad(h+.055*cos(a*9)+.023*sin(a*37),.76,.99)*.73)
        co=melange(co,[179,182,179],(1-grad(h+.034*cos(a*21)+.014*sin(a*41),.07,.23))*.375)
        co=melange(co,self.doublure,grad(h,.93,.97))
        self.panneau(LAINE,p,co,vec(u*4.8,h*2.12),p*[1,0,1])
        # Les points et les empiècements suivent exactement le patron de la toile.
        if self.l<2:
            self.lacet(CUIR,p[-1],.0055,PEAU)
            for k in (0,-1):self.lacet(CUIR,p[:,k],.006,PEAU)
            for j,(start,off) in enumerate([(.53,.104),(.34,.847),(.73,.392)]):
                v,t=grille(9,11)
                h0=start+.173*v+.022*t
                u0=off+.069*t-.007*v
                ch=drape(h0,u0,True,.008)
                self.panneau(LAINE,ch,color(self.doublure,.82+.06*sin(22*t)),vec(v*.55,t*.43),ch*[1,0,1])
                if self.l==0:
                    for side in [0,-1]:
                        for col in range(0,11,2):
                            startp=ch[side,col]
                            offset=unit(startp*[1,0,1])*.003
                            self.lacet(FIBRE,[startp+offset+[.001,-.006,.0],startp+offset+[-.002,.007,0]],.0013,FIL,4)
        # Un second empiècement de peau tanné sur les épaules garde sa forme
        # même quand le bassin est incliné. Bords garnis de mèches séparées.
        h,u=grille((15,9,5)[self.l],(92,51,23)[self.l])
        a=u*2*pi
        hauteur=h*(.314+.058*cos(a*2+i)+.058*sin(4*a+i))-.02
        pp=drape(hauteur,u,False,.018)
        pp[:,:,1]+=.041+.055*sin(a)**2*(1.-h*.56)
        pp[:,:,0]*=1.+.144*sin(a)**2*grad(h,.0,.35)
        pp[:,:,1]-=.047*(1-grad(h,.0,.29))
        pp[:,:,2]*=1.-.23*(1-grad(h,.0,.32))
        self.panneau(CUIR,pp,melange(color(self.doublure,.65+.12*cos(12*a+2*h)),[180,181,173],.22*(1-grad(h+.09*sin(a*27),.21,.56))),vec(u*3.1,h*.61),pp*[1,0,1])
        # Retour du col sous la nuque. Sans lui, un regard de côté laisse
        # voir le vide entre les deux vêtements de la première couche.
        col=pp[0].copy()
        retour=col*[.37,1.,.51]+[0,-.024,0]
        self.panneau(LAINE,np.stack((col,retour)),color(self.teinte,.48),orientation=[0,1,0])
        self.lacet(LAINE,col,.009,color(self.fourrure,.58),7)
        self.poils(col,520,.042,.004,self.fourrure,True)
        self.lacet(LAINE,pp[-1],.021,color(self.fourrure,.73),7)
        self.poils(pp[-1],2380,.083 if i in [3,4] else .067,.0052,self.fourrure,True)
        if self.l==2:return
        # Sangle de cuir en biais et petits fermoirs en bois de cerf.
        h,u=grille(36,7)
        aa=cote*(.108-.204*h)+.028*(u-.5)
        brace=drape(.054+.614*h,aa,False,.038+.002*cos(u*pi*2))
        self.panneau(CUIR,brace,color(PEAU,.93+.32*cos(u*pi*2)),vec(h*1.8,u*.164),brace*[1,0,1])
        for k in [0,-1]:self.lacet(CUIR,brace[:,k],.0023,[127,83,50],4)
        for k in [10,23]:
            centre=brace[k,3]
            v=unit(brace[k,-1]-brace[k,0])
            w=unit(brace[k+1,3]-brace[k-1,3])
            p=centre+unit(centre*[1,0,1])*.005
            self.lacet(FER,[p+.027*v+.018*w,p-.027*v+.018*w,p-.027*v-.018*w,p+.027*v-.018*w,p+.027*v+.018*w],.0035,BOUCLE,7)
        for j in range(3):
            pos=drape(np.asarray(.109+j*.097),np.asarray(.003),False,.042)
            self.lacet(CUIR,[pos+[-.059,.002,-.006],pos+[0,-.013,.003],pos+[.059,.002,-.006]],.0049,PEAU)
            self.lacet(BOIS,[pos+[-.021,.005,.006],pos+[0,-.008,.01],pos+[.022,-.007,.002]],[.007,.009,.005],[178,146,101],7)

    def gibeciere(self):
        if self.i!=1:return
        self.g=SAC
        h,u=grille((25,14,7)[self.l],(55,28,12)[self.l])
        a=u*2*pi
        r=np.interp(h,[0,.06,.24,.63,.89,1],[.02,.105,.147,.122,.043,.081])
        r+=.009*sin(a*9+5*h)+.004*cos(a*13+h)
        p=vec(sin(a)*r,-.331+h*.355+.008*cos(a*8),cos(a)*r*.85)
        co=melange(color([149,128,91],.89+.098*sin(a*9+5*h)),[74,31,24],(1-grad(h+.096*sin(a*3)+.043*sin(14*a),.0,.38))*.9)
        self.panneau(LAINE,p,co,vec(u*2,h*1.25),p*[1,0,1])
        for y in [-.05,-.042,-.035]:
            a=np.linspace(0,2*pi,26)
            self.lacet(CUIR,vec(sin(a)*.06,y+.003*sin(4*a),cos(a)*.054),.004,PEAU)
        for s in (-1,1):
            self.lacet(BOIS,[[s*.012,-.094,0],[s*.028,.012,0],[s*.08,.084,.013],[s*.087,.099,.013]],[.018,.011,.014,.021],[190,165,136],8)

    def sauver(self):
        buf=bytearray(struct.pack('<I',len(self.s)))
        tri=0
        for (g,m),pieces in self.s.items():
            npts=0
            points=[];faces=[];teintes=[];coords=[]
            for p,f,c,uv in pieces:
                points.append(p);faces.append(f+npts);teintes.append(c);coords.append(uv)
                npts+=len(p)
            p=np.concatenate(points)
            f=np.concatenate(faces)
            uv=np.concatenate(coords)
            co=np.concatenate(teintes)
            tri+=len(f)
            a,b,c=p[f].transpose(1,0,2)
            s=np.cross(b-a,c-a)
            norm=np.zeros_like(p)
            for j in range(3):np.add.at(norm,f[:,j],s)
            norm=unit(norm)
            norm[np.linalg.norm(norm,axis=1)<.01]=[0,0,1]
            # Les fibres sont éclairées comme la surface dont elles sortent.
            if m==FIBRE:
                norm=unit(p*[1,0,1]+[0,.018,.02])
            assert np.isfinite(p).all() and np.isfinite(norm).all() and np.isfinite(uv).all()
            buf.extend(struct.pack('<IIII',g,m,len(p),len(f)*3))
            for arr in [p,norm,uv]:buf.extend(np.asarray(arr,'<f4').tobytes())
            linear=np.clip(co/255.,0.,1.)**2.2
            buf.extend(np.asarray(np.c_[linear,np.ones(len(p))],'<f4').tobytes())
            buf.extend(np.asarray(f[:,::-1],'<i4').tobytes())
        target=DEST/f'habit_{self.i}_{self.l}.bin'
        target.write_bytes(struct.pack('<I',len(buf))+zlib.compress(buf,6))
        print(target.name,tri,'triangles',len(buf),'octets bruts')

if __name__=='__main__':
    for i in range(6):
        for l in range(3):
            patron=Coupe(i,l)
            patron.masque()
            patron.capuche()
            patron.cape()
            patron.gibeciere()
            patron.sauver()
