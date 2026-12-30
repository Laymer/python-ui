"""Eyelids for the large eyes of the 2.0 art, drawn in code. Each eye is an upper and a lower line in the pixels of its picture.
lids(spec) -> (picture 256 x 128 or 256 x 256, [(piece, x, y, row)]): every row has 128 pixels, left half closed, right shut."""
import os,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
S=8; CELL=128; EDGE=236 # where the bar begins in barCaps
def oval(x,y,rx,ry=None,n=9):
    ry=ry or rx; t=np.linspace(np.pi,0,n); c,s=np.cos(t)*rx+x,np.sin(t)*ry
    return [*zip(c,y-s)],[*zip(c,y+s)]
def flip(e,m): return [tuple((2*m-x,y) for x,y in reversed(l)) for l in e]
FUR=('#07070c','#30303c','#c87818'); VOID=('#140a1c','#1c0e28','#b040e8')
# spec -> [(piece, x, y of the cell, colors: deep, mid, slit, [eyes])]
EYES=dict(
 DRUID_BALANCE=[('barCaps',113,70,('#0c1430','#4a5c9c','#04060e'),[oval(164.3,134,7.4),oval(190.4,134,7.4)])],
 DRUID_FERAL=[('barCaps',113,40,FUR,[([(141.5,84),(150,87),(158,90.5),(163,94.5),(168,98.8)],[(141.5,84),(146,90.5),(149,96),(153,99.5),(160,100.6),(168,98.8)]),([(185,98.8),(191,93.5),(199,87.5),(210.5,83.8)],[(185,98.8),(195,100.6),(201,97.5),(205.5,91),(210.5,83.8)])]),
  ('minimapCrest',192,9,FUR,[([(221.2,79.4),(230.3,63.2),(243.2,51.8),(257.5,48.8),(271.9,52.6),(283.2,63.9),(290.8,79.4)],[(221.2,79.4),(230.3,88.9),(241.6,94.9),(254.5,97.2),(267.3,95.7),(280.2,89.6),(290.8,79.4)])])],
 MAGE_FIRE=[('barCaps',80,30,('#4a0e06','#b83a18','#200604'),[([(126.5,81),(134,79),(140,80.6),(145,84)],[(126.5,81),(131,87.4),(136,89.2),(145,84)])])],
 PRIEST_SHADOW=[('barCaps',110,60,('#160a24','#5a3488','#0a0410'),[([(144,121),(150,111),(160,107.5),(173,107),(187,107.5),(196,111),(204,121)],[(144,121),(150,133),(160,140.5),(173,143),(187,140.5),(197,133),(204,121)])])],
 ROGUE_COMBAT=[('barCaps',113,70,('#1c0806','#30110c','#e05018'),[([(158.5,136),(164,134),(169,136),(175,141)],[(158.5,136),(162,145),(167,147),(175,141)]),([(193,141),(199,136),(203,134),(209,135.5)],[(193,141),(200,147),(206,145),(209,135.5)])])],
 ROGUE_SUBTLETY=[('barCaps',120,40,('#0c090b','#1c1416','#b01c14'),[([(158.5,99),(168,102),(175,106),(181.5,114.5)],[(158.5,99),(162,111),(170,116),(181.5,114.5)]),([(187.5,114.5),(195,105.5),(202,102),(210.5,99)],[(187.5,114.5),(198,116),(206,111),(210.5,99)])])],
 SHAMAN_ELEMENTAL=[('barCaps',110,50,('#142c58','#4474b8','#081428'),[([(144,102),(152,103),(160,108),(169,115)],[(144,102),(146,114),(153,121),(161,121.4),(169,115)]),([(181,115),(190,107.5),(198,103.4),(206,102)],[(181,115),(189,121.4),(197,121),(204,114),(206,102)])])],
 SHAMAN_ENHANCEMENT=[('barCaps',110,90,('#142430','#56748c','#0a1218'),[([(131,144),(142,145),(150,150),(157,155),(166,163)],[(131,144),(140,156),(148,163),(157,167),(166,163)]),([(183,163),(192,155),(199,150),(207,145),(218,144)],[(183,163),(192,167),(201,163),(209,156),(218,144)])])],
 WARLOCK_AFFLICTION=[('barCaps',105,20,VOID,[oval(183.8,49,5.2,4.2),oval(203.8,49,5.2,4.2),oval(142,125,4.2,3.6),oval(155.6,126.4,4.2,3.6)]),
  ('minimapCrest',192,14,('#1a1024','#604a7c','#0c0612'),[([(237,78),(246,69),(256,64),(266,69),(275,78)],[(237,78),(246,87),(256,91),(266,87),(275,78)])])],
 WARLOCK_DEMONOLOGY=[('barCaps',110,60,('#38060a','#a42026','#160204'),[([(133,114),(142,118),(150,123.5),(158,129.5),(167,136)],[(133,114),(138,127),(147,135),(157,141),(167,136)]),([(181,136),(190,130),(198,123.5),(207,118),(215,114)],[(181,136),(191,141),(201,136),(210,128),(215,114)])])],
 WARLOCK_DESTRUCTION=[('barCaps',110,30,('#1e100a','#543422','#e87414'),[([(148,84),(158,87),(169,91)],[(148,84),(150.5,96),(164,98.6),(169,91)]),([(183,91),(194,87),(204,84)],[(183,91),(188,98.6),(201,96),(204,84)])]),
  ('minimapFlanks',53,32,('#3a2008','#9c7024','#180c02'),[oval(117,95,22.4)])],
 WARRIOR_ARMS=[('barCaps',113,100,('#0c0822','#16103a','#7c68e0'),[([(150,153),(158,154),(165,157),(170,163)],[(150,153),(154,162),(161,167.6),(170,163)]),([(194,162.6),(200,156),(206,153.6),(214,153)],[(194,162.6),(202,167.4),(209,162),(214,153)])])],
 PALADIN_PROTECTION=[('windowCrest',64,64,('#4a5468','#ccd8e8','#1c2434'),[([(96,127.5),(110,116.5),(122,111.5),(128,111),(134,111.5),(146,116.5),(160,127.5)],[(96,127.5),(110,138),(122,142.6),(128,143.4),(134,142.6),(146,138),(160,127.5)])])],
)
rgb=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
def smooth(p,n=90):
    p=np.array(p,float); d=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; t=np.linspace(0,d[-1],n)
    q=np.stack([np.interp(t,d,p[:,i]) for i in (0,1)],1); k=np.ones(9)/9
    for i in (0,1): e=np.pad(q[:,i],4,mode='reflect',reflect_type='odd'); q[:,i]=np.convolve(e,k,'valid')
    return q
