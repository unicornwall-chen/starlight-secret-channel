# 第 5 集「星空畫冊」：把 Noto Emoji（SIL OFL）的動物線稿轉成金色插畫＋一筆一筆畫出來的星座線
# 用法：python3 tools/build_pages.py <noto-emoji 的 woff2> [預覽圖]
import sys,json,os,numpy as np
import cv2
from scipy.ndimage import binary_fill_holes
from PIL import Image,ImageFilter,ImageDraw
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
P=[('deer','🦌','飛天小鹿'),('squirrel','🐿','打小鼓的松鼠'),('bird','🐦','合唱的小鳥'),('rabbit','🐇','月亮上的兔子'),('owl','🦉','說晚安的貓頭鷹'),('moon','🌙','晚安月亮')]
f=TTFont(sys.argv[1]);gs=f.getGlyphSet();cm=f.getBestCmap()
def flat(n):
    p=DecomposingRecordingPen(gs);gs[n].draw(p);C=[];c=[]
    for op,a in p.value:
        if op=='moveTo':c=[a[0]]
        elif op=='lineTo':c.append(a[0])
        elif op=='qCurveTo':
            pts=list(a);cur=c[-1]
            for i in range(len(pts)-1):
                q=pts[i];e=pts[i+1] if i==len(pts)-2 else((pts[i][0]+pts[i+1][0])/2,(pts[i][1]+pts[i+1][1])/2)
                c+=[((1-t)**2*cur[0]+2*t*(1-t)*q[0]+t*t*e[0],(1-t)**2*cur[1]+2*t*(1-t)*q[1]+t*t*e[1]) for t in np.linspace(.125,1,8)];cur=e
        elif op=='curveTo':
            s,(x,y,z)=c[-1],a;c+=[tuple((1-t)**3*s[k]+3*t*(1-t)**2*x[k]+3*t*t*(1-t)*y[k]+t**3*z[k] for k in(0,1)) for t in np.linspace(.1,1,10)]
        elif op in('closePath','endPath'):
            if len(c)>2:C.append(np.array(c+[c[0]]))
    return C
out={};prev=[]
for k,ch,name in P:
    C=flat(cm[ord(ch)]);A=np.concatenate(C);lo,hi=A.min(0),A.max(0);s=(hi-lo).max();mid=(lo+hi)/2
    C=[np.stack([(c[:,0]-mid[0])/s,-(c[:,1]-mid[1])/s],1) for c in C]     # -0.5~0.5，y 往下
    N=512*2;m=Image.new('L',(N,N),0)
    area=lambda c:.5*np.sum(c[:-1,0]*c[1:,1]-c[1:,0]*c[:-1,1])
    big=max(C,key=lambda c:abs(area(c)));sg=np.sign(area(big))
    ink=np.zeros((N,N),int)
    for c in C:
        t=Image.new('L',(N,N),0);ImageDraw.Draw(t).polygon([tuple(p) for p in (c*.86+.5)*N],fill=1);ink+=np.array(t).astype(int)*int(np.sign(area(c))*sg)
    line=Image.fromarray(((ink>0)*255).astype('uint8')).resize((512,512),Image.LANCZOS)
    b=Image.new('L',(N,N),0);ImageDraw.Draw(b).polygon([tuple(p) for p in (big*.86+.5)*N],fill=255)
    full=binary_fill_holes(cv2.morphologyEx(((np.array(b)>0)|(ink>0)).astype('uint8'),cv2.MORPH_CLOSE,np.ones((9,9),'uint8')));b=Image.fromarray((full*255).astype('uint8'))
    ct=max(cv2.findContours(full.astype('uint8'),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],key=cv2.contourArea)[:,0,:].astype(float);ct=np.stack([np.convolve(np.r_[ct[-6:,j],ct[:,j],ct[:6,j]],np.ones(9)/9,'same')[6:-6] for j in(0,1)],1);big=(np.r_[ct,ct[:1]]/N-.5)/.86
    body=b.resize((512,512),Image.LANCZOS)
    L=np.array(line)/255.;B=np.array(body)/255.;yy=np.linspace(0,1,512)[:,None]
    fillc=np.array([255,205,92])*(1-yy[...,None])+np.array([255,120,178])*yy[...,None]
    glow=np.array(body.filter(ImageFilter.GaussianBlur(16)))/255.
    a=np.maximum(np.maximum(L,B*.95),glow*.35);rgb=np.broadcast_to(np.array([255,226,150.]),(512,512,3))*(1-B[...,None])+fillc*B[...,None];rgb=rgb*(1-L[...,None])+np.array([255,253,240])*L[...,None]
    halo=np.array(Image.fromarray(cv2.dilate(np.array(body),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(27,27)))).filter(ImageFilter.GaussianBlur(5)))/255.*.8   # 深紫色光暈：放在亮亮的森林前也看得清楚
    A2=a+halo*(1-a);rgb=(rgb*a[...,None]+np.array([62,38,128.])*(halo*(1-a))[...,None])/np.maximum(A2,.001)[...,None];a=A2
    im=Image.fromarray(np.dstack([rgb,a*255]).clip(0,255).astype('uint8'));im.resize((320,320),Image.LANCZOS).save(f'{R}/assets/ui/page_{k}.webp',quality=90);prev.append(im)
    # 外圈等距取 120 點，給遊戲一筆一筆畫
    d=np.r_[0,np.cumsum(np.hypot(*np.diff(big,axis=0).T))];q=np.linspace(0,d[-1],121);st=int(np.argmin(big[:,1]));big=np.r_[big[st:-1],big[:st+1]];d=np.r_[0,np.cumsum(np.hypot(*np.diff(big,axis=0).T))]
    out[k]={'name':name,'line':[[round(float(np.interp(x,d,big[:,j])*.86),4) for j in(0,1)] for x in q]};print(k,len(C),'輪廓')
json.dump(out,open(R+'/data/pages.json','w'),ensure_ascii=False)
if len(sys.argv)>2:
    S=Image.new('RGB',(320*6,640),(26,24,70))
    for i,im in enumerate(prev):
        q=im.resize((320,320));S.paste(q,(i*320,0),q);D=ImageDraw.Draw(S);D.line([(i*320+160+x*320,480+y*320) for x,y in out[P[i][0]]['line']],fill=(255,240,180),width=3)
    S.save(sys.argv[2])
