"""The looks of the classes without a specialization: their colored haze looked like a glow. It becomes calm, dark smoke. Run in the repository."""
import subprocess,sys; from io import BytesIO; from pathlib import Path
import numpy as np; from PIL import Image
sys.path[:0]=['tools/art']; import build
BASE='fec6422'
for c in 'Druid Hunter Mage Paladin Priest Rogue Shaman Warlock Warrior'.split():
    for n in ('BarSmoke','MinimapSmoke'):
        f=f'PythonUI/Media/{c}/Default/{n}.tga'; a=np.asarray(Image.open(BytesIO(subprocess.check_output(['git','show',f'{BASE}:{f}']))).convert('RGBA'),np.float32)/255
        l=(a[...,:3]@[.3,.59,.11])[...,None]; rgb=(l*.55+a[...,:3]*.45)*.3; rgb*=np.minimum(1,.2/np.maximum(rgb.max(2,keepdims=True),1e-5)); a=np.dstack([rgb,a[...,3:]])
        b=BytesIO(); Image.fromarray(np.round(a*255).astype(np.uint8)).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(Path(f),b.getvalue())
