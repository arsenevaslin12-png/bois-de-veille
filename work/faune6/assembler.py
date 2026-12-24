"""Préparer les atlas PBR, articulations et influences pour les ressources Godot."""
from inspecter import *
from isolat import smooth
dest=W.parent/'jeu'/'bosquet'
# Source, échelle, tête sous le disque facial, croupion, pied du coude,
# donneur d'ailes et envergure réelle. Toutes les valeurs livrées en mètres.
SPEC={
'chouette':('effraie',.553,(.022,.398,-.097),(0,.184,.19),(.072,.339,.003),'chouette_oural_ailes',.91),
'corneille':('corbeau',.525,(.009,.489,-.192),(-.025,.226,.237),(.094,.401,-.074),'geai_ailes',1.06),
'mesange':('grive',.172,(-.042,.212,-.17),(-.018,.112,.171),(.084,.215,-.098),'geai_ailes',.24),
'pic':('pic',.269,(-.01,.196,-.395),(-.018,.095,.134),(.072,.157,-.201),'geai_ailes',.40),
'rapace':('buse',.665,(-.015,.405,-.041),(.009,.17,.228),(.103,.302,.064),'chouette_oural_ailes',1.24),
'ecureuil':('mulot',.404,(0,.164,-.098),(0,.105,.223),(.062,.065,-.076),'',0),
'souris':('mulot',.17,(0,.158,-.104),(0,.064,.239),(.055,.078,-.059),'',0)}
def lerp(c,t,m):return c*(1.-m[:,None])+t*m[:,None]
def sat(x):return np.clip(x,0.,1.)
def color(n,src,d,wing):
    im=cv2.imread(str(OUT/(src+'.png')))
    uv=d['texel'];p=d['pt'];X,Y,Z=p.T
    r=int(d['res'])
    lin=uv*[im.shape[1],im.shape[0]]-.5
    i,j=np.floor(lin).astype(int).T
    u,v=(lin-np.floor(lin)).T
    def sample(i,j):return im[j.clip(0,im.shape[0]-1),i.clip(0,im.shape[1]-1),::-1].astype('f')
    c=lerp(lerp(sample(i,j),sample(i+1,j),u),lerp(sample(i,j+1),sample(i+1,j+1),u),v)
    val=c@[.29,.60,.11]
    alpha=np.ones(len(c))
    eye=np.zeros(len(c))
    # Les variations de teinte gardent les motifs et le grain réels des plumes.
    if wing:
        if src=='geai_ailes':
            c=np.maximum(c,13.)
            if n=='corneille':c=(val**.77*1.35+15)[:,None]*[.842,.899,1.04]
            elif n=='mesange':c=lerp((val*.78+22)[:,None]*[.69,.815,.98],c,smooth(170,207,val))
            elif n=='pic':c=lerp((val*.63+7)[:,None]*[.86,.89,.98],c,smooth(160,173,val))
            # Fendre les rémiges jusqu'aux couvertures, pas sur l'épaule.
            phase=np.arctan2(Z-.021,X-.093)
            bord=smooth(.155,.245,np.hypot(X-.093,Z-.021))*smooth(.111,.16,X)
        else:
            c=np.maximum(c,25.)*([1.51,1.32,1.085] if n=='chouette' else [1.01,.896,.741])
            phase=np.arctan2(Z+.057,X-.187)
            bord=smooth(.197,.304,np.hypot(X-.187,Z+.057))*smooth(.20,.29,X)
        # La chouette termine en frange douce. Buse et corbeau écartent
        # davantage les rémiges externes, dont la largeur varie le long du bord.
        pas,ouverture={'corneille':(18.9,.252),'mesange':(23.2,.106),
                       'pic':(24.6,.145),'chouette':(30.8,.083),'rapace':(18.6,.318)}[n]
        alpha=1.-bord*(1.-smooth(.031,1.3*ouverture,np.abs(np.sin(phase*pas+.28*np.sin(phase*6.)))))
        if n=='pic':c=np.where((val<151.)[:,None],c*[.79,.746,.698],c)
        if n=='corneille':c=c*[.901,.941,.98]
        if n=='chouette':c=c*[1.14,1.15,1.19]+[4.,5.,8.]
    elif n=='mesange':
        gris=val[:,None]; plum=gris*.00575+.31
        cap=smooth(.185,.25,Y)*smooth(-.111,-.169,Z)
        bec=smooth(-.273,-.312,Z)
        gorge=smooth(-.155,-.221,Z)*smooth(.188,.128,Y)
        flanc=smooth(.194,.112,Y)*smooth(.331,.154,Z)
        c=lerp((plum*[111,122,67]),plum*[221,193,78],flanc)
        aile=smooth(.073,.124,np.abs(X+.02))*smooth(-.16,-.095,Z)*smooth(.064,.142,Y)
        aile=np.maximum(aile,smooth(.149,.317,Z))
        c=lerp(c,plum*[90,111,128],aile)
        barre=smooth(.037,.013,np.abs(Z-.089-.32*(Y-.17)))*aile*smooth(.157,.20,Y)
        c=lerp(c,plum*[224,226,209],barre)
        bavette=smooth(.042,.014,np.abs(X+.021))*smooth(.225,.135,Y)*smooth(.068,-.114,Z)
        c=lerp(c,plum*[18,26,34],np.maximum.reduce([cap,gorge,bavette,bec]))
        joue=(Z+.204+.36*(Y-.248))**2/.074**2+(Y-.259)**2/.052**2
        c=lerp(c,plum*[222,223,208],smooth(1.25,.78,joue)*smooth(.023,.037,np.abs(X+.048)))
        eye=smooth(77,44,val)*smooth(-.16,-.217,Z)*smooth(-.31,-.27,Z)*smooth(.269,.295,Y)
        c=lerp(c,np.maximum(gris,9.)*[.84,.85,.85],eye)
    elif n=='pic':
        gris=val[:,None]*.007+.45
        c=lerp(gris*[35,36,43],gris*[185,180,167],smooth(126,182,val))
        tache=smooth(.061,.099,np.abs(X+.012))*smooth(.067,.126,Y)*smooth(.162,.11,abs(Z+.101))
        c=lerp(c,gris*[205,203,195],tache)
        mouche=smooth(.06,.099,np.abs(X+.012))*smooth(-.026,.046,Z)*smooth(.279,.199,Z)
        c=lerp(c,gris*[208,206,192],mouche*smooth(.83,.97,.5+.5*np.cos(Z*131+Y*43)))
        rouge=smooth(.115,.062,Y)*smooth(.057,.122,Z)*smooth(.27,.20,Z)
        nuque=smooth(.227,.259,Y)*smooth(-.42,-.364,Z)*smooth(-.301,-.333,Z)
        c=lerp(c,gris*[164,31,20],np.maximum(rouge,nuque))
        eye=smooth(77,39,val)*smooth(-.294,-.366,Z)*smooth(.14,.173,Y)
    elif n=='ecureuil':
        # Les scans naturalisés perdent les pattes dans l'écorce. Reporter le
        # poil scanné sur la topologie saine du rongeur de jc.sekinger.
        poil=cv2.imread(str(OUT/'ecureuil.png'))
        texture=np.load(OUT/'pur-ecureuil.npz')
        tex=texture['uv']; v=texture['p']
        nuancier=poil[(tex[:,1]*(poil.shape[0]-1)).astype(int),(tex[:,0]*(poil.shape[1]-1)).astype(int),::-1].astype(float)
        # Projection du dos et des flancs sur la surface dorsale du donneur.
        vis=(v[:,1]>.038)&(v[:,0]>-.115)&(v[:,2]<.215)
        flanc=np.zeros((220,450,3),np.uint8)
        cx=np.clip(((v[:,2]+.235)*1000).astype(int),0,449)
        cy=np.clip(((v[:,0]+.10)*1000).astype(int),0,219)
        flanc[cy[vis],cx[vis]]=nuancier[vis]
        vide=(flanc.max(2)==0).astype('u1')
        _,etiq=cv2.distanceTransformWithLabels(vide,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
        flanc=flanc[vide==0][etiq-1]
        l=np.mod((X*825.+Y*345.+93.).astype(int),220)
        k=np.mod((Z*760.+213.).astype(int),450)
        donneur=flanc[l,k].astype(float)
        brun=(val*.72+donneur.mean(1)*.43+11.)[:,None]*[1.21,.699,.419]
        ventre=smooth(.144,.076,Y)*smooth(-.267,-.135,Z)*smooth(.205,.092,Z)
        c=lerp(brun,(val[:,None]*.82+91.)*[1.07,1.015,.923],ventre)
        c=lerp(c,(donneur.mean(1)*.74+66.)[:,None]*[1.15,.653,.363],smooth(.222,.311,Z))
        c=lerp(c,(val[:,None]*.68+12.)*[.87,.653,.578],smooth(.055,.016,Y)*smooth(.185,.147,Z))
        c=lerp(c,[42,26,21],smooth(-.253,-.282,Z))
        eye=smooth(31,8,val)*smooth(-.134,-.166,Z)*smooth(.19,.21,Y)
    elif n=='souris':
        c=c*[1.08,1.043,1.016]+3.
        eye=smooth(28,9,val)*smooth(-.143,-.178,Z)*smooth(.19,.21,Y)
        c=lerp(c,[143,136,127],smooth(31,8,val)*smooth(-.205,-.239,Z))
    elif n=='chouette':
        c=c*[1.051,1.085,1.152]+[6.,6.,8.]
        c=lerp(c,c*.65+[85,84,81],smooth(-.09,-.172,Z)*smooth(61,131,val))
        eye=smooth(75,41,val)*smooth(.39,.425,Y)*smooth(-.117,-.158,Z)
    elif n=='corneille':
        c=c*[.861,.936,1.049]
        eye=smooth(72,52,val)*smooth(.544,.59,Y)*smooth(-.198,-.236,Z)*smooth(-.329,-.291,Z)
    else:
        eye=smooth(65,30,val)*smooth(.442,.481,Y)*smooth(-.01,-.06,Z)
    c=lerp(c,c*.27+[4,4,4],eye)
    if not wing:
        yeux={
          'chouette':[(.031,.467,-.212,.017),(.105,.464,-.167,.016)],
          'corneille':[(.056,.615,-.275,.017),(-.042,.610,-.265,.016)],
          'mesange':[(.026,.332,-.241,.018),(-.098,.305,-.238,.017)],
          'pic':[(.034,.196,-.414,.015),(-.039,.201,-.414,.015)],
          'rapace':[(-.042,.495,-.119,.014),(.052,.504,-.117,.017)],
          'ecureuil':[(.059,.227,-.187,.016),(-.059,.227,-.187,.016)],
          'souris':[(.059,.227,-.187,.016),(-.059,.227,-.187,.016)]}
        for ex,ey,ez,ray in yeux[n]:
            delta=(p-[ex,ey,ez])/ray
            distance=np.linalg.norm(delta,axis=1)
            cornee=smooth(1.13,.77,distance)
            eye=np.maximum(eye,cornee)
            lat=delta[:,0] if n=='chouette' else delta[:,2]
            rayon=np.hypot(lat,delta[:,1])
            iris=smooth(.45,.82,rayon)
            eau=smooth(.21,.02,np.hypot(lat+.29,delta[:,1]-.37))
            ciel=smooth(.12,.79,delta[:,1])
            c=lerp(c,np.array([11.,10.,10.])+iris[:,None]*[36,22,11]+ciel[:,None]*[12,19,29]+eau[:,None]*[217,224,233],cornee)
    # Le canal A de l'atlas de normales porte la rugosité locale de la cornée.
    rough=(.84-.735*eye)*255
    nm=d['nm'];occ=(.28+.72*d['occ'])*255
    xy=d['xy'];x,y=xy.T
    packed=np.zeros((r,r,8),np.uint8)
    packed[y,x]=np.column_stack([c[:,::-1],alpha*255,occ,127.5+nm[:,1]*127.5,127.5+nm[:,0]*127.5,rough]).clip(0,255).astype('u1')
    mask=np.ones((r,r),np.uint8); mask[y,x]=0
    _,labels=cv2.distanceTransformWithLabels(mask,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    packed=packed[mask==0][labels-1]
    # Accentuer la microstructure sur le plumage, sans souligner les bords UV.
    albedo=packed[:,:,:4].copy()
    albedo[:,:,:3]=cv2.addWeighted(albedo[:,:,:3],1.28,cv2.GaussianBlur(albedo[:,:,:3],(0,0),.9),-.28,0)
    normal=packed[:,:,4:].copy()
    if n=='ecureuil':
        # Les UV de la queue originale étaient prévus pour une queue nue.
        # Réserver au panache une bande de fourrure tirée du scan avec un
        # détail orienté selon le flux des mèches.
        e=r//2
        rng=np.random.default_rng(7264)
        luma=cv2.resize(flanc.mean(2).astype('f'),(r,e),interpolation=cv2.INTER_CUBIC)
        luma-=cv2.GaussianBlur(luma,(0,0),3.7)
        y,x=np.mgrid[:e,:r].astype('f'); x/=r;y/=e
        fuzz=np.zeros((e,r),dtype='f')
        for q,a1 in [(19.,13.),(5.2,9.),(1.7,7.)]:
            strand=cv2.GaussianBlur(rng.normal(0,1,(e,r)).astype('f'),(0,0),q,sigmaY=.48)
            fuzz+=a1*strand/max(.0001,float(strand.std()))
        fuzz=cv2.remap(fuzz,x*r,y*e+3.1*np.sin(x*11.+y*4.5)+1.2*np.sin(x*23.+y*3.),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
        poil=124.+fuzz+.53*luma+23.*x+7.*np.sin(x*16.)+24.*np.power(abs(y-.5)*2.,3.)
        couleur=(poil[:,:,None]*[.442,.70,1.072]+[6.,4.,2.]).clip(0,255).astype('u1')
        albedo=np.vstack((albedo,np.dstack((couleur,np.full_like(poil,255,dtype='u1')))))
        norm=np.empty((e,r,4),dtype='u1')
        norm[:,:,0]=244;norm[:,:,1]=np.clip(128+np.gradient(fuzz,axis=0)*.93,0,255);norm[:,:,2]=128;norm[:,:,3]=228
        normal=np.vstack((normal,norm))
    return albedo,normal
def joints(n):
    src,scale,h,q,a,don,span=SPEC[n]
    bones={}
    def add(name,parent,origin,units=scale):
        bones[name]=[parent,(np.array(origin)*units).round(7).tolist()]
    add('thorax','',[0,0,0]);add('cou','thorax',np.array(h)*.72)
    add('tete','cou',h);add('queue','thorax',q)
    if don:
        for sign,side in ((1,'d'),(-1,'g')):
            base=np.array(a)*[sign,1,1]*scale
            add('bras'+side,'thorax',base,1)
            r=span/2-a[0]*scale
            add('coude'+side,'bras'+side,base+[sign*r*.32,0,-r*.047],1)
            add('poignet'+side,'coude'+side,base+[sign*r*.61,0,-r*.027],1)
            add('pointes'+side,'poignet'+side,base+[sign*r*.823,0,r*.004],1)
            add('pied'+side,'thorax',[sign*a[0]*.49,h[1]*.39,-.006])
    else:
        if n=='souris':add('bout','queue',[0,.115,.475])
        else:
            add('racine','queue',[0,.133,.384])
            add('boucle','racine',[0,.287,.376])
            add('frange','boucle',[0,.398,.236])
            add('bout','frange',[0,.423,.121])
        for sign,side in ((1,'d'),(-1,'g')):
            add('main'+side,'thorax',[.024+sign*.063,.078,-.087])
            add('pied'+side,'thorax',[.025+sign*.072,.08,.19])
    return bones
def make_body(n,d,bones):
    src,s,h,q,a,don,span=SPEC[n]
    p=d['p'].copy();X,Y,Z=p.copy().T
    # Compacter les rémiges posées contre les rectrices. L'envergure articulée
    # est apportée par le geai et la chouette de l'Oural au lever des épaules.
    if n=='mesange':
        k=smooth(.133,.312,Z)
        axe=np.interp(Z,[.15,.22,.306,.348,.395,.452,.506],[.173,.177,.142,.102,.081,.047,.024])
        nervure=.024*np.tanh((Y-axe)/.023)-.14*X
        p[:,1]=(1-k)*Y+k*(.19-.247*Z+nervure)
        p[:,0]*=1.+.117*k
        p[:,1]+=.019*smooth(.068,-.037,Y)*smooth(.071,.018,Z)
    elif n=='corneille':
        k=smooth(.211,.477,Z)
        axe=np.interp(Z,[.21,.36,.451,.518,.56,.63,.675],[.18,.119,.068,.064,.089,.061,.077])
        nervure=.043*np.tanh((Y-axe)/.068)+.137*(X+.04)
        p[:,1]=(1-k)*Y+k*(.414-.644*Z+nervure)
        p[:,0]=X+1.26*smooth(.464,.604,Z)*(X+.042)
    elif n=='rapace':
        k=smooth(.154,.347,Z)
        p[:,1]=(1-k)*Y+k*(.296-.871*Z+.119*(Y-.108))
    elif n=='ecureuil':
        # Remodelage continu du rongeur. La section de chaque anneau de
        # queue est transportée dans le plan normal à la nouvelle courbe.
        p[:,0]*=1.067
        p[:,2]=Z*1.103+.017*smooth(-.194,-.287,Z)
        p[:,1]=Y*.925+.017*smooth(.093,.195,Y)*smooth(-.032,-.18,Z)
        oreilles=smooth(.244,.281,Y)*smooth(-.168,-.113,Z)*smooth(-.036,-.076,Z)
        p[:,1]+=.051*oreilles
        p[:,0]*=1.-.195*oreilles
        p[:,2]+=.012*oreilles
        # Resserrer le museau et la truffe par rapport à la souris.
        bout=smooth(-.235,-.28,Z)
        p[:,0]*=1.-.393*bout
        p[:,1]-=.033*bout*(Y-.221)*10.
        for signe in [-1,1]:
            centre_oeil=np.array([.0588*signe,.227,-.187])
            delta=(d['p']-centre_oeil)
            k=smooth(.039,.015,np.linalg.norm(delta,axis=1))
            p+=delta*k[:,None]*[.14,.229,.229]
        u=np.clip((Z-.254)/.452,0.,1.)
        cache=smooth(.25,.316,Z)
        centre=np.interp(Z,np.arange(.25,.711,.01),[.095,.079,.069,.061,.054,.051,.048,.0474,.0468,.0469,.0479,.0496,.052,.054,.057,.0586,.06045,.065,.069,.074,.0795,.085,.091,.098,.104,.11,.115,.120,.124,.128,.1301,.131,.1316,.131,.1299,.128,.125,.1218,.1175,.1125,.107,.101,.094,.0855,.0765,.068,.064])
        def courbe(u):
            um=1-u
            yy=.082*um**3+3.*.126*um*um*u+3.*.571*um*u*u+.389*u**3
            zz=.274*um**3+3.*.594*um*um*u+3.*.294*um*u*u+.039*u**3
            return np.stack((yy,zz),1)
        axe=courbe(u)
        direction=unit(courbe(u+.001)-courbe(u-.001))
        section=unit(np.column_stack((X+.00063,Y-centre)))
        rayon=.018*(1.-u)+.082*np.power(np.maximum(0.,np.sin(np.pi*u)),.626)
        rayon*=1.+.055*np.sin(2071*X+222*Y+140*Z)
        p[:,0]=p[:,0]*(1.-cache)+cache*rayon*section[:,0]*.838
        p[:,1]=p[:,1]*(1.-cache)+cache*(axe[:,0]+direction[:,1]*section[:,1]*rayon)
        p[:,2]=p[:,2]*(1.-cache)+cache*(axe[:,1]-direction[:,0]*section[:,1]*rayon)
    w=np.zeros((len(p),len(bones)),dtype='f')
    def set_w(k,v):w[:,list(bones).index(k)]=v
    if n=='pic':
        head=smooth(-.19,-.379,Z)
    elif don:
        head=smooth(h[1]-.10,h[1]+.065,Y-.326*(Z-h[2]))*smooth(h[2]+.16,h[2]+.036,Z)
        if n=='mesange':head=smooth(.083,.245,Y)*smooth(-.072,-.194,Z)
    else:head=smooth(-.033,-.157,Z)
    set_w('tete',smooth(.30,.90,head));set_w('cou',np.sin(head*np.pi)*.63)
    if don:
        tail=smooth(q[2]-.044,q[2]+.163,Z)
        foot=smooth(h[1]*.405,h[1]*.095,Y)*smooth(q[2]+.022,q[2]-.049,Z)
        set_w('queue',tail)
        for side,sign in (('d',1),('g',-1)):
            set_w('pied'+side,foot*smooth(-.023,.023,X*sign))
    else:
        tail=np.maximum(smooth(-.061,-.121,X)*smooth(.10,.19,Z),smooth(.244,.325,Z))
        tip=tail*smooth(-.109,-.202,X)
        if n in ['souris','ecureuil']:
            tail=smooth(.208,.281,Z)
            tip=tail*smooth(.368,.558,Z)
        if n=='souris':
            set_w('queue',tail-tip);set_w('bout',tip)
        else:
            q1=smooth(.04,.31,u);q2=smooth(.258,.584,u)
            q3=smooth(.533,.798,u);q4=smooth(.784,.971,u)
            for k,poids in zip(('queue','racine','boucle','frange','bout'),(1.-q1,q1-q2,q2-q3,q3-q4,q4)):
                set_w(k,np.maximum(0.,poids)*tail)
        for side,sign in (('d',1),('g',-1)):
            limb=smooth(.117,.038,Y)*smooth(-.014,.028,sign*(X-(0. if n=='souris' else .023)))*(1.-tail)*(1.-head)
            set_w('main'+side,limb*smooth(.05,-.036,Z))
            set_w('pied'+side,limb*smooth(.08,.14,Z))
    w[:,0]=np.maximum(0.,1.-w.sum(1))
    no=d['n'];ta=d['ta'];tri=d['t'];uv=d['uv']
    if n=='ecureuil':
        # Recalcul de la normale dans le repère transporté du panache.
        nouveau=unit(np.column_stack((section[:,0],direction[:,1]*section[:,1],-direction[:,0]*section[:,1])))
        no=unit(no*(1.-cache[:,None])+nouveau*cache[:,None])
        ta[:,:3]=unit(ta[:,:3]-no*(ta[:,:3]*no).sum(1,keepdims=True))
        uv=uv.copy()
        uv[:,1]*=2./3.
        # Dupliquer la couture d'UV au départ du panache. Les deux côtés
        # gardent exactement les mêmes poids, même pendant le déploiement.
        panache=Z[tri].mean(axis=1)>.258
        extra,remap=np.unique(tri[panache].reshape(-1),return_inverse=True)
        tri[panache]=remap.reshape(-1,3)+len(p)
        tex=np.column_stack((.023+.95*u,.844+.135*section[:,1]))
        uv=np.vstack((uv,tex[extra]))
        p,no,w,ta=[np.vstack((a,a[extra])) for a in (p,no,w,ta)]
        Z=np.r_[Z,Z[extra]]
        direction=np.vstack((direction,direction[extra]))
        if len(tri)>3000:
            rng=np.random.default_rng(2166)
            # Mèches enracinées sur le maillage, de longueur et d'angle variés.
            faces=tri[np.min(Z[tri],axis=1)>.305]
            m=1160 if len(tri)>9000 else 210
            f=faces[rng.integers(len(faces),size=m)]
            b=rng.random((m,3));b/=b.sum(1,keepdims=True)
            def inter(a):return np.einsum('ij,ijk->ik',b,a[f])
            racine=inter(p)
            normal=unit(inter(no))
            axe=unit(inter(np.column_stack((np.zeros(len(p)),direction))))
            extr=unit(.53*normal+axe*.86+rng.normal(0,.15,(m,3)))
            transverse=unit(np.cross(extr,normal)+rng.normal(0,.056,(m,3)))
            sommet=racine+extr*rng.uniform(.016,.047,(m,1))
            racine-=normal*.004
            ancre=transverse*rng.uniform(.0018,.006,(m,1))
            tri=np.vstack((tri,np.arange(3*m).reshape(-1,3)+len(p)))
            p=np.vstack((p,np.stack((racine-ancre,racine+ancre,sommet),axis=1).reshape(-1,3)))
            no=np.vstack((no,np.repeat(normal,3,axis=0)))
            tuft=np.repeat(inter(uv),3,axis=0)
            tuft[2::3,0]=np.minimum(.992,tuft[2::3,0]+.031)
            uv=np.vstack((uv,tuft))
            w=np.vstack((w,np.repeat(inter(w),3,axis=0)))
            ta=np.vstack((ta,np.repeat(np.c_[transverse,np.ones(m)],3,axis=0)))
    return p*s,no,uv,ta,tri,w
def make_wings(n,d,bones):
    src,s,h,q,a,don,span=SPEC[n]
    p=d['p'].copy();x,y,z=p.T
    if don=='geai_ailes':
        u=(x-.040)/.283;v=(z-.062-.077*u)/.283
        b=y/.283
    else:
        u=(x-.089)/.44;v=(z-.083+.212*u)/.44
        b=y/.44
    length=span*.5-a[0]*s
    a1=smooth(.125,.395,u);a2=smooth(.436,.72,u);a3=smooth(.674,.968,u)
    both=[]
    for sign,side in ((1,'d'),(-1,'g')):
        w=np.zeros((len(p),len(bones)),dtype='f')
        for k,r in zip(('bras','coude','poignet','pointes'),(1-a1,a1-a2,a2-a3,a3)):
            w[:,list(bones).index(k+side)]=r
        # Profil propre à l'espèce. Le bord d'attaque et le bord de fuite
        # ne varient pas de la même façon sur l'avant-bras et la main.
        k=smooth(.41,1.,u)
        corde,fleche,cambrure,main={
            'corneille':(.46,.104,.33,1.22),
            'mesange':(.496,.062,.28,.84),
            'pic':(.429,.139,.24,.71),
            'chouette':(.632,.093,.48,.923),
            'rapace':(.568,.051,.23,1.39)}[n]
        recule=corde*v*(1.+(main-1.)*k)+.045+fleche*u*u-.058*np.sin(u*np.pi)
        amplitude=.98*u+.02*smooth(.0,.52,u)
        hauteur=b*cambrure+.025*np.sin(u*np.pi)-k*.012
        pos=np.column_stack(((a[0]*s+length*amplitude)*sign,a[1]*s+length*hauteur,a[2]*s+length*recule))
        norm=d['n']*[sign,1,1]
        tangent=d['ta']*[sign,1,1,sign]
        tri=d['t'] if sign>0 else d['t'][:,::-1]+len(p)
        both.append((pos,norm,d['uv'],tangent,tri,w))
    return tuple(np.vstack(q) for q in zip(*both))
def optimiser(d,cible):
    # Quelques scans ont des coutures non-manifold que Decimate ne franchit pas.
    # Souder les groupes de sommets en 3D en gardant les UV par coin.
    if len(d['t'])<=1.17*cible:return d
    p=d['p'];t=d['t'];best=None
    for pas in np.geomspace(.0001,.064,42):
        cellule=np.rint(p/pas).astype('i')
        _,indices=np.unique(cellule,axis=0,return_inverse=True)
        sous=np.sort(indices[t],axis=1)
        propre=(sous[:,1]!=sous[:,0])&(sous[:,1]!=sous[:,2])
        _,idtr=np.unique(sous[propre],axis=0,return_index=True)
        f=t[propre][idtr]
        delta=abs(len(f)-cible)
        if best is None or delta<best[0]:best=(delta,f,indices)
        if len(f)<cible*.70:break
    _,f,indices=best
    compte=np.bincount(indices)
    points=np.column_stack([np.bincount(indices,weights=u)/compte for u in p.T])[indices].astype('f')
    v,inv=np.unique(f.reshape(-1),return_inverse=True)
    rep={k:d[k][v] for k in ('n','uv','ta')}
    rep.update(p=points[v],t=inv.reshape(-1,3))
    return rep
def pack(n):
    src,s,h,q,a,don,span=SPEC[n]
    bones=joints(n)
    data=bytearray();desc={'os':bones,'niveaux':[]}
    def add(b):
        bounds=[len(data),len(b)]
        data.extend(b)
        return bounds
    for lod in range(3):
        niveau=[]
        for wing in range(int(bool(don))+1):
            nom=don if wing else src
            d=np.load(OUT/(nom+'-%d.npz'%lod))
            albedo,normal=color(n,nom,d,wing)
            compact=optimiser(d,([2300,780,195] if wing else [12000,3500,800])[lod])
            p,no,uv,ta,t,w=make_wings(n,compact,bones) if wing else make_body(n,compact,bones)
            print(n,lod,'aile' if wing else 'corps',len(t),flush=True)
            ix=np.argsort(-w,axis=1)[:,:4]
            weight=np.take_along_axis(w,ix,axis=1)
            weight/=np.maximum(weight.sum(1,keepdims=True),1.e-6)
            assert np.all(np.abs(weight.sum(1)-1)<1.e-5) and np.isfinite(p).all()
            assert np.isfinite(ta).all() and np.isfinite(no).all()
            if lod==0 and '--controle' in sys.argv:
                v=(p-p.min(0))/np.ptp(p,axis=0).max()
                display(v,t,uv,no,albedo[:,:,:3],'jeu-'+n+str(wing),dim=360)
            # Godot prend les triangles dans le sens horaire.
            mesh=[add(np.asarray(x,dtype=dtype).tobytes()) for x,dtype in zip((p,no,uv,ta,t[:,::-1],ix,weight),('f','f','f','f','i','i','f'))]
            img=[add(cv2.imencode('.webp',a,[cv2.IMWRITE_WEBP_QUALITY,quality])[1].tobytes()) for a,quality in ((albedo,90),(normal,101))]
            niveau.append([mesh,img])
        desc['niveaux'].append(niveau)
    (dest/(n+'_scan.json')).write_text(json.dumps(desc,separators=(',',':')),encoding='utf-8')
    (dest/(n+'_scan.bin')).write_bytes(data)
    print(n,len(data),flush=True)
if __name__=='__main__':
    for n in [x for x in sys.argv[1:] if not x.startswith('--')] or SPEC:pack(n)
