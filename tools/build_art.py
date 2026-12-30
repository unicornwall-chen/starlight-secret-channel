# 把 Gemini 原圖整理成遊戲素材（原圖不上傳）：python3 tools/build_art.py <原圖資料夾> <去背資料夾>
import sys,os,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance,ImageChops
from scipy import ndimage as nd
SRC,CUT=sys.argv[1],sys.argv[2];OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets')
P=lambda h:Image.open(f'{SRC}/Gemini_Image_{h}.jpeg').convert('RGBA')
FONT=sys.argv[3]
def save(im,p,q=90): im.save(f'{OUT}/{p}.webp',quality=q,method=6)
BG=dict(living_room='7268183616ab04152',hallway='aa24d1bd2a7dd28613',street_sunset='bf68598de71583512',rehearsal_room='bf68598de715835112',backstage_corridor='57e6f9d7d15a06900',cafe_waffle='7268183616ab04153',stage_studio='fe4b4e95535103c7bb',stage_rose='7268183616ab0415ee',stage_candy='aa24d1bd2a7dd286dd',stage_forest='bf68598de7158351dd',stage_shrine='e748ed8f01f0bbf3cc')
for k,h in BG.items(): save(P(h).convert('RGB'),'bg/'+k,86)
# 教室圖補上之前：學校走廊調成夕陽色暫代
h=P(BG['hallway']).convert('RGB');a=np.asarray(h,np.float32)/255;a=a*np.array([1.06,.86,.68]);g=np.linspace(1.08,.86,a.shape[0])[:,None,None];a=np.clip(a*g+np.array([.06,.02,.03]),0,1);save(Image.fromarray((a*255).astype(np.uint8)),'bg/classroom',86)
save(P('bf68598de71583511').convert('RGB'),'cg/cg_e01_magic_tv',88)
def fit(im,h):
    bb=im.getchannel('A').point(lambda v:255 if v>16 else 0).getbbox();im=im.crop(bb);return im.resize((round(im.width*h/im.height),h),Image.LANCZOS) if im.height>h else im
