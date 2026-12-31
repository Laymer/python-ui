"""The dragon and the frame around the portrait as one piece. The dragon itself belongs to another addon and is not in here.
PortraitDress*.tga: the armor, forged like the frame: the same light, and the metals, hides and stones of that frame. Straps lead
from the body over the ring. PortraitClasp*.tga: what lies in front of the dragon, a mask over PortraitRing*.tga for its crest at
the top and its boss below. Run in the repository: meld.py [SPEC ...]     meld.py --show DIR [SPEC ...] only draws the pictures"""
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,'tools/art',os.path.join(H,'..','distinct'),os.path.join(H,'..','clean')]
from io import BytesIO
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import types,math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import build,put,armor
import frames as F
from frames import S_,cry_,GOLD,PALE,STEEL,IRON,BRONZE,LEATH,WOOD,RED,BLUE,STONE,DARK,BONE
from base import D
from rich import Rich
from armor import *
from dim import dim,step,bright,BASE
from pyart.dress import Dress,place,figure,FACE,OFFSET,INNER,OUTER
from pyart.theme import Pen
from pyart.shapes import *
A=armor
LIGHT=lambda s:S_(s,'smooth',.1,.4)
# body, edges, stone, skin of the wing, shape of the plates, crests and what they are made of: all of it from the frame
SPEC=dict(
 WARRIOR_ARMS=(STEEL,BRONZE,RED,'#160308 #54101a #a02832 #f0a094','point',A.fin,RED),
 WARRIOR_FURY=(S_('#1c0406 #5c1014 #98282a #f49c84','hammer',.3,.8),S_('#3c1c04 #a86414 #f0b440 #fff4c8'),cry_('#0c2c5c #2c88e0 #8cdcff #ffffff'),'#1c0406 #5c1014 #982826 #e89080','jag',A.fang,BONE),
 WARRIOR_PROTECTION=(S_('#08090c #1f242c #4c5866 #b8c8dc','smooth',.2,1),S_('#5c1802 #c85008 #f49828 #fff0b0','smooth',.1,.5),LIGHT('#7c1c02 #f06408 #ffb430 #fff4b8'),'#08090c #1c2028 #3c4652 #8c9cb0','leaf',A.thorn,S_('#08090c #1f242c #4c5866 #b8c8dc')),
 PALADIN_HOLY=(S_('#6c5c50 #c8b8a4 #fbf2e0 #ffffff','smooth',.1,.8),GOLD,cry_('#b06008 #ffc030 #fff4a8 #ffffff'),'#4c0c24 #983450 #d87088 #ffd0d0','round',A.plume,PALE),
 PALADIN_PROTECTION=(S_('#040a28 #123078 #2c62c4 #9cc8ff'),GOLD,cry_('#04246c #2478e8 #90d4ff #ffffff'),'#040a28 #102a68 #2858ac #90b8f0','square',A.fin,S_('#2c3440 #8494a8 #dce6f4 #ffffff')),
 PALADIN_RETRIBUTION=(S_('#24020a #741018 #b82832 #ffa89c','smooth',.1,.9),S_('#4a2004 #b86c10 #ffc840 #fffce0'),cry_('#c86008 #ffc038 #fff4b0 #ffffff'),'#24020a #6c0e18 #ac2430 #f49488','point',A.plume,GOLD),
 PRIEST_DISCIPLINE=(S_('#6c6480 #c0b8d0 #fbf8ff #ffffff','smooth',.1,.8),S_('#343040 #9490a8 #e8e4f4 #ffffff'),cry_('#2c1460 #7c50d8 #ccb0ff #ffffff'),'#1c0c3c #4c3090 #8464cc #d8c8ff','leaf',A.plume,S_('#1c0c3c #5434a0 #9c78e4 #f0e4ff')),
 PRIEST_HOLY=(S_('#6c6454 #d4ccb8 #fffcf0 #ffffff','smooth',.1,.9),GOLD,cry_('#b07018 #ffd050 #fffbd0 #ffffff'),'#5c4820 #b09450 #e8d498 #fffbe8','scallop',A.crystal,PALE),
 PRIEST_SHADOW=(S_('#06020e #180a34 #3c1c74 #9468d8','smooth',.2,.8),S_('#0a0418 #2c1258 #6430b4 #d0a4ff','smooth',.2,1),cry_('#3c0858 #a828e0 #f090ff #ffffff'),'#06020e #1c0c3c #40207c #8c60cc','jag',A.lash,S_('#0a0418 #2c1258 #6430b4 #d0a4ff')),
 SHAMAN_ELEMENTAL=(S_('#0c1220 #34445c #74889c #d8e8f4','hammer',.5,.6),S_('#2c1808 #8c5c1c #e0a848 #fff4c4'),LIGHT('#0c58b8 #38b4ff #c0f0ff #ffffff'),'#081428 #18345c #30609c #90c8f8','round',A.bolt,LIGHT('#0c58b8 #38b4ff #c0f0ff #ffffff')),
 SHAMAN_ENHANCEMENT=(S_('#06070a #1c2028 #484e5c #b0b8c8','hammer',.3,.9),BRONZE,cry_('#0c2c5c #2c88e0 #8cdcff #ffffff'),'#081838 #183c78 #3470b8 #a0c8f4','square',A.fang,BRONZE),
 SHAMAN_RESTORATION=(S_('#021c30 #084c74 #1c8cb8 #90e4ff'),S_('#2c6474 #84c4d0 #d8f8ff #ffffff'),S_('#6c7488 #c8d0e4 #ffffff #ffffff'),'#02303c #0a6478 #2ca8b8 #b0f0f4','scallop',A.wave,S_('#02303c #0c7c90 #3cd0dc #e0ffff')),
 MAGE_ARCANE=(S_('#0c0424 #281058 #5830a8 #b890f8'),GOLD,cry_('#5c1490 #c050f8 #f8b8ff #ffffff'),'#180838 #40208c #7850cc #d4b8ff','scallop',A.crystal,cry_('#5c1490 #a848e8 #e8a8ff #ffffff')),
 MAGE_FIRE=(S_('#24020a #78101a #c02c2c #ff9c80'),GOLD,LIGHT('#b04c04 #ffa818 #fff080 #ffffff'),'#3c0406 #981810 #d84420 #ffa870','flame',A.blaze,S_('#7c1804 #f05c0c #ffb83c #fff4c0','smooth',.1,.7)),
 MAGE_FROST=(S_('#030c24 #0c2c60 #245ca0 #8cc8f4','smooth',.1,.9),S_('#0c1c38 #3c6090 #a8d0f4 #ffffff'),cry_('#3c88b8 #a8e0f8 #f0fcff #ffffff'),'#08306c #1c64a8 #58acdc #c8f0ff','jag',A.crystal,cry_('#0c4484 #3498dc #a0e8ff #ffffff')),
 WARLOCK_AFFLICTION=(S_('#07040c #1f132c #46305c #a888cc','smooth',.2,.9),S_('#160426 #481078 #8430c4 #e4b0ff'),S_('#1c5c50 #54c8a4 #c0ffe4 #ffffff','smooth',.1,.6),'#0c0614 #2a1240 #54247c #b878e8','jag',A.fang,S_('#100a1c #443458 #9880b8 #fbf0ff')),
 WARLOCK_DEMONOLOGY=(S_('#060807 #1c2420 #505f56 #c4d8cc','smooth',.2,.9),S_('#0c4c04 #30a010 #84e034 #f0ffc8','smooth',.1,.6),cry_('#104c04 #44cc14 #b8ff50 #ffffff'),'#030804 #123410 #2c7020 #88d868','jag',A.fang,S_('#060807 #1c2420 #505f56 #c4d8cc')),
 WARLOCK_DESTRUCTION=(S_('#0c0605 #30201a #68483a #c89c84','hammer',.5,.6),GOLD,LIGHT('#8c1802 #ff6410 #ffcc48 #ffffff'),'#1c0404 #5c1810 #a43c20 #f49060','jag',A.thorn,S_('#5c1402 #d85010 #ffac40 #fff0b0','smooth',.1,.6)),
 DRUID_BALANCE=(S_('#080c28 #1c2860 #3c54a8 #b0c4ff'),S_('#242c4c #7884b0 #dce4ff #ffffff'),S_('#0c3464 #2c80c8 #88d0ff #ffffff'),'#080c28 #1c2860 #3c54a8 #a8bcf4','scallop',A.plume,S_('#3c4874 #98a8d4 #f0f4ff #ffffff','smooth',.2,.7)),
 DRUID_FERAL=(S_('#120804 #4c2810 #9c6028 #ecb878','smooth',.3,.6),S_('#24160a #a07c48 #f0dcae #ffffff','smooth',.15,.9),cry_('#7c2c02 #f08c10 #ffd458 #ffffff'),'#070403 #24140c #4c3020 #94704c','jag',A.fang,S_('#24160a #a07c48 #f0dcae #ffffff','smooth',.15,.9)),
 DRUID_RESTORATION=(S_('#021810 #0a4830 #238c60 #90f0c4','smooth',.1,.7),S_('#0e0704 #46301e #946a48 #e8c8a0','grain',.4,.7),S_('#04503c #18c088 #90ffd4 #ffffff'),'#03240e #0c5830 #2ca064 #b0f0c8','leaf',A.leafy,S_('#0c3008 #3c8c24 #98dc50 #f8ffc8','smooth',.1,.7)),
 HUNTER_BEASTMASTERY=(LEATH,BONE,S_('#04302c #148078 #54d0c0 #e0fff8'),'#241206 #60381a #a87444 #e8c898','round',A.fang,BONE),
 HUNTER_MARKSMANSHIP=(S_('#04141c #0c3c4c #1c7488 #84d8e8'),GOLD,cry_('#043c50 #18a8c8 #84f0ff #ffffff'),'#2c2018 #7c6448 #ccb890 #fff8e8','point',A.leafy,S_('#3c1804 #b05c0c #f8b030 #fff4b0','smooth',.1,.7)),
 HUNTER_SURVIVAL=(S_('#141c0e #3c4c24 #748848 #d0e0a0','smooth',.3,.6),IRON,cry_('#1c5c04 #5cc818 #ccff60 #ffffff'),'#0c1408 #283c18 #546c34 #a8c078','jag',A.thorn,STEEL),
 ROGUE_ASSASSINATION=(S_('#060a08 #18241c #3c5444 #94b49c','smooth',.3,.8),S_('#0c1410 #42564a #a4bcac #ffffff'),S_('#0c3c04 #34a80c #98f830 #fbffd0','smooth',.1,1),'#041008 #103418 #28682c #7cc070','thorn',A.thorn,S_('#0c3c04 #2c9010 #80d830 #f4ffc0','smooth',.1,.9)),
 ROGUE_COMBAT=(LEATH,GOLD,cry_('#2c1450 #7c3cd0 #d0a0ff #ffffff'),'#1c0208 #640a14 #a42028 #f09080','round',A.fin,RED),
 ROGUE_SUBTLETY=(S_('#050409 #18141f #3e3450 #9c8cc0','smooth',.2,.8),S_('#0a0a10 #30303e #80809a #f4f0ff'),cry_('#3c0004 #c01420 #ff5048 #ffe8e0'),'#12040a #460a14 #8c1a26 #e88078','point',A.thorn,S_('#2c0206 #a80c18 #f43438 #ffc4b8')))
