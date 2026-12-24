from ed import ed
from PIL import Image,ImageFilter
import numpy as np
r=np.random.default_rng(7); N=256; y,x=np.mgrid[:N,:N]/N*2-1; R=np.hypot(x,y); A=np.arctan2(y,x)
def br(n,g): q=np.random.default_rng(g).random((n,n)); return np.asarray(Image.fromarray((q*255).astype('u1')).resize((N,N),3))/255.
# fumée : un paquet cotonneux, jamais un disque
b=.42*br(5,1)+.28*br(10,2)+.18*br(22,3)+.12*br(48,4); e=np.clip((1.02-R*(1.0+.55*(b-.5)))*1.7,0,1); a=np.clip(e*e*(b*1.9-.35),0,1); l=.72+.28*np.clip((br(10,2)-br(10,2).mean())*2+.5-.35*y,0,1); c=np.stack([l,l,l,a],-1); Image.fromarray((c*255).astype('u1')).save('../jeu/tex/fumee.png')
# flamme de bouche : langues de gaz déchirées, coeur blanc
s=np.zeros((N,N)); 
for i in range(9): t=r.uniform(0,6.28); L=r.uniform(.45,.98); w=r.uniform(.07,.17); d=np.abs((A-t+np.pi)%(2*np.pi)-np.pi); s=np.maximum(s,np.clip(1-d/(w*(1.15-R/L)+1e-3),0,1)*np.clip(1-R/L,0,1)**.7*1.5)
s=s*(.55+.75*br(26,8)); k=np.clip(1-R/.34,0,1)**1.3; t=np.clip(s+1.6*k,0,1.6); c=np.stack([np.clip(t*1.6,0,1),np.clip(t**1.5*1.05,0,1),np.clip(t**2.8*.75,0,1),np.clip(t*1.5,0,1)],-1); Image.fromarray((c*255).astype('u1')).filter(ImageFilter.GaussianBlur(.8)).save('../jeu/tex/eclair.png')
