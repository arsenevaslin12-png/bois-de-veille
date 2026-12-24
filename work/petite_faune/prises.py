"""Reproduire la sélection des courtes prises CC0, sans aucune synthèse."""
import pathlib, requests, subprocess, sys
import numpy as np

racine = pathlib.Path(__file__).resolve().parents[2]
tmp = racine/'work'/'petite_faune'/'ecoute'
tmp.mkdir(parents=True, exist_ok=True)
fichiers = racine/'jeu'/'bosquet'
fichiers.mkdir(parents=True, exist_ok=True)
taxons = dict(mesange='Parus major', pic='Dendrocopos major', chouette='Strix aluco',
              ecureuil='Sciurus vulgaris', corneille='Corvus corone')
observations = [418948729,418592468,416691566,409405185,407812880,
                410052974,404257021,401839777,401562798,398393409,
                420570937,418995605,416758968,415644749,415292227,
                133805354,419492891,419492568]

def charger(identifiants):
    q = requests.get('https://api.inaturalist.org/v1/observations/'+','.join(map(str,identifiants)),timeout=30)
    q.raise_for_status()
    for o in q.json()['results']:
        if o['taxon']['name'] not in taxons.values(): continue
        s = o['sounds'][0]
        if s['license_code']!='cc0': continue
        obs = o['id']
        fichier = tmp/f'{obs}.wav'
        if fichier.exists(): continue
        print(obs,o['taxon']['name'],o['user']['name'] or o['user']['login'],s['id'],s['license_code'],flush=True)
        with requests.get(s['file_url'], stream=True, timeout=30) as f:
            f.raise_for_status()
            if int(f.headers.get('Content-Length',0))>18_000_000: continue
            src = tmp/'source'
            src.write_bytes(f.content)
            wav = subprocess.run(['ffmpeg','-loglevel','error','-i',str(src),'-ar','24000','-ac','1','-t','50','-f','s16le','pipe:1'],stdout=subprocess.PIPE,check=True).stdout
            src.unlink()
            if not wav: continue
            signal=np.frombuffer(wav,dtype='<i2').astype(float)
            print('  secondes',round(len(signal)/24000,2), 'max', round(abs(signal).max()),flush=True)
            subprocess.run(['ffmpeg','-v','error','-f','s16le','-ar','24000','-ac','1','-i','pipe:0','-y',str(fichier)],input=wav,check=True)

if __name__=='__main__' and 'sources' in sys.argv:
    charger(observations)

# Identifiant de l'observation, début/fin de l'extrait en s, coupe-bas en Hz.
prises = {
    'mesange1': (409405185, 0.06, 3.18, 1800),
    'mesange2': (416691566, 1.47, 4.65, 2000),
    'mesange3': (418948729, 5.84, 6.95, 2200),
    'pic1': (401562798, 0.06, 3.18, 650),
    'pic2': (410052974, 4.10, 7.52, 800),
    'chouette1': (415292227, 0.12, 2.67, 380),
    'chouette2': (416758968, 1.06, 2.05, 480),
    'chouette3': (420570937, 7.72, 9.10, 270),
}
if __name__=='__main__':
    for nom,(obs,debut,fin,fc) in prises.items():
        filtre = f'highpass=f={fc},highpass=f={fc},afade=t=in:d=0.075,afade=t=out:st={fin-debut-.12}:d=0.12'
        audio = subprocess.check_output(['ffmpeg','-loglevel','error','-ss',str(debut),'-to',str(fin),'-i',str(tmp/f'{obs}.wav'),
                                         '-af',filtre,'-ar','24000','-ac','1','-f','f32le','pipe:1'])
        signal = np.frombuffer(audio,dtype='<f4')
        # Conserver la dynamique, une seule atténuation par enregistrement.
        resultat = (signal * (25800./abs(signal).max())).astype('<i2')
        print(nom, 'durée',len(resultat)/24000, 'RMS dBFS', round(20*np.log10(np.std(resultat)/32768.),2))
        (fichiers/(nom+'.bin')).write_bytes(resultat.tobytes())
