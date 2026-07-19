import math, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

SS = 6
SIZE = 260
W = SIZE * SS
OUT = "/home/user/AnalogData-Watch-Face/docs/preview"
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def Fnt(sz, bold=True):
    p="/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"%("-Bold" if bold else "")
    try: return ImageFont.truetype(p,int(sz))
    except: return ImageFont.load_default()

def rgb(h):
    if isinstance(h,(tuple,list)): return tuple(h[:3])
    return ((h>>16)&255,(h>>8)&255,h&255)
def lerp(a,b,t):
    ca,cb=rgb(a),rgb(b); return tuple(int(ca[i]+(cb[i]-ca[i])*t) for i in range(3))

def pt(cx,cy,a,ac,out):
    s=math.sin(a);c=math.cos(a); return (cx+out*s+ac*c, cy-out*c+ac*s)

def new_layer(): return Image.new("RGBA",(W,W),(0,0,0,0))

def radial(img,cx,cy,R,c0,c1,gamma=1.4):
    d=ImageDraw.Draw(img)
    for i in range(int(R),0,-1):
        t=(i/R)**gamma
        d.ellipse([cx-i,cy-i,cx+i,cy+i],fill=lerp(c0,c1,t))

def add_noise(img,amount=10):
    n=Image.effect_noise((W,W),amount).convert("L")
    n=n.filter(ImageFilter.GaussianBlur(SS*0.4))
    noise_rgba=Image.merge("RGBA",(n,n,n,Image.new("L",(W,W),22)))
    img.alpha_composite(noise_rgba)

def glow_shape(base, draw_fn, blur, glow_alpha=180):
    """Draw crisp shape + soft outer glow (lume look)."""
    layer=new_layer(); d=ImageDraw.Draw(layer); draw_fn(d)
    g=layer.filter(ImageFilter.GaussianBlur(blur))
    if glow_alpha<255:
        a=g.split()[3].point(lambda v:int(v*glow_alpha/255))
        g.putalpha(a)
    base.alpha_composite(g); base.alpha_composite(layer)

def drop_shadow(base, draw_fn, blur, off, alpha=150):
    layer=new_layer(); d=ImageDraw.Draw(layer); draw_fn(d,(0,0,0,255))
    sh=layer.filter(ImageFilter.GaussianBlur(blur))
    a=sh.split()[3].point(lambda v:int(v*alpha/255))
    sh.putalpha(a)
    base.alpha_composite(ImageChops.offset(sh,int(off[0]),int(off[1])))

def glass_glare(img,cx,cy,R):
    layer=new_layer(); d=ImageDraw.Draw(layer)
    # broad soft highlight upper-left
    d.ellipse([cx-R*0.9,cy-R*1.0,cx+R*0.2,cy-R*0.1],fill=(255,255,255,26))
    layer=layer.filter(ImageFilter.GaussianBlur(SS*10))
    # clip to dial
    mask=Image.new("L",(W,W),0); ImageDraw.Draw(mask).ellipse([cx-R,cy-R,cx+R,cy+R],fill=255)
    layer.putalpha(ImageChops.multiply(layer.split()[3],mask))
    img.alpha_composite(layer)

def brushed_bezel(img,cx,cy,rout,rin,light,mid,dark):
    d=ImageDraw.Draw(img)
    for i in range(int(rout),int(rin),-1):
        t=(i-rin)/(rout-rin)
        # radial shading: brighter top-left
        d.ellipse([cx-i,cy-i,cx+i,cy+i],fill=lerp(mid,dark,abs(t-0.5)*2))
    # angular brushed streaks
    ov=new_layer(); od=ImageDraw.Draw(ov)
    for k in range(720):
        a=k/720*2*math.pi
        c=light if (k%2==0) else dark
        p0=pt(cx,cy,a,0,rin);p1=pt(cx,cy,a,0,rout)
        od.line([p0[0],p0[1],p1[0],p1[1]],fill=(c[0],c[1],c[2],22),width=SS)
    img.alpha_composite(ov)
    # inner + outer edge highlight
    d.ellipse([cx-rin,cy-rin,cx+rin,cy+rin],outline=(20,20,22,255),width=SS)
    d.arc([cx-rout,cy-rout,cx+rout,cy+rout],200,340,fill=(light[0],light[1],light[2],255),width=SS*2)

def ceramic_bezel(img,cx,cy,rout,rin,insert,scale_col,pip_col,nums=True):
    d=ImageDraw.Draw(img)
    for i in range(int(rout),int(rin),-1):
        t=(i-rin)/(rout-rin)
        d.ellipse([cx-i,cy-i,cx+i,cy+i],fill=lerp(insert,(0,0,0),abs(t-0.55)*1.2))
    # top gloss
    d.arc([cx-rout,cy-rout,cx+rout,cy+rout],200,340,fill=(90,90,96,180),width=SS*2)
    rmid=(rout+rin)/2
    for i in range(60):
        a=i/60*2*math.pi
        big=(i%5==0)
        t0=pt(cx,cy,a,0,rout-SS*2);t1=pt(cx,cy,a,0,rin+ (SS*2 if not big else SS*6))
        d.line([t0[0],t0[1],t1[0],t1[1]],fill=scale_col,width=SS*3 if big else SS)
    # pip triangle at 12
    p=[pt(cx,cy,0,0,rout-SS*2),pt(cx,cy,0,-rout*0.05,rin+SS*8),pt(cx,cy,0,rout*0.05,rin+SS*8)]
    d.polygon(p,fill=pip_col)
    if nums:
        fn=Fnt((rout-rin)*0.62)
        for h,txt in [(3,"15"),(6,"30"),(9,"45")]:
            a=h/12*2*math.pi; pp=pt(cx,cy,a,0,rmid)
            d.text((pp[0],pp[1]),txt,font=fn,fill=(240,240,240,255),anchor="mm")

