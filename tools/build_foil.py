# 全套卡面：緞帶寫名字與卡名、屬性徽章、由小到大的星星
# 2、3 星＝一般印刷卡（場景圖、不閃）；4 星＝亮片箔紙＋燙金；5 星＝彩虹箔紙＋金色大光翼
# 由 build_cards.py 呼叫；人物去背圖在 art/foil/，沒有的就用遊戲裡的立繪組合
# 同時輸出箔紙遮罩 assets/cards/foil/<代號>.webp（紅＝亮片、綠＝燙金），遊戲裡照遮罩閃光
import os,math,numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageFont,ImageChops
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');W,H=600,800;S=2;w,h=W*S,H*S
FONT=os.environ.get('CARD_FONT','/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc')   # 要有「凪」這個字
DK,GD,LT=(104,58,14),(214,158,48),(255,236,160)
# 代號: 主色(亮片底), 花樣(兩種), 花樣顏色, 人物(縮放, 左右, 上下), 屬性徽章
C={
'g01_crown':((150,44,58),('rose','crown'),((236,92,110),(255,214,110)),(1,0,0),'crown'),
'g02_bubble':((238,150,182),('bubble','heart'),((255,214,232),(190,246,226)),(1.0,0,10),'heart'),
'g03_neon':((62,118,214),('bolt','star'),((150,236,255),(255,236,130)),(1.0,0,6),'bolt'),
'card_duet_01':((116,120,222),('note','star'),((190,206,255),(255,220,236)),(.98,0,0),'note'),
'g04_boots':((226,176,104),('spark5','star'),((255,236,150),(190,216,255)),(1.0,0,0),'bolt'),
'card_sara_01':((142,110,206),('moon','feather'),((255,240,180),(222,206,255)),(1,0,0),'moon'),
'g05_waltz':((58,142,120),('moon','leaf'),((255,240,170),(176,236,180)),(1.02,6,10),'moon'),
'g06_spark':((64,70,142),('drop','star'),((160,206,255),(255,232,140)),(1.0,0,0),'star'),
'card_kanade_fest':((70,74,170),('fire','fish'),((255,196,120),(255,130,120)),(1.04,0,0),'fire'),
'g07_dondon':((206,84,56),('fire','blossom'),((255,222,120),(255,206,222)),(1.0,0,6),'fire'),
'card_crown_01':((136,34,54),('crown','rose'),((255,214,110),(236,92,110)),(1.04,0,0),'crown'),
'g08_exam':((110,92,200),('star','feather'),((255,240,170),(226,216,255)),(1.0,0,6),'star'),
'card_reveal_01':((92,140,226),('crystal','star'),((196,236,255),(255,226,240)),(1.1,0,0),'star'),
'card_lilith_02':((232,140,164),('heart','bow'),((255,200,216),(255,236,240)),(1.0,0,0),'heart'),
'g09_fifty':((158,40,50),('rose','note'),((236,92,110),(255,222,150)),(1.02,0,4),'crown'),
'g10_heritage':((170,140,226),('feather','star'),((250,246,255),(255,238,160)),(1,0,0),'moon')}
C.update({
'card_kanade_ssr':((150,140,250),('star','note'),((255,244,170),(255,214,240)),(1.0,0,0),'star'),
'card_twin_ssr':((120,160,250),('star','heart'),((255,244,170),(255,214,240)),(1.04,0,0),'note'),
'card_all_ssr':((206,140,240),('note','star'),((255,244,170),(200,240,255)),(1.06,0,0),'crown'),
'card_season_1':((240,170,90),('star','feather'),((255,244,170),(255,255,255)),(.92,0,-34),'star')})
# 2、3 星的主色和徽章跟著第一個角色走
WHO={'星野奏':((104,112,214),'star'),'白鳥璃音':((70,120,200),'note'),'里歐':((44,92,190),'bolt'),'嗶啵':((226,120,160),'bubble'),'黑桃':((120,40,60),'crown'),'桃井萌':((228,96,140),'heart'),'桃井芽':((48,160,140),'leaf'),
'紅蓮莉莉絲':((160,36,54),'rose'),'琥珀蜜兒':((220,124,40),'drop'),'冰室凪':((70,160,214),'crystal'),'森野悠':((74,134,84),'leaf'),'月詠紗羅':((124,92,196),'moon'),'神樂鈴':((206,64,48),'fire'),'小萌':((228,96,140),'heart'),'粉紅皇冠兔子':((228,110,160),'crown')}
SCENE={'card_all_ssr':'/art/special/card_all_ssr.jpg','card_twin_ssr':'/assets/cg/cg_e10_twin.webp'}
def rot(p,a,x,y,s):
    c,n=math.cos(a),math.sin(a);return [(x+(u*c-v*n)*s,y+(u*n+v*c)*s) for u,v in p]
