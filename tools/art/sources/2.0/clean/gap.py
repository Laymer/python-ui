"""BarsFade.tga: the same with a soft edge, for ornaments above and below the bars.
BarsGap.tga: the mask that keeps name, health and mana free of the ring around the portrait (UnitArt.lua). Run in the repository."""
import sys
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image
sys.path[:0]=['tools/art']
import build
y,x=np.mgrid[:64,:128]; d=np.minimum.reduce([x,127-x,y,63-y]); a=np.full((64,128,4),255,np.uint8); a[...,3]=np.clip(255-(d-1)*128,0,255)
f=np.clip(np.minimum(np.minimum(x,127-x)/10,np.minimum(y,63-y)/5.2),0,1); g=a.copy(); g[...,3]=np.round(255*(1-f*f*(3-2*f)))
for n,a in (('BarsGap',a),('BarsFade',g)): b=BytesIO(); Image.fromarray(a).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(Path('PythonUI/Media/Shared')/f'{n}.tga',b.getvalue())
