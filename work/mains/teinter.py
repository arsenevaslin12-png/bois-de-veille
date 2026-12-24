# Recolore le gant de Valve (BSD-3) en cuir de trappeur : on garde coutures, plis et usure.
import sys,numpy as np
from PIL import Image,ImageFilter
S,O=sys.argv[1:3]
im=np.asarray(Image.open(f'{S}/vr_glove_color.jpg').convert('RGB')).astype(float)/255
l=im@[.3,.55,.15]; sat=im.max(2)-im.min(2); bleu=np.clip((im[...,2]-im[...,0])*9,0,1)*np.clip((l-.14)*7,0,1)
bleu=np.asarray(Image.fromarray((bleu*255).astype('uint8')).filter(ImageFilter.GaussianBlur(2.2)))/255.
rng=np.random.default_rng(4)
def bruit(n): 
    t=Image.fromarray((rng.random((n,n))*255).astype('uint8')).resize((1024,1024),Image.BICUBIC); return np.asarray(t)/255.
usure=(bruit(9)*.5+bruit(31)*.3+bruit(120)*.2)
grain=bruit(512)*.5+bruit(256)*.5
# dessus : daim fauve ; paume : cuir brun plus sombre et gras
daim=np.array([.47,.29,.155]); paume=np.array([.23,.135,.075])
lb=l/np.maximum(np.asarray(Image.fromarray((l*255).astype('uint8')).filter(ImageFilter.GaussianBlur(40)))/255.,.05)
v=np.clip(lb,.35,1.9)[...,None]
c=(daim*(1-0)+0)*bleu[...,None]+paume*(1-bleu[...,None])
c=c*(.42+.58*v)*(.78+.5*usure[...,None])*(.93+.14*grain[...,None])
# traits clairs du dessin d'origine : ce sont les coutures en fil écru
fil=np.clip((l-.38)*6,0,1)*(1-bleu)*np.clip(1-sat*8,0,1)
c=c*(1-fil[...,None]*.7)+np.array([.62,.53,.38])*fil[...,None]*.7
Image.fromarray((np.clip(c,0,1)**(1/1.0)*255).astype('uint8')).save(f'{O}/gant_couleur.jpg',quality=93)
r=.62+.22*usure+.10*bleu-.10*(1-bleu)*(1-usure); orm=np.stack([np.clip(.55+.45*np.clip(lb,.4,1),0,1),np.clip(r,0,1),np.zeros_like(r)],2)
Image.fromarray((orm*255).astype('uint8')).save(f'{O}/gant_orm.jpg',quality=92)
n=Image.open(f'{S}/vr_glove_normal.png').convert('RGB'); print(n.size); n.resize((1024,1024),Image.LANCZOS).save(f'{O}/gant_normale.png')