def minute_track(img,cx,cy,R,col,major=None):
    d=ImageDraw.Draw(img)
    for i in range(60):
        a=i/60*2*math.pi; big=(i%5==0)
        o0=pt(cx,cy,a,0,R*(0.895 if big else 0.905));o1=pt(cx,cy,a,0,R*0.94)
        d.line([o0[0],o0[1],o1[0],o1[1]],fill=(major or col) if big else col,width=SS*2 if big else SS)

def sun_dots(img,cx,cy,R,sr,ss):
    def mk(h,col):
        a=(h%12)/12*2*math.pi;c=pt(cx,cy,a,0,R*0.855)
        glow_shape(img,lambda d:d.ellipse([c[0]-SS*4,c[1]-SS*4,c[0]+SS*4,c[1]+SS*4],fill=col+(255,)),SS*4,160)
        d=ImageDraw.Draw(img);d.ellipse([c[0]-SS*1.4,c[1]-SS*1.4,c[0]+SS*1.4,c[1]+SS*1.4],fill=(255,255,255,230))
    mk(sr,rgb(0xF39A2E)); mk(ss,rgb(0x5B8DEF))

def sword_hand(img,cx,cy,a,ln,hw,tail,light,dark,lume,glow=True):
    def frame(d,col=None):
        p=[pt(cx,cy,a,0,ln),pt(cx,cy,a,hw,ln*0.30),pt(cx,cy,a,0,-tail),pt(cx,cy,a,-hw,ln*0.30)]
        d.polygon(p,fill=col or dark)
    drop_shadow(img,frame,SS*3,(SS*3,SS*4),150)
    d=ImageDraw.Draw(img); frame(d,dark)
    d.polygon([pt(cx,cy,a,0,ln),pt(cx,cy,a,0,-tail),pt(cx,cy,a,-hw,ln*0.30)],fill=light)
    def core(d,col=None):
        p=[pt(cx,cy,a,0,ln*0.88),pt(cx,cy,a,hw*0.5,ln*0.30),pt(cx,cy,a,0,-tail*0.5),pt(cx,cy,a,-hw*0.5,ln*0.30)]
        d.polygon(p,fill=col or (lume+(255,)))
    if glow: glow_shape(img,core,SS*2.5,150)
    else: core(ImageDraw.Draw(img))

def pencil_hand(img,cx,cy,a,ln,hw,tail,light,dark,lume):
    def frame(d,col=None):
        p=[pt(cx,cy,a,-hw,-tail),pt(cx,cy,a,hw,-tail),pt(cx,cy,a,hw,ln*0.86),
           pt(cx,cy,a,0,ln),pt(cx,cy,a,-hw,ln*0.86)]
        d.polygon(p,fill=col or dark)
    drop_shadow(img,frame,SS*3,(SS*3,SS*4),150)
    d=ImageDraw.Draw(img);frame(d,dark)
    d.polygon([pt(cx,cy,a,-hw,-tail),pt(cx,cy,a,0,-tail),pt(cx,cy,a,0,ln),pt(cx,cy,a,-hw,ln*0.86)],fill=light)
    def core(d,col=None):
        p=[pt(cx,cy,a,-hw*0.5,-tail*0.5),pt(cx,cy,a,hw*0.5,-tail*0.5),pt(cx,cy,a,hw*0.5,ln*0.82),
           pt(cx,cy,a,0,ln*0.95),pt(cx,cy,a,-hw*0.5,ln*0.82)]
        d.polygon(p,fill=col or (lume+(255,)))
    glow_shape(img,core,SS*2.5,150)

def second_hand(img,cx,cy,a,ln,tail,col,lip=True):
    def s(d,c=None):
        a0=pt(cx,cy,a,0,-tail);a1=pt(cx,cy,a,0,ln)
        d.line([a0[0],a0[1],a1[0],a1[1]],fill=c or (col+(255,)),width=SS*2)
    drop_shadow(img,s,SS*2,(SS*2,SS*3),130)
    d=ImageDraw.Draw(img);s(d)
    cw=pt(cx,cy,a,0,-tail*0.6);d.ellipse([cw[0]-SS*4,cw[1]-SS*4,cw[0]+SS*4,cw[1]+SS*4],fill=col+(255,))
    if lip:
        lp=pt(cx,cy,a,0,ln*0.82);d.ellipse([lp[0]-SS*5,lp[1]-SS*5,lp[0]+SS*5,lp[1]+SS*5],fill=col+(255,))

def hub(img,cx,cy,R,light,dark,acc):
    d=ImageDraw.Draw(img)
    d.ellipse([cx-R*0.05,cy-R*0.05,cx+R*0.05,cy+R*0.05],fill=dark)
    d.ellipse([cx-R*0.032,cy-R*0.032,cx+R*0.032,cy+R*0.032],fill=light)
    d.ellipse([cx-R*0.012,cy-R*0.012,cx+R*0.012,cy+R*0.012],fill=acc+(255,) if isinstance(acc,tuple) else rgb(acc)+(255,))

