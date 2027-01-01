"""Ability icons drawn with the parts of the addon's own art. icon(glyph, color) -> 128 x 128 picture 0..1."""
import sys,os; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); sys.path[:0]=[R]
import numpy as np
from functools import lru_cache
from pyart.render import Canvas,Mat
from pyart.theme import Pen
from pyart.shapes import *
from pyart.motifs import *
M=lambda s,k='smooth',a=.3,sp=.8:Mat(s,k,a,sp)
ST=M('#14161c #4c5460 #a4b0c0 #ffffff','brushed',.4,1); GO=M('#2c1804 #8c5c14 #dca838 #fff4b8','hammer',.4,1); WO=M('#180c04 #4c2c10 #8c5824 #d8a868','grain',.7,.3); BO=M('#241c10 #7c6c48 #d0c498 #fffce8','cloth',.4,.5); LE=M('#180804 #502010 #90482c #d89070','leather',.6,.4)
C=dict(steel=('#20262e','#6c7c90',ST),gold=('#3c2404','#c88c24',GO),blood=('#2c0404','#a81c18',M('#3c0404 #a01410 #f04838 #ffd0b8')),fire=('#380c00','#e06010',M('#7c1c00 #e05008 #ffb020 #fffcc8')),frost=('#041c3c','#3c94d8',M('#0c3c70 #3c94dc #a8e4ff #ffffff')),
 arcane=('#1c0840','#9040d8',M('#3c1080 #9444e8 #dca0ff #ffffff')),holy=('#4c2c08','#f0c040',M('#8c5410 #e8b030 #fff0a0 #ffffff')),shadow=('#0c0418','#582490',M('#24083c #6c2cb0 #b878f0 #f4d8ff')),nature=('#0c2408','#409028',M('#14400c #3c9428 #98e060 #f4ffc8')),
 poison=('#142404','#80b814',M('#284c04 #74b414 #c8f040 #ffffd0')),storm=('#08183c','#3c70e0',M('#143c94 #4488f0 #a8d8ff #ffffff')),water=('#04242c','#189cb0',M('#0c4c5c #1ca0b8 #7ce8f0 #ffffff')),fel=('#0c2004','#48c018',M('#144004 #44b818 #a0ff50 #fcffd8')),earth=('#201408','#906030',M('#2c1c0c #7c5428 #c89858 #ffe8bc')),moon=('#0c1438','#5c74c8',M('#2c3c80 #7c94e0 #d0dcff #ffffff')))
G={}
def g(f): G[f.__name__]=f; return f
@g
def blade(p,m): q=p.to(T(-26,30,45)); q(poly((-9,0),(-8,-74),(0,-92),(8,-74),(9,0)),m,6,eng=[[(0,-4),(0,-74)]],ewidth=2.4); q(taper([(-24,-4),(0,3),(24,-4)],[7,11,7]),GO,4); q(poly((-5,4),(5,4),(5,28),(-5,28)),LE,3); q(circle(0,31,7),GO,3)
@g
def cross(p,m): [blade(p.to(T(0,0,0,.92,sx=s)),m) for s in (1,-1)]
@g
def dagger(p,m): q=p.to(T(-16,22,38)); q(poly((-10,0),(-12,-30),(0,-72),(12,-30),(10,0)),m,6,eng=[[(0,-3),(0,-56)]],ewidth=2); q(taper([(-22,-8),(0,4),(22,-8)],[4,11,4]),ST,4); q(poly((-5,4),(5,4),(6,30),(-6,30)),LE,3)
@g
def axe(p,m): q=p.to(T(4,4,32)); q(taper([(0,54),(0,-54)],[9,8]),WO,3); q(blob((4,-52),(26,-60),(44,-34),(36,-2),(20,-16),(4,-18)),m,8,eng=[spline([(32,-52),(38,-34),(32,-12)])],ewidth=2); q(blob((-4,-46),(-22,-42),(-26,-30),(-4,-24)),m,5)
@g
def hammer(p,m): q=p.to(T(4,6,35)); q(taper([(0,56),(0,-30)],[10,9]),WO,3); q(poly((-36,-54),(36,-54),(40,-46),(40,-22),(36,-14),(-36,-14),(-40,-22),(-40,-46)),m,8,eng=[[(-22,-52),(-22,-16)],[(22,-52),(22,-16)]],ewidth=2.4)
@g
def shield(p,m): p(blob((0,-48),(38,-40),(40,0),(22,34),(0,52),(-22,34),(-40,0),(-38,-40)),ST,8); p(blob((0,-36),(28,-31),(29,-2),(16,24),(0,38),(-16,24),(-29,-2),(-28,-31)),m,8,shadow=.4); p(star(4,26,8),GO,4)
@g
def skull(p,m): p(blob((-24,22),(-40,4),(-38,-30),(0,-50),(38,-30),(40,4),(24,22),(20,44),(-20,44)),BO,14); [p(blob((s*8,-2),(s*20,-14),(s*30,-4),(s*24,10),(s*11,10)),DARK,2,shadow=0) or p(circle(s*20,0,5),m,2,shadow=0,outline=0) for s in (-1,1)]; p(poly((0,8),(-6,20),(6,20)),DARK,1,shadow=0); [p(taper([(x,30),(x,44)],[2.4,2.4]),DARK,1,shadow=0,outline=0) for x in (-12,-4,4,12)]
@g
def bolt(p,m): p.glow(poly((8,-50),(-22,6),(0,6),(-12,50)),'#ffffff',12,.35); p(poly((14,-54),(-26,8),(-3,8),(-18,54),(28,-12),(5,-12),(32,-54)),m,6)
@g
def flames(p,m): [p.to(T(x,44,a))(flame(l,w,b),m,7) for x,a,l,w,b in ((-20,-14,60,30,-8),(22,12,66,30,8),(0,0,96,42,8))]; p.to(T(2,42))(flame(52,22,-4),M('#ffb020 #ffd860 #fff4b0 #ffffff'),4,shadow=0,outline=0)
@g
def flake(p,m):
    for i in range(6): q=p.to(T(rot=i*60)); q(taper([(0,0),(0,-50)],[8,5],smooth=False),m,3); [q(taper([(0,-24-14*k),(s*(15-4*k),-36-14*k)],[5.4,3],smooth=False),m,2) for k in (0,1) for s in (-1,1)]
