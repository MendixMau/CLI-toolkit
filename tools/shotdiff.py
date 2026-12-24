# tools/shotdiff.py <old run> <new run> : pages whose pictures differ between two look runs (share of changed pixels, above 0.02 %)
import sys,glob,os
from PIL import Image,ImageChops
a,b=sys.argv[1:3]; n=same=0; d=[]
for f in sorted(glob.glob(b+'/shots/*/*/*.png')):
    r=os.path.relpath(f,b); o=os.path.join(a,r); n+=1
    if not os.path.exists(o): d.append((r,'new')); continue
    x,y=Image.open(o).convert('RGB'),Image.open(f).convert('RGB')
    if x.size!=y.size: d.append((r,f'size {x.size} -> {y.size}')); continue
    k=ImageChops.difference(x,y).convert('L').point(lambda v:255 if v>24 else 0); p=100*k.histogram()[255]/(x.size[0]*x.size[1])
    if p>0.02: d.append((r,f'{p:.2f} % in {k.getbbox()}'))
    else: same+=1
print(f'{same} of {n} pictures are the same'); [print(*z) for z in d]
