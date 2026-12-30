"""Writes the finished 2.0 pieces and theme data of one class folder into the addon. put20.py REPO PIECES CLSDIR"""
import sys,os,re,json
from pathlib import Path
from io import BytesIO
R,PC,CLS=sys.argv[1:4]; R=os.path.abspath(R); PC=os.path.abspath(PC); T=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.environ['CLS']=CLS; os.chdir(T+'/'+CLS); sys.path[:0]=[os.getcwd(),R+'/tools/art']; import importlib
M=dict(r27='rogue27',h20='hunter20',s20='shaman20',w20='warlock20',d20='druid20',m20='mage20',p20='priest20',l20='paladin20',v32='warrior32'); m=importlib.import_module(M[CLS]); m.CLS=CLS; m.H=T+'/edge'
if CLS!='v32':
    for f in ('edges','ports','final'): exec(compile(open(f'{m.H}/{f}.py',encoding='utf-8').read(),f,'exec'),m.__dict__)
import numpy as np
from PIL import Image
import build
A=Path(R)/'PythonUI'; themes=[]
for k,(t,*_) in m.TH.items():
    themes.append(t); assert t.id==k,(t.id,k); d=A/build.folder(t)
    for f in sorted(os.listdir(f'{PC}/{k}')):
        a=np.asarray(Image.open(f'{PC}/{k}/{f}').convert('RGBA')).copy(); a[(a[...,3]>0)&(a[...,3]<8)]=0; b=BytesIO(); Image.fromarray(build.pack(a)).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(d/f'{build.cap(f[:-4])}.tga',b.getvalue())
build.KEYS=tuple(build.KEYS)+tuple(k for k in ('minimapCrest','portraitSmall') if k not in build.KEYS)
new=build.lua(themes); p=A/'Themes'/f'{themes[0].token.title()}.lua'; s=p.read_text('utf-8')
blk=lambda s:{x.split('"',4)[3]:x for x in re.findall(r'ns\.Themes:Register\(.*?\n\}\)\n',s,re.S)}
N,O=blk(new),blk(s); assert set(N)|{'DEFAULT'}==set(O),(set(N),set(O))
for key,x in N.items():
    y=re.sub(r'(style = \{ .*?)( \},\n)',r'\1, ring = 1.324\2',x,1); assert y!=x; s=s.replace(O[key],y)
p.write_bytes(s.encode()); print(CLS,list(N))