BARE=('WARRIOR_ARMS','ROGUE_ASSASSINATION') # their frames have no boss at the bottom: the armor brings its own
HAZE=.34 # how much of the frame's shadow color lies in the hollows of the bare dragon
class Meld(Armor):
    """The armor of distinct/armor.py with the light and the materials of the frame."""
    def __init__(s,k):
        plate,trim,light,cloth,edge,crest,crestm=SPEC[k]
        super().__init__(k,plate,trim,light,cloth,edge,crest,crestm); s.key=k
        s.cv=Rich(512,512,3,k+'armor'); s.p=Pen(s.cv,T(2*(OFFSET-128),2*(OFFSET-128),0,2)); s.cloth=S_(cloth,'smooth',.3,.3); s.horn=crestm
    def crests(s): # the middle of the neck belongs to the crest of the frame
        for a,k in ((334,.8),(345,.72),(376,.7)): s.cr(s.ring(a,OUTER-3,k,-18),s)
    def strap(s,a,w=9,out=11):
        """A band of metal that leads from the body to the ring; the crest or the boss of the frame covers its end."""
        B=lambda da,r:s.body(a+da,r); r=np.linspace(INNER,OUTER+out,9); u=np.linspace(-1,1,9); o=lambda w,d:Shape([np.array([B(-w/2*(1+.18*v*v),x) for x,v in zip(r-d*(r>OUTER),u)]+[B(w/2*(1+.18*v*v),x) for x,v in zip((r-d*(r>OUTER))[::-1],u)])])
        s.p(o(w,0),s.trim,2.6,shadow=.7); s.p(o(w*.54,2.2),s.plate,2,shadow=.2,raise_=.6)
    def cuff(s):
        """Where the plates end above the tail: a wide band around the body that closes them, with a stone on its back."""
        t=np.linspace(-1,1,25); B=lambda da,v:s.body(205+da,INNER+(v+1)/2*(OUTER-INNER+3)); o=lambda h,g:Shape([np.array([B(-h-2.2*(1-v*v)*(h>3),v*g) for v in t]+[B(h-2.2*(1-v*v)*(h>3),v*g) for v in t[::-1]])])
        s.p(o(6.4,1),s.trim,2.6,shadow=.7); s.p(o(3.6,.93),s.plate,2.6,shadow=.2)
        q=s.at(*B(-1.5,.42),205); q(gem(9.5,12),s.trim,2.4); q(gem(6,8),s.light,2.4,shadow=.2)
    def shoulder(s):
        for a,w,lo,hi,c in ((282,18,.26,1.3,0),(294,18,.18,1.5,0),(307,22,.08,1.5,11)): s.lame(a,w,lo,hi,1.55,False,False,c)
        q=s.at(*s.body(315.5,INNER+.8*(OUTER-INNER))); q(circle(0,0,11.4),s.trim,4); q(circle(0,0,8.2),s.plate,2,shadow=.3,raise_=.5); q(circle(0,0,6),s.light,5,shadow=.3)
    def draw(s,parts=None):
        for p in parts or ('wing','spikes','crests','flank','neck','shoulder','tailplates','headplate'): getattr(s,p)()
        s.cuff(); s.strap(355,9,3 if s.key in put.EYES else 12); s.strap(180,11,8 if s.key in BARE else 14)
        if s.key in BARE: q=s.at(*s.body(180,OUTER+1)); q(gem(23,25),s.trim,4); q(gem(14,16),s.light,5,shadow=.3)
        s.eye(s.light,3,0); s.claws(s.horn); return s
    def finish(s):
        a=super().finish(); y,x=np.mgrid[:256,:256]+.5-OFFSET; dx,dy=x-FACE[0],y-FACE[1]; r=np.hypot(dx,dy); an=np.degrees(np.arctan2(dx,-dy))%360; an=np.where(an<100,an+360,an); lo,hi=(np.interp(an,BODY[:,0],BODY[:,i]) for i in (1,2)); f=((r-lo)/(hi-lo)).clip(0,1)
        # the hollows of the bare body take the shadow color of the frame
        body=ndi.gaussian_filter((np.asarray(s.cv.__class__(256,256,1,'m').raster(figure().tf(T(OFFSET-128,OFFSET-128))),np.float32)),1.2)
        root=ndi.gaussian_filter(((r>84)&(r<101)&(an>258)&(an<300)).astype(np.float32),2.5) # the bare skin between body and wing
        body=np.maximum(body,root*1.5)
        w=HAZE*body*np.clip(.35+1.3*np.abs(f-.45),0,1)*np.where(x>150,.45,1)*(r>lo); w*=np.clip((r-58)/2,0,1)*np.clip(np.maximum(np.maximum(47-y,y-140),160-x),0,1)
        c=s.plate.ramp[1]*.55; m=a[...,3:]; o=m+w[...,None]*(1-m); a=np.dstack([(a[...,:3]*m+c*w[...,None]*(1-m))/np.maximum(o,1e-5),o]); a[...,3][a[...,3]<.05]=0
        return a.astype(np.float32)
