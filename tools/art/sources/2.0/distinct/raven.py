"""The ravens of Subtlety at both ends of the action bar: Ravenholdt's bird on a Fang of the Devourer. raven.py REPO OUT
Writes OUT/ROGUE_SUBTLETY/barCaps.png. clean/bold.py and living/put.py bring it into the addon."""
import sys,os,math
R,OUT=(os.path.abspath(v) for v in sys.argv[1:3]); HERE=os.path.dirname(os.path.abspath(__file__)); CLSD=os.path.join(os.path.dirname(HERE),'r27')
os.environ['CLS']='r27'; os.chdir(CLSD); sys.path[:0]=[CLSD,R+'/tools/art']; sys.argv=['x',R]
from rogue27 import *
from pyart.wrap import render_caps
from pyart.kit import bleed
from pyart.render import to_image
BLK=Mat('#020204 #13121a #35323f #8e8aa2','smooth',.3,.7); BLU=Mat('#030308 #1b1c2a #474a63 #b4bcd8','smooth',.3,.8); DRK=Mat('#010102 #0b0a10 #201d28 #5a5468','smooth',.3,.5)
CRI=Mat('#1c0206 #6c0c16 #b8242c #ff8c78','smooth',.3,.6); HRN=Mat('#050507 #1e1e26 #50525f #d8dcec','smooth',.3,1); CLW=Mat('#060608 #24222c #58566a #c8c8dc','hammer',.4,.8)
def plume(l,w): # a flight feather with a round end
    return Shape([np.vstack([spline([(0,0),(-w*.42,-l*.25),(-w*.5,-l*.6),(-w*.36,-l*.9),(0,-l)]),spline([(0,-l),(w*.34,-l*.9),(w*.46,-l*.6),(w*.36,-l*.25),(0,0)])])])
def pl(p,l,w,m,edge=False,b=4):
    p(plume(l,w),m,b,shadow=.75,outline=.9,eng=[[(0,-4),(0,-l*.86)]]+[[(0,-l*f),(s*w*.36,-l*f-w*.34)] for f in (.4,.58,.76) for s in (-1,1) if l>50],ewidth=1.1)
    if edge: p(taper([(-w*.4,-l*.5),(-w*.38,-l*.82),(-w*.1,-l*.965)],[.8,3.4,1]),CRI,1.4,shadow=0,outline=0)
