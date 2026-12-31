"""Draws the trails and ring the class looks use, and writes them to Lumen/Media.

They're white and grey, because Lumen colours them in the game.
    pip install cairocffi numpy pillow     python3 tools/textures.py
"""
import cairocffi as C, math, os, random, struct, numpy as np
from PIL import Image, ImageFilter
S=256
def surf(s=S):
    sf=C.ImageSurface(C.FORMAT_ARGB32,s,s); c=C.Context(sf); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND); return sf,c
def img(sf):
    a=np.frombuffer(sf.get_data(),np.uint8).reshape(sf.get_height(),sf.get_stride()//4,4).astype(np.float32)
    al=a[...,3:4]; rgb=np.where(al>0,a[...,:3][...,::-1]*255/np.maximum(al,1),255); return Image.fromarray(np.concatenate([rgb,al],-1).clip(0,255).astype(np.uint8),'RGBA')
def g(c,v,a=1): c.set_source_rgba(v,v,v,a)
def arrow():
    sf,c=surf(); c.translate(128,128)                      # points right
    for side in (-1,1):
        c.move_to(104,0); c.line_to(-62,side*66); c.line_to(-26,0); c.close_path(); g(c,1 if side<0 else .72); c.fill()
    c.move_to(104,0); c.line_to(-26,0); g(c,1); c.set_line_width(4); c.stroke()
    return img(sf)
def shard():
    sf,c=surf(); c.translate(128,128)
    P=[(0,-112),(30,-34),(20,52),(0,112),(-24,40),(-32,-28)]
    for (x1,y1),(x2,y2),v in zip(P,P[1:]+P[:1],(.98,.78,.6,.72,.9,1)):
        c.move_to(-4,-14); c.line_to(x1,y1); c.line_to(x2,y2); c.close_path(); g(c,v); c.fill_preserve(); c.set_line_width(1); c.stroke()
    for x,y in P: c.move_to(-4,-14); c.line_to(x,y); g(c,1,.9); c.set_line_width(3); c.stroke()
    return img(sf)
def leaf():
    sf,c=surf(); c.translate(128,128)
    def side(k):
        c.move_to(0,-104); c.curve_to(k*30,-88,k*74,-40,k*62,14); c.curve_to(k*54,54,k*22,74,0,84); c.close_path()
    side(1); g(c,.8); c.fill(); side(-1); g(c,1); c.fill()
    c.move_to(0,-96); c.curve_to(4,-20,-4,50,2,118); g(c,.52); c.set_line_width(7); c.stroke()
    for i,y in enumerate((-56,-24,8,40)):
        for k in (-1,1): c.move_to(0,y+16); c.curve_to(k*16,y+6,k*30,y-6,k*(44-6*abs(i-1.5)),y-20); g(c,.58,.9); c.set_line_width(4); c.stroke()
    return img(sf)
def feather():
    sf,c=surf(); c.translate(128,128); c.rotate(math.radians(20)); random.seed(4)
    def q(t): return (14*math.sin(t*2.4)-6, -86+t*196)               # the quill, tip to stem
    def w(t): return 40*math.sin(min(1,(t+.06)*1.25)*math.pi)**.62 if t<.76 else 0
    for k in (-1,1):
        n=74
        for i in range(n):
            t=i/n*.76; x,y=q(t); L=w(t)*.92*(1 if k<0 else .82)*(1-.10*random.random())
            if i%19==13: continue                                     # little splits
            c.move_to(x,y+4); c.curve_to(x+k*L*.4,y+1,x+k*L*.8,y-8,x+k*L,y-20); g(c,(1 if k<0 else .86)-.12*(i%2)); c.set_line_width(4.6); c.stroke()
    c.move_to(*q(0)); [c.line_to(*q(i/40)) for i in range(1,41)]; g(c,.62); c.set_line_width(5); c.stroke()
    return img(sf)
def smoke():
    rs=np.random.RandomState(7); a=np.zeros((S,S))
    for n,amp in ((4,1),(8,.55),(16,.3),(32,.14)):
        a+=np.asarray(Image.fromarray((rs.rand(n,n)*255).astype(np.uint8)).resize((S,S),Image.BICUBIC),float)/255*amp
    a=(a-a.min())/(a.max()-a.min()); y,x=np.mgrid[0:S,0:S]; d=np.hypot(x-127.5,y-127.5)/118
    m=np.clip(1-d,0,1)**1.1*np.clip((a-.18)*1.7,0,1); al=(np.clip(m*1.25,0,1)*255).astype(np.uint8)
    o=np.full((S,S,4),255,np.uint8); o[...,3]=np.asarray(Image.fromarray(al).filter(ImageFilter.GaussianBlur(3))); return Image.fromarray(o,'RGBA')
def vine():
    s=512; sf,c=surf(s); R=s*.36; cx=s/2; c.translate(cx,cx); random.seed(9)
    def pt(a,k,ph): r=R+k*math.sin(a*7+ph); return r*math.cos(a),r*math.sin(a)
    for ph,v,lw in ((math.pi,.55,9),(0,.8,10)):
        for i in range(361): (c.line_to if i else c.move_to)(*pt(math.radians(i),8,ph))
        c.close_path(); g(c,v); c.set_line_width(lw); c.stroke_preserve(); g(c,min(1,v+.2)); c.set_line_width(3); c.stroke()
    lf=leaf()
    def lay(a,out,sz,rot):
        x=(R+out)*math.cos(a); y=(R+out)*math.sin(a); return x,y,sz,rot
    base=img(sf); n=14
    for i in range(n):
        a=i/n*2*math.pi+.1; o=1 if i%2 else -1; sz=int(80 if o>0 else 58)
        x,y=(R+o*(27 if o>0 else 24))*math.cos(a),(R+o*(27 if o>0 else 24))*math.sin(a)
        rot=-math.degrees(a)-90+(180 if o<0 else 0)+(48 if i%4<2 else -48)*1
        t=lf.resize((sz,sz),Image.LANCZOS).rotate(rot,Image.BICUBIC,expand=True); base.alpha_composite(t,(int(cx+x-t.width/2),int(cx+y-t.height/2)))
    return base
def bolt():
    sf,c=surf(); P=[(196,30),(120,104),(158,122),(62,226)]
    for w,a in ((44,.10),(30,.18),(18,.4),(8,1)):
        c.move_to(*P[0]); [c.line_to(*p) for p in P[1:]]; g(c,1,a); c.set_line_width(w); c.stroke()
    return img(sf)
def save(name,im,size):
    a=np.array(im if im.width==size else im.resize((size,size),Image.LANCZOS)); a[a[...,3]==0]=(255,255,255,0)
    head=bytes([0,0,2]+[0]*9)+struct.pack('<HHBB',size,size,32,40)
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../Lumen/Media',name+'.tga'),'wb').write(head+a[...,[2,1,0,3]].tobytes())
if __name__=='__main__':
    for f in (arrow,shard,leaf,feather,smoke,bolt): save('p_'+f.__name__,f(),128)
    save('ring_vine',vine(),512)
