"""Contrôle logiciel des GLB exportés. Z-buffer orthographique, éclairage diffus et spéculaire."""
from fabrique import W,charger,table,unitaire,Image,io,np,cv2,struct
import sys
def raster(xy,faces,taille):
    xy3=xy[faces,:,:] if xy.ndim>2 else xy[faces]
    debut=np.maximum(0,np.floor(xy3[:,:,:2].min(axis=1)).astype(int))
    fin=np.minimum(taille-1,np.ceil(xy3[:,:,:2].max(axis=1)).astype(int))
    largeur=np.prod(np.maximum(0,fin-debut+1),axis=1)
    p=xy3[:,0,:2]; u=xy3[:,1,:2]-p; v=xy3[:,2,:2]-p
    den=u[:,0]*v[:,1]-u[:,1]*v[:,0]
    largeur[np.abs(den)<1.e-6]=0
    idx=np.repeat(np.arange(len(faces)),largeur)
    if not len(idx):return None
    local=np.arange(len(idx))-np.repeat(largeur.cumsum()-largeur,largeur)
    dy,dx=np.divmod(local,fin[idx,0]-debut[idx,0]+1)
    x=debut[idx,0]+dx;y=debut[idx,1]+dy
    a=x+.5-p[idx,0];b=y+.5-p[idx,1]
    h=(a*v[idx,1]-b*v[idx,0])/den[idx]
    k=(b*u[idx,0]-a*u[idx,1])/den[idx]
    ok=(h>=0)&(k>=0)&(h+k<=1.)
    return y[ok],x[ok],idx[ok],np.c_[1.-h[ok]-k[ok],h[ok],k[ok]]

def rendu(i,theta=0.,size=640):
    d,b=charger(W/f"trappeur_{i+1}.glb")
    inv=table(d,b,d['skins'][0]['inverseBindMatrices']).reshape((-1,4,4)).transpose(0,2,1)[44]
    zbuf=np.full((size,size),-999.)
    u=np.deg2rad(theta)
    M=np.array([[np.cos(u),0.,np.sin(u)],[0.,1.,0.],[-np.sin(u),0.,np.cos(u)]])
    couleur=np.full((size,size,3),[.039,.051,.056])
    for a in d['meshes'][0]['primitives']:
        at=a['attributes'];mat=d['materials'][a['material']]
        p=table(d,b,at['POSITION'])@inv[:3,:3].T+inv[:3,3]
        if p[:,1].max()<-.15:continue
        n=unitaire(table(d,b,at['NORMAL'])@M.T)
        xy=p@M.T
        xy[:,:2]=(xy[:,:2]-[0,.070])*[size/.412,-size/.412]+size/2.
        f=table(d,b,a['indices']).reshape((-1,3))
        q=raster(xy,f,size)
        if q is None:continue
        y,x,idx,w=q
        def interp(t):
            return np.einsum("ni,nij->nj",w,t[f[idx]])
        z=interp(xy[:,2:])[:,0]
        np.maximum.at(zbuf,(y,x),z)
        ok=z==zbuf[y,x]
        if not ok.any():continue
        x,y,idx,w=x[ok],y[ok],idx[ok],w[ok]
        nor=unitaire(interp(n))
        pbr=mat['pbrMetallicRoughness']
        color=np.array(pbr.get("baseColorFactor",[1.,1.,1.,1.])[:3],dtype=float)[None].repeat(len(x),axis=0)
        if "baseColorTexture" in pbr and "TEXCOORD_0" in at:
            tex=d['textures'][pbr["baseColorTexture"]["index"]]
            im=d["images"][tex["source"]]; view=d["bufferViews"][im["bufferView"]]
            image=np.asarray(Image.open(io.BytesIO(b[view["byteOffset"]:view["byteOffset"]+view["byteLength"]])).convert("RGB"))
            uv=interp(table(d,b,at["TEXCOORD_0"]))%1.
            rgb=image[(uv[:,1]*image.shape[0]).astype(int),(uv[:,0]*image.shape[1]).astype(int)]/255.
            color*=rgb**2.2
        if "COLOR_0" in at:color*=interp(table(d,b,at["COLOR_0"]))[:,:3]
        key=unitaire(np.array([-.65,.70,.87]))
        sun=np.maximum(0,nor@key)
        rim=np.maximum(0,nor@unitaire(np.array([.78,.7,-.4])))
        diffuse=(.31+.095*nor[:,1:2])*np.array([.86,.97,1.08])+sun[:,None]*[1.13,1.03,.96]+rim[:,None]*[.28,.34,.47]
        rug=pbr.get("roughnessFactor",.85)
        h=unitaire(key+np.array([.0,.0,1.]))
        spec=np.maximum(0.,nor@h)**(9./rug**2)*(.032/max(rug,.2))*(1.-rug)
        couleur[y,x]=color*diffuse+spec[:,None]
    return np.clip(couleur**(1./2.2)*255.,0,255).astype("u1")
if __name__=="__main__":
    for angle in [float(q) for q in sys.argv[1:]] or [0.,43.]:
        q=np.hstack([rendu(i,angle,640) for i in range(4)])
        Image.fromarray(q).resize((2048,512),Image.Resampling.LANCZOS).save(W/f"controle_{int(angle)}.png")