def moon_mini(img,x,y,r,lit,shadow,outline,p):
    d=ImageDraw.Draw(img)
    waxing=p<0.5;ct=math.cos(2*math.pi*p)
    d.ellipse([x-r,y-r,x+r,y+r],fill=shadow)
    ri=int(r)
    for dy in range(-ri,ri+1):
        w=math.sqrt(max(0,r*r-dy*dy));xt=ct*w
        frm,to=(xt,w) if waxing else (-w,-xt)
        if to>frm:d.line([x+frm,y+dy,x+to,y+dy],fill=lit,width=1)
    # maria (dark patches) so a gibbous/full moon still reads as the moon
    mare=lerp(lit,shadow,0.32)
    for (mx,my,mr) in [(-0.28,-0.18,0.26),(0.22,0.10,0.20),(-0.05,0.34,0.16),(0.34,-0.30,0.13)]:
        cx2,cy2=x+mx*r,y+my*r
        onlit = (ct*(math.sqrt(max(0,r*r-(cy2-y)**2)))<= (cx2-x)) if waxing else ((cx2-x)<= -ct*(math.sqrt(max(0,r*r-(cy2-y)**2))))
        if onlit:
            d.ellipse([cx2-mr*r,cy2-mr*r,cx2+mr*r,cy2+mr*r],fill=mare)
    d.ellipse([x-r,y-r,x+r,y+r],outline=outline,width=SS)

def w_icon(img,cx,cy,s,cat,sunc,cloudc,acc):
    d=ImageDraw.Draw(img)
    def cloud(cx,cy,s,col):
        d.ellipse([cx-s,cy-s*0.35,cx-s*0.1,cy+s*0.55],fill=col)
        d.ellipse([cx+s*0.1,cy-s*0.35,cx+s,cy+s*0.55],fill=col)
        d.ellipse([cx-s*0.55,cy-s*0.8,cx+s*0.55,cy+s*0.3],fill=col)
        d.rectangle([cx-s*0.95,cy+0,cx+s*0.95,cy+s*0.55],fill=col)
    def sun(cx,cy,s,col):
        for i in range(8):
            a=i/8*2*math.pi
            d.line([cx+math.sin(a)*s*0.9,cy-math.cos(a)*s*0.9,cx+math.sin(a)*s*1.35,cy-math.cos(a)*s*1.35],fill=col,width=int(max(1,s*0.16)))
        d.ellipse([cx-s*0.72,cy-s*0.72,cx+s*0.72,cy+s*0.72],fill=col)
    if cat=="partly":
        sun(cx-s*0.5,cy-s*0.45,s*0.62,sunc);cloud(cx+s*0.25,cy+s*0.25,s*0.8,cloudc)

# ---------------- HERO: PANERAI ----------------
def hero_panerai():
    img=new_layer()
    cx=cy=W/2; R=W/2*0.995
    # case/bezel steel
    brushed_bezel(img,cx,cy,R,R*0.90,rgb(0xEDEFF2),rgb(0x8C9298),rgb(0x33363A))
    # dial
    dial=new_layer()
    radial(dial,cx,cy,R*0.90,rgb(0x121214),rgb(0x000000),1.5)
    add_noise(dial,8)
    dmask=Image.new("L",(W,W),0);ImageDraw.Draw(dmask).ellipse([cx-R*0.90,cy-R*0.90,cx+R*0.90,cy+R*0.90],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dmask))
    img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.90,(120,116,104,200),(210,196,150,255))
    lume=rgb(0xCBB07A); lume_bright=rgb(0xE4CE97)
    # batons
    for i in range(12):
        if i in (0,3,6,9): continue
        a=i/12*2*math.pi
        def bat(d,i=i,a=a):
            hw=R*0.022
            p=[pt(cx,cy,a,-hw,R*0.60),pt(cx,cy,a,hw,R*0.60),pt(cx,cy,a,hw,R*0.80),pt(cx,cy,a,-hw,R*0.80)]
            d.polygon(p,fill=lume+(255,))
        glow_shape(img,bat,SS*3,120)
    # numerals 12,3,6 (sandwich, glowing) - 9 has sub-dial
    fn=Fnt(R*0.22)
    for h,txt in [(0,"12"),(3,"3"),(6,"6")]:
        a=h/12*2*math.pi;p=pt(cx,cy,a,0,R*0.66)
        def num(d,txt=txt,p=p):
            d.text((p[0],p[1]),txt,font=fn,fill=lume+(255,),anchor="mm")
        glow_shape(img,num,SS*3,110)
    # small seconds sub-dial at 9 (used for HR)
    p9=pt(cx,cy,9/12*2*math.pi,0,R*0.46);r=R*0.16
    dd=ImageDraw.Draw(img)
    dd.ellipse([p9[0]-r*1.05,p9[1]-r*1.05,p9[0]+r*1.05,p9[1]+r*1.05],fill=(0,0,0,160))
    radial_sub=new_layer();radial(radial_sub,p9[0],p9[1],r,rgb(0x141416),rgb(0x050506),1.4)
    sm=Image.new("L",(W,W),0);ImageDraw.Draw(sm).ellipse([p9[0]-r,p9[1]-r,p9[0]+r,p9[1]+r],fill=255)
    radial_sub.putalpha(ImageChops.multiply(radial_sub.split()[3],sm));img.alpha_composite(radial_sub)
    dd.arc([p9[0]-r,p9[1]-r,p9[0]+r,p9[1]+r],200,340,fill=(150,150,155,160),width=SS)
    for i in range(12):
        a=i/12*2*math.pi;t0=pt(p9[0],p9[1],a,0,r*0.78);t1=pt(p9[0],p9[1],a,0,r*0.92)
        dd.line([t0[0],t0[1],t1[0],t1[1]],fill=(150,140,110,200),width=SS)
    # HR value + tiny heart
    hs=R*0.03
    dd.ellipse([p9[0]-hs*0.5-hs*0.5,p9[1]-r*0.32-hs*0.65,p9[0]-hs*0.5+hs*0.5,p9[1]-r*0.32-hs*0.65+hs],fill=rgb(0xC8202A))
    dd.ellipse([p9[0]+hs*0.5-hs*0.5,p9[1]-r*0.32-hs*0.65,p9[0]+hs*0.5+hs*0.5,p9[1]-r*0.32-hs*0.65+hs],fill=rgb(0xC8202A))
    dd.polygon([(p9[0]-hs,p9[1]-r*0.32),(p9[0]+hs,p9[1]-r*0.32),(p9[0],p9[1]-r*0.32+hs*1.1)],fill=rgb(0xC8202A))
    dd.text((p9[0],p9[1]+r*0.12),"58",font=Fnt(R*0.085),fill=(235,235,235,255),anchor="mm")
    # weather below 12 (brand-text position)
    w_icon(img,cx-R*0.11,cy-R*0.30,R*0.05,"partly",lume+(255,),(150,150,155,255),rgb(0xC8202A))
    ImageDraw.Draw(img).text((cx+R*0.0,cy-R*0.305),"72°",font=Fnt(R*0.085),fill=lume+(255,),anchor="lm")
    # moon above 6
    moon_mini(img,cx,cy+R*0.30,R*0.075,lume_bright,rgb(0x0A0A0C),(110,104,84),0.42)
    sun_dots(img,cx,cy,R*0.90,6.23,20.87)
    # hands
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    pencil_hand(img,cx,cy,hA,R*0.50,R*0.028,R*0.14,rgb(0xE7D9A8),rgb(0x8E8054),lume_bright)
    pencil_hand(img,cx,cy,mA,R*0.80,R*0.024,R*0.14,rgb(0xE7D9A8),rgb(0x8E8054),lume_bright)
    hub(img,cx,cy,R,rgb(0xE7D9A8),rgb(0x2A2622),lume_bright)
    glass_glare(img,cx,cy,R*0.90)
    return img

