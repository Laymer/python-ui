import sys,time,os
from warrior32 import *
from concurrent.futures import ProcessPoolExecutor
from pyart.kit import render_group, bleed
from pyart.render import to_image
from themes.styles import STYLES
OUT=sys.argv[2]
def go(a):
    k,g=a; th,w,por,cre=TH[k]; d={}
    if g=='portrait': cv=Canvas(512,512,3,k+'P'); por(cv); d['portraitRing']=bleed(cv.finish())
    elif g=='crest': cv=Canvas(512,512,3,k+'C'); cre(Pen(cv,T(0,-172))); d['minimapCrest']=bleed(cv.finish())
    else: d=render_group(th,w,g,STYLES[k]['kind'])
    os.makedirs(f'{OUT}/{k}',exist_ok=True)
    for n,v in d.items(): to_image(v).save(f'{OUT}/{k}/{n}.png')
if __name__=='__main__':
    only=sys.argv[3:]; J=[(k,g) for g in ('bar','ring','window','crown','small','smoke','caps','signs','portrait','crest') if not only or g in only for k in ([os.environ["ONE"]] if os.environ.get("ONE") else TH)]
    with ProcessPoolExecutor(8) as p: list(p.map(go,J))