def raven(p):
    """Looks to -x. About 200 tall, 120 wide, the claws at (-8, 74)."""
    # tail
    for i,(a,l) in enumerate(((146,74),(154,82),(162,86),(170,82))): pl(p.to(T(30,42,a)),l,19,(DRK,BLK)[i%2],True)
    # the far leg, then the body
    p(taper([(6,48),(8,62),(6,74)],[20,12,8]),DRK,5)
    p(blob((-20,-62),(-40,-34),(-47,0),(-38,34),(-14,58),(18,58),(38,36),(38,0),(22,-36),(6,-60)),BLK,20)
    # breast: rows of small feathers
    for r,(y,n,l) in enumerate(((44,4,26),(28,5,26),(12,5,25),(-4,5,24),(-20,4,24),(-34,4,23))):
        for i in range(n):
            x=-37+i*13.5+(r%2)*5+(6 if y>36 else 0)+max(0,-y-10)*.42; pl(p.to(T(x,y-8,186-i*5)),l+3,18,(BLK,DRK)[(i+r)%2],False,5)
    # folded wing: long flight feathers, then two rows of coverts
    w=p.to(T(14,-34))
    for i,(a,l) in enumerate(((151,122),(156,120),(162,114),(169,106),(177,96),(186,84))): pl(w.to(T(8-i*3.4,2+i*3,a)),l,21,(DRK,BLK)[i%2],True)
    for i,(a,l) in enumerate(((146,74),(155,72),(165,69),(176,64),(188,57))): pl(w.to(T(9-i*5,0+i*2.4,a)),l,20,(BLU,BLK)[i%2],True)
    for i,(a,l) in enumerate(((140,45),(153,45),(167,43),(182,40),(197,35))): pl(w.to(T(9-i*6,-3+i*1.6,a)),l,18,(BLK,BLU)[i%2])
    w(taper([(-26,12),(-16,-6),(4,-12),(20,4)],[5,15,16,5]),BLK,6)
    # neck and shaggy throat
    p(blob((-46,-66),(-42,-40),(-24,-22),(4,-24),(20,-40),(12,-74),(-12,-90)),BLK,14,shadow=.5)
    for i,(x,y,a,l) in enumerate(((10,-58,158,34),(0,-54,166,36),(-10,-50,174,38),(-20,-50,182,38),(-30,-53,190,34),(4,-72,150,30),(-6,-68,162,30),(-16,-66,174,30),(-26,-64,186,30),(-36,-63,198,27))): pl(p.to(T(x,y,a)),l+2,15,(BLU,BLK)[i%2],False,4)
    # head, facing outward, the beak open
    h=p.to(T(-26,-84,-4))
    h(blob((-18,10),(-40,15),(-59,25),(-46,27),(-26,24),(-12,20)),HRN,4,eng=[spline([(-20,15),(-40,18)])],ewidth=1)
    h(taper([(-18,9),(-34,12),(-47,15)],[3,3.4,1]),CRI,1.4,shadow=0,outline=.4)
    h(blob((26,16),(8,24),(-12,20),(-25,8),(-25,-8),(-12,-22),(8,-23),(24,-10)),BLK,12)
    h(blob((-14,-15),(-34,-17),(-55,-11),(-70,4),(-71,15),(-58,9),(-36,8),(-16,10)),HRN,7,eng=[spline([(-20,-2),(-40,-3),(-60,4)])],ewidth=1.2)
    for i,(y,a) in enumerate(((-9,-82),(-3,-88),(3,-96))): pl(h.to(T(-12,y,a)),22-i*2,8,(BLK,BLU,DRK)[i],False,2)
    for x,y,a,l in ((-8,-15,96,24),(-4,-6,104,26),(0,4,118,26),(8,-14,112,24),(14,-3,126,24)): pl(h.to(T(x,y,a)),l,12,(BLK,BLU)[(x//4)%2],False,3)
    h(blob((-20,-3),(-10,-12),(3,-11),(-3,1),(-14,3)),DARK,2,shadow=0); h(poly((-17,-2.6),(-9,-7.4),(1,-9.6),(-3,-1.8),(-11,.8)),BLS,2.4,shadow=0,outline=.5); h(taper([(-8.4,-7.6),(-7,-4),(-7.6,.2)],[2.6,3,1.6]),DARK,1,shadow=0,outline=0)
    h(taper([(-23,-5),(-9,-11.4),(8,-15)],[1.5,6.4,1.5]),BLU,2.4)
def claws(p):
    p(taper([(-14,54),(-14,64),(-15,74)],[20,14,8]),BLK,6); [pl(p.to(T(x,y,a)),l,14,(DRK,BLK)[i%2],False,4) for i,(x,y,a,l) in enumerate(((-24,40,176,28),(-5,40,188,28),(-15,36,182,34)))]
    for x in (-15,9):
        q=p.to(T(x,75))
        for a,b in ((-17,1),(-6,3),(6,2)): q(taper([(0,-5),(a*.7,-3),(a,6),(a*.86,16)],[7,7.4,6,1]),CLW,3,shadow=.6)
def cap(p,side):
    q=p.to(T(-61,4,0,.95)); q.glow(circle(0,10,70),'#040206',34,.6)
    dfang(q.to(T(44,85,-82)),128,.95,False); raven(q); claws(q)
a=bleed(render_caps(cap,'ROGUE_SUBTLETY')); os.makedirs(OUT+'/ROGUE_SUBTLETY',exist_ok=True); to_image(a).save(OUT+'/ROGUE_SUBTLETY/barCaps.png')