def star(n,r):return [(math.sin(i*math.pi/n)*(1 if i%2==0 else r),-math.cos(i*math.pi/n)*(1 if i%2==0 else r)) for i in range(n*2)]
def polar(f,n=72):return [(f(t)*math.sin(t),-f(t)*math.cos(t)) for t in np.linspace(0,math.tau,n,endpoint=False)]
heart=[(.062*16*math.sin(t)**3,-.062*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0,math.tau,60)]
moon=[(math.cos(t),math.sin(t)) for t in np.linspace(.75,math.tau-.75,40)]+[(.42+.74*math.cos(t),.74*math.sin(t)) for t in np.linspace(math.tau-1.15,1.15,30)]
def leafp(k=.42):return [(k*math.sin(t*math.pi),-1+2*t) for t in np.linspace(0,1,20)]+[(-k*math.sin(t*math.pi),1-2*t) for t in np.linspace(0,1,20)]
feath=[(.5*math.sin(t*math.pi)**.8*(1-.14*(i%4==3))+.28*(t-.5)**2,-1+1.7*t) for i,t in enumerate(np.linspace(0,1,24))]+[(-.34*math.sin(t*math.pi)**.8*(1-.18*(i%5==2))+.28*(t-.5)**2,.7-1.7*t) for i,t in enumerate(np.linspace(0,1,24))]
# 每個花樣：[(多邊形, 是否填色)]；線條＝開放折線
SH={'star':[star(5,.5)],'spark5':[star(8,.55)],'heart':[heart],'moon':[moon],'leaf':[leafp()],'feather':[feath],
'bubble':[polar(lambda t:.9)],'bolt':[[(.15,-1),(-.55,.15),(-.08,.15),(-.3,1),(.6,-.25),(.1,-.25),(.5,-1)]],
'crown':[[(-.9,.6),(-1,-.35),(-.5,.1),(0,-.75),(.5,.1),(1,-.35),(.9,.6)]],'crystal':[[(0,-1),(.5,-.45),(.5,.45),(0,1),(-.5,.45),(-.5,-.45)]],
'drop':[[(0,-1)]+[(.58*math.cos(t),.35+.58*math.sin(t)) for t in np.linspace(-.5,math.pi+.5,30)]],
'rose':[polar(lambda t:.82+.12*abs(math.sin(2.5*t)))],'blossom':[polar(lambda t:.45+.5*abs(math.sin(2.5*t))**.7-.12*(abs(math.sin(2.5*t))>.985))],
'bow':[[(0,-.14),(-.9,-.62),(-1,.5),(0,.14),(1,.5),(.9,-.62)]],
'fish':[[(1,0),(.5,-.38),(-.1,-.34),(-.45,-.08),(-1,-.5),(-.86,0),(-1,.5),(-.45,.08),(-.1,.34),(.5,.38)]],
'note':[[(-.1,-1),(.75,-.72),(.75,-.3),(.08,-.52),(.08,.62)]+[(-.28+.38*math.cos(t),.66+.28*math.sin(t)) for t in np.linspace(0,math.pi*1.72,20)]]}
LN={'feather':[[(.07,-.8),(0,0),(.1,1.05)]],'leaf':[[(0,-.8),(0,1.15)]],'bubble':[[(-.55+.0,-.2),(-.42,-.42),(-.2,-.56)]],'crystal':[[(-.5,-.45),(0,-.25),(.5,-.45)],[(0,-.25),(0,1)]],
'rose':[[(.5*math.cos(t)*t/7,.5*math.sin(t)*t/7) for t in np.linspace(0,9,40)]],'crown':[[(-.88,.36),(.88,.36)]],'blossom':[[(0,0),(.0,-.4)],[(0,0),(.38,-.12)],[(0,0),(-.38,-.12)],[(0,0),(.24,.32)],[(0,0),(-.24,.32)]],'bow':[[(0,.1),(-.45,.9)],[(0,.1),(.45,.9)]],'heart':[[(-.6,-.35),(-.45,-.55),(-.25,-.55)]],'fish':[[(.62,-.08),(.68,-.08)]],'drop':[[(-.3,.3),(-.24,.55),(-.05,.66)]]}
def gold(size,seed=0):     # 燙金質感：斜向明暗
    gy,gx=np.mgrid[:size[1],:size[0]];t=np.sin((gx+gy*.7)/(46*S)+seed)*.5+.5;t=(t*.75+.25*(np.sin((gx-gy*.4)/(17*S))*.5+.5))[...,None];a=np.array((168,102,26));b=np.array((228,172,60));c=np.array((255,242,178))
    return Image.fromarray(np.where(t<.55,a+(b-a)*(t/.55),b+(c-b)*((t-.55)/.45)).astype(np.uint8),'RGB')
