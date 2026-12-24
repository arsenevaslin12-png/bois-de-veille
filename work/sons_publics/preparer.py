# Découpe des enregistrements publics : le passage voulu, coupe-bas, fondus, niveau régulier, mono MP3.
import subprocess,sys,os,numpy as np
from collections import OrderedDict
S,O=sys.argv[1:3]; HZ=44100
def lire(f,extra=''):
    a=subprocess.run(['ffmpeg','-v','error','-i',f'{S}/{f}','-ac','1','-ar',str(HZ)]+(['-af',extra] if extra else [])+['-f','f32le','-'],capture_output=True).stdout; return np.frombuffer(a,dtype='<f4').copy()
def ecrire(n,x,rms=-20.,pic=-1.5,fi=.004,fo=.06):
    k=min(len(x)//3,int(fi*HZ)); m=min(len(x)//2,int(fo*HZ)); x=x.copy(); x[:k]*=np.linspace(0,1,k); x[-m:]*=np.linspace(1,0,m)**1.5
    e=np.sqrt(np.mean(np.sort(x*x)[-max(1,len(x)//3):])); g=10**(rms/20)/max(e,1e-6); g=min(g,10**(pic/20)/max(abs(x).max(),1e-6)); x=np.clip(x*g,-1,1)
    p=subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ac','1','-ar',str(HZ),'-i','-','-b:a','112k',f'{O}/{n}.mp3'],input=x.astype('<f4').tobytes()); return len(x)/HZ
def env(x,w=.02):
    n=int(w*HZ); m=len(x)//n; return np.sqrt((x[:m*n].reshape(m,n)**2).mean(1)+1e-12),n
def fort(x,d,n=1,ecart=1.):# les n fenêtres de d secondes les plus fortes, sans recouvrement
    e,w=env(x,.05); L=max(1,int(d/.05)); 
    if len(e)<=L: return [x]
    c=np.convolve(e,np.ones(L),'valid'); r=[]
    while len(r)<n and c.max()>0: i=int(c.argmax()); r.append(i); c[max(0,i-int(L*ecart)):i+int(L*ecart)]=0
    return [x[i*w:(i+L)*w] for i in sorted(r)]
def coups(x,n,d=.9):# chocs isolés : montées brusques
    e,w=env(x,.01); f=np.convolve(e,np.ones(20)/20,'same'); s=e/(np.concatenate([np.full(25,e.mean()),f[:-25]])+e.mean()*.3); r=[]
    for i in np.argsort(-s*e):
        if all(abs(i-j)>d/.01 for j in r) and i*w+int(d*HZ)<len(x): r.append(int(i))
        if len(r)==n: break
    return [x[max(0,i*w-int(.02*HZ)):i*w+int(d*HZ)] for i in sorted(r)]
Y='nps/yell-'; H='highpass=f=70'
bilan=OrderedDict()
def lot(n,xs,**k):
    for i,x in enumerate(xs,1): ecrire(f'{n}_{i}',x,**k)
    bilan[n]=(len(xs),[round(len(x)/HZ,1) for x in xs])
def kenney(n,modele,ks,**a): lot(n,[lire('kenney/'+(modele%k if '%' in modele else modele+k)+'.ogg') for k in ks],**a)
for n,m in dict(pas_bois='footstep_wood_%03d',pas_pierre='footstep_concrete_%03d',pas_terre='footstep_grass_%03d',choc_bois='impactWood_medium_%03d',choc_tronc='impactWood_heavy_%03d',planche='impactPlank_medium_%03d',choc_metal='impactMetal_light_%03d',tole='impactTin_medium_%03d',verre='impactGlass_medium_%03d',choc_mou='impactSoft_medium_%03d',chair='impactPunch_heavy_%03d',choc_pierre='impactMining_%03d').items(): kenney(n,m,range(5),fo=.02)
for n,l in dict(porte_ouvre='doorOpen_1 doorOpen_2',porte_ferme='doorClose_1 doorClose_2 doorClose_3 doorClose_4',grince='creak1 creak2 creak3',loquet='metalLatch',declic='metalClick',casserole='metalPot1 metalPot2 metalPot3',tissu='cloth1 cloth2 cloth3 cloth4',page='bookFlip1 bookFlip2 bookFlip3',lame='drawKnife1 drawKnife2 drawKnife3',tranche='knifeSlice knifeSlice2 chop',sangle='beltHandle1 beltHandle2',sac='handleSmallLeather handleSmallLeather2 dropLeather').items(): kenney(n,'',l.split(),fo=.02)
lot('hache',coups(lire(Y+'YELLChopKindling20160913T0011.mp3',H),4)); lot('buche',coups(lire(Y+'YELLSplitLogs20160913T002.mp3',H),4,1.1))
lot('corbeau',fort(lire(Y+'RavenBlackSandBasin.mp3','highpass=f=250'),2.6,2)+fort(lire('nps/nri-CommonRavenGRTE.mp3','highpass=f=250'),2.6,1),fi=.08,fo=.5)
lot('lagopede',fort(lire('nps/nri-PtarmaginDENA.mp3','highpass=f=250'),3.4,1),fi=.1,fo=.6); lot('aigle',fort(lire(Y+'YELLEagle140829.mp3','highpass=f=700'),3.2,2),fi=.1,fo=.6)
lot('renard_cri',fort(lire(Y+'YELLMJ23200837redfox.mp3','highpass=f=250'),3.,2),fi=.06,fo=.5); lot('ecureuil',fort(lire(Y+'YELLSGYredsquirrel2004320.mp3','highpass=f=700'),2.6,2),fi=.06,fo=.4)
lot('loups_loin',fort(lire('nps/sounds-wolf.mp3','highpass=f=180'),8.,1),fi=.4,fo=1.2)
lot('bete_mange',fort(lire(Y+'GrizzlyEating010315.mp3','highpass=f=90'),4.2,4),fi=.12,fo=.6)
lot('bete_grogne',fort(lire(Y+'YELLgrizzlyA20160624SM3031431.mp3','highpass=f=60,asetrate=48000*.86,aresample=44100'),2.8,2)+fort(lire(Y+'YELLgrizzlyC20160626SM303143.mp3','highpass=f=60,asetrate=48000*.86,aresample=44100'),2.8,3),fi=.08,fo=.6)
lot('broute',fort(lire(Y+'YELLBisonEating150313.mp3','highpass=f=200'),2.6,3),fi=.1,fo=.4)
lot('eboulement',[lire('nps/nri-RockslideYOSE.mp3','highpass=f=45')],fi=.2,fo=2.); lot('avalanche',[lire('nps/nri-AvalancheDENA.mp3','highpass=f=30')],fi=.3,fo=1.6)
lot('lac',fort(lire(Y+'YellowstoneLakeSings.mp3','highpass=f=90,afftdn=nf=-32'),9.,3),fi=.9,fo=2.4)
lot('vent_arbres',fort(lire(Y+'040201LowerGeyserBasinWindInTreesBinaural01011.mp3','highpass=f=110'),11.,4),fi=2.6,fo=4.2,rms=-24)
lot('vent_cabane',fort(lire(Y+'YELLCabinSoundsWind20160912T032.mp3','highpass=f=70'),8.,3),fi=1.6,fo=3.,rms=-24)
lot('poele',fort(lire(Y+'YELLPealeCabinWoodstove20160914T15ms.mp3','highpass=f=90'),7.,4),fi=.7,fo=1.2,rms=-24)
m=lire('nps/sounds-snowplow.mp3',H); s=lire(Y+'YELLsnowmobile.mp3',H); ecrire('motoneige_demarrage',s[:int(7*HZ)],fi=.15,fo=1.6); ecrire('motoneige',fort(s,8.,1)[0],fi=.3,fo=1.5); ecrire('helicoptere',lire('nps/sounds-helicopter.mp3','highpass=f=50'),fi=.4,fo=1.2); ecrire('tronconneuse',lire('nps/nri-ChainsawSEKI.mp3',H),fi=.3,fo=1.2)
e=fort(lire('nps/sounds-stream.mp3','highpass=f=300'),.9,1)[0]*.6; p=lire('kenney/metalPot2.ogg')[:int(.4*HZ)]*.25; e[:len(p)]+=p; ecrire('gourde',e,fi=.05,fo=.3)
v=fort(lire(Y+'YELLgrizzlyC20160626SM303143.mp3','lowpass=f=240,highpass=f=50,asetrate=48000*.8,aresample=44100'),1.3,1)[0]; ecrire('ventre',v,rms=-27,fi=.2,fo=.5)
for n,b in bilan.items(): print(n,b)
print(sum(1 for f in os.listdir(O) if f.endswith('.mp3')),'fichiers')
# Glisse des skis : des pas dans la neige, coupés en grains et refondus. Aucun bruit de synthèse.
rng=np.random.default_rng(12); pas=[np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{O}/pas_neige_{k}.mp3','-ac','1','-ar',str(HZ),'-f','f32le','-'],capture_output=True).stdout,dtype='<f4') for k in(1,4,7,9,12)]
def grains(d,bas,haut,g=.07):
    y=np.zeros(int((d+.2)*HZ)); n=int(g*HZ); w=np.hanning(n)
    for t in range(0,len(y)-n,n//5):
        s=pas[rng.integers(5)]; e,q=env(s,.02); i=int(rng.choice(np.argsort(-e)[:max(4,len(e)//3)]))*q; i=min(i,len(s)-n-1)
        if i>0: y[t:t+n]+=s[i:i+n]*w/ (np.sqrt(np.mean(s[i:i+n]**2))+1e-4)*.1
    p=subprocess.run(['ffmpeg','-v','error','-f','f32le','-ac','1','-ar',str(HZ),'-i','-','-af',f'highpass=f={bas},lowpass=f={haut}','-f','f32le','-'],input=y.astype('<f4').tobytes(),capture_output=True).stdout; return np.frombuffer(p,dtype='<f4')
lot('glisse',[grains(.55,500,5200) for _ in range(5)],fi=.09,fo=.24,rms=-22); lot('derape',[grains(.6,260,7800,.045) for _ in range(4)],fi=.03,fo=.25,rms=-18)
