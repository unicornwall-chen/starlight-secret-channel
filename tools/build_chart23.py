# 第 2、3 集的譜面：python3 tools/build_chart23.py <剪好的歌曲資料夾>（要有 song_02_mono.npy、song_02_b.json、song_03_mono.npy，44100Hz）
import sys,json,os,numpy as np,librosa
D=sys.argv[1];R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');S=lambda t:round(float(t),3)
def onset(f):
    y=librosa.resample(np.load(f).astype(np.float32),orig_sr=44100,target_sr=22050);return librosa.onset.onset_strength(y=y,sr=22050,hop_length=128,n_fft=1024)
PAT={ # 每 8 個半拍一句：0 左 1 中 2 右 - 休息
'E':dict(i=["1-------"],v=["1---0---","1---2---","0---1---","2---1---"],p=["1---0-1-","1---2-1-"],c=["1---0---","1---2---","0---1-1-","2---1-1-"],e=["1---1---"]),
'M':dict(i=["1---1---"],v=["1-0-1-2-","1-2-1-0-","0-1-0-1-","2-1-2-1-"],p=["0-1-2-1-","2-1-0-1-"],c=["1-0-1-22","1-2-1-00","0-1-2-11","2-1-0-11"],e=["1-1-1---"]),
'H':dict(i=["1-1-1---"],v=["1-011-21","1-211-01","0-010-12","2-212-10"],p=["0-121-10","2-101-12"],c=["10122-21","12100-01","01210-12","21012-10"],e=["1-1-1---"])}
def make(sid,title,on,beats,bpm,sec,waves,flip,end,length,use,app,snap,extra):
    T=lambda b:float(np.interp(b,np.arange(len(beats)),beats))
    A=lambda t,w=4:float(on[max(0,int(t*172.27)-w):int(t*172.27)+w+1].max())
    def sn(t):      # 對到最近的鼓點
        k=int(round(t*172.27));w=int(snap*172.27)
        if w<1:return t
        s=on[max(0,k-w):k+w+1]*np.exp(-.5*(np.arange(max(0,k-w),k+w+1)-k)**2/(w*.7)**2);j=max(0,k-w)+int(np.argmax(s));return j/172.27 if on[j]>on.mean()*1.6 else t
    C={}
    for d in('EASY','NORMAL','HARD'):
        G=PAT[use[d]];N=[]
        for k,a,b in sec:
            q=float(a);i=0
            while q<b-.01:
                for j,c in enumerate(G[k][i%len(G[k])]):
                    w=q+j*.5
                    if c!='-' and w<b-.01:N.append((w,int(c)))
                q+=4;i+=1
        H=[]
        for n,(s,p,easy) in enumerate(waves):
            if d=='EASY' and not easy:continue   # easy：1 簡單也有、2 雙卡共鳴（每個難度都有）
            e=s+p[-1][0];N=[x for x in N if not(s-1<=x[0]<=e+.99)];H.append({'p':[[S(T(s+x)),l] for x,l in p],**({'duo':1} if easy==2 else {})})
        if d=='HARD':N=[x for x in N if x[0]%1==0 or A(sn(T(x[0])))>np.percentile(on,60)]
        z=[]
        for w,l in sorted(N):
            t=sn(T(w))
            if not z or t-z[-1][0]>(.17 if d=='HARD' else .3):z.append([S(t),l])
        H.sort(key=lambda h:h['p'][0][0]);C[d]={'notes':z,'holds':H};g=np.diff([x[0] for x in z]);print(sid,d,len(z),'音符',len(H),'長軌 間隔',round(float(g.min()),2),'~',round(float(np.median(g)),2),'鼓點強度',round(float(np.mean([A(x[0],2) for x in z])/on.mean()),2))
    o={'song_id':sid,'title':title,'bpm':bpm,'phase':S(beats[0]),'length':S(length),'flip_at':S(T(flip)),'end':S(T(end)),'approach':app,**extra,'charts':C}
    json.dump(o,open(f'{R}/data/charts/{sid}.json','w'),ensure_ascii=False);print(sid,'flip',o['flip_at'],'end',o['end'],'長度',o['length'])
# 第 2 集：速度會浮動，用實際追到的拍子
j=json.load(open(D+'/song_02_b.json'));b=np.array(j['beats']);on=onset(D+'/song_02_mono.npy');ix=lambda t:int(np.argmin(abs(b-t)))
v,bk,ch,en=ix(7.81),ix(31.9),ix(47.62),ix(79.0);bl=lambda a,n:a+n*4
print('段落（拍）',v,bk,ch,en,len(b))
make('song_02','糖果泡泡大作戰！',on,b,round(60/float(np.median(np.diff(b))),2),[('i',v-12,v),('v',v,bk),('p',bk,ch-2),('c',ch,en-2),('e',en-2,en)],
 [(v+16,[(0,1),(2,0),(4,1),(6,2)],1),(v+36,[(0,2),(2,1),(4,0)],0),(bk+8,[(0,0),(3,1),(6,2),(8,1)],1),(ch+16,[(0,0),(2,1),(4,2),(6,1)],0),(ch+32,[(0,1),(2,2),(4,1),(6,0)],1),(ch+52,[(0,2),(2,0),(4,2),(6,1)],0)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.4,NORMAL=1.9,HARD=1.5),.06,{'beats':[S(x) for x in b]})
# 第 3 集：162 拍的電音，兩拍當一拍來編（1 小節＝2）
P=60/81.02;on=onset(D+'/song_03_mono.npy');b=.058+np.arange(98)*P;bar=lambda n:n*2
make('song_03','霓虹節拍・閃電對決！',on,b,81.02,[('i',bar(1),bar(5)),('v',bar(5),bar(9)),('e',bar(9),bar(10)),('v',bar(10),bar(25)),('p',bar(25),bar(33)-1),('c',bar(33),bar(48)),('e',bar(48),bar(48)+1)],
 [(bar(14),[(0,1),(1,0),(2,1),(3,2),(4,1)],1),(bar(21),[(0,2),(1,1),(2,0),(3,1)],0),(bar(28),[(0,0),(2,2),(3,1),(4,0)],1),(bar(37),[(0,1),(1,2),(2,1),(3,0),(4,1)],1),(bar(43),[(0,0),(1,2),(2,0),(3,1)],0)],
 bar(33),bar(48),72.75,dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.2,NORMAL=1.8,HARD=1.45),.03,{'dance':2})
# 第 4 集：副歌有「雙卡共鳴」，兩張卡片從左右兩邊往中間滑
j=json.load(open(D+'/song_04_b.json'));b=np.array(j['beats']);on=onset(D+'/song_04_mono.npy');ix=lambda t:int(np.argmin(abs(b-t)))
v,bk,ch,en=ix(5.4),ix(32.3),ix(51.53),ix(77.4);DU=[(0,0),(3,0),(6,1)];print('段落（拍）',v,bk,ch,en,len(b))
make('song_04','左邊右邊・節拍大碰撞！',on,b,round(60/float(np.median(np.diff(b))),2),[('i',v-8,v),('v',v,bk),('p',bk,ch-2),('c',ch,en-2),('e',en-2,en)],
 [(v+16,[(0,0),(2,1),(4,2),(6,1)],1),(v+40,[(0,2),(2,1),(4,0)],0),(bk+8,DU,2),(bk+26,[(0,1),(2,0),(4,1),(6,2)],1),(ch+10,DU,2),(ch+22,[(0,2),(2,0),(4,2)],0),(ch+30,DU,2),(ch+46,DU,2)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.4,NORMAL=1.9,HARD=1.5),.05,{'beats':[S(x) for x in b]})