@g
def orb(p,m): p.glow(circle(0,0,34),'#ffffff',16,.3); p(circle(0,0,36),m,22); [p.to(T(rot=a))(taper([(0,-46),(26,-38),(44,-14)],[1,7,1]),m,3) for a in (0,120,240)]; p(blob((-18,-20),(-6,-26),(-4,-16),(-16,-10)),M('#ffffff #ffffff #ffffff #ffffff'),1,shadow=0,outline=0)
@g
def leafs(p,m): [p.to(T(0,36,a))(leaf(l,34),m,7,eng=[[(0,0),(0,-l*.86)]]+[[(0,-l*f),(s*11,-l*f-10)] for f in (.3,.5) for s in (-1,1)],ewidth=1.6) for a,l in ((-48,66),(48,66),(0,84))]
@g
def moon(p,m): p(crescent(46,40,20,60),m,9); p.to(T(20,-14))(star(4,20,5),m,3)
@g
def sun(p,m): [p.to(T(rot=i*30))(poly((-7,-26),(0,-54 if i%2==0 else -44),(7,-26)),m,4) for i in range(12)]; p(circle(0,0,27),m,14)
@g
def arrows(p,m): [(q:=p.to(T(x,y,48)),q(taper([(0,46),(0,-34)],[5,5]),WO,2),q(poly((-9,-30),(0,-54),(9,-30),(0,-36)),m,4),[q(poly((0,30),(s*10,38),(s*10,52),(0,44)),m,2) for s in (-1,1)]) for x,y in ((-14,-14),(14,14))]
@g
def bow(p,m): q=p.to(T(-6,6,-45)); q(taper([(-6,-54),(20,-34),(26,0),(20,34),(-6,54)],[4,10,13,10,4]),WO,5); q(taper([(-6,-53),(-6,53)],[1.8,1.8]),BO,1); q(taper([(-26,0),(36,0)],[4,4]),WO,2); q(poly((34,-8),(54,0),(34,8)),m,4)
@g
def paws(p,m): p(blob((0,2),(24,14),(20,38),(0,32),(-20,38),(-24,14)),m,10); [p.to(T(x,y,a))(circle(0,0,9,14),m,6) for x,y,a in ((-34,-4,-24),(-13,-28,-8),(13,-28,8),(34,-4,24))]
@g
def claws(p,m): [p.to(T(x,0,22))(taper([(6,-52),(0,0),(-8,52)],[1,15,1]),m,5) for x in (-26,0,26)]
@g
def drops(p,m): [p.to(T(x,y,0,k))(Shape([np.vstack([spline([(0,-44),(-14,-12),(-26,14),(-18,34),(0,42)]),spline([(0,42),(18,34),(26,14),(14,-12),(0,-44)])])]),m,12) for x,y,k in ((20,-14,.62),(-10,8,1))]
@g
def spiralg(p,m): [p.to(T(rot=a))(taper([(6,0),(20,-16),(44,-10),(50,22)],[6,17,13,1]),m,6) for a in range(0,360,72)]; p(circle(0,0,12),m,6)
@g
def heal(p,m): p.glow(circle(0,0,40),'#ffffff',14,.3); p(poly((-13,-44),(13,-44),(13,-13),(44,-13),(44,13),(13,13),(13,44),(-13,44),(-13,13),(-44,13),(-44,-13),(-13,-13)),m,9)
@g
def eyes(p,m): p(blob((-50,0),(-24,-26),(0,-32),(24,-26),(50,0),(24,26),(0,32),(-24,26)),BO,8); p(circle(0,0,23),m,10); p(poly((0,-20),(6,0),(0,20),(-6,0)),DARK,2,shadow=0)
@g
def hand(p,m): p(blob((-22,20),(-24,-4),(24,-6),(22,24),(12,50),(-10,50)),m,10); [p(taper([(x,2),(x*1.15,y)],[13,10]),m,5) for x,y in ((-19,-36),(-6,-48),(8,-47),(21,-34))]; p(taper([(-20,24),(-40,2)],[14,10]),m,5)
@g
def rockg(p,m): p(poly((-44,30),(-38,-10),(-12,-40),(20,-36),(44,-4),(38,34),(0,44)),m,16,eng=[[(-14,-36),(-4,-4),(-30,20)],[(-4,-4),(24,10),(20,36)]],ewidth=2.6)
@g
def totem(p,m): p(poly((-19,52),(-23,-26),(23,-26),(19,52)),WO,8); p(blob((-32,-24),(-40,-52),(-12,-40),(0,-54),(12,-40),(40,-52),(32,-24)),m,7); [p(circle(s*9,-6,5),m,2) for s in (-1,1)]; p(poly((-12,10),(12,10),(8,20),(-8,20)),DARK,2,shadow=0); p(taper([(-21,34),(21,34)],[7,7]),m,3)
@g
def wingg(p,m): [p.to(T(-34,28,a))(feather(l,24),m,5,eng=[[(0,-4),(0,-l*.85)]],ewidth=1.4) for a,l in ((84,68),(66,80),(48,88),(30,84),(12,70))]
@g
def boot(p,m): p(blob((-20,-48),(12,-48),(14,8),(42,24),(44,42),(-22,42),(-24,6)),LE,12,eng=[[(-20,-30),(12,-30)]],ewidth=2); p(poly((-24,40),(46,40),(46,50),(-24,50)),m,4); [p.to(T(-24,y,-66))(feather(34,14),m,3) for y in (-6,10,24)]
@g
def flask(p,m): p(blob((-12,-24),(-38,14),(-30,42),(0,50),(30,42),(38,14),(12,-24)),m,14); p(poly((-12,-46),(12,-46),(12,-20),(-12,-20)),ST,5); p(poly((-9,-58),(9,-58),(11,-44),(-11,-44)),WO,3)
@g
def book(p,m): q=p.to(T(rot=-10)); q(poly((-36,-44),(34,-44),(38,40),(-32,46)),m,7); q(poly((-32,40),(38,34),(38,44),(-30,50)),BO,3); q(circle(1,-3,15),GO,5); q(star(4,12,4),m,2)
@g
def chain(p,m): [p.to(T(x,y,-45))(Shape(circle(0,0,11,19).polys,circle(0,0,4.6,12).polys),m,4) for x,y in ((-32,32),(-11,11),(11,-11),(32,-32))]
@g
def meat(p,m): p(taper([(30,34),(8,10)],[12,12]),BO,4); [p(circle(x,y,8),BO,3) for x,y in ((36,32),(30,40))]; p(blob((14,16),(-10,22),(-38,0),(-36,-30),(-8,-42),(20,-20)),m,14)
@g
def bag(p,m): p(blob((-34,-10),(-42,34),(0,48),(42,34),(34,-10),(14,-24),(-14,-24)),LE,14); p(taper([(-20,-22),(0,-46),(20,-22)],[7,7,7]),WO,3); p(blob((-34,-12),(0,-26),(34,-12),(20,14),(0,20),(-20,14)),m,6); p(circle(0,14,7),GO,3)
@lru_cache(None)
def icon(name,color):
    lo,mid,m=C[color]; seed=name+color; cv=Canvas(128,128,2,seed); G[name](Pen(cv,T(0,0,0,.98)),m); a=np.asarray(cv.finish(),np.float32); y,x=np.mgrid[-1:1:128j,-1:1:128j]
    f=lambda s:np.array([int(s[i:i+2],16)/255 for i in (1,3,5)],np.float32); n=np.random.default_rng(len(seed)*7+ord(color[0])); from scipy import ndimage as ndi
    r=np.clip(np.hypot(x+.2,y+.25)*.8,0,1)[...,None]; s=ndi.gaussian_filter(n.random((128,128)),(3,9)); s=(s-s.mean())/s.std()*.12; b=(f(mid)*(1-r)+f(lo)*r)*(1+s[...,None])
    for k in range(3): t=n.uniform(0,3.1); b+=f(mid)*(np.exp(-((x*np.sin(t)+y*np.cos(t)+n.uniform(-.5,.5))/.07)**2)*.22)[...,None]
    o=b*(1-a[...,3:])+a[...,:3]*a[...,3:]; e=np.clip((1-np.maximum(abs(x),abs(y)))/.09,0,1)[...,None]; o=o*(.35+.65*e); return np.dstack([o.clip(0,1),np.ones((128,128))]).astype(np.float32)
if __name__=='__main__':
    from PIL import Image
    K=list(G); cs=list(C); o=Image.new('RGB',(9*130,-(-len(K)//9)*130))
    for i,k in enumerate(K): o.paste(Image.fromarray(np.uint8(icon(k,cs[i%len(cs)])[...,:3]*255)),(i%9*130,i//9*130))
    o.save(sys.argv[1])