def motif(im,gm,name,x,y,s,a,col):
    if name=='fire':
        d=ImageDraw.Draw(im);g=ImageDraw.Draw(gm)
        for i in range(14):
            t=a+i*math.tau/14;r0,r1=.32*s,(1.0 if i%2 else .74)*s;L=[(x+r0*math.cos(t),y+r0*math.sin(t)),(x+r1*math.cos(t),y+r1*math.sin(t))];d.line(L,fill=(*col,235),width=int(.075*s)+2);g.line(L,fill=255,width=int(.03*s)+1);q=.085*s;d.ellipse((L[1][0]-q,L[1][1]-q,L[1][0]+q,L[1][1]+q),fill=(*LT,255))
        return
    for p in SH[name]:
        P=rot(p,a,x,y,s);l=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(l);d.polygon(P,fill=(*col,188))
        yy=np.linspace(0,1,8)
        im.alpha_composite(l);d=ImageDraw.Draw(im);g=ImageDraw.Draw(gm);Q=P+[P[0],P[1]];d.line(Q,fill=(*DK,255),width=5*S,joint='curve');g.line(Q,fill=255,width=int(2.6*S),joint='curve')
    for p in LN.get(name,[]):
        P=rot(p,a,x,y,s);ImageDraw.Draw(im).line(P,fill=(*DK,230),width=3*S,joint='curve');ImageDraw.Draw(gm).line(P,fill=255,width=int(1.6*S),joint='curve')
def twinkle(im,gm,x,y,z):
    P=[(x,y-z),(x+z*.13,y-z*.13),(x+z*.72,y),(x+z*.13,y+z*.13),(x,y+z),(x-z*.13,y+z*.13),(x-z*.72,y),(x-z*.13,y-z*.13)];ImageDraw.Draw(im).polygon(P,fill=(*LT,255),outline=(*DK,255));ImageDraw.Draw(gm).polygon(P,fill=255)
