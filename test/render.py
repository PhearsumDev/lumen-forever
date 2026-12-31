import sys,re,math,io,contextlib; import os; ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,ROOT+'/tools')
with contextlib.redirect_stdout(io.StringIO()): import textwidth as o
from PIL import Image,ImageDraw,ImageFont,ImageChops
from lupa import lua51 as L
o.ft=ImageFont.truetype(o.f,120,layout_engine=ImageFont.Layout.BASIC)
Z=2; TC={}
LINE=None          # tools/screenshots.py sets these: where a line of text sits, and its own pointer
POINT=None
def tex(p):
    n=p.replace('\\','/').split('/')[-1]
    if n not in TC:
        try: TC[n]=Image.open(f'{ROOT}/Lumen/Media/{n}.tga').convert('RGBA')
        except FileNotFoundError: TC[n]=None
    return TC[n]
def fnt(z): return ImageFont.truetype(o.f,max(4,z*o.k*10*Z),layout_engine=ImageFont.Layout.BASIC)
def wraplines(s,z,w):
    out=[]
    for para in s.split('\n'):
        cur=''
        for x in para.split(' '):
            t=(cur+' '+x) if cur else x
            if o.W(t,z)>w and cur: out.append(cur);cur=x
            else: cur=t
        out.append(cur)
    return out
def runtime(lang='enUS'):
    rt=L.LuaRuntime(); g=rt.globals(); g.LANG=lang
    g.PYW=lambda s,z:o.W(s or '',z); g.PYL=lambda s,z,w:len(wraplines(s or '',z,w))
    g.PYMAX=lambda s,z,w:max(o.W(x,z) for x in wraplines(s,z,w))
    rt.execute(open(ROOT+'/test/render.lua').read()); return rt
