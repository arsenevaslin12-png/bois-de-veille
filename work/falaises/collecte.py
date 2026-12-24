import requests, json, hashlib, sys, pathlib
D=pathlib.Path(__file__).parent
session=requests.Session()
session.headers.update({'User-Agent':'Forest-Cliff-Asset-Import/1.0'})
for k in sys.argv[1:]:
 r=session.get('https://api.polyhaven.com/files/'+k,timeout=20); r.raise_for_status()
 info=r.json()['gltf']['2k']['gltf']
 for f,v in [(k+'.gltf',info),*list(info['include'].items())]:
  if '_arm_' in f: continue
  fn=D/pathlib.Path(f).name
  if fn.exists() and hashlib.md5(fn.read_bytes()).hexdigest()==v['md5']: continue
  for attempt in range(3):
   a=session.get(v['url'],timeout=60)
   if a.ok and hashlib.md5(a.content).hexdigest()==v['md5']:
    fn.write_bytes(a.content);print(fn.name,len(a.content),flush=True);break
   print(a.status_code, a.url, len(a.content),flush=True)
  else:raise RuntimeError(f)
 print(json.loads((D/(k+'.gltf')).read_text())['nodes'])
