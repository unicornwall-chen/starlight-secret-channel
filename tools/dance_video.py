# 綠幕跳舞影片 → 一首歌從頭跳到尾的影片 web/dance/<歌曲>.mp4（上半＝顏色、下半＝透明度，每個角色一格）
# 用法：python3 tools/dance_video.py tools/dance/song_01.json <放原始影片的資料夾>
# 遊戲裡由瀏覽器播放（web/shell.html 的 DANCE、scripts/dancer.gd），不佔下載包，也不會因為舞步變長而變卡
# 設定檔：chars.<角色>.clips＝來源影片；moves＝每個舞步 8 拍 [第幾拍, 影片編號*1000+第幾格, 左右翻]；
#         pre＝副歌第一拍往前倒著排、post＝往後排；finish＝最後的定格
import numpy as np,json,sys,os,subprocess,tempfile,glob
from PIL import Image
from scipy import ndimage as nd
from concurrent.futures import ProcessPoolExecutor
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');FPS=30
def calf(c):         # 抬腿時 AI 把小腿塗成一整片橘色陰影 → 改回膚色
    r,g,b=c[...,0],c[...,1],c[...,2];m=(r>205)&(g>140)&(g<200)&(r-g>42)&(np.abs(g-b)<34);m[:470]=False;l,k=nd.label(m);z=nd.sum(m,l,range(1,k+1)) if k else [];big=np.isin(l,[i+1 for i,v in enumerate(z) if v>260])
    w=np.clip(nd.gaussian_filter(nd.binary_dilation(big,iterations=1).astype(np.float32),.8),0,1)[...,None]*(r>150)[...,None]*(r-g>12)[...,None];return c+(np.array((250,226,210),np.float32)-c)*w*.85
def boots(c,ref):    # 右腳被畫成別雙鞋 → 用同一段影片裡的左腳（翻轉）補上；box＝左腳範圍、to＝右腳中心
    L=np.asarray(Image.open(ref['path']).convert('RGB'),np.float32);x0,x1,y0,y1=ref['box'];P=L[y0:y1,x0:x1][:,::-1];c=c.copy();bg=np.median(c[:,:60].reshape(-1,3),0);a,b=ref['erase'];c[y0+ref['dy']:,a:b]=bg
    X=ref['to'];hy=min(720,y1+ref['dy'])-y0-ref['dy'];g=P[...,1]-np.maximum(P[...,0],P[...,2]);full=bg[1]-max(bg[0],bg[2]);w=(1-np.clip((g-full*.06)/(full*.5),0,1))[...,None][:hy];T=c[y0+ref['dy']:y0+ref['dy']+hy,X:X+x1-x0];T[:]=T*(1-w)+P[:hy]*w;return c