def cell(x0,y0,col,eyes,shut):
    n=CELL*S; out=np.zeros((n,n,4)); deep,mid,slit=map(rgb,col); yy=np.arange(n)[:,None]+.5
    for up,lo in eyes:
        u,l=smooth(up),smooth(lo); w=np.arange(n)+.5; X=w/S+x0
        # lines over x; the corners of an eye are at both ends
        U=np.interp(X,u[:,0],u[:,1]); order=np.argsort(l[:,0]); L=np.interp(X,l[order,0],l[order,1]); on=(X>=u[0,0]-.6)&(X<=u[-1,0]+.6)
        E=U+(L-U)*shut; H=np.maximum(L-U,.01); top=(U-.9-y0)*S; end=(E+(.7 if shut==1 else 0)-y0)*S
        inside=(yy>=top)&(yy<=end)&on; t=np.clip((yy/S+y0-U)/np.maximum(E-U,.4),0,1)
        c=deep+(mid-deep)*(np.sin(np.pi*np.clip(t*.92+.06,0,1))**.9)[...,None]
        c*=(1-.35*np.exp(-((t-.24)/.06)**2)*(H>9))[...,None] # the fold of a large lid
        big=np.clip((L-U).max()/16,.55,2.2); line=(yy<=end)&(yy>=end-1.15*big*S)&on; c[line]=slit*(1 if shut==1 else .35)
        fade=np.clip(np.minimum(X-u[0,0]+.6,u[-1,0]+.6-X)/1.2,0,1)
        a=inside*fade; out[...,:3]=np.where(a[...,None]>0,c,out[...,:3]); out[...,3]=np.maximum(out[...,3],a*255)
    a=out[...,3:]/255; sm=lambda v:v.reshape(CELL,S,CELL,S,-1).mean((1,3)); A=sm(a); C=sm(out[...,:3]*a)/np.maximum(A,1e-6)
    return np.dstack([C,A*255])
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','edge')); from fit import FIT
def lids(spec):
    k=FIT.get(spec,1); rows=[(p,x,y,c,[tuple([(EDGE+(a-EDGE)*k,128+(b-128)*k) for a,b in l] for l in e) for e in eyes] if p=='barCaps' else eyes) for p,x,y,c,eyes in EYES[spec]]; im=np.zeros((128 if len(rows)==1 else 256,256,4)); data=[]
    for r,(piece,x,y,col,eyes) in enumerate(rows):
        im[r*128:r*128+128,:128]=cell(x,y,col,eyes,.55); im[r*128:r*128+128,128:]=cell(x,y,col,eyes,1); data.append((piece,x,y,r))
    # color under the clear pixels, so the edges stay clean when the game scales it
    a=im[...,3:]; b=np.asarray(Image.fromarray(np.uint8(np.clip(np.dstack([im[...,:3]*(a>0),(a>0)*255]),0,255)),'RGBA').filter(ImageFilter.BoxBlur(3))).astype(float)
    im[...,:3]=np.where(a>0,im[...,:3],b[...,:3]/np.maximum(b[...,3:]/255,.004)); return Image.fromarray(np.uint8(np.clip(im,0,255)),'RGBA'),data
