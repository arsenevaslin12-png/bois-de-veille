"""Reprise morphologique après le premier contrôle de profil."""
import numpy as np

def rampe(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3.-2.*t)

def modeler(a):
    p=a.pts.copy()
    x,y,z=a.pts.T
    if a.e=='lievre':
        # Le modèle au repos est assis. Sa face inférieure reliait les
        # quatre pieds au ventre dans une peau unique. La rentrer sous la
        # cage, lui restituer une pondération du tronc et délier les membres.
        sous=1.-rampe(.123,.175,y)
        arriere=1.-rampe(-.17,-.125,z)
        p[:,1]+=sous*(.098-.61*np.minimum(y,.154)+.022*arriere)
        p[:,0]*=1.-.255*sous
        p[:,2]-=sous*(.029*rampe(.081,.158,z)-.023*arriere)
        p[:,1]+=.008*rampe(.04,-.11,z)
        # Rentrer les anciens doigts et la pointe de la semelle de repos à
        # l'intérieur de la cage, même avec la colonne à l'horizontale.
        repli=(1.-rampe(.026,.135,y))*(1.-arriere)
        p[:,0]*=1.-.49*repli
        p[:,1]+=(.142-p[:,1])*repli
        p[:,2]*=1.-.57*repli
        ids=np.where(y<.207)[0]
        for j in ids:
            w=np.zeros(len(a.nom))
            np.add.at(w,a.joints[j],a.poids[j]*(1.-sous[j]))
            f=rampe(-.052,.07,z[j])
            w[a.nom.index('bassin')]+=sous[j]*(1.-arriere[j])*(1.-f)
            w[a.nom.index('dos')]+=sous[j]*(1.-arriere[j])*f
            w[a.nom.index('queue')]+=sous[j]*arriere[j]
            for i in range(4):
                for nom in ('cuisse','jambe','pied'):
                    index=a.nom.index(nom+str(i))
                    w[a.nom.index('dos' if i<2 else 'bassin')]+=w[index]
                    w[index]=0.
            os=np.argsort(-w)[:4]
            a.joints[j]=os
            a.poids[j]=w[os]/w[os].sum()
    elif a.e=='biche':
        # Le pivot du chanfrein n'est pas parallèle à l'axe du corps.
        # Replier la collerette des deux anciennes racines sous le frontal.
        lat=(x-.121)*.939-(z-.693)*.344
        long=(x-.121)*.344+(z-.693)*.939
        dessus=rampe(1.603,1.671,y)*(1.-rampe(.143,.19,abs(lat)))*(1.-rampe(.093,.155,abs(long)))
        cap=1.691-.056*(lat/.147)**2-.032*(long/.137)**2
        p[:,1]-=dessus*np.logaddexp(.0,(y-cap)/.008)*.008
        p[:,0]-=.12*dessus*lat
        # Encolure de femelle sans le fanon du mâle. Les oreilles, les
        # muscles de la joue et leurs repères de regard restent intacts.
        col=rampe(.765,1.1,y)*(1.-rampe(1.348,1.49,y))*rampe(.075,.287,z)*(1.-rampe(.545,.716,z))
        pos=.372+(y-1.1)*.753
        p[:,0]-=.236*(x-.077)*col
        p[:,2]-=.267*(z-pos)*col
        p[:,1]+=.041*col*rampe(.345,.552,z)
        ventre=rampe(.48,.75,y)*(1.-rampe(1.11,1.28,y))*(1.-rampe(.068,.39,z))
        p[:,1]+=.043*ventre
        p[:,0]-=.081*(x-.117)*ventre
        a.g['materials'][0]['pbrMetallicRoughness']['baseColorFactor']=[.735,.86,.98,1.]
    elif a.e=='loup':
        # Dégager l'angle des joues sans rétrécir le front ni les orbites.
        col=rampe(.155,.344,z)*(1.-rampe(.502,.624,z))*rampe(.462,.623,y)*(1.-rampe(.872,1.016,y))
        p[:,0]-=.238*col*(x+.035)
        p[:,1]-=.17*col*(y-.759)
        p[:,2]-=.034*col*rampe(.399,.533,z)
    elif a.e=='sanglier':
        a.charger(1)
        q=a.pts.copy()
        cx,cy,cz=a.pts.T
        couleurs=a.a['COLOR_0']
        bas=a.os=='machoire'
        haut=(a.os=='tete')&(cz>.647)&(cz<.74)&(cy<.433)&(cy>.303)&(np.abs(cx)>.051)&(couleurs[:,0]>7500)
        # La défense gauche a perdu son extrémité et porte des dépôts brunâtres.
        q[bas,1]=.324+(cy[bas]-.324)*np.where(cx[bas]<0,.736,.928)
        q[bas,0]=np.sign(cx[bas])*(.06+(np.abs(cx[bas])-.06)*np.where(cx[bas]<0,.851,.957))
        q[bas,2]+=np.where(cx[bas]<0,.006,-.003)*rampe(.334,.399,cy[bas])
        q[haut,0]*=np.where(cx[haut]<0,.93,.997)
        dent=bas|haut
        patine=(.41+.24*rampe(.317,.419,cy[dent]))*a.rng.uniform(.91,1.03,dent.sum())
        couleurs[dent]=(couleurs[dent]*patine[:,None]*np.array([.92,.81,.643])).astype(couleurs.dtype)
        a.a['POSITION'][:]=q@a.inv[:3,:3].T+a.inv[:3,3]
        a.charger(0)
        return
    elif a.e=='renard':
        # Au contact du jarret, l'ancienne queue recevait le poids de la
        # patte voisine. Sa souche doit suivre le bassin et non le grasset.
        indice=a.nom.index('queue')
        zone=((z<-.325)&(x<.151))|(a.os=='queue')
        # La queue touche le jarret dans le scan. Séparer la couture où
        # une dizaine de millimètres devenaient 25 cm au retour de patte.
        zone=np.where((y<.354)&(z<-.27), (z<-.326)&(x<.151),zone)
        f=a.faces.copy()
        croise=zone[f].any(1)&~zone[f].all(1)&(y[f].min(1)<.34)
        melange=f[croise].copy()
        for tri in melange:
            dedans=zone[tri]
            etiq=dedans.sum()>=2
            cible=np.array([.027,.287,-.386]) if etiq else np.array([.039,.266,-.288])
            sommet=np.argmin(((p-cible)**2).sum(1)+np.where(zone==etiq,0.,10.))
            tri[dedans!=etiq]=sommet
        f[croise]=melange
        a.faces[:]=f
        for j in np.flatnonzero(zone):
            q=1.-rampe(.299,.409,y[j])*(1.-rampe(-.304,-.428,z[j]))
            a.joints[j]=[indice,a.nom.index('bassin'),0,0]
            a.poids[j]=[q,1-q,0,0]
        pli=(~zone)&(y<.41)&(z<-.273)&(x<.146)&(y>.084)
        for j in np.flatnonzero(pli):
            q=rampe(.178,.29,y[j])
            torse=rampe(.267,.381,y[j])
            a.joints[j]=[a.nom.index('jambe2'),a.nom.index('cuisse2'),a.nom.index('bassin'),0]
            a.poids[j]=[(1.-q)*(1.-torse),q*(1.-torse),torse,0]
        # Le pli restant côté cuisse est une portion du contour de la
        # queue assise. Le replier vers le centre du biceps fémoral.
        k=pli*rampe(-.271,-.321,z)*rampe(.087,.156,y)*(1.-rampe(.282,.387,y))
        p[:,0]+=(.036-x)*.47*k
        p[:,1]+=(.299-y)*.77*k
        p[:,2]+=(.031+(.035*rampe(.28,.183,y)))*k
        # Amincir l'attache puis redonner du volume progressivement.
        axe=np.array([-.174,-.424,-.299])
        origine=np.array([.093,.439,-.31])
        t=np.clip((p-origine)@axe/(axe@axe),0,1)
        centre=origine+t[:,None]*axe
        rayon=np.linalg.norm(p-centre,axis=1)
        r=.051+.054*rampe(.01,.43,t)
        k=(1.-rampe(.31,.67,t))*rampe(-.294,-.366,z)*zone
        p-=(p-centre)*(k*np.maximum(.0,1.-r/np.maximum(.00001,rayon)))[:,None]
        # Les bandes longitudinales de la première peinture étaient droites.
        uv=a.a['TEXCOORD_0']
        uv[:,1]+=.013*np.sin(17*z+11*y+3*x)+.009*np.sin(28*y-7*z-10*x)
        uv[:,0]+=.019*np.cos(21*y+8*x)
    else:return
    q=a.a['POSITION']
    q[:]=p@a.inv[:3,:3].T+a.inv[:3,3]
    acc=a.g['accessors'][a.p['attributes']['POSITION']]
    acc.update(min=q.min(0).tolist(),max=q.max(0).tolist())
    a.charger(0)

