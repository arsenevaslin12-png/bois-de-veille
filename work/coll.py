import glob,sys
from PIL import Image
L=sorted(glob.glob('tests/'+sys.argv[1])); n=int(sys.argv[2]); w=1920//n; h=w*9//16; print(len(L)); I=Image.new('RGB',(1920,h*((len(L)+n-1)//n)))
for i,f in enumerate(L): a=Image.open(f).convert('RGB'); a.thumbnail((w,h)); I.paste(a,(w*(i%n),h*(i//n)))
I.save('tests/g.jpg',quality=90)