# ---------------- HERO: ORIS (orange/black) ----------------
def hero_oris():
    img=new_layer()
    cx=cy=W/2;R=W/2*0.995
    brushed_bezel(img,cx,cy,R,R*0.955,rgb(0x2A2C2F),rgb(0x1A1B1D),rgb(0x0C0D0E))
    ceramic_bezel(img,cx,cy,R*0.955,R*0.86,rgb(0x121316),rgb(0xEDEDED),rgb(0xE8641E),nums=False)
    # orange minute scale on bezel
    dd=ImageDraw.Draw(img)
    for i in range(60):
        a=i/60*2*math.pi;big=(i%5==0)
        t0=pt(cx,cy,a,0,R*0.95);t1=pt(cx,cy,a,0,R*(0.90 if big else 0.925))
        dd.line([t0[0],t0[1],t1[0],t1[1]],fill=rgb(0xE8641E)+(255,),width=SS*2 if big else SS)
    fn=Fnt(R*0.06)
    for h,txt in [(3,"15"),(6,"30"),(9,"45")]:
        a=h/12*2*math.pi;p=pt(cx,cy,a,0,R*0.905)
        dd.text((p[0],p[1]),txt,font=fn,fill=rgb(0xE8641E)+(255,),anchor="mm")
    # dial
    dial=new_layer();radial(dial,cx,cy,R*0.86,rgb(0x101012),rgb(0x000000),1.5);add_noise(dial,7)
    dmask=Image.new("L",(W,W),0);ImageDraw.Draw(dmask).ellipse([cx-R*0.86,cy-R*0.86,cx+R*0.86,cy+R*0.86],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dmask));img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.85,(120,120,124,200))
    orange=rgb(0xE8641E);oh=rgb(0xF6944A);lume=rgb(0xE8E2CD)
    # markers: triangles at 12/3/6/9, batons else, orange with lume tip + bevel
    for i in range(12):
        a=i/12*2*math.pi
        if i in (0,3,6,9):
            def tri(d,a=a):
                s=R*0.05;p=[pt(cx,cy,a,0,R*0.80),pt(cx,cy,a,-s,R*0.80-s*1.4),pt(cx,cy,a,s,R*0.80-s*1.4)]
                d.polygon(p,fill=orange+(255,))
            glow_shape(img,tri,SS*2.5,90)
            dd=ImageDraw.Draw(img)
            s=R*0.05
            dd.polygon([pt(cx,cy,a,0,R*0.80),pt(cx,cy,a,-s*0.9,R*0.80-s*1.3),pt(cx,cy,a,-s*0.2,R*0.80-s*1.3)],fill=oh+(255,))
        else:
            def bat(d,a=a):
                hw=R*0.022;p=[pt(cx,cy,a,-hw,R*0.68),pt(cx,cy,a,hw,R*0.68),pt(cx,cy,a,hw,R*0.80),pt(cx,cy,a,-hw,R*0.80)]
                d.polygon(p,fill=orange+(255,))
            glow_shape(img,bat,SS*2.5,80)
            dd=ImageDraw.Draw(img);hw=R*0.022
            dd.polygon([pt(cx,cy,a,-hw,R*0.68),pt(cx,cy,a,-hw*0.4,R*0.68),pt(cx,cy,a,-hw*0.4,R*0.80),pt(cx,cy,a,-hw,R*0.80)],fill=oh+(255,))
    # date window at 6
    dd=ImageDraw.Draw(img);p=pt(cx,cy,6/12*2*math.pi,0,R*0.55)
    dd.rounded_rectangle([p[0]-R*0.075,p[1]-R*0.055,p[0]+R*0.075,p[1]+R*0.055],radius=SS*3,fill=(240,240,240,255))
    dd.rounded_rectangle([p[0]-R*0.075,p[1]-R*0.055,p[0]+R*0.075,p[1]+R*0.055],radius=SS*3,outline=(60,60,60,255),width=SS)
    dd.text((p[0],p[1]),"28",font=Fnt(R*0.08),fill=(20,20,20,255),anchor="mm")
    # data: weather top, HR right, moon left
    w_icon(img,cx-R*0.20,cy-R*0.50,R*0.055,"partly",lume+(255,),(150,150,155,255),orange)
    dd.text((cx+R*0.0,cy-R*0.505),"72°",font=Fnt(R*0.10),fill=(240,240,240,255),anchor="lm")
    hx,hy=cx+R*0.52,cy-R*0.10;s=R*0.04
    dd.ellipse([hx-s*0.5-s*0.5,hy-s*0.65,hx-s*0.5+s*0.5,hy-s*0.65+s],fill=orange+(255,))
    dd.ellipse([hx+s*0.5-s*0.5,hy-s*0.65,hx+s*0.5+s*0.5,hy-s*0.65+s],fill=orange+(255,))
    dd.polygon([(hx-s,hy),(hx+s,hy),(hx,hy+s*1.1)],fill=orange+(255,))
    dd.text((cx+R*0.52,cy+R*0.02),"58",font=Fnt(R*0.10),fill=(240,240,240,255),anchor="mm")
    moon_mini(img,cx-R*0.52,cy-R*0.02,R*0.09,lume,rgb(0x0A0A0C),(110,110,114),0.42)
    sun_dots(img,cx,cy,R*0.85,6.23,20.87)
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    sword_hand(img,cx,cy,hA,R*0.50,R*0.03,R*0.14,rgb(0xF0EAD6),rgb(0x9A9483),oh)
    sword_hand(img,cx,cy,mA,R*0.80,R*0.026,R*0.14,rgb(0xF0EAD6),rgb(0x9A9483),oh)
    second_hand(img,cx,cy,sA,R*0.82,R*0.20,orange,lip=True)
    hub(img,cx,cy,R,rgb(0xF0EAD6),rgb(0x2A2622),orange)
    glass_glare(img,cx,cy,R*0.86)
    return img