def sequins(col,rg):
    c=np.array(col,float);gy=np.linspace(0,1,h)[:,None,None];q=c*(1.0-.22*gy)+np.array((240,196,90))*(.22*gy);base=Image.fromarray((np.broadcast_to(q*.72,(h,w,3))).clip(0,255).astype(np.uint8),'RGB').convert('RGBA');d=ImageDraw.Draw(base);st=8.4*S;pts=[]
    for j in range(int(h/(st*.8))+2):
        for i in range(int(w/st)+2):pts.append(((i+(j%2)*.5+rg.uniform(-.3,.3))*st,(j*.8+rg.uniform(-.3,.3))*st))
    rg.shuffle(pts);hues=[(255,90,120),(255,176,60),(250,240,90),(90,236,130),(80,200,255),(150,120,255),(255,120,220)]
    for x,y in pts:
        u=rg.random();f=y/h;m=c*(1-.22*f)+np.array((240,196,90))*(.22*f);r=rg.uniform(3.4,5.2)*S
        if u<.085:k=np.array(hues[rg.integers(7)])*.8+50;r*=.82
        elif u<.30:k=m*.5+np.array((255,246,214))*.5
        else:k=m*rg.uniform(.66,1.16)+rg.uniform(0,22)
        k=tuple(int(v) for v in np.clip(k,0,255));d.ellipse((x-r,y-r,x+r,y+r),fill=(*k,255))
    return base
def band(pts_top,pts_bot):return pts_top+pts_bot[::-1]
def text(l,xy,s,size,fill,stroke,sw,ang=0,anchor='mm'):
    f=ImageFont.truetype(FONT,size*S,index=3);b=f.getbbox(s,stroke_width=sw*S);q=Image.new('RGBA',(b[2]-b[0]+20*S,b[3]-b[1]+20*S));ImageDraw.Draw(q).text((10*S-b[0],10*S-b[1]),s,font=f,fill=fill,stroke_width=sw*S,stroke_fill=stroke);q=q.rotate(ang,expand=True,resample=Image.BICUBIC);l.alpha_composite(q,(max(0,int(xy[0]*S-q.width/2)),max(0,int(xy[1]*S-q.height/2))))
