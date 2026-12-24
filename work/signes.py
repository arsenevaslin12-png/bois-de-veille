# les trois signes à l'ocre, tracés au doigt
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
r=np.random.default_rng(9); N=384
def trait(d,P,w=22):
    P=np.array(P,float); n=70; t=np.linspace(0,len(P)-1,n*(len(P)-1)); i=np.minimum(t.astype(int),len(P)-2); q=P[i]+(P[i+1]-P[i])*(t-i)[:,None]; q+=np.cumsum(r.normal(0,.5,q.shape),0)*.5
    for k,(x,y) in enumerate(q): e=max(3,w*(.75+.35*np.sin(k*.09+1)+.12*r.normal())); d.ellipse([x-e/2,y-e/2,x+e/2,y+e/2],fill=255)
def cercle(cx,cy,a,b,s=0,e=6.6): return [(cx+a*np.cos(s+u),cy+b*np.sin(s+u)) for u in np.linspace(0,e,26)]
for nom,L in {'ocre_oeil':[cercle(192,190,130,74),cercle(192,190,34,34),[(192,20),(192,92)],[(192,292),(192,360)]],'ocre_dents':[[(50,110),(110,290),(160,120),(210,300),(262,118),(330,285)],[(40,70),(340,62)]],'ocre_main':[[(192,330),(186,225)],[(186,225),(92,150)],[(186,225),(150,62)],[(188,222),(208,48)],[(190,225),(272,74)],[(192,236),(320,196)]]}.items():
    im=Image.new('L',(N,N)); d=ImageDraw.Draw(im); [trait(d,p,20 if nom!='ocre_main' else 30) for p in L]
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(2)))/255.; g=np.asarray(Image.fromarray((r.random((96,96))*255).astype('u1')).resize((N,N),3))/255.; f=r.random((N,N)); a=a*np.clip(.35+1.1*g,0,1)*(.72+.28*f); c=np.full((N,N,4),255,'u1'); c[...,3]=(a*255).astype('u1'); Image.fromarray(c).save(f'../jeu/tex/{nom}.png')