# ---------- shared complication helpers ----------
def draw_corner_data(img,cx,cy,R,lume,dim,accent,text_col,dial_shadow):
    dd=ImageDraw.Draw(img)
    # weather top
    w_icon(img,cx-R*0.20,cy-R*0.50,R*0.055,"partly",lume+(255,),dim+(255,),accent)
    dd.text((cx+R*0.0,cy-R*0.505),"72°",font=Fnt(R*0.10),fill=text_col+(255,),anchor="lm")
    dd.text((cx+R*0.03,cy-R*0.40),"H78 L61",font=Fnt(R*0.055),fill=dim+(255,),anchor="mm")
    # HR right
    hx,hy=cx+R*0.52,cy-R*0.10;s=R*0.04
    dd.ellipse([hx-s,hy-s*0.65,hx,hy-s*0.65+s],fill=accent+(255,))
    dd.ellipse([hx,hy-s*0.65,hx+s,hy-s*0.65+s],fill=accent+(255,))
    dd.polygon([(hx-s,hy),(hx+s,hy),(hx,hy+s*1.1)],fill=accent+(255,))
    dd.text((cx+R*0.52,cy+R*0.02),"58",font=Fnt(R*0.10),fill=text_col+(255,),anchor="mm")
    dd.text((cx+R*0.52,cy+R*0.13),"BPM",font=Fnt(R*0.05),fill=dim+(255,),anchor="mm")
    # moon left
    moon_mini(img,cx-R*0.52,cy-R*0.02,R*0.09,lume,dial_shadow,dim,0.42)

def make_subdial(img,x,y,r,face0,face1,rim_hi,rim_sh,tick):
    dd=ImageDraw.Draw(img)
    dd.ellipse([x-r*1.06,y-r*1.06,x+r*1.06,y+r*1.06],fill=(0,0,0,170))
    sub=new_layer();radial(sub,x,y,r,face0,face1,1.4)
    m=Image.new("L",(W,W),0);ImageDraw.Draw(m).ellipse([x-r,y-r,x+r,y+r],fill=255)
    sub.putalpha(ImageChops.multiply(sub.split()[3],m));img.alpha_composite(sub)
    dd.arc([x-r,y-r,x+r,y+r],200,340,fill=rim_hi+(180,),width=SS)
    dd.arc([x-r,y-r,x+r,y+r],20,160,fill=rim_sh+(180,),width=SS)
    for i in range(12):
        a=i/12*2*math.pi;t0=pt(x,y,a,0,r*0.78);t1=pt(x,y,a,0,r*0.92)
        dd.line([t0[0],t0[1],t1[0],t1[1]],fill=tick+(200,),width=SS)

def tiny_heart(img,x,y,s,col):
    dd=ImageDraw.Draw(img)
    dd.ellipse([x-s,y-s*0.65,x,y-s*0.65+s],fill=col+(255,))
    dd.ellipse([x,y-s*0.65,x+s,y-s*0.65+s],fill=col+(255,))
    dd.polygon([(x-s,y),(x+s,y),(x,y+s*1.1)],fill=col+(255,))