def width(s,size):return ImageFont.truetype(FONT,size,index=3).getlength(s)
def people(cid,layers,im_fn):
    p=f'{R}/art/foil/{cid}.webp'
    if os.path.exists(p):return Image.open(p).convert('RGBA')
    o=Image.new('RGBA',(960,960))
    for n,crop,dx,s,dy,flip,ro in layers:
        c=im_fn(n);c=c.crop((0,0,c.width,int(c.height*crop)));k=880/c.height*s;c=c.resize((int(c.width*k),int(c.height*k)),Image.LANCZOS)
        if flip:c=c.transpose(Image.FLIP_LEFT_RIGHT)
        if ro:c=c.rotate(ro,expand=True,resample=Image.BICUBIC)
        q=Image.new('RGBA',o.size);q.paste(c,(480-c.width//2+int(dx*1.5),960-c.height+int(dy*1.5)),c);o.alpha_composite(q)
    return o.crop(o.getbbox())
def short(who):return who if len(who)<=9 else who.split('＆')[0]+'＆'+who.split('＆')[1] if len(who.split('＆'))<3 else '＆'.join(n[-2:] for n in who.split('＆'))
def prism(col,rg):       # 5 星：放射狀彩虹箔紙＋細亮片
    gy,gx=np.mgrid[:h,:w].astype(float);t=np.arctan2(gy-h*.42,gx-w*.5);r=np.hypot(gy-h*.42,gx-w*.5)/h
    hue=(t/math.tau*3+r*.9)[...,None]+np.array((0,.33,.67));k=.5+.5*np.cos(math.tau*hue);ray=(.5+.5*np.sin(t*36+np.sin(t*7)*2))[...,None]
    q=(k*.55+.45)*255*.62+np.array(col,float)*.34;q=q*(.84+.24*ray)+(np.clip(1-r*2.2,0,1)**1.5)[...,None]*np.array((110,96,60))
    sq=np.asarray(sequins((150,150,150),rg).convert('RGB'),float);q=q*(.72+.5*sq/190);return Image.fromarray(q.clip(0,255).astype(np.uint8),'RGB').convert('RGBA')
def wings(o,gm):
    for sd in(-1,1):
        for i in range(9):
            t=i/8;a=math.radians(18+t*112);ln=(330-150*t)*S;x=w/2+sd*40*S;y=h*.47+t*70*S;cx,cy=x+sd*math.sin(a)*ln*.60,y-math.cos(a)*ln*.60
            P=rot(leafp(.20),sd*a,cx,cy,ln*.56);l=Image.new('RGBA',o.size,(0,0,0,0));ImageDraw.Draw(l).polygon(P,fill=(255,252,238,205));o.alpha_composite(l);ImageDraw.Draw(o).line(P+P[:2],fill=(*DK,255),width=5*S,joint='curve');g=ImageDraw.Draw(gm);g.line(P+P[:2],fill=255,width=3*S,joint='curve');g.line(rot([(0,-.7),(0,1)],sd*a,cx,cy,ln*.56),fill=255,width=int(1.6*S))
def build(cid,stars,no,name,who,layers,im_fn,rr,pic=None):
    who=short(who)
    if stars<4:
        col,badge=WHO.get(short(who).split('＆')[0],((96,90,190),'star'));o=pic.resize((w,h),Image.LANCZOS).convert('RGBA');gm=Image.new('L',(w,h));body=gm;gt=Image.new('RGB',(w,h),(232,186,84) if stars==3 else (206,214,232))
        return deco(cid,stars,no,name,who,rr,o,gm,body,gt,col,badge)
    col,mots,mc,(z,dx,dy),badge=C[cid];rg=np.random.default_rng(sum(map(ord,cid)));o=(prism if stars==5 else sequins)(col,rg);gm=Image.new('L',(w,h))
    if cid in SCENE:   # 人太多或動作相連的，直接用整張插畫，箔紙閃光只放在人物以外
        fit=lambda q:(lambda k:q.resize((round(q.width*k),round(q.height*k)),Image.LANCZOS))(max(w/q.width,h/q.height));ctr=lambda q:q.crop(((q.width-w)//2,0,(q.width-w)//2+w,h));full=ctr(fit(Image.open(R+SCENE[cid]).convert('RGB')));o=Image.blend(full,Image.composite(prism(col,rg).convert('RGB'),full,Image.fromarray((np.linspace(1,0,h)[:,None]*np.ones((1,w))*255).astype(np.uint8))),.30).convert('RGBA');cut=ctr(fit(Image.open(f'{R}/art/foil/{cid}_mask.webp').convert('L')));o.paste(full,(0,0),cut)
        for _ in range(26):
            x,y=rg.uniform(20,W-20),rg.uniform(70,250);twinkle(o,gm,x*S,y*S,rg.uniform(6,20)*S)
        gt=gold((w,h));o.paste(gt,(0,0),gm);return deco(cid,stars,no,name,who,rr,o,gm,cut,gt,col,badge)
    if stars==5:wings(o,gm)
    # 人物
    c=people(cid,layers,im_fn);k=min(W*1.02/c.width,H*.80/c.height)*z
    if c.width*k<W*.72:k=min(W*.80/c.width,H*.86/c.height)*z
    c=c.resize((int(c.width*k*S),int(c.height*k*S)),Image.LANCZOS);c=c.filter(ImageFilter.UnsharpMask(1.6*S,70,2));px=(w-c.width)//2+dx*S;py=h-int(74*S)-c.height+dy*S
    L=Image.new('RGBA',(w,h));L.paste(c,(px,py),c);A=L.getchannel('A')
    far=A.filter(ImageFilter.GaussianBlur(20*S));fa=np.asarray(far)
    # 燙金花樣：避開人物中間，沿著兩側與上方散開
    spots=[];tries=0
    while len(spots)<15 and tries<4000:
        tries+=1;s=float(rg.choice([22,32,44,58],p=[.3,.3,.25,.15]))*(1 if tries<2500 else .6);x=rg.uniform(s*.5,W-s*.5);y=rg.uniform(80,H-170)
        if fa[int(y*S),int(x*S)]>110 and rg.random()<.985:continue
        if any(math.hypot(x-a,y-b)<(s+r)*1.12 for a,b,r in spots):continue
        spots.append((x,y,s))
    for i,(x,y,s) in enumerate(spots):motif(o,gm,mots[0 if i%5<3 else 1],x*S,y*S,s*S*.92,rg.uniform(-.6,.6),mc[0 if i%5<3 else 1])
    n=0
    while n<26:
        x,y=rg.uniform(16,W-16),rg.uniform(20,H-120);n+=1
        if rg.random()<.5:twinkle(o,gm,x*S,y*S,rg.uniform(7,24)*S)
        else:
            r=rg.uniform(2,5)*S;ImageDraw.Draw(o).ellipse((x*S-r,y*S-r,x*S+r,y*S+r),fill=(*DK,255));r*=.7;ImageDraw.Draw(gm).ellipse((x*S-r,y*S-r,x*S+r,y*S+r),fill=255)
    gt=gold((w,h));o.paste(gt,(0,0),gm)
    # 描金邊
    def grow(a,r):return a.filter(ImageFilter.GaussianBlur(r)).point(lambda v:max(0,min(255,int((v-28)*9))))
    e2=grow(A,4.6*S);e1=grow(A,2.6*S);e0=grow(A,1.0*S);gl=A.filter(ImageFilter.GaussianBlur(13*S)).point(lambda v:int(v*.62));o.paste(Image.new('RGB',(w,h),(255,246,206)),(0,0),gl);o.paste(Image.new('RGB',(w,h),DK),(0,0),e2);o.paste(gt,(0,0),e1);o.paste(Image.new('RGB',(w,h),(92,48,24)),(0,0),e0);o.alpha_composite(L)
    keep=ImageChops.subtract(e1,e0);gm=ImageChops.lighter(ImageChops.multiply(gm,ImageChops.invert(e2)),keep);body=e2
    deco(cid,stars,no,name,who,rr,o,gm,body,gt,col,badge)
def deco(cid,stars,no,name,who,rr,o,gm,body,gt,col,badge):
    # 緞帶、徽章、星星
    U=Image.new('RGBA',(w,h));d=ImageDraw.Draw(U);ug=Image.new('L',(w,h));g=ImageDraw.Draw(ug)
    def ribbon(top,bot):
        P=[(x*S,y*S) for x,y in band(top,bot)];m=Image.new('L',(w,h));ImageDraw.Draw(m).polygon(P,fill=255);dk=Image.fromarray((np.asarray(gt,float)*np.array((.62,.50,.42))).astype(np.uint8)) if stars>3 else Image.new('RGB',(w,h),tuple(int(v*.78) for v in col));U.paste(dk,(0,0),m)
        for q in(top,bot):
            q=[(x*S,y*S) for x,y in q];ImageDraw.Draw(U).line(q,fill=(255,252,240,255),width=int(4.5*S),joint='curve')
        for q,s in((top,7),(bot,-7)):
            q=[(x*S,(y+s)*S) for x,y in q];ImageDraw.Draw(ug).line(q,fill=255,width=int(1.8*S))
    DK=globals()['DK'] if stars>3 else tuple(int(v*.34) for v in col)
    f=lambda x:716-58*(x/W)**1.35            # 下緣：往右揚起的緞帶
    xs=np.linspace(-10,W+10,60);ribbon([(x,f(max(x,0))) for x in xs],[(x,f(max(x,0))+62) for x in xs])
    low=Image.new('L',(w,h));ImageDraw.Draw(low).polygon([(x*S,(f(max(x,0))+62)*S) for x in xs]+[(w+40,h+20),(-40,h+20)],fill=255);tint=Image.new('RGBA',(w,h),(*[int(v*.55) for v in col],150));tint.putalpha(low.point(lambda v:v*150//255));o.alpha_composite(tint)
    e=430          # 左上角：名字斜帶
    a=math.radians(20);ax=[(t*math.cos(a)-34,118-t*math.sin(a)-10*math.sin(t/e*math.pi)) for t in np.linspace(-30,430,40)];ribbon(ax,[(x+10,y+44) for x,y in ax])
    tc=184;text(U,(-34+tc*math.cos(a)+5,118-tc*math.sin(a)+13),who,min(25,int(25*240/max(1,width(who,25)))),(255,250,232),DK,3,20)
    o.alpha_composite(U);o.paste(gt,(0,0),ug) if stars<4 else None;gm=ImageChops.lighter(gm,ug)
    T=Image.new('RGBA',(w,h));lim={2:330,3:300,4:290,5:262}[stars];fs=min(36,int(36*lim/max(1,width(name,36))));tw=width(name,fs);x0=118;xm=x0+tw/2;sl=math.degrees(math.atan2(f(x0)-f(x0+tw),tw));text(T,(xm,f(xm)+32),name,fs,(255,249,226),DK,4,sl)
    o.alpha_composite(T)
    # 屬性徽章：大星星底＋圖案
    bd=Image.new('RGBA',(w,h));P=rot(star(5,.62),-.14,58*S,722*S,62*S);ImageDraw.Draw(bd).line(P+P[:2],fill=(255,252,240,255),width=13*S,joint='curve');ImageDraw.Draw(bd).polygon(P,fill=(*[int(v*.8) for v in col],255));ImageDraw.Draw(bd).line(P+P[:2],fill=(*DK,255),width=3*S,joint='curve');o.alpha_composite(bd)
    bg=Image.new('L',(w,h));
    if badge=='fire':motif(o,bg,'fire',58*S,724*S,27*S,0,(255,236,170))
    else:motif(o,bg,badge,58*S,724*S,25*S,-.1,(255,244,200))
    o.paste(gt,(0,0),bg);gm=ImageChops.lighter(gm,bg)
    x=0
    for i,r in enumerate((15,17,21,26,32)):
        if i<5-stars:continue       # 由小到大的星星
        x=(396,430,466,508,557)[i];y=f(x)+77.5-i*3.5;P=rot(star(5,.5),.12,x*S,y*S,r*S);dd=ImageDraw.Draw(o);dd.line(P+P[:2],fill=(*DK,255),width=10*S,joint='curve');dd.line(P+P[:2],fill=(255,252,240,255),width=6*S,joint='curve');m=Image.new('L',(w,h));ImageDraw.Draw(m).polygon(P,fill=255);o.paste(gold((w,h)),(0,0),m)
        for j in range(0,10,2):ImageDraw.Draw(o).polygon([(x*S,y*S),P[j],P[j+1]],fill=(255,246,190,255))
        gm=ImageChops.lighter(gm,m)
    cn=f'S1-{no:02}';tg=Image.new('RGBA',(w,h));ImageDraw.Draw(tg).rounded_rectangle((494*S,20*S,582*S,48*S),14*S,fill=(*DK,235),outline=(*LT,255),width=2*S);o.alpha_composite(tg);text(o,(538,34),cn,17,LT,DK,0)
    # 外框
    for i,(a,b,cc) in enumerate(((0,7,(255,252,240)),(7,11,DK))):
        m=ImageChops.subtract(rr(a),rr(b));o.paste(Image.new('RGB',(w,h),cc) if i else gt,(0,0),m)
    gm=ImageChops.lighter(gm,ImageChops.subtract(rr(0),rr(7)));o.putalpha(rr(0))
    ui=ImageChops.lighter(ImageChops.lighter(U.getchannel('A'),bd.getchannel('A')),tg.getchannel('A').point(lambda v:255 if v>20 else 0));sq=ImageChops.multiply(ImageChops.invert(ImageChops.lighter(body,ui)),rr(11))
    o=o.resize((W,H),Image.LANCZOS);mk=Image.merge('RGB',(sq,gm,Image.new('L',(w,h)))).resize((W//2,H//2),Image.LANCZOS)
    os.makedirs(R+'/assets/cards/foil',exist_ok=True);o.save(f'{R}/assets/cards/{cid}.webp',quality=90,method=6)
    if stars<4:return
    mk.save(f'{R}/assets/cards/foil/{cid}.webp',quality=70,method=6)
