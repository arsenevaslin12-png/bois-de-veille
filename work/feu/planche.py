import numpy as np,sys
from PIL import Image,ImageFilter
E,S=sys.argv[1:3]
a=np.load(E).astype('f4'); s=a[...,0]/a[...,0].max(); f=.55*s+.45*(a[...,1]/a[...,1].max())*np.clip(s*9,0,1); print(f.shape)
prof=f.mean(0).sum(1); print('hauteurs',[round(float(x),2) for x in prof[::8]])
n=64; m=16; im=f[:n+m].copy()
for k in range(m): w=k/m; im[k]=im[k]*w+f[n+k]*(1-w) # raccord : la fin se fond dans le début
im=im[:n]
v=im/np.percentile(im,99.6); lig=np.where(v.max((0,2))>.05)[0]; col=np.where(v.max((0,1))>.05)[0]; print('cadre',lig[0],lig[-1],col[0],col[-1]); v=v[:,lig[0]:lig[-1]+1,max(0,col[0]-2):col[-1]+3]; v=np.clip(v,0,1.15)
# cadrer : on garde la partie utile, bas collé au bord
H=v.shape[1]; W=v.shape[2]; print(H,W)
T=(128,256); g=np.zeros((8*T[1],8*T[0]),'f4')
for i in range(n):
    q=Image.fromarray(v[i]).resize(T,Image.BICUBIC); q=np.asarray(Image.fromarray((np.clip(q,0,1)*255).astype("uint8")).filter(ImageFilter.GaussianBlur(.9))).astype("f4")/255
    y=np.linspace(0,1,T[1])[:,None]; x=np.linspace(-1,1,T[0])[None,:]; q*=np.clip((1-np.abs(x))/.16,0,1)*np.clip(y/.05,0,1)
    r,c=divmod(i,8); g[r*T[1]:(r+1)*T[1],c*T[0]:(c+1)*T[0]]=q
g=np.clip(g,0,1); Image.fromarray((g**.62*255).astype('uint8')).save(S)
t=np.clip(g,0,1)[...,None]
rampe=np.array([[0,0,0],[.35,.03,0],[.95,.22,.02],[1,.55,.12],[1,.86,.48]]); k=np.linspace(0,1,5); c=np.stack([np.interp(g,k,rampe[:,j]) for j in range(3)],-1); Image.fromarray((c*255).astype('uint8')).resize((768,1536)).crop((0,0,768,760)).save(S.replace('.png','-apercu.jpg'))