# ---------------- HERO: MILSUB ----------------
def hero_milsub():
    img=new_layer();cx=cy=W/2;R=W/2*0.995
    brushed_bezel(img,cx,cy,R,R*0.955,rgb(0x2A2C2F),rgb(0x1A1B1D),rgb(0x0C0D0E))
    ceramic_bezel(img,cx,cy,R*0.955,R*0.86,rgb(0x0E0E10),rgb(0xD8D2BD),rgb(0xC8202A),nums=False)
    dd=ImageDraw.Draw(img)
    for i in range(60):
        a=i/60*2*math.pi;big=(i%5==0)
        t0=pt(cx,cy,a,0,R*0.95);t1=pt(cx,cy,a,0,R*(0.90 if big else 0.925))
        dd.line([t0[0],t0[1],t1[0],t1[1]],fill=(216,210,189,255),width=SS*2 if big else SS)
    dial=new_layer();radial(dial,cx,cy,R*0.86,rgb(0x121214),rgb(0x000000),1.6);add_noise(dial,7)
    dm=Image.new("L",(W,W),0);ImageDraw.Draw(dm).ellipse([cx-R*0.86,cy-R*0.86,cx+R*0.86,cy+R*0.86],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dm));img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.85,(150,150,154,200),(232,226,205,255))
    lume=rgb(0xE8E2CD)
    for i in range(12):
        a=i/12*2*math.pi
        if i==0:
            def tri(d,a=a):
                s=R*0.055;d.polygon([pt(cx,cy,a,0,R*0.80+s*0.6),pt(cx,cy,a,-s,R*0.80-s*0.9),pt(cx,cy,a,s,R*0.80-s*0.9)],fill=rgb(0xC8202A)+(255,))
            glow_shape(img,tri,SS*2.5,90)
        else:
            big=i in(3,6,9)
            def dot(d,a=a,big=big):
                c=pt(cx,cy,a,0,R*0.80);rr=R*(0.05 if big else 0.038)
                d.ellipse([c[0]-rr,c[1]-rr,c[0]+rr,c[1]+rr],fill=lume+(255,))
            glow_shape(img,dot,SS*3,120)
            c=pt(cx,cy,a,0,R*0.80);rr=R*(0.05 if big else 0.038)
            dd.ellipse([c[0]-rr*0.35-rr*0.3,c[1]-rr*0.35-rr*0.3,c[0]-rr*0.35+rr*0.3,c[1]-rr*0.35+rr*0.3],fill=(255,255,255,180))
    draw_corner_data(img,cx,cy,R,lume,rgb(0x8A8A90),rgb(0xC8202A),rgb(0xF2F2F2),rgb(0x0A0A0C))
    sun_dots(img,cx,cy,R*0.85,6.23,20.87)
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    sword_hand(img,cx,cy,hA,R*0.50,R*0.032,R*0.14,rgb(0xF0EAD6),rgb(0x9A9483),rgb(0xE8E2CD))
    sword_hand(img,cx,cy,mA,R*0.80,R*0.028,R*0.14,rgb(0xF0EAD6),rgb(0x9A9483),rgb(0xE8E2CD))
    second_hand(img,cx,cy,sA,R*0.82,R*0.20,rgb(0xC8202A),lip=True)
    hub(img,cx,cy,R,rgb(0xF0EAD6),rgb(0x2A2622),rgb(0xC8202A))
    glass_glare(img,cx,cy,R*0.86)
    return img

