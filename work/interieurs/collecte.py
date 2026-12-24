"""Lot de modèles publiés sur Poly Haven, sans compte. Ne garder que la version 1k."""
import pathlib as pl, requests, hashlib, json, concurrent.futures as cf, time
racine=pl.Path(__file__).resolve().parents[2]
cache=racine/'work/interieurs/bruts'
cache.mkdir(parents=True,exist_ok=True)
modeles="""rubber_boots vintage_electric_kettle vintage_radio_transceiver vintage_telephone_wall_clock binder_notebook alarm_clock_01 metal_toolbox adjustable_wrench wooden_cutting_board wooden_spoon painted_wooden_bench throw_pillows_01 handsaw_wood carved_wooden_plate food_apple_01 vintage_suitcase portable_generator wooden_broom industrial_wall_lamp""".split()
textures={'coated_pine':'pin','dark_wood':'noyer','old_wooden_floor_02':'parquet','distressed_painted_planks':'lambris'}
def lire(url):
    for i in range(3):
        try:
            r=requests.get(url,timeout=22,headers={'User-Agent':'BoisDeVeille/1.0 Interior CC0 assets'})
            r.raise_for_status()
            return r
        except requests.RequestException:
            if i==2:raise
            time.sleep(i+1)
def prendre(d,f):
    if f.is_file() and hashlib.md5(f.read_bytes()).hexdigest()==d['md5']:return
    if not d['url'].startswith('https://dl.polyhaven.org/file/ph-assets/'): raise ValueError(d['url'])
    if d['size']>25_000_000: raise ValueError('fichier trop gros')
    data=lire(d['url']).content
    assert hashlib.md5(data).hexdigest()==d['md5']
    f.parent.mkdir(parents=True,exist_ok=True)
    f.write_bytes(data)
def lot(n):
    try:
        meta=lire('https://api.polyhaven.com/info/'+n).json()
        assert meta['type']==(2 if n in modeles else 1)
        fichiers=lire('https://api.polyhaven.com/files/'+n).json()
        if n in modeles:
            g=fichiers['gltf']['1k']['gltf']
            dest=cache/n
            prendre(g,dest/(n+'.gltf'))
            for chemin,d in g['include'].items():
                assert (dest/chemin).resolve().is_relative_to(dest)
                prendre(d,dest/chemin)
        else:
            for canal,ext in [('Diffuse',''),('nor_gl','_n')]:
                prendre(fichiers[canal]['1k']['jpg'],racine/'jeu/tex'/(textures[n]+ext+'.jpg'))
        print(n,meta.get('dimensions'),meta.get('polycount'),flush=True)
        return {'id':n,'nom':meta['name'],'auteurs':list(meta['authors']),'url':'https://polyhaven.com/a/'+n,'licence':'CC0 1.0','source':'https://polyhaven.com/license'}
    except Exception as exc:print('ECHEC',n,repr(exc),flush=True)
if __name__=='__main__':
    with cf.ThreadPoolExecutor(4) as pool:
        lots=[q for q in pool.map(lot,modeles+list(textures)) if q]
    (cache.parent/'sources.json').write_text(json.dumps(lots,ensure_ascii=False,indent=2),encoding='utf8')