def membres(a,surface):
    if a.e!='lievre':return
    xyz=[];tex=[];couleur=[];joints=[];poids=[];f=[]
    # Section bombée d'un grasset, affinée au talon puis étalée jusqu'aux doigts.
    # Chaque rangée porte explicitement les poids de la cuisse, du tibia et du pied.
    avant=[(.199,.091,.012,.017,.05,.0,.0),(.182,.095,.027,.036,.64,.0,.0),
        (.163,.101,.027,.032,.88,.0,.0),(.132,.093,.021,.022,.79,.21,.0),
        (.105,.09,.014,.017,.64,.36,.0),(.092,.09,.014,.017,.48,.52,.0),
        (.077,.093,.012,.013,.21,.79,.0),(.05,.101,.011,.012,.0,1.,.0),
        (.032,.104,.012,.014,.0,.58,.42),(.023,.111,.014,.021,.0,.08,.92),
        (.017,.127,.016,.034,.0,.0,1.),(.012,.134,.016,.038,.0,.0,1.),
        (.004,.136,.013,.035,.0,.0,1.),(.0,.136,.008,.024,.0,.0,1.),(.0,.135,.001,.002,.0,.0,1.)]
    arriere=[(.211,-.074,.009,.021,.12,.0,.0),(.2,-.08,.026,.043,.6,.0,.0),
        (.18,-.086,.034,.056,.81,.0,.0),(.153,-.08,.038,.06,.9,.09,.0),
        (.125,-.072,.036,.054,.78,.22,.0),(.104,-.078,.031,.045,.58,.42,.0),
        (.092,-.088,.025,.034,.49,.51,.0),(.079,-.096,.019,.027,.19,.81,.0),
        (.062,-.095,.015,.022,.0,1.,.0),(.044,-.094,.013,.018,.0,.91,.09),
        (.032,-.092,.014,.021,.0,.58,.42),(.024,-.088,.016,.027,.0,.09,.91),
        (.019,-.068,.016,.049,.0,.0,1.),(.013,-.052,.017,.067,.0,.0,1.),
        (.008,-.049,.016,.068,.0,.0,1.),(.003,-.05,.014,.059,.0,.0,1.),
        (.0,-.052,.009,.045,.0,.0,1.),(.0,-.05,.001,.002,.0,.0,1.)]
    N=20
    for i in range(4):
        cote=1 if i%2 else -1
        contours=avant if i<2 else arriere
        canal=[a.nom.index(k+str(i)) for k in ('cuisse','jambe','pied')]+[a.nom.index('dos' if i<2 else 'bassin')]
        for r,(y,z,rx,rz,cu,ja,pi) in enumerate(contours):
            debut=len(xyz)
            for k,theta in enumerate(np.arange(N)*np.pi*2/N):
                cx=.034 if i<2 else .044
                x=cote*cx+rx*np.cos(theta)
                zz=z+rz*np.sin(theta)
                souillure=.33*rampe(.031,.0,y)
                gris=(.84+np.sin(theta*3)*.035-.12*rampe(.09,.18,y)-souillure)*a.rng.uniform(.945,1.045)
                xyz.append([x,y,zz]);tex.append([zz*3+.19*x,2.4*y+.47*zz])
                couleur.append(np.array([1.,.966,.924])*gris)
                joints.append(canal);poids.append([cu,ja,pi,max(.0,1.-cu-ja-pi)])
                if r:
                    j=debut+k;h=debut+(k+1)%N
                    f.extend([(j-N,h-N,h),(j-N,h,j)])
    xyz=np.array(xyz);f=np.array(f)
    normales=np.zeros_like(xyz)
    n=np.cross(xyz[f[:,1]]-xyz[f[:,0]],xyz[f[:,2]]-xyz[f[:,0]])
    for i in range(3):np.add.at(normales,f[:,i],n)
    surface(a,'Membres-hiver',xyz,normales,np.array(couleur),np.array(joints),np.array(poids),f,.92)
    a.primitives[-1]['attributes']['TEXCOORD_1']=a.ajouter(np.array(tex,dtype='f'),'VEC2')
