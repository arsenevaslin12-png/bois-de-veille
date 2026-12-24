"""Audit des quatre GLB produits, avant leur import dans Godot."""
from fabrique import W,RACINE,table,charger,np
src,b=charger(RACINE/"jeu/modeles/trappeur.glb")
a=table(src,b,src["skins"][0]["inverseBindMatrices"])
for nom in sorted(W.glob("trappeur_*.glb")):
    d,buf=charger(nom)
    assert src["nodes"]==d["nodes"] and src["skins"]==d["skins"]
    assert np.array_equal(a,table(d,buf,d["skins"][0]["inverseBindMatrices"]))
    assert all("uri" not in im for im in d["images"])
    n=0
    for p in d["meshes"][0]["primitives"]:
        el={k:table(d,buf,t) for k,t in p["attributes"].items()}
        assert all(np.isfinite(q).all() for q in el.values())
        assert len({len(q) for q in el.values()})==1
        assert np.all(table(d,buf,p["indices"])<len(el["POSITION"]))
        assert np.all(el["JOINTS_0"]<len(d["skins"][0]["joints"]))
        mat=d["materials"][p["material"]]["name"]
        if mat.startswith("BV_"):
            assert np.allclose(el["WEIGHTS_0"].sum(axis=1),1.,atol=.00005)
            normales=np.linalg.norm(el["NORMAL"],axis=1)
            if np.abs(normales-1).max()>.0001:print("normales",mat,(np.abs(normales-1)>.0001).sum(),normales.min(),normales.max())
            assert np.allclose(normales,1.,atol=.001)
            n+=1
    print(nom.name,"OK, squelette et poses de liaison identiques, 53 os, surfaces ajoutées",n)