CH={'kanade_stage':(None,1200),'rion_idle':(None,1150),'lilith_idle':(None,1200),'mieru_idle':(None,1150),'nagi_idle':(None,1150),'moe_idle':(None,1100),'mei_idle':(None,1100),'suzu_idle':(None,1150),'yu_idle':(None,1100),'sara_idle':(None,1200)}
C={}
for k,(_,h) in CH.items(): C[k]=fit(Image.open(f'{CUT}/{k}.png'),h);save(C[k],'chars/'+k)
for k,h in dict(kanade_day='aa24d1bd2a7dd2861',rion_day='e748ed8f01f0bbf3',mieru_sing='7268183616ab0415b',mieru_jump='aa24d1bd2a7dd286c',nagi_sing='e748ed8f01f0bbf3d').items(): C[k]=fit(P(h),1100);save(C[k],'chars/'+k)
def grid(h,names,cx,cy,pre):
    im=P(h);w,H=im.size
    for i,n in enumerate(names):
        c=im.crop((i%cx*w//cx,i//cx*H//cy,(i%cx+1)*w//cx,(i//cx+1)*H//cy));C[n]=fit(c,520);save(C[n],pre+n)
grid('e748ed8f01f0bbf31',['pipo_idle','pipo_angry','pipo_panic','pipo_daifuku'],2,2,'chars/')
grid('aa24d1bd2a7dd28612',['spade_idle','spade_smug','spade_angry','spade_blush'],2,2,'chars/')
grid('7268183616ab04155',['star_card','daifuku','bunny','pancake','invite','brooch'],3,2,'props/')
# 音符
N=P('bf68598de71583516')
for n,b in dict(note_star=(30,100,268,335),note_heart=(290,118,535,325),note_flip=(1070,108,1312,335),ring_white=(30,430,275,675),ring_pink=(293,430,533,672),ring_blue=(550,425,793,672),burst=(808,425,1056,675)).items():
    c=N.crop(b);c=c.crop(c.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox());save(c,'ui/'+n,92)
# 星星只留主體，去掉旁邊的小碎星
def main_only(n):
    im=Image.open(f'{OUT}/ui/{n}.webp').convert('RGBA');A=np.asarray(im).copy();l,k=nd.label(A[...,3]>120);z=nd.sum(A[...,3]>120,l,range(1,k+1));m=nd.binary_dilation(l==int(np.argmax(z))+1,iterations=5);A[...,3]=np.where(m,A[...,3],0);im=Image.fromarray(A);save(im.crop(im.getchannel('A').getbbox()),'ui/'+n,92)
main_only('note_star')
U=P('7268183616ab04150')
def cr(b): c=U.crop(b);return c.crop(c.getchannel('A').point(lambda v:255 if v>16 else 0).getbbox())
for n,b in dict(btn_pink_round=(48,295,212,465),btn_blue=(236,308,438,454),btn_gold=(460,308,664,454),btn_mint=(686,296,856,468),ribbon=(870,305,1305,460),plate_pink=(756,78,1300,232),gauge=(276,550,760,668),ico_crown=(798,550,912,664),ico_heart=(924,562,1060,654),ico_star=(1070,556,1174,662),ico_note=(1186,556,1296,656)).items(): save(cr(b),'ui/'+n,92)
# 對話框：只拉長沒有花紋的兩段，花邊不變形
f=cr((44,30,730,275));w,h=f.size;W=1200
cuts=[0,int(w*.30),int(w*.42),int(w*.58),int(w*.70),w];ex=W-w;seg=[f.crop((cuts[i],0,cuts[i+1],h)) for i in range(5)]
ws=[s.width for s in seg];ws[1]+=ex//2;ws[3]+=ex-ex//2;o=Image.new('RGBA',(W,h));x=0
for s,v in zip(seg,ws): o.paste(s.resize((v,h),Image.LANCZOS),(x,0));x+=v
save(o,'ui/dialog',94)
for n,hh in dict(menu='e748ed8f01f0bbf37',free='aa24d1bd2a7dd286',gacha='7268183616ab0415').items(): save(P(hh).convert('RGB'),'ui/'+n,90)
# 標題字
def logo(t,sz,grad,name,sub=None):
    F=ImageFont.truetype(FONT,sz);W=sz*len(t)+120;H=int(sz*1.7);m=Image.new('L',(W,H));ImageDraw.Draw(m).text((W//2,H//2),t,font=F,fill=255,anchor='mm')
    def st(k,c):
        l=Image.new('L',(W,H));ImageDraw.Draw(l).text((W//2,H//2),t,font=F,fill=255,stroke_width=k,anchor='mm');x=Image.new('RGBA',(W,H),c);x.putalpha(l);return x
    o=Image.new('RGBA',(W,H));gl=st(26,(120,70,210,255)).filter(ImageFilter.GaussianBlur(12));o.alpha_composite(gl);o.alpha_composite(st(18,(98,58,170,255)));o.alpha_composite(st(11,(255,255,255,255)))
    y=np.linspace(0,1,H)[:,None];ks=np.array(grad,float);p=np.clip((y-.22)/.56,0,1)*(len(ks)-1);i=np.minimum(p.astype(int),len(ks)-2);c=ks[i[:,0]]*(1-(p-i))+ks[i[:,0]+1]*(p-i);G=np.repeat(c[:,None,:],W,1);g=Image.fromarray(np.dstack([G,np.asarray(m)]).astype(np.uint8),'RGBA');o.alpha_composite(g);save(o.crop(o.getbbox()),'ui/'+name,94)
logo('星光秘密頻道',150,[(255,140,196),(190,130,255),(90,170,255)],'logo')
# 卡片
def card(cid,stars,ch,bgk,crop=.62,dx=0,scale=1.0,dy=0,extra=(),cg=None):
    W,H=480,640;b=Image.open(f'{OUT}/{cg or "bg/"+bgk}.webp').convert('RGB');s=H/b.height;b=b.resize((int(b.width*s),H),Image.LANCZOS);b=b if cg else b.filter(ImageFilter.GaussianBlur(1.6));x=(b.width-W)//2+(dx if cg else 0);o=b.crop((x,0,x+W,H)).convert('RGBA')
    lt=Image.new('RGBA',(W,H),(255,255,255,0));d=ImageDraw.Draw(lt)
    for i in range(14):
        import math;a=math.radians(-90+(i-6.5)*13);d.polygon([(W/2,H*.5),(W/2+900*math.cos(a-.045),H*.5+900*math.sin(a-.045)),(W/2+900*math.cos(a+.045),H*.5+900*math.sin(a+.045))],fill=(255,255,255,34))
    if not cg:o.alpha_composite(lt.filter(ImageFilter.GaussianBlur(3)))
    for ch,crop,dx,scale,dy in [*extra,(ch,crop,dx,scale,dy)] if ch else []:
     c=C[ch];c=c.crop((0,0,c.width,int(c.height*crop)));k=min((H-96)/c.height,W*1.02/c.width)*scale;c=c.resize((int(c.width*k),int(c.height*k)),Image.LANCZOS)
     sh=Image.new('RGBA',c.size,(60,20,90,255));sh.putalpha(c.getchannel('A').point(lambda v:v*3//5));px=(W-c.width)//2+dx;py=H-24-c.height+dy
     L=Image.new('RGBA',(W,H));L.paste(sh,(px+6,py+8),sh);o.alpha_composite(L.filter(ImageFilter.GaussianBlur(9)));L=Image.new('RGBA',(W,H));L.paste(c,(px,py),c);o.alpha_composite(L)
    y=np.linspace(0,1,H)[:,None];al=np.clip((y-.72)/.28,0,1)*205;o.alpha_composite(Image.fromarray(np.dstack([np.full((H,W),70),np.full((H,W),30),np.full((H,W),110),np.repeat(al,W,1)]).astype(np.uint8),'RGBA'))
    cols={2:[(214,226,240),(150,170,200)],3:[(255,236,170),(222,160,70)],4:[(255,190,225),(205,110,220)],5:[(255,160,190),(255,230,140),(140,230,220),(170,160,255)]}[stars]
    t=np.linspace(0,1,W+H);cc=np.array(cols,float);p=(np.sin(t*9)*.5+.5)*(len(cc)-1);i=np.minimum(p.astype(int),len(cc)-2);r=cc[i]*(1-(p-i))[:,None]+cc[i+1]*(p-i)[:,None];gx,gy=np.meshgrid(np.arange(W),np.arange(H));fr=r[gx+gy]
    def rr(ins,rad): m=Image.new('L',(W*2,H*2));ImageDraw.Draw(m).rounded_rectangle((ins*2,ins*2,(W-ins)*2-1,(H-ins)*2-1),rad*2,fill=255);return m.resize((W,H),Image.LANCZOS)
    ring=ImageChops.subtract(rr(0,30),rr(13,20));F=Image.fromarray(np.dstack([fr,np.asarray(ring)]).astype(np.uint8),'RGBA');o.alpha_composite(F)
    for a,bb,c2 in((2,29,(255,255,255,170)),(12,20,(120,70,60,150))):
        z=ImageChops.subtract(rr(a,bb),rr(a+2,bb-1));q=Image.new('RGBA',(W,H),c2);q.putalpha(z.point(lambda v:v*c2[3]//255));o.alpha_composite(q)
    st=Image.open(f'{OUT}/ui/ico_star.webp').convert('RGBA');st=st.resize((46,int(46*st.height/st.width)),Image.LANCZOS)
    for i in range(stars): o.alpha_composite(st,(int(W/2-stars*23+i*46),H-76))
    o.putalpha(ImageChops.multiply(o.getchannel('A'),rr(0,30)));save(o,'cards/'+cid,90)
card('card_kanade_00',2,'kanade_day','hallway',.60);card('card_kanade_01',3,'kanade_stage','stage_studio',.62)
card('card_rion_01',3,'rion_idle','stage_studio',.56);card('card_lilith_01',3,'lilith_idle','stage_rose',.60);card('card_mieru_01',3,'mieru_idle','stage_rose',.58);card('card_nagi_01',3,'nagi_idle','stage_rose',.58)
card('card_moe_01',3,'moe_idle','stage_candy',.60);card('card_mei_01',3,'mei_idle','stage_candy',.58);card('card_suzu_01',3,'suzu_idle','stage_shrine',.62);card('card_yu_01',3,'yu_idle','stage_forest',.60);card('card_sara_01',4,'sara_idle','stage_forest',.58)
# 第 1 集卡池
card('g01_pipo_busy',2,'pipo_panic','stage_studio',1,0,.86,-120);card('g01_pipo_daifuku',2,'pipo_daifuku','rehearsal_room',1,0,.86,-120);card('g01_rion_monitor',2,'rion_day','classroom',.58)
card('g01_spade',3,'spade_smug','stage_rose',1,0,.95,-110);card('g01_magic_tv',3,None,'',cg='cg/cg_e01_magic_tv',dx=20)
card('g01_crown',4,'lilith_idle','stage_rose',.60,0,.94,0,extra=[('mieru_idle',.62,-128,.80,-10),('nagi_idle',.62,136,.80,-10)])
# 圖示
def icon(n):
    im=Image.new('RGBA',(n,n));y=np.linspace(0,1,n)[:,None,None];a=np.array([[255,178,222]])*(1-y)+np.array([[134,120,255]])*y;im=Image.fromarray(np.repeat(a,n,1).astype(np.uint8)).convert('RGBA')
    b=Image.open(f'{OUT}/ui/burst.webp').convert('RGBA').resize((int(n*1.1),)*2,Image.LANCZOS);b.putalpha(b.getchannel('A').point(lambda v:v//2));t=Image.new('RGBA',(n,n));t.paste(b,(-n//20,-n//20),b);im.alpha_composite(t)
    c=C['kanade_stage'];c=c.crop((int(c.width*.13),0,int(c.width*.87),int(c.height*.40)));k=n*.98/c.width;c=c.resize((int(c.width*k),int(c.height*k)),Image.LANCZOS);t=Image.new('RGBA',(n,n));t.paste(c,((n-c.width)//2,n-c.height+int(n*.06)),c);im.alpha_composite(t);return im.convert('RGB')
R=os.path.join(OUT,'..');icon(512).save(R+'/web/icon-512.png');icon(192).save(R+'/web/icon-192.png');icon(180).save(R+'/web/apple-touch-icon.png');icon(256).save(R+'/icon.png')
s=Image.open(OUT+'/bg/stage_studio.webp').convert('RGBA').resize((1200,675),Image.LANCZOS).crop((0,22,1200,652));k=C['kanade_stage'].crop((0,0,C['kanade_stage'].width,900));k=k.resize((int(k.width*.66),594),Image.LANCZOS);s.alpha_composite(k,(720,36));l=Image.open(OUT+'/ui/logo.webp').convert('RGBA');l=l.resize((690,int(690*l.height/l.width)),Image.LANCZOS);s.alpha_composite(l,(40,210));s.convert('RGB').save(R+'/web/preview.jpg',quality=88)