# ---------------- HERO: SPEEDMASTER 007 ----------------
def hero_speed():
    img=new_layer();cx=cy=W/2;R=W/2*0.995
    brushed_bezel(img,cx,cy,R,R*0.90,rgb(0xEDEFF2),rgb(0x2C2E31),rgb(0x101113))
    dial=new_layer();radial(dial,cx,cy,R*0.90,rgb(0x141416),rgb(0x020203),1.5);add_noise(dial,6)
    dm=Image.new("L",(W,W),0);ImageDraw.Draw(dm).ellipse([cx-R*0.90,cy-R*0.90,cx+R*0.90,cy+R*0.90],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dm));img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.90,(220,220,222,220),(255,255,255,255))
    lume=rgb(0xF2F2F2)
    for i in range(12):
        if i in(3,6,9): continue
        a=i/12*2*math.pi
        def bat(d,a=a):
            hw=R*0.026;d.polygon([pt(cx,cy,a,-hw,R*0.70),pt(cx,cy,a,hw,R*0.70),pt(cx,cy,a,hw,R*0.82),pt(cx,cy,a,-hw,R*0.82)],fill=lume+(255,))
        glow_shape(img,bat,SS*2.5,90)
    # sub-dials
    p9=pt(cx,cy,9/12*2*math.pi,0,R*0.44);p3=pt(cx,cy,3/12*2*math.pi,0,R*0.44);p6=pt(cx,cy,6/12*2*math.pi,0,R*0.44)
    r=R*0.165;f0=rgb(0x1B1B1E);f1=rgb(0x0A0A0C);rimhi=rgb(0x6A6A70);rimsh=rgb(0x050506);tick=rgb(0x8A8A90)
    make_subdial(img,p9[0],p9[1],r,f0,f1,rimhi,rimsh,tick)
    dd=ImageDraw.Draw(img)
    frac=0.84
    dd.arc([p9[0]-r*0.72,p9[1]-r*0.72,p9[0]+r*0.72,p9[1]+r*0.72],-90,-90+int(360*frac),fill=rgb(0xE8641E)+(255,),width=SS*3)
    dd.text((p9[0],p9[1]-r*0.12),"8.4k",font=Fnt(R*0.075),fill=(240,240,240,255),anchor="mm")
    dd.text((p9[0],p9[1]+r*0.42),"STEPS",font=Fnt(R*0.045),fill=tick+(255,),anchor="mm")
    make_subdial(img,p3[0],p3[1],r,f0,f1,rimhi,rimsh,tick)
    tiny_heart(img,p3[0],p3[1]-r*0.3,R*0.028,rgb(0xC8202A))
    dd.text((p3[0],p3[1]+r*0.12),"58",font=Fnt(R*0.085),fill=(240,240,240,255),anchor="mm")
    make_subdial(img,p6[0],p6[1],r,f0,f1,rimhi,rimsh,tick)
    moon_mini(img,p6[0],p6[1],r*0.56,rgb(0xE8E2CD),rgb(0x08080A),tick,0.42)
    dd.text((cx,cy-R*0.28),"72°  H78 L61",font=Fnt(R*0.058),fill=(150,150,155,255),anchor="mm")
    sun_dots(img,cx,cy,R*0.90,6.23,20.87)
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    sword_hand(img,cx,cy,hA,R*0.48,R*0.03,R*0.13,rgb(0xFAFAFA),rgb(0xB9BDC0),rgb(0xEDEDED),glow=False)
    sword_hand(img,cx,cy,mA,R*0.78,R*0.026,R*0.13,rgb(0xFAFAFA),rgb(0xB9BDC0),rgb(0xEDEDED),glow=False)
    second_hand(img,cx,cy,sA,R*0.84,R*0.20,rgb(0xF2F2F2),lip=False)
    hub(img,cx,cy,R,rgb(0xFAFAFA),rgb(0x24262A),rgb(0xF2F2F2))
    glass_glare(img,cx,cy,R*0.90)
    return img

# ---------------- HERO: WREN (blue sunburst / orange) ----------------
def hero_wren():
    img=new_layer();cx=cy=W/2;R=W/2*0.995
    brushed_bezel(img,cx,cy,R,R*0.955,rgb(0x2A2C2F),rgb(0x1A1B1D),rgb(0x0C0D0E))
    ceramic_bezel(img,cx,cy,R*0.955,R*0.86,rgb(0x111214),rgb(0xE8934E),rgb(0xE8934E),nums=False)
    dd=ImageDraw.Draw(img)
    for i in range(60):
        a=i/60*2*math.pi;big=(i%5==0)
        t0=pt(cx,cy,a,0,R*0.95);t1=pt(cx,cy,a,0,R*(0.90 if big else 0.925))
        dd.line([t0[0],t0[1],t1[0],t1[1]],fill=rgb(0xE8934E)+(255,),width=SS*2 if big else SS)
    # sunburst dial
    dial=new_layer();radial(dial,cx,cy,R*0.86,rgb(0x3A97D6),rgb(0x05203C),1.6)
    ov=new_layer();od=ImageDraw.Draw(ov)
    for k in range(160):
        a=k/160*2*math.pi;c=(255,255,255,14) if k%2==0 else (0,0,0,20)
        od.polygon([pt(cx,cy,a,0,0),pt(cx,cy,a,-R*0.015,R*0.86),pt(cx,cy,a,R*0.015,R*0.86)],fill=c)
    dial.alpha_composite(ov)
    dm=Image.new("L",(W,W),0);ImageDraw.Draw(dm).ellipse([cx-R*0.86,cy-R*0.86,cx+R*0.86,cy+R*0.86],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dm));img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.85,(232,147,78,220),(245,179,110,255))
    orange=rgb(0xE8934E);oh=rgb(0xF6B37A)
    for i in range(12):
        a=i/12*2*math.pi
        if i in(0,3,6,9):
            def tri(d,a=a):
                s=R*0.06;d.polygon([pt(cx,cy,a,0,R*0.80+s*0.5),pt(cx,cy,a,-s,R*0.80-s),pt(cx,cy,a,s,R*0.80-s)],fill=orange+(255,))
            glow_shape(img,tri,SS*2.5,90)
        else:
            def dot(d,a=a):
                c=pt(cx,cy,a,0,R*0.80);rr=R*0.042;d.ellipse([c[0]-rr,c[1]-rr,c[0]+rr,c[1]+rr],fill=orange+(255,))
            glow_shape(img,dot,SS*2.5,90)
            c=pt(cx,cy,a,0,R*0.80);rr=R*0.042
            dd.ellipse([c[0]-rr*0.4,c[1]-rr*0.4,c[0]-rr*0.4+rr*0.5,c[1]-rr*0.4+rr*0.5],fill=oh+(255,))
    draw_corner_data(img,cx,cy,R,rgb(0xF0D9B0),rgb(0xBFD3E8),orange,rgb(0xF2F2F2),rgb(0x06182C))
    sun_dots(img,cx,cy,R*0.85,6.23,20.87)
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    sword_hand(img,cx,cy,hA,R*0.50,R*0.032,R*0.14,rgb(0xF0EAD6),rgb(0x8A9AAC),oh)
    sword_hand(img,cx,cy,mA,R*0.80,R*0.028,R*0.14,rgb(0xF0EAD6),rgb(0x8A9AAC),oh)
    second_hand(img,cx,cy,sA,R*0.82,R*0.20,orange,lip=True)
    hub(img,cx,cy,R,rgb(0xF0EAD6),rgb(0x22303E),orange)
    glass_glare(img,cx,cy,R*0.86)
    return img

