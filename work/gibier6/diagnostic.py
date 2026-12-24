"""Projection des textures des crânes sur les deux profils, avant traitement."""
from pelage import *
def mesurer(a):
    p=a.p
    m=a.g['materials'][0]['pbrMetallicRoughness']
    image=a.g['images'][a.g['textures'][m['baseColorTexture']['index']]['source']]
    view=a.g['bufferViews'][image['bufferView']]
    data=a.bin[view['byteOffset']:view['byteOffset']+view['byteLength']]
    texture=np.asarray(Image.open(io.BytesIO(data)).convert('RGB'))
    iz,iy,largeur={'cerf':(.762,1.56,.55),'biche':(.762,1.56,.55),'loup':(.6,.861,.33),'lievre':(.139,.318,.156),'renard':(.456,.56,.248),'sanglier':(.592,.53,.683)}[a.e]
    x,y,z=a.pts.T
    N=440
    ecran=np.stack([(z-iz)*N/largeur+N/2,N/2-(y-iy)*N/largeur],axis=1)
    profil=np.zeros((N,2*N,3),np.uint8)
    for cote,face in enumerate([-1,1]):
        depth=np.full((N,N),-999.)
        picture=profil[:,N*cote:N*(cote+1)]
        for t in a.faces:
            q=ecran[t]
            x0,y0=np.maximum(0,np.floor(q.min(0)).astype(int))
            x1,y1=np.minimum(N,np.ceil(q.max(0)).astype(int)+1)
            if x0>=x1 or y0>=y1:continue
            u,v=q[1:]-q[0]
            det=u[0]*v[1]-u[1]*v[0]
            if abs(det)<.001: continue
            j,i=np.mgrid[y0:y1,x0:x1]
            r=i-q[0,0];s=j-q[0,1]
            b=(v[1]*r-v[0]*s)/det
            c=(u[0]*s-u[1]*r)/det
            w=np.stack([1-b-c,b,c],-1)
            plus=(w@x[t])*face
            mask=(w.min(-1)>=-1.e-6)&(plus>depth[j,i])
            i=i[mask];j=j[mask];w=w[mask]
            depth[j,i]=plus[mask]
            uv=w@a.a['TEXCOORD_0'][t]
            rgb=texture[(uv[:,1]*texture.shape[0]).astype(int)%texture.shape[0],(uv[:,0]*texture.shape[1]).astype(int)%texture.shape[1]].astype(float)
            if 'COLOR_0' in a.a:
                col=a.a['COLOR_0'][t,:3].astype(float)
                if np.max(col)>2: col/=65535
                rgb*=np.power((w@col).clip(0,1),.45)
            picture[j,i]=np.clip(rgb,0,255).astype(np.uint8)
        np.save(SORTIE/(a.e+str(cote)+'-profondeur.npy'),depth*face)
    im=Image.fromarray(profil)
    draw=ImageDraw.Draw(im)
    for cote in range(2):
        for k in range(0,N,50):
            draw.text((k+N*cote,5),str(k),fill='red')
            draw.text((5+N*cote,k),str(k),fill='red')
    im.save(SORTIE/(a.e+'-detail-face.png'))
for e in ['cerf','loup','lievre','renard']:
    mesurer(Animal(e))
