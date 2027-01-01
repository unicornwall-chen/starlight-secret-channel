# 綠幕跳舞影片 → 遊戲用連續圖：python3 film.py <影格資料夾> <名稱> <輸出資料夾> <起,迄;...> [每幾格取一]
import numpy as np,json,sys,os
from PIL import Image
from scipy import ndimage as nd
src,name,out,ranges=sys.argv[1:5];P=2048;PH=1216
fr=[]
for r in ranges.split(';'):
    a,b,s=map(int,r.split(','));fr+=list(range(a,b+1,s))
fr=sorted(set(fr))
def key(i):
    c=np.asarray(Image.open(f'{src}/{i:04d}.png').convert('RGB'),np.float32);H,W,_=c.shape
    bg=np.median(np.concatenate([c[:,:60].reshape(-1,3),c[:,-60:].reshape(-1,3)]),0);full=bg[1]-max(bg[0],bg[2])
    g=c[...,1]-np.maximum(c[...,0],c[...,2]);a=1-np.clip((g-full*.06)/(full*.82),0,1)
    e=np.clip(a,.12,1)[...,None];f=np.clip((c-(1-e)*bg)/e,0,255)
    f[...,1]=np.minimum(f[...,1],np.maximum(f[...,0],f[...,2])*1.0+4)           # 去掉邊緣反光的綠色
    zone=nd.distance_transform_edt(a>.5);cap=(f[...,0]+f[...,2])/2*1.03+3;z1=np.clip((6-zone)/3,0,1)*(f[...,2]>f[...,0]-25);f[...,1]=np.where(f[...,1]>cap,f[...,1]*(1-z1)+cap*z1,f[...,1])   # 頭髮邊緣的青綠色
    a=np.clip((a-.16)/.76,0,1)
    l,k=nd.label(a>.35);z=nd.sum(a>.35,l,range(1,k+1));keep=nd.binary_dilation(np.isin(l,[q+1 for q,v in enumerate(z) if v>z.max()*.01]),iterations=3);a=a*keep
    # 邊緣顏色往外補，縮小時才不會帶到黑邊
    solid=a>.9;ix=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True);nr=f[tuple(ix)];w=np.clip((a-.3)/.6,0,1)[...,None];f=f*w+nr*(1-w)
    # 影片壓縮會變淡變軟：加飽和、對比、一點銳利
    f=f+.55*(f-np.dstack([nd.gaussian_filter(f[...,q],1.1) for q in range(3)]))
    y=f@np.array([.299,.587,.114]);f=y[...,None]+(f-y[...,None])*1.22;f=(f-150)*1.07+150
    return np.dstack([f,a*255]).clip(0,255).astype(np.uint8)
if __name__=='__main__':
    K={};
    for i in fr:
        q=key(i);ys,xs=np.where(q[...,3]>10);x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1;K[i]=(q[y0:y1,x0:x1],int(x0),int(y0))
    order=sorted(fr,key=lambda i:-K[i][0].shape[0]);pages=[];rec={};x=y=h=0;pg=np.zeros((PH,P,4),np.uint8);n=0
    for i in order:
        q,ox,oy=K[i];qh,qw=q.shape[:2]
        if x+qw+4>P:x=0;y+=h+4;h=0
        if y+qh+4>PH:pages.append(pg);pg=np.zeros((PH,P,4),np.uint8);x=y=h=0
        pg[y:y+qh,x:x+qw]=q;rec[i]=[len(pages),x,y,qw,qh,ox,oy];x+=qw+4;h=max(h,qh)
    used=y+h;pages.append(pg[:(used+3)//4*4]);os.makedirs(out,exist_ok=True)
    for n,p in enumerate(pages):Image.fromarray(p,'RGBA').save(f'{out}/{name}_{n}.webp',quality=86,method=6,alpha_quality=92);print(p.shape,os.path.getsize(f'{out}/{name}_{n}.webp')//1024,'KB')
    json.dump(dict(pages=len(pages),frames=[[i]+rec[i] for i in fr]),open(f'{out}/{name}.json','w'));print(len(fr),'格')
