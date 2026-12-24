import sys
from PIL import Image
out,cols,*fs=sys.argv[1:]; cols=int(cols); ims=[Image.open(f).convert('RGB') for f in fs]; w=720; ims=[i.resize((w,int(i.height*w/i.width))).crop((0,0,w,min(1100,int(i.height*w/i.width)))) for i in ims]
rows=[ims[i:i+cols] for i in range(0,len(ims),cols)]; H=sum(max(i.height for i in r)+8 for r in rows); m=Image.new('RGB',(w*cols+8*cols,H),'#888'); y=0
for r in rows:
    x=0
    for i in r: m.paste(i,(x,y)); x+=w+8
    y+=max(i.height for i in r)+8
m.save(out)