def clasp(k,level=60):
    """What of the ring's front lies over the dragon: 1 at the crest and the boss, 0 elsewhere."""
    a=put.draw(k,((D[k][2],1),),put.SIZE[level])[...,3]; y,x=np.mgrid[:512,:512]-255.5; s=put.SIZE[level]
    w=np.clip((np.where(y<0,46,40)*max(s,.75)-np.abs(x))/6,0,1)*np.clip((np.abs(y)-78)/3,0,1)
    if k in put.EYES: m,ew,eh,al,_=put.EYES[k]; g=put.Grow(None,T(),s).near([m])[0]; w*=np.clip((np.hypot((x-g[0])/(ew*s+3),(y-g[1])/(eh*s+3))-1)*8,0,1) # it blinks
    return a*w
def show(k):
    os.makedirs(f'{SHOW}/{k}',exist_ok=True); im=lambda a,n:Image.fromarray((a.clip(0,1)*255+.5).astype(np.uint8)).save(f'{SHOW}/{k}/{n}.png')
    im(Meld(k).draw().finish(),'portraitDress'); im(clasp(k),'clasp')
PARTS={1:('neck','headplate'),20:('neck','shoulder','headplate'),40:('spikes','flank','neck','shoulder','tailplates','headplate')} # as in grow/grow.py
def one(a):
    k,down=a; folder=Path('PythonUI')/build.folder(build.themes_by_id()[k])
    for lv in put.VIEW:
        n='' if lv==60 else str(lv); d=Meld(k).draw(PARTS.get(lv)).finish(); view,size=put.VIEW[lv]
        c=np.dstack([np.ones((512,512,3),np.float32),clasp(k,lv)]); c=put.fit(c,view,256); c[...,:3]=1; c[[0,-1]]=c[:,[0,-1]]=[1,1,1,0]
        for name,v in ((f'PortraitDress{n}',d),(f'PortraitClasp{n}',c)):
            b=(v.clip(0,1)*255+.5).astype(np.uint8)
            if name[8]=='D': b=dim(b,down) if down else b
            else: b[...,3]=(b[...,3].astype(int)+8)//17*17 # steps nobody sees, for a small file
            b[b[...,3]<8,3]=0; b=build.pack(b); w=BytesIO(); Image.fromarray(b).save(w,'TGA',compression='tga_rle',orientation=-1); build.write(folder/f'{name}.tga',w.getvalue())
    return k
def steps(K):
    """How much darker clean/dim.py has made each look: the armor takes the same step."""
    import subprocess
    out=[]
    for k in K:
        f=(Path('PythonUI')/build.folder(build.themes_by_id()[k])).as_posix(); L=subprocess.run(['git','ls-tree','--name-only',BASE,f+'/'],capture_output=True,text=True).stdout.split(); out.append((k,step(bright(L))))
    return out
SHOW=None
def init(s): global SHOW; SHOW=s
if __name__=='__main__':
    a=sys.argv[1:]
    if a[:1]==['--show']:
        with ProcessPoolExecutor(8,initializer=init,initargs=(a[1],)) as p: list(p.map(show,a[2:] or list(D)))
    else:
        K=a or list(D)
        with ProcessPoolExecutor(8) as p: print(len(list(p.map(one,steps(K)))),'dragons')
