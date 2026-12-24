import sys,glob,re,os
from PIL import Image,ImageDraw
d,o,noms,n=sys.argv[1],sys.argv[2],sys.argv[3].split(','),int(sys.argv[4]); F=[f for x in noms for f in sorted(glob.glob(f'{d}/{x}-*.jpg'),key=lambda f:int(re.findall(r'-(\d+)\.jpg',f)[0]))]
T=(1920//n,1080//n); I=Image.new('RGB',(T[0]*n,T[1]*((len(F)+n-1)//n)))
for i,f in enumerate(F): I.paste(Image.open(f).resize(T),(T[0]*(i%n),T[1]*(i//n))); ImageDraw.Draw(I).text((T[0]*(i%n)+5,T[1]*(i//n)+3),os.path.basename(f)[:-4],fill=(255,70,70))
I.save(o,quality=86); print(len(F))
