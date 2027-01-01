# 綠幕跳舞影片 → 遊戲用連續圖（assets/films/<名稱>_0.webp… ＋ data/films.json）
# 用法：python3 tools/film.py tools/films/kanade.json（設定檔：影片、每段用到哪些格、舞步表）
# 需要 numpy、Pillow、scipy、ffmpeg。動得多的地方留多一點格、停住的地方少留，再縮小拼成幾張大圖
import numpy as np,json,sys,os,subprocess,tempfile,glob
from PIL import Image
from scipy import ndimage as nd
from concurrent.futures import ProcessPoolExecutor
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
def key(path,clean=False):
    c=np.asarray(Image.open(path).convert('RGB'),np.float32)
    bg=np.median(np.concatenate([c[:,:60].reshape(-1,3),c[:,-60:].reshape(-1,3)]),0);full=bg[1]-max(bg[0],bg[2])
    g=c[...,1]-np.maximum(c[...,0],c[...,2]);a=1-np.clip((g-full*.06)/(full*.82),0,1)
    e=np.clip(a,.12,1)[...,None];f=np.clip((c-(1-e)*bg)/e,0,255)
    f[...,1]=np.minimum(f[...,1],np.maximum(f[...,0],f[...,2])+4)                     # 綠色反光
    zone=nd.distance_transform_edt(a>.5);cap=(f[...,0]+f[...,2])/2*1.03+3;z1=np.clip((6-zone)/3,0,1)*(f[...,2]>f[...,0]-25)
    f[...,1]=np.where(f[...,1]>cap,f[...,1]*(1-z1)+cap*z1,f[...,1])                   # 頭髮邊緣的青綠色
    a=np.clip((a-.16)/.76,0,1);t=.9 if clean else .35;core=nd.binary_opening(a>t,iterations=2) if clean else a>t
    l,k=nd.label(core);z=nd.sum(core,l,range(1,k+1));keep=nd.binary_dilation(np.isin(l,[q+1 for q,v in enumerate(z) if v>z.max()*(.5 if clean else .01)]),iterations=7 if clean else 3);a=a*keep
    solid=a>.9;ix=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True);nr=f[tuple(ix)];w=np.clip((a-.3)/.6,0,1)[...,None];f=f*w+nr*(1-w)
    f=f+.55*(f-np.dstack([nd.gaussian_filter(f[...,q],1.1) for q in range(3)]))      # 影片壓縮會變淡變軟：補銳利、飽和、對比
    y=f@np.array([.299,.587,.114]);f=y[...,None]+(f-y[...,None])*1.22;f=(f-150)*1.07+150
    return np.dstack([f,a*255]).clip(0,255).astype(np.uint8)
def one(a):
    path,clean,k=a;im=Image.fromarray(key(path,clean),'RGBA').convert('RGBa');im=im.resize((round(im.width*k),round(im.height*k)),Image.LANCZOS).convert('RGBA')
    q=np.array(im);al=q[...,3].astype(np.float32);q[...,3]=np.clip((al-10)*255/233,0,255).astype(np.uint8);q[q[...,3]==0]=0;im=Image.fromarray(q,'RGBA');ys,xs=np.where(q[...,3]>10);x0,y0=int(xs.min()),int(ys.min());return im.crop((x0,y0,int(xs.max())+1,int(ys.max())+1)),x0,y0
def pick(d,ranges,step,skip):          # 動得多的地方留多一點格，停住的地方少留
    out=set()
    for a,b in ranges:
        s=0;last=a;out|={a,b}
        for i in range(a+1,b+1):
            s+=d[i-2]
            if s>=step or i-last>=14:
                if i not in skip:out.add(i);s=0;last=i
    return sorted(out-set(skip))
if __name__=='__main__':
    cfg=json.load(open(sys.argv[1]));name=cfg['name'];K=cfg['scale'];P=2048;items=[]
    for ci,c in enumerate(cfg['clips']):
        tmp=c.get('frames') or tempfile.mkdtemp()
        if not glob.glob(tmp+'/*.png'):subprocess.run(['ffmpeg','-v','error','-i',c['video'],tmp+'/%04d.png'],check=True)
        fs=sorted(glob.glob(tmp+'/*.png'));S=np.stack([np.asarray(Image.open(p).convert('L').resize((320,180)),np.float32) for p in fs]);d=np.abs(np.diff(S,axis=0)).mean((1,2))
        sm=nd.gaussian_filter1d(d,2.0);use=pick(d,c['ranges'],cfg['step'],c.get('skip',[]));cl=c.get('clean',[0,-1])
        with ProcessPoolExecutor() as ex:res=list(ex.map(one,[(fs[i-1],cl[0]<=i<=cl[1],K) for i in use]))
        gx=c.get('ground',[[1,cfg['foot'][1],1.0]]);gt=[g[0] for g in gx]
        for i,(im,ox,oy) in zip(use,res):
            gy=float(np.interp(i,gt,[g[1] for g in gx]));sc=float(np.interp(i,gt,[g[2] for g in gx]))
            items.append([ci*1000+i,im,round(ox/K-cfg['foot'][0],1),round(oy/K-gy,1),round(1/sc/K,4),round(float(sm[min(i-1,len(sm)-1)]),2)])
        print(c['name'],len(use),'格')
    # 拼圖：高的先放，一排一排塞
    pages=[];rows=[];pos={}
    for n in sorted(range(len(items)),key=lambda n:(n//90,-items[n][1].height)):
        w,h=items[n][1].size
        for r in rows:
            if r[2]>=h and r[3]+w<=P:break
        else:
            pg=next((p for p in range(len(pages)) if pages[p]+h+2<=P),None)
            if pg is None:pages.append(0);pg=len(pages)-1
            r=[pg,pages[pg],h,0];rows.append(r);pages[pg]+=h+2
        pos[n]=(r[0],r[3],r[1]);r[3]+=w+2
    os.makedirs(R+'/assets/films',exist_ok=True)
    for f in glob.glob(f'{R}/assets/films/{name}_*'):os.remove(f)
    size=0
    for p,h in enumerate(pages):
        im=Image.new('RGBA',(P,(h+3)//4*4))
        for n,(q,x,y) in pos.items():
            if q==p:im.paste(items[n][1],(x,y))
        o=f'{R}/assets/films/{name}_{p}.webp';im.save(o,quality=86,method=6,alpha_quality=90);size+=os.path.getsize(o)
    frames=[[it[0],*pos[n],*it[1].size,*it[2:]] for n,it in enumerate(items)]
    p=R+'/data/films.json';D=json.load(open(p)) if os.path.exists(p) else {}
    D[name]=dict(tall=cfg['tall'],scale=K,pages=len(pages),frames=frames,moves=cfg['moves'],pre=cfg['pre'],post=cfg['post'],finish=cfg['finish'],joins=cfg.get('joins',[]))
    json.dump(D,open(p,'w'),ensure_ascii=False,separators=(',',':'));print(len(frames),'格',len(pages),'頁',size//1024,'KB，顯示記憶體約',P*sum(pages)*4>>20,'MB')
