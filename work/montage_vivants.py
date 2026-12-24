"""Découpe à l’image des rushes Godot. Le MJPEG ne dépend pas des images voisines."""
from pathlib import Path
import subprocess as sp
import re, json, sys, shutil
base=Path(__file__).resolve().parents[1]
film=base/"work/film"
tests=base/"work/tests"
journal=(tests/"m4-film/prise.log").read_text(encoding="utf-8",errors="replace")
departs={int(k):int(v) for k,v in re.findall(r"PLAN (\d+) DEBUT (\d+)",journal)}
assert "FIN 2400" in journal and len(departs)==10 and "ERROR:" not in journal
source=film/"vivants.avi"
ff=["ffmpeg","-v","error","-nostdin","-y","-threads","3"]
# Les césures sont comptées en images, à 24 Hz.
choix=[(0,8,156),(1,76,132),(9,39,156),(6,36,156),(8,80,108),
       (7,28,108),(2,15,132),(3,42,144),(4,6,156),(5,5,192)]
assert sum(x[2] for x in choix)==1440
reprises={}
raccords=film/"raccords.avi"
if raccords.exists() and raccords.stat().st_mtime>source.stat().st_mtime:
    journal=(tests/"m4-raccords/prise.log").read_text(encoding="utf-8",errors="replace")
    reprises={int(k):int(v) for k,v in re.findall(r"PLAN (\d+) DEBUT (\d+)",journal)}
    assert "FIN 960" in journal and set(reprises)=={3,6,8,9} and "ERROR:" not in journal
def extrait(i,start,n):
    video=raccords if i in reprises else source
    numero=reprises.get(i,departs[i])+start
    return ["-ss",f"{numero/24:.7f}","-i",str(video),"-frames:v",str(n),"-an"]
if "lecture" in sys.argv:
    d=tests/"lecture"
    d.mkdir(exist_ok=True)
    for k,i in enumerate([2,0,9,4,1,6,3,5],1):
        # Huit fichiers anonymes de 240 images, puis un échantillonnage régulier pour la relecture.
        dest=d/f"{k:02}.mp4"
        sp.run(ff+extrait(i,0,240)+["-vf","scale=768:432","-c:v","libx264","-preset","veryfast","-threads","3","-crf","20",str(dest)],check=True)
        sp.run(ff+["-i",str(dest),"-vf","fps=2,scale=360:-2,tile=4x5","-frames:v","1","-q:v","3",str(dest.with_suffix(".jpg"))],check=True)
    print("8 séquences de 240 images")
else:
    sp.run([sys.executable,"-B",str(base/"work/son_vivants.py")],check=True)
    dest=film/"vivants.mp4"
    for passe in (1,2):
        c=ff+["-f","mjpeg","-framerate","24","-i","pipe:0"]
        if passe==2: c+=["-i",str(film/"vivants.wav")]
        c+=["-map","0:v:0","-vf","scale=1280:720:flags=lanczos,format=yuv420p","-c:v","libx264","-b:v","3350k","-threads","5","-g","48","-pass",str(passe),"-passlogfile",str(film/"vivants"),"-preset","fast"]
        c+=["-an","-f","null","-"] if passe==1 else ["-map","1:a:0","-c:a","aac","-b:a","144k","-movflags","+faststart",str(dest)]
        with sp.Popen(c,stdin=sp.PIPE) as encodeur:
            for i,debut,n in choix:
                with sp.Popen(ff+extrait(i,debut,n)+["-c:v","copy","-f","mjpeg","-"],stdout=sp.PIPE) as lecture:
                    shutil.copyfileobj(lecture.stdout,encodeur.stdin,1<<18)
                    assert lecture.wait()==0
            encodeur.stdin.close()
            assert encodeur.wait()==0
    rapport=sp.check_output(["ffprobe","-v","error","-show_entries","stream=codec_name,nb_frames,duration,width,height:format=duration,size","-of","json",str(dest)])
    print(rapport.decode())
    meta=json.loads(rapport)
    assert int(meta["streams"][0]["nb_frames"])==1440 and abs(float(meta["format"]["duration"])-60)<.01 and dest.stat().st_size<28000000
    sp.run(ff+["-xerror","-i",str(dest),"-f","null","-"],check=True)
    sp.run(ff+["-i",str(dest),"-vf","fps=1/2,scale=320:180,tile=5x6","-frames:v","1","-q:v","2",str(film/"examen.jpg")],check=True)
    (tests/"m4-media.json").write_bytes(rapport)
    shutil.copyfile(dest,base/"outputs/Bois de Veille.mp4")