def key(path,clean=False,edge=False):
    c=np.asarray(path,np.float32) if isinstance(path,np.ndarray) else np.asarray(Image.open(path).convert('RGB'),np.float32);bg=np.median(np.concatenate([c[:,:60].reshape(-1,3),c[:,-60:].reshape(-1,3)]),0)
    if bg[1]<min(bg[0],bg[2]):     # 洋紅底：紅藍同時過高的部分就是背景
        full=min(bg[0],bg[2])-bg[1];g=np.minimum(c[...,0],c[...,2])-c[...,1];a=1-np.clip((g-full*.16)/(full*.66),0,1);e=np.clip(a,.12,1)[...,None];f=np.clip((c-(1-e)*bg)/e,0,255)
        zone=nd.distance_transform_edt(a>.5);ins=zone>2.6;jx=nd.distance_transform_edt(~ins,return_distances=False,return_indices=True);f=np.where(ins[...,None],c,c[tuple(jx)]);a=np.where(zone<=1.5,a*.8,a);pk=(zone<7)&(np.minimum(f[...,0],f[...,2])-f[...,1]>42);f=np.where(pk[...,None],f[...,1:2]*np.array((1.0,.96,1.04))+8,f)      # 洋紅滲色：邊緣 2 格直接用往內一點的顏色
    else:
        bg=np.median(np.concatenate([c[:,:60].reshape(-1,3),c[:,-60:].reshape(-1,3)]),0);full=bg[1]-max(bg[0],bg[2])
        g=c[...,1]-np.maximum(c[...,0],c[...,2]);a=1-np.clip((g-full*.06)/(full*.82),0,1)
        e=np.clip(a,.12,1)[...,None];f=np.clip((c-(1-e)*bg)/e,0,255)
        f[...,1]=np.minimum(f[...,1],np.maximum(f[...,0],f[...,2])+4)                     # 綠色反光
        zone=nd.distance_transform_edt(a>.5);cap=(f[...,0]+f[...,2])/2*1.03+3;z1=np.clip((6-zone)/3,0,1)*(f[...,2]>f[...,0]-25)
        f[...,1]=np.where(f[...,1]>cap,f[...,1]*(1-z1)+cap*z1,f[...,1])                   # 頭髮邊緣的青綠色
    if edge:          # 深色頭髮：邊緣的顏色往內取，才不會留綠邊
        zone=nd.distance_transform_edt(a>.6);ins=zone>2.2;jx=nd.distance_transform_edt(~ins,return_distances=False,return_indices=True);dark=c.max(2)<np.where(zone>0,130,300);f=np.where((ins|~dark)[...,None],f,c[tuple(jx)])
    a=np.clip((a-.16)/.76,0,1);t=.9 if clean else .35;core=nd.binary_opening(a>t,iterations=2) if clean else a>t
    l,k=nd.label(core);z=nd.sum(core,l,range(1,k+1));keep=nd.binary_dilation(np.isin(l,[q+1 for q,v in enumerate(z) if v>z.max()*(.5 if clean else .01)]),iterations=7 if clean else 3);a=a*keep
    solid=a>.9;ix=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True);nr=f[tuple(ix)];w=np.clip((a-.3)/.6,0,1)[...,None];f=f*w+nr*(1-w)
    f=f+.55*(f-np.dstack([nd.gaussian_filter(f[...,q],1.1) for q in range(3)]))      # 影片壓縮會變淡變軟：補銳利、飽和、對比
    y=f@np.array([.299,.587,.114]);f=y[...,None]+(f-y[...,None])*1.22;f=(f-150)*1.07+150
    return np.dstack([f,a*255]).clip(0,255).astype(np.uint8)
def place(a):      # 去背、校正腳底，貼進一格裡（預乘）
    path,clean,gy,sc,foot,K,cw,ch,fy,fx=a;i=int(os.path.basename(path)[:4]);c=np.asarray(Image.open(path).convert('RGB'),np.float32)
    if fx.get('calf'):c=calf(c)
    bt=fx.get('boots')
    if bt and bt['from']<=i<=bt['till']:c=boots(c,dict(bt,path=os.path.dirname(path)+f"/{bt['ref']:04d}.png"))
    q=key(c,clean,fx.get('edge',False)).astype(np.float32);q[...,:3]*=q[...,3:]/255;im=Image.fromarray(q.clip(0,255).astype(np.uint8),'RGBA').convert('RGBa') if 0 else Image.fromarray(q.clip(0,255).astype(np.uint8),'RGBA')
    k=K/sc;o=np.asarray(im.transform((cw,ch),Image.AFFINE,(1/k,0,foot-(cw/2)/k,0,1/k,gy-fy/k),Image.BICUBIC)).astype(np.float32)
    ex=np.clip(np.minimum(np.arange(cw),cw-1-np.arange(cw))/24,0,1);ey=np.clip(np.arange(ch)/24,0,1);return (o*(ey[:,None]*ex)[...,None]).astype(np.uint8)      # 泡泡等飛到格子邊緣時淡出
