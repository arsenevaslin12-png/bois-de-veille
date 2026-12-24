"""Séparer les supports du musée, puis orienter les scans selon les axes du jeu."""
from inspecter import *
def smooth(a,b,t):
    t=np.clip((t-a)/(b-a),0,1)
    return t*t*(3-2*t)
def source(name):
    d=np.load(OUT/(name+'.npz'))
    rgb=cv2.imread(str(OUT/(name+'.png')))
    p=d['p'];no=d['no'];uv=d['uv'];t=d['t']
    x,y,z=p.T
    ok=x>=-1
    B,G,R=rgb[(uv[:,1]*(rgb.shape[0]-1)).astype(int),(uv[:,0]*(rgb.shape[1]-1)).astype(int)].astype('i').T
    def ax(a,b):
        return unit(np.array([a,0,b],np.float32))
    up=np.array([0,1,0],np.float32)
    if name=='mulot':
        front=ax(-1.,0.);pivot=[.296,.0,.127]
    elif name=='effraie':
        # Les pieds pincent à deux hauteurs différentes la branche oblique.
        front=ax(.84,.54); pivot=[.409,.406,.451]
        ok=(y>.367)&~((z<.253)&(y<.615)&(x>.283))&~((x>.537)&(z<.459)&(y<.835))
        ok &= ~((x>.39)&(z<.40)&(y<.56)&(z<.405-(x-.43)*.67))
        ok &= ~((y<.443)&(x>.39)&(z<.437))
        ok &= ~((y<.69)&(x>.485)&(z<.39))
    elif name=='corbeau':
        front=ax(.74,.672);pivot=[.492,.318,.483]
        ok=(y>.21)&((y>.445)|(x<.372)|(z<.26)|(((x-.565)**2+(z-.442)**2<.064**2)&(y>.362))|(((x-.495)**2+(z-.541)**2<.062**2)&(y>.265)))
        ok &= ~((x>.36)&(z<.334)&(y<.455))
    elif name=='grive':
        front=ax(.999,-.066);pivot=[.505,.515,.518]
        ok=(y>.485)&(z>.345)&(z<.684)&~((x<.438)&(y<.542)&(z>.516))&~((x<.563)&(y<.528)&(z<.505))
    elif name=='ecureuil':
        front=ax(-.81,.59);pivot=[.511,.185,.411]
        ok=(y>.327-.255*x-.045*(z-.42))&(x>.236)&(x<.989)
        ok&=~((x<.34)&(z>.574)&(y<.25))
    elif name=='pic':
        front=up;up=ax(1,.0); pivot=[.211,.503,.133]
        ok=(x>np.interp(y,[0,.15,.35,.55,.72,1],[.391,.334,.298,.224,.19,.04]))&(y>.091)
    elif name=='buse':
        front=ax(-.18,1);pivot=[.186,.453,.414]
        ok=(y>.454)|((y>.31)&(z<.272))
    elif name=='chouette_oural_ailes':
        front=ax(-.647,.76);pivot=[.501,.478,.36]
        ok=(y>.406)
    elif name=='geai_ailes':
        front=ax(-.94,-.342);pivot=[.175,.677,.183]
        ok=(y>.692)
    # Repère local direct : x droite, y haut, z arrière.
    mat=np.array([np.cross(front,up),up,-front],dtype=np.float32).T
    p=((p-np.array(pivot,dtype='f'))@mat); no=no@mat
    X,Y,Z=p.T
    if name=='effraie':
        ok &= ~((X<-.075)&(Y<.204)&(Z<.084))
        ok &= ~((Y<.109)&((G-B<14)|(X<-.012))&(Z<.135))
        ok &= ~((Y<.016)&(Z<.16))
        p[:,1]-=.018
    if name=='corbeau':
        ok=(y>.206)&((y>.441)|(z<.262)|(x<.34)|((R-G<15)&(G-B<13)&(Z<.118)&(X<.126)&(X>-.14)&(y>.279)))
        ok &= ~((y<.413)&(Z>.122)&(Z<.224))
        p[:,1]+=np.clip(-X*.43+.017,-.045,.066)*(1.-smooth(.045,.273,Y))*(1.-smooth(.09,.17,Z))
    if name=='grive':
        ok&=~((Y<.077)&(X<-.097))&~((Y<.005)&(Z>.013))&~((Y<.013)&(R>151))
        p[:,1]-=.003
        # Alléger le bec, raccourcir la nuque et gonfler le dessous.
        tete=smooth(-.097,-.227,Z); bec=smooth(-.269,-.358,Z)
        p[:,0]*=1.+.094*tete-.17*bec
        p[:,1]=.172+(Y-.172)*(1.+.13*tete)+.023*tete-.023*np.exp(-((Z-.043)/.145)**2)*smooth(.18,.044,Y)
        p[:,2]+=.022*bec
    if name=='pic':
        p[:,1]-=.052*smooth(.254,.32,Y)*smooth(-.267,-.364,Z)
        p[:,2]*=.926
    if name=='geai_ailes':
        a=p.copy(); p[:,0]=a[:,1];p[:,1]=-a[:,0]
        a=no.copy(); no[:,0]=a[:,1];no[:,1]=-a[:,0]
        ok&=(p[:,0]>.041)&(p[:,1]<.075)
        p[:,1]=.48*(p[:,1]+.45*p[:,0]+.28*p[:,2]-.070)
    if name=='chouette_oural_ailes':
        ok&=(p[:,0]>.089)&(p[:,2]<.252)&(p[:,1]>-.03)
        p[:,1]=p[:,1]-.072+.095*p[:,0]
    if name=='ecureuil':
        ok=(Z>-.266)&(Z<.465)&(X<.151)&(Y>.053-.032*Z+.12*X)
        ok|=(X<-.096)&(Z>.12)
        ok|=(X<-.065)&(Z<-.06)&(Z>-.261)&(Y>-.015)
        ok&=~((Z>.327)&(X>.03))
        ok&=~((Z>.34)&(X>-.07)&(Y<.056))
        p[:,1]=np.maximum(Y+.032*Z-.054, .05*(Y+.032*Z-.054))
        p[:,0]+=smooth(.18,.34,Z)*.045
        p[:,1]+=.048*smooth(.14,.36,Z)*smooth(-.07,-.24,X)
        # Relever le ventre, ouvrir le coude et redresser la queue naturellement.
        p[:,1]+=.043*smooth(-.11,-.23,Z)*smooth(.014,-.085,X)
    if name=='buse':
        ok&=~((Y<.016)&(Z<.106)&(R>G*1.22)&(G<95))
    t=t[ok[t].all(1)]
    ii,inv=np.unique(t.reshape(-1),return_inverse=True)
    t=inv.reshape(-1,3).astype('i4')
    p=p[ii];uv=uv[ii];no=no[ii]
    print(name,len(t),p.min(0).round(3),p.max(0).round(3),flush=True)
    return p,t,uv,no,rgb
if __name__=='__main__':
    for name in sys.argv[1:]:
        p,t,uv,no,rgb=source(name)
        np.savez(OUT/('pur-'+name+'.npz'),p=p,t=t,uv=uv,no=no)
        a=p-np.min(p,axis=0);a/=np.max(a)
        display(a,t,uv,no,rgb,'pur-'+name)
