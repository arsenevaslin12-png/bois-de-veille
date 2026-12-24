import sys,glob,re; from PIL import Image,ImageDraw
D='film/'+(sys.argv[3] if len(sys.argv)>3 else 'garde')+'/'; pl=sys.argv[1].split(','); col=int(sys.argv[2]); W=1920//col; H=W*9//16; L=[]
for p in pl: L+=sorted(glob.glob(D+p+'-*.jpg'),key=lambda f:int(re.findall(r'-(\d+)\.jpg',f)[0]))
I=Image.new('RGB',(W*col,H*((len(L)+col-1)//col)))
for i,f in enumerate(L): I.paste(Image.open(f).resize((W,H)),(W*(i%col),H*(i//col))); ImageDraw.Draw(I).text((W*(i%col)+5,H*(i//col)+H-14),f[len(D):-4],fill=(255,80,80))
I.save(D+'p.png')