def plan(c,song):     # 每一格影片要放哪個來源格
    n=int(song['length']*FPS);P=60/song['bpm'];B=song.get('beats') or [song['phase']+i*P for i in range(400)]      # 有實際拍點就照拍點
    B=[B[0]-P*i for i in range(8,0,-1)]+B+[B[-1]+P*i for i in range(1,9)];bt=lambda t:float(np.interp(t,B,range(len(B))));sh=round(bt(song['flip_at']));out=[]
    for i in range(n):
        b=bt(i/FPS)-sh;b=b*c.get('speed',1);lap=int(b//8);p=b-lap*8;mv=[c['pre'][0][0],0]
        if lap>=len(c['post']):mv=[c['finish'],0];p=b-len(c['post'])*8
        elif lap>=0:mv=c['post'][lap]
        elif lap>=-len(c['pre']):mv=c['pre'][lap+len(c['pre'])]
        T=c['moves'][mv[0]];j=len(T)-2
        while j>0 and T[j][0]>p:j-=1
        u=min(1,max(0,(p-T[j][0])/max(.001,T[j+1][0]-T[j][0])));out.append((int(round(T[j][1]+(T[j+1][1]-T[j][1])*u)),T[j][2]^mv[1]))
    return out
if __name__=='__main__':
    cfg=json.load(open(sys.argv[1]));src=sys.argv[2];sid=cfg['song'];song=json.load(open(f'{R}/data/charts/{sid}.json'));CW,CH,K,FY=cfg['cell'][0],cfg['cell'][1],cfg['scale'],cfg['foot'];N=int(song['length']*FPS);names=list(cfg['chars']);W=CW*len(names)
    store={};plans={}
    for nm in names:
        c=cfg['chars'][nm];plans[nm]=plan(c,song);jobs=[];keys=[]
        for ci,cl in enumerate(c['clips']):
            t=f"{tempfile.gettempdir()}/dv_{os.path.basename(cl['video'])}"
            if not glob.glob(t+'/*.png'):
                os.makedirs(t,exist_ok=True);f=glob.glob(f"{src}/**/*{cl['video']}",recursive=True)[0];subprocess.run(['ffmpeg','-v','error','-i',f,t+'/%04d.png'],check=True)
            g=cl.get('ground',[[1,cl.get('foot',c['foot'])[1],1.0]]);lo,hi=cl.get('clean',[0,-1])
            for i in sorted({s%1000 for s,_ in plans[nm] if s//1000==ci}):
                keys.append(ci*1000+i);jobs.append((f'{t}/{i:04d}.png',lo<=i<=hi,float(np.interp(i,[q[0] for q in g],[q[1] for q in g])),float(np.interp(i,[q[0] for q in g],[q[2] for q in g])),cl.get('foot',c['foot'])[0],K*566/c['tall'],CW,CH,FY,cl))
        with ProcessPoolExecutor() as ex:store[nm]=dict(zip(keys,ex.map(place,jobs,chunksize=8)))
        print(nm,len(keys),'格')
    o=f'{R}/web/dance/{sid}.mp4';os.makedirs(R+'/web/dance',exist_ok=True)
    ff=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{CH*2}','-r',str(FPS),'-i','-','-vf','scale=out_color_matrix=bt709:out_range=tv','-c:v','libx264','-profile:v','main','-preset','slow','-crf',str(cfg.get('crf',25)),'-g',str(FPS*4),'-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-color_range','tv','-movflags','+faststart',o],stdin=subprocess.PIPE)
    last={nm:None for nm in names};cut={nm:(9,None) for nm in names}
    for i in range(N):
        F=np.zeros((CH*2,W,3),np.uint8)
        for x,nm in enumerate(names):
            s,fl=plans[nm][i];q=store[nm][s][:,::-1] if fl else store[nm][s];q=q.astype(np.float32);l=last[nm]
            jn=any(l and abs(l[0]-a)<6 and abs(s-b)<6 for a,b in cfg['chars'][nm].get('joins',[]))
            if l and (l[1]!=fl or abs(l[0]-s)>12) and not jn:cut[nm]=(0,l[2])
            n,old=cut[nm];n+=1;cut[nm]=(n,old);last[nm]=(s,fl,q)
            if n<4 and old is not None:q=q*(n/4)+old*(1-n/4)      # 換段淡接 0.1 秒
            a=q[...,3:]/255;rgb=q[...,:3]/np.maximum(a,.02)
            sol=a[...,0]>.5;ds,ix=nd.distance_transform_edt(~sol[::4,::4],return_indices=True);near=rgb[::4,::4][tuple(ix)];near=near.repeat(4,0).repeat(4,1)[:CH,:CW];fz=np.clip((ds-3)/4,0,1).repeat(4,0).repeat(4,1)[:CH,:CW,None];near=near*(1-fz)+np.array((120,112,160))*fz
            m=np.clip(a*2,0,1);rgb=rgb*m+near*(1-m)               # 透明處填鄰近顏色，邊緣才不會發黑
            F[:CH,x*CW:(x+1)*CW]=rgb.clip(0,255);F[CH:,x*CW:(x+1)*CW]=q[...,3:].clip(0,255)
        ff.stdin.write(F.tobytes())
    ff.stdin.close();ff.wait()
    p=R+'/data/dance_video.json';D=json.load(open(p)) if os.path.exists(p) else {}
    D[sid]=dict(w=W,h=CH*2,cell=[CW,CH],chars=names,foot=FY,tall=566*K,v=os.path.getsize(o));json.dump(D,open(p,'w'),ensure_ascii=False,indent=1);print(o,os.path.getsize(o)//1024,'KB')
