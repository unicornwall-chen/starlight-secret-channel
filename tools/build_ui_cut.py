import cv2,numpy as np,json
from PIL import Image
S='/mnt/user-data/uploads/偶像音樂卡牌/圖片/Gemini_Image_%s.jpeg'
F=1.05   # 原圖 1344 ↔ 畫面 1280
J={'menu':('e748ed8f01f0bbf37',dict(tv=(28,136,228,296),hanger=(28,306,228,466),capsule=(214,208,402,376),book=(214,378,402,548),star=(908,226,1256,580),gear=(1184,12,1266,90),coin=(584,12,774,88),dust=(784,12,974,88),ticket=(984,12,1174,88))),
 'free':('aa24d1bd2a7dd286',dict(songs=(26,150,376,704),ribbon=(410,10,870,160),screen=(398,180,884,558),deck=(898,166,1262,412),d1=(900,414,1016,484),d2=(1022,414,1138,484),d3=(1143,414,1259,484),start=(930,498,1228,694),back=(16,18,116,118),name=(458,572,828,682)))}
def cut(im,b,n):
    m=14;x0,y0,x1,y1=[int(v*F) for v in b];H,W=im.shape[:2];X0,Y0,X1,Y1=max(0,x0-m),max(0,y0-m),min(W,x1+m),min(H,y1+m)
    c=im[Y0:Y1,X0:X1];k=3 if (X1-X0)<420 else 2;c=cv2.resize(c,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC)
    M=np.full(c.shape[:2],cv2.GC_BGD,np.uint8);a,bb,cc,d=(x0-X0)*k,(y0-Y0)*k,(x1-X0)*k,(y1-Y0)*k;M[bb:d,a:cc]=cv2.GC_PR_BGD
    # 以金色邊框當線索
    hsv=cv2.cvtColor(c,cv2.COLOR_BGR2HSV);gold=((hsv[...,0]>12)&(hsv[...,0]<27)&(hsv[...,1]>70)&(hsv[...,2]>110)).astype(np.uint8);gold[:bb]=0;gold[d:]=0;gold[:,:a]=0;gold[:,cc:]=0
    g=cv2.morphologyEx(gold,cv2.MORPH_CLOSE,np.ones((9*k//2,9*k//2),np.uint8));cs,_=cv2.findContours(g,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);z=np.zeros_like(g);ar=max(cv2.contourArea(q) for q in cs)
    cv2.drawContours(z,[q for q in cs if cv2.contourArea(q)>ar*.02],-1,1,-1)
    M[z>0]=cv2.GC_PR_FGD;M[cv2.erode(z,np.ones((5*k,5*k),np.uint8))>0]=cv2.GC_FGD
    cv2.grabCut(c,M,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK)
    f=((M==1)|(M==3)).astype(np.uint8);f=cv2.morphologyEx(f,cv2.MORPH_OPEN,np.ones((k+1,k+1),np.uint8));cs,_=cv2.findContours(f,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);ar=max(cv2.contourArea(q) for q in cs);f=np.zeros_like(f);cv2.drawContours(f,[q for q in cs if cv2.contourArea(q)>ar*.012],-1,1,-1)
    al=cv2.GaussianBlur(cv2.erode(f,np.ones((3,3),np.uint8)).astype(np.float32),(0,0),k*.45);al=cv2.resize(al,(X1-X0,Y1-Y0),interpolation=cv2.INTER_AREA)
    o=np.dstack([im[Y0:Y1,X0:X1,::-1],(np.clip(al,0,1)*255).astype(np.uint8)]);p=Image.fromarray(o,'RGBA');bx=p.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox();p=p.crop(bx);p.save(f'/home/claude/art/uicut/{n}.png')
    return [round((X0+bx[0])/F,1),round((Y0+bx[1])/F,1),round(p.width/F,1),round(p.height/F,1)]
R={}
for a,(h,d) in J.items():
    im=cv2.cvtColor(np.array(Image.open(S%h).convert('RGB')),cv2.COLOR_RGB2BGR)
    for n,b in d.items(): R[f'{a}_{n}']=cut(im,b,f'{a}_{n}')
json.dump(R,open('/home/claude/art/uicut/pos.json','w'),indent=0);print(R)
S2=Image.new('RGB',(1500,1300),(70,30,110));x=y=mh=0
for n in R:
    p=Image.open(f'/home/claude/art/uicut/{n}.png')
    if x+p.width>1500:x=0;y+=mh+6;mh=0
    S2.paste(p,(x,y),p);x+=p.width+8;mh=max(mh,p.height)
S2.save('/home/claude/shots/uicut.png')
# 粉彩底的按鈕：把金框圍起來的範圍整個填滿
for a,n in [('menu','tv'),('menu','hanger'),('menu','capsule'),('menu','book'),('free','ribbon'),('free','d2'),('free','d3')]:
    im=cv2.cvtColor(np.array(Image.open(S%J[a][0]).convert('RGB')),cv2.COLOR_RGB2BGR);key=f'{a}_{n}';p=Image.open(f'/home/claude/art/uicut/{key}.png');x,y,w,h=R[key];X,Y=round(x*F),round(y*F)
    al=np.array(p.getchannel('A'));m=np.pad((al>90).astype(np.uint8),40);q=31 if n not in('d2','d3') else 45
    c=cv2.morphologyEx(m,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(q,q)));cs,_=cv2.findContours(c,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);z=np.zeros_like(m);cv2.drawContours(z,cs,-1,1,-1)
    z=cv2.erode(z,np.ones((3,3),np.uint8));z=np.maximum(z,m)[40:-40,40:-40].astype(np.float32);z=np.maximum(cv2.GaussianBlur(z,(0,0),.7),al/255*(al>90))
    src=im[Y:Y+p.height,X:X+p.width,::-1];Image.fromarray(np.dstack([src,(np.clip(z,0,1)*255).astype(np.uint8)]),'RGBA').save(f'/home/claude/art/uicut/{key}.png')
# 滿版背景：彩虹拱門左右鏡射接成連續的拱廊
m=Image.open(S%J['menu'][0]).convert('RGB');b=[int(v*F) for v in(437,88,843,720)];t=m.crop(b);k=960/t.height;t=t.resize((round(t.width*k),960),Image.LANCZOS);f=t.transpose(Image.FLIP_LEFT_RIGHT)
o=Image.new('RGB',(t.width*5,960))
for i in range(5):o.paste(t if i%2==0 else f,(i*t.width,0))
W=2200;o=o.crop(((o.width-W)//2,0,(o.width+W)//2,960));o.save('/home/claude/art/uicut/menu_bg.png')
S2=Image.new('RGB',(1560,720));bg=o.resize((1650,720)).crop((45,0,1605,720));S2.paste(bg,(0,0))
for n in R:
    if n.startswith('menu_'):
        p=Image.open(f'/home/claude/art/uicut/{n}.png');p=p.resize((round(p.width/F),round(p.height/F)),Image.LANCZOS);x,y=R[n][:2];S2.paste(p,(round(x+(0 if x<420 else 280)),round(y)),p)
x=460
for n in('free_ribbon','free_d2','free_d3'):p=Image.open(f'/home/claude/art/uicut/{n}.png');S2.paste(p,(x,540),p);x+=p.width+10
S2.save('/home/claude/shots/uicut2.png')
