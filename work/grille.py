import sys
from PIL import Image,ImageDraw
D='C:/Users/maxva/Projets/Agents-IA/Claude Code/bois-de-veille-voix/work/work/tests/'
o,l,n=sys.argv[1],sys.argv[2].split(','),int(sys.argv[3]); T=(1920//n,1080//n); I=Image.new('RGB',(T[0]*n,T[1]*((len(l)+n-1)//n)))
for i,x in enumerate(l): I.paste(Image.open(D+'e-'+x+'.png').convert('RGB').resize(T),(T[0]*(i%n),T[1]*(i//n))); ImageDraw.Draw(I).text((T[0]*(i%n)+6,T[1]*(i//n)+4),x,fill=(255,60,60))
I.save(o,quality=88)