# ---------------- HERO: BELL & ROSS ----------------
def hero_br():
    img=new_layer();cx=cy=W/2;R=W/2*0.995
    brushed_bezel(img,cx,cy,R,R*0.90,rgb(0xEDEFF2),rgb(0x2C2E31),rgb(0x101113))
    dial=new_layer();radial(dial,cx,cy,R*0.90,rgb(0x131315),rgb(0x000000),1.6);add_noise(dial,6)
    dm=Image.new("L",(W,W),0);ImageDraw.Draw(dm).ellipse([cx-R*0.90,cy-R*0.90,cx+R*0.90,cy+R*0.90],fill=255)
    dial.putalpha(ImageChops.multiply(dial.split()[3],dm));img.alpha_composite(dial)
    minute_track(img,cx,cy,R*0.90,(210,210,214,220),(255,255,255,255))
    lume=rgb(0xF2F2F2)
    for i in range(12):
        a=i/12*2*math.pi
        if i in(0,3,6,9):
            fn=Fnt(R*0.19);txt={0:"12",3:"3",6:"6",9:"9"}[i];p=pt(cx,cy,a,0,R*0.64)
            def num(d,txt=txt,p=p):
                d.text((p[0],p[1]),txt,font=fn,fill=lume+(255,),anchor="mm")
            glow_shape(img,num,SS*2.5,80)
        else:
            def bat(d,a=a):
                hw=R*0.02;d.polygon([pt(cx,cy,a,-hw,R*0.74),pt(cx,cy,a,hw,R*0.74),pt(cx,cy,a,hw,R*0.82),pt(cx,cy,a,-hw,R*0.82)],fill=lume+(255,))
            glow_shape(img,bat,SS*2,80)
    # off-axis data
    dd=ImageDraw.Draw(img)
    p=pt(cx,cy,10.5/12*2*math.pi,0,R*0.46)
    w_icon(img,p[0]-R*0.07,p[1]-R*0.005,R*0.045,"partly",lume+(255,),(150,150,155,255),rgb(0xE8641E))
    dd.text((p[0]+R*0.035,p[1]),"72°",font=Fnt(R*0.075),fill=(240,240,240,255),anchor="lm")
    p2=pt(cx,cy,4.5/12*2*math.pi,0,R*0.46)
    tiny_heart(img,p2[0],p2[1]-R*0.03,R*0.032,rgb(0xE8641E))
    dd.text((p2[0],p2[1]+R*0.05),"58",font=Fnt(R*0.08),fill=(240,240,240,255),anchor="mm")
    p3=pt(cx,cy,7.5/12*2*math.pi,0,R*0.46)
    moon_mini(img,p3[0],p3[1],R*0.075,lume,rgb(0x0A0A0C),(120,120,124),0.42)
    sun_dots(img,cx,cy,R*0.90,6.23,20.87)
    hA=(10+9/60)/12*2*math.pi;mA=(9+37/60)/60*2*math.pi;sA=37/60*2*math.pi
    sword_hand(img,cx,cy,hA,R*0.50,R*0.036,R*0.14,rgb(0xFAFAFA),rgb(0x1A1A1C),rgb(0xF2F2F2),glow=False)
    sword_hand(img,cx,cy,mA,R*0.82,R*0.03,R*0.14,rgb(0xFAFAFA),rgb(0x1A1A1C),rgb(0xF2F2F2),glow=False)
    second_hand(img,cx,cy,sA,R*0.84,R*0.20,rgb(0xF2F2F2),lip=False)
    hub(img,cx,cy,R,rgb(0xFAFAFA),rgb(0x1A1A1C),rgb(0xF2F2F2))
    glass_glare(img,cx,cy,R*0.90)
    return img

def finish(img,path,outsize=440):
    mask=Image.new("L",(W,W),0);ImageDraw.Draw(mask).ellipse([0,0,W,W],fill=255)
    img.putalpha(ImageChops.multiply(img.split()[3],mask))
    bg=Image.new("RGBA",(W,W),(0,0,0,255));bg.alpha_composite(img)
    out=bg.convert("RGB").resize((outsize,outsize),Image.LANCZOS)
    out.save(path);print("wrote",path);return out

FACES=[("MilSub",hero_milsub),("Speedmaster 007",hero_speed),("Oris Aquis",hero_oris),
       ("Panerai Luminor",hero_panerai),("Wren Diver",hero_wren),("Bell & Ross",hero_br)]
thumbs={}
for name,fn in FACES:
    key=name.split()[0].lower()
    thumbs[name]=finish(fn(),f"{OUT}/hero_{key}.png",outsize=300)

pad=20;label=26;cell=300;cols=3;rows=2
sw=cols*cell+(cols+1)*pad;shh=rows*(cell+label)+(rows+1)*pad
sheet=Image.new("RGB",(sw,shh),(12,12,14));sd=ImageDraw.Draw(sheet);lf=Fnt(22)
for idx,(name,_) in enumerate(FACES):
    r=idx//cols;c=idx%cols;x=pad+c*(cell+pad);y=pad+r*(cell+label+pad)
    sheet.paste(thumbs[name],(x,y))
    sd.text((x+cell/2,y+cell+3),name,fill=(235,235,235),font=lf,anchor="mt")
sheet.save(f"{OUT}/hero_contact_sheet.png");print("wrote contact sheet")
