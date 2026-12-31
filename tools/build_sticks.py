# 開頭畫面：把觀眾席的加油棒從底圖取出來（會搖會閃），底圖補成沒有加油棒的樣子
# 用法：python3 tools/build_sticks.py [預覽圖]
import cv2,numpy as np,json,os,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
im=cv2.imread(R+'/assets/bg/stage_dome.webp');H,W=im.shape[:2];hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV).astype(int);V=hsv[...,2];Smap=hsv[...,1]
def zone(P): m=np.zeros((H,W),np.uint8);cv2.fillPoly(m,[np.array(P)],255);return m>0
near=[[(0,474),(20,470),(60,492),(240,612),(236,640),(0,712)],[(1600,474),(1580,470),(1540,492),(1360,606),(1362,640),(1600,712)]]
up=[[(0,300),(60,322),(130,345),(130,396),(0,393)],[(1600,300),(1540,318),(1470,342),(1470,396),(1600,393)]]
far=[[(612,398),(1000,398),(1000,430),(612,430)],[(540,470),(1062,470),(1050,532),(560,532)]]
out=[];kill=np.zeros((H,W),np.uint8)
for kind,Z,thr,lo in((0,near,150,14),(1,up,150,8),(2,far,150,4)):
    for P in Z:
        z=zone(P);bg=cv2.medianBlur(V.astype(np.uint8),31 if kind<2 else 15).astype(int);m=((V>thr)&(V-bg>45)&z).astype(np.uint8)
        n,l,st,c=cv2.connectedComponentsWithStats(m,connectivity=4)
        for i in range(1,n):
            a=st[i,4]
            if a<lo or a>900:continue
            ys,xs=np.nonzero(l==i);p=np.stack([xs,ys],1).astype(float);q=p-p.mean(0)
            if len(p)<3:continue
            w,v=np.linalg.eigh(np.cov(q.T));d=v[:,1];d=d*(-1 if d[1]>0 else 1);e=q@d;L=e.max()-e.min()+1
            col=im[ys,xs].astype(float);k=col.max(1)-col.min(1);b=col[k>=np.percentile(k,50)].mean(0)[::-1];b=b/b.max();b=np.clip(1-(1-b)*1.9,.18,1)
            if kind<2 and abs(np.arctan2(d[0],-d[1]))>1.05:continue
            cx,cy=p.mean(0);base=np.array([cx,cy])-d*L/2
            out.append([kind,round(float(base[0]),1),round(float(base[1]),1),round(float(L),1),round(float(np.arctan2(d[0],-d[1])),2),round(float(max(1.5,a/L)),1),*[round(float(x),2) for x in b]])
            if kind<2:kill[l==i]=255
far_=[o for o in out if o[0]==2];np.random.default_rng(2).shuffle(far_);out=[o for o in out if o[0]<2]+[list(map(float,o)) for o in far_[:320]];print({k:sum(o[0]==k for o in out) for k in(0,1,2)})
kill=cv2.dilate(kill,np.ones((5,5),np.uint8));cl=cv2.inpaint(im,kill,5,cv2.INPAINT_TELEA)
# 補過的地方加一點座位的明暗，才不會糊成一片
g=np.random.default_rng(5).normal(0,1,(H,W));g=cv2.GaussianBlur(g,(0,0),2.2);g/=g.std();soft=cv2.GaussianBlur(kill.astype(float)/255,(0,0),2)[...,None];cl=np.clip(cl.astype(float)*(1-.22*soft)+g[...,None]*5*soft,0,255).astype(np.uint8)
cv2.imwrite('/tmp/title.png',cl)
from PIL import Image
Image.open('/tmp/title.png').save(R+'/assets/bg/title_dome.webp',quality=90,method=6);json.dump(out,open(R+'/data/sticks.json','w'))
if len(sys.argv)>1:
    v=cl.copy()
    for k,x,y,L,a,w,r,gg,b in out: cv2.line(v,(int(x),int(y)),(int(x+np.sin(a)*L),int(y-np.cos(a)*L)),(b*255,gg*255,r*255),max(1,int(w)),cv2.LINE_AA)
    cv2.imwrite(sys.argv[1],np.vstack([cl[290:730],v[290:730]]))
