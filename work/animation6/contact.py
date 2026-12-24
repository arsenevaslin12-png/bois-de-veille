from pathlib import Path
from PIL import Image,ImageDraw
import sys
d=Path("work/tests/cinema6")/sys.argv[1]
f=sorted(d.glob("*.png" if sys.argv[1]=="album" else "*.jpg"))
if len(sys.argv)>2: f=[x for x in f if x.name.startswith(sys.argv[2])]
cols=3 if len(f)<30 else 6
ww=464 if cols==3 else 266
hh=round(ww*9/16)
im=Image.new("RGB",(ww*cols,(hh+17)*((len(f)+cols-1)//cols)),"#1d2224")
draw=ImageDraw.Draw(im)
for i,p in enumerate(f):
    x,y=ww*(i%cols),(hh+17)*(i//cols)
    with Image.open(p) as a: im.paste(a.resize((ww,hh)),(x,y))
    draw.text((x+4,y+hh+1),p.stem,fill="white")
im.save(d.parent/(sys.argv[1]+"-contact.jpg"),quality=89)