def draw(rt,root,bg=(40,34,28)):
    items,R=rt.globals().Dump(rt.eval(root)); X0,Y0,X1,Y1=[R[i] for i in (1,2,3,4)]
    W,H=int((X1-X0)*Z),int((Y1-Y0)*Z); im=Image.new('RGBA',(W,H),bg+(255,))
    its=sorted(items.values(),key=lambda t:(t.lvl,t.layer,t.sub,t.i))
    for t in its:
        l,r,top,b=(t.l-X0)*Z,(t.r-X0)*Z,(Y1-t.t)*Z,(Y1-t.b)*Z
        lay=None
        if t.kind=='Line':
            v=t.vc; lay=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(lay)
            for q in (1,.7,.45): d.line((l,b,r,top),fill=tuple(int(max(0,min(1,v[i]))*255) for i in (1,2,3))+(int(255*max(0,min(1,(v[4] or 1)))*(1.15-q)),),width=max(1,round(t.th*Z*q)))
        elif t.kind=='FontString':
            if not t.text: continue
            ls=wraplines(t.text,t.fs,(t.r-t.l) if t.wrap else 1e9) if t.wrap else t.text.split('\n')
            c=t.col or {1:1,2:1,3:1,4:1}; f=fnt(t.fs); lay=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(lay); y=(top+b)/2-len(ls)*t.fs*1.2*Z/2
            col=[c[1],c[2],c[3]]
            for s in ls:
                w=o.W(s,t.fs)*Z; x=l if t.just=='LEFT' else r-w if t.just=='RIGHT' else (l+r)/2-w/2
                for part in re.split(r'(\|c[0-9a-fA-F]{8}|\|r)',s):
                    if part.startswith('|c'): cc=[int(part[4+2*i:6+2*i],16)/255 for i in range(3)]; col=cc; continue
                    if part=='|r': col=[c[1],c[2],c[3]]; continue
                    d.text((x,y+t.fs*(LINE or .1)*Z),part,font=f,anchor='ls' if LINE else 'la',fill=tuple(int(v*255) for v in col)+(int(255*t.a*(c[4] or 1)),)); x+=f.getlength(part)
                y+=t.fs*1.2*Z
        else:
            w,h=round(r-l),round(b-top)
            if w<1 or h<1:
                if t.ct and (r-l)>0 and (b-top)>0: w,h=max(1,w),max(1,h)
                else: continue
            if t.kind=='Cooldown':
                if t.swt is None: continue
                src=tex(t.swt); vc=t.swc
            elif t.ct: src=Image.new('RGBA',(1,1),tuple(int(max(0,min(1,t.ct[i]))*255) for i in (1,2,3,4))); vc=t.vc
            else:
                src=tex(t.tex or ''); vc=t.vc
                if src is None:
                    if 'WHITE8X8' in (t.tex or ''): src=Image.new('RGBA',(1,1),(255,)*4)
                    elif 'Point' in (t.tex or ''): 
                        if POINT: POINT(im,l,top,w,h); continue
                        lay=Image.new('RGBA',(W,H)); ImageDraw.Draw(lay).polygon([(l+x*w/16,top+y*h/16) for x,y in((1,1),(1,13),(4,10),(6,15),(8,14),(6,9),(10,9))],fill=(241,234,214,255),outline=(20,18,14,255)); im.alpha_composite(lay); continue
                    else: continue
            if t.tc:
                c=t.tc; x0,x1,y0,y1=c[1],c[2],c[3],c[4]
                src=src.crop((int(min(x0,x1)*src.width),int(min(y0,y1)*src.height),max(1,int(max(x0,x1)*src.width)),max(1,int(max(y0,y1)*src.height))))
                if x0>x1: src=src.transpose(Image.FLIP_LEFT_RIGHT)
                if y0>y1: src=src.transpose(Image.FLIP_TOP_BOTTOM)
            if w>4000 or h>4000: continue
            if t.turn:                                           # corners in any order: rotated by its texcoords
                c=[t.turn[i] for i in range(1,9)]; sw,sh=src.size
                src=src.transform((w,h),Image.AFFINE,((c[4]-c[0])*sw/w,(c[2]-c[0])*sw/h,c[0]*sw,(c[5]-c[1])*sh/w,(c[3]-c[1])*sh/h,c[1]*sh),Image.BICUBIC)
            src=src.resize((w,h),Image.LANCZOS if src.width>1 else 0)
            if t.rot: src=src.rotate(math.degrees(t.rot),Image.BICUBIC)
            v=[vc[1],vc[2],vc[3],vc[4] if vc[4] is not None else 1] if vc else [1,1,1,1]
            ch=src.split(); ch=[c.point(lambda q,k=max(0,min(1,k)):int(q*k)) for c,k in zip(ch,[v[0],v[1],v[2],v[3]*t.a])]
            src=Image.merge('RGBA',ch)
            if t.kind=='Cooldown':
                m=Image.new('L',(w,h)); ImageDraw.Draw(m).pieslice((-w,-h,2*w,2*h),-90,-90+360*max(0,min(1,t.k or 0)),fill=255); src.putalpha(ImageChops.multiply(src.getchannel('A'),m))
            lay=Image.new('RGBA',(W,H)); lay.paste(src,(round(l),round(top)))
        if t.clip:
            m=Image.new('L',(W,H)); c=t.clip; ImageDraw.Draw(m).rectangle(((c[1]-X0)*Z,(Y1-c[4])*Z,(c[3]-X0)*Z,(Y1-c[2])*Z),fill=255); lay.putalpha(ImageChops.multiply(lay.getchannel('A'),m))
        if t.add: 
            a=lay.getchannel('A'); rgb=Image.composite(lay.convert('RGB'),Image.new('RGB',(W,H)),Image.new('L',(W,H),255)); rgb=ImageChops.multiply(rgb,Image.merge('RGB',(a,a,a))); im=ImageChops.add(im.convert('RGB'),rgb).convert('RGBA')
        else: im.alpha_composite(lay)
    return im.convert('RGB')
def sheet(ims,cols,path,scale=1):
    w,h=max(i.width for i in ims),max(i.height for i in ims); n=-(-len(ims)//cols); S=Image.new('RGB',(cols*(w+16),n*(h+16)),(90,80,66))
    for i,m in enumerate(ims): S.paste(m,((i%cols)*(w+16),(i//cols)*(h+16)))
    if scale!=1: S=S.resize((int(S.width*scale),int(S.height*scale)),Image.LANCZOS)
    S.save(path)
if __name__=='__main__':
    rt=runtime(sys.argv[1] if len(sys.argv)>1 else 'enUS'); ims=[]
    rt.execute('LumenDB.notices.editor=true; SlashCmdList.LUMEN("window")')
    for tab in ("Ring","Trail","GCD","Swing","Power","Sonar","Fireworks","Sword","Looks","Reactions","Behaviour"):
        rt.execute(f'if "{tab}"=="Sword" then NS.SetSword(true) end if "{tab}"=="Looks" then NS.SetSword(false) end NS.OpenTab("{tab}"); Tick(60)'); ims.append(draw(rt,'LumenOptions'))
    sheet(ims[:4],2,'/tmp/r1.png',.75); sheet(ims[4:8],2,'/tmp/r2.png',.75); sheet(ims[8:],2,'/tmp/r3.png',.75)
