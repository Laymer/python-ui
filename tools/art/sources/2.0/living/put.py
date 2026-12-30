"""Writes the eyelids and movements into the addon: Media/<Class>/<Spec>/EyeLids.tga, Living.tga and Skins/LivingData.lua. Run in the repository."""
import os,sys
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,'tools/art',H+'/../clean']
import build
from lids import EYES,lids
from moves import L,living
from bold import bold
SRC=dict(barCaps=256,minimapFlanks=256,windowCrest=256,minimapCrest=512,portraitRing=512)
A=Path('PythonUI'); T=build.themes_by_id(); n=lambda v:f'{round(v,4):g}'
def save(im,p): b=BytesIO(); im=(bold(np.asarray(im).astype(np.float32)/255)*255+.5).astype(np.uint8); Image.fromarray(build.pack(im)).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(p,b.getvalue())
path=lambda t,f:'Interface/AddOns/PythonUI/'+(build.folder(t)/f).as_posix()
out=['-- Made by put.py of the art: where the large eyes are, and what moves on the figures at both ends of the action bar.',
 '-- Every number is a part of the size of its picture. Key: the picture below it. Living.lua draws it.','local _, ns = ...','','ns.LivingData = {']
for k in sorted(L):
    t=T[k]; f=A/build.folder(t); eyes={}
    if k in EYES:
        im,rows=lids(k); save(im,f/'EyeLids.tga'); h=im.height//128
        for piece,x,y,r in rows: s=SRC[piece]; eyes[piece]=f'x = {n(x/s)}, y = {n(y/s)}, size = {n(128/s)}, top = {n(r/h)}, bottom = {n((r+1)/h)}'
    im,layers=living(k,Image.open(f'{os.environ["PIECES"]}/{k}/barCaps.png').convert('RGBA'))
    if layers: save(im,f/'Living.tga')
    else: (f/'Living.tga').unlink(missing_ok=True)
    for piece in sorted(set(eyes)|({'barCaps'} if layers else set())):
        out.append(f'\t["{path(t,build.cap(piece)+".tga")}"] = {{')
        if piece in eyes: out.append(f'\t\tlids = "{path(t,"EyeLids.tga")}", {eyes[piece]},')
        if piece=='barCaps' and layers:
            out.append(f'\t\tpicture = "{path(t,"Living.tga")}",')
            for l in layers:
                c=l['cell']; i=c-1
                box=(l['x']/512,(l['x']+l['w'])/512,l['y']/256,(l['y']+l['h'])/256) if c==0 else (.5+i%2*.25,.75+i%2*.25,i//2*.5,.5+i//2*.5)
                out.append('\t\t{ '+', '.join(f'{a} = {n(v)}' for a,v in dict(x=l['x']/256,y=l['y']/256,w=l['w']/256,h=l['h']/256,left=box[0],right=box[1],up=box[2],down=box[3],dx=l['dx']/256,dy=l['dy']/256,spin=l['spin'],time=l['t'],delay=l['delay'],wait=l['wait'],peak=l['peak']).items() if v or a not in ('dx','dy','spin','delay','wait'))+(', add = true' if l['add'] else '')+' },')
        out.append('\t},')
out+=['}','']; (A/'Skins/LivingData.lua').write_bytes('\n'.join(out).encode()); print(len(L),'specs,',len(EYES),'with eyes')
