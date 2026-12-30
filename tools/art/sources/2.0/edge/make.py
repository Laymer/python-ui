import sys,os
M=dict(r27='rogue27',h20='hunter20',s20='shaman20',w20='warlock20',d20='druid20',m20='mage20',p20='priest20',l20='paladin20'); CLS=os.environ['CLS']; H=os.path.dirname(os.path.abspath(__file__))
os.chdir(H+'/../'+CLS); sys.path.insert(0,os.getcwd()); sys.path.insert(0,sys.argv[1]+'/tools/art')
import importlib; m=importlib.import_module(M[CLS]); m.CLS=CLS
import dataclasses
exec(compile(open(H+'/edges.py',encoding='utf-8').read(),'edges.py','exec'),m.__dict__)
for x in sys.argv[3:0:-1]: pass
if os.path.exists(H+f'/ports.py'): exec(compile(open(H+'/ports.py',encoding='utf-8').read(),'ports.py','exec'),m.__dict__)
from concurrent.futures import ProcessPoolExecutor
from pyart.kit import render_group,bleed
from pyart.render import to_image,Canvas
from pyart.theme import Pen
from pyart.growth import T
from themes.styles import STYLES
def go(a):
    k,g=a; th,w,por,cre=m.TH[k]; d={}
    if g=='portrait': cv=Canvas(512,512,3,k+'P'); por(cv); d['portraitRing']=bleed(cv.finish())
    elif g=='crest': cv=Canvas(512,512,3,k+'C'); cre(Pen(cv,T(0,-172))); d['minimapCrest']=bleed(cv.finish())
    else: d=render_group(th,w,g,STYLES[k]['kind'])
    for n,v in d.items(): to_image(v).save(f'{sys.argv[2]}/{k}/{n}.png')
if __name__=='__main__':
    one=os.environ.get('ONE'); J=[(k,g) for g in sys.argv[3:] for k in ([one] if one else m.TH) if os.path.isdir(sys.argv[2]+'/'+k)]
    with ProcessPoolExecutor(int(os.environ.get('N','5'))) as p: list(p.map(go,J))
