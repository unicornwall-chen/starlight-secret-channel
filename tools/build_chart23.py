# 第 2～10 集的譜面：python3 tools/build_chart23.py <剪好的歌曲資料夾>（要有 song_02_mono.npy、song_02_b.json、song_03_mono.npy，44100Hz）
import sys,json,os,numpy as np,librosa
D=sys.argv[1];R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');S=lambda t:round(float(t),3)
def onset(f):
    y=librosa.resample(np.load(f).astype(np.float32),orig_sr=44100,target_sr=22050);return librosa.onset.onset_strength(y=y,sr=22050,hop_length=128,n_fft=1024)
PAT={ # 每 8 個半拍一句：0 左 1 中 2 右 - 休息
'E':dict(i=["1-------"],v=["1---0---","1---2---","0---1---","2---1---"],p=["1---0-1-","1---2-1-"],c=["1---0---","1---2---","0---1-1-","2---1-1-"],e=["1---1---"],a=["1---c---","0---c---","1---c---","2---c---"],q=["1---0---","1---c---","1---2---","1---c---"]),
'M':dict(i=["1---1---"],v=["1-0-1-2-","1-2-1-0-","0-1-0-1-","2-1-2-1-"],p=["0-1-2-1-","2-1-0-1-"],c=["1-0-1-22","1-2-1-00","0-1-2-11","2-1-0-11"],e=["1-1-1---"],a=["1-0-c---","1-2-c---"],q=["0-1-2-1-","1-0-c---","2-1-0-1-","1-2-c---"]),
'H':dict(i=["1-1-1---"],v=["1-011-21","1-211-01","0-010-12","2-212-10"],p=["0-121-10","2-101-12"],c=["10122-21","12100-01","01210-12","21012-10"],e=["1-1-1---"],a=["1-0-c-c-","1-2-c-c-"],q=["0-121-10","1-2-c-c-","2-101-12","1-0-c-c-"])}
def make(sid,title,on,beats,bpm,sec,waves,flip,end,length,use,app,snap,extra,free=0.,rolls=()):   # rolls：太鼓連打 [起拍, 幾拍]，這段時間不掉音符；   # free：這一秒以前不對鼓點，直接照拍子
    T=lambda b:float(np.interp(b,np.arange(len(beats)),beats))
    A=lambda t,w=4:float(on[max(0,int(t*172.27)-w):int(t*172.27)+w+1].max())
    def sn(t):      # 對到最近的鼓點
        k=int(round(t*172.27));w=int(snap*172.27)
        if w<1 or t<free:return t
        s=on[max(0,k-w):k+w+1]*np.exp(-.5*(np.arange(max(0,k-w),k+w+1)-k)**2/(w*.7)**2);j=max(0,k-w)+int(np.argmax(s));return j/172.27 if on[j]>on.mean()*1.6 else t
    C={}
    for d in('EASY','NORMAL','HARD'):
        G=PAT[use[d]];N=[]
        for k,a,b in sec:
            q=float(a);i=0
            while q<b-.01:
                for j,c in enumerate(G[k][i%len(G[k])]):
                    w=q+j*.5
                    if c!='-' and w<b-.01:N.append((w,9 if c=='c' else int(c)))    # c＝拍手
                q+=4;i+=1
        H=[]
        for n,(s,p,easy) in enumerate(waves):
            if d=='EASY' and not easy:continue   # easy：1 簡單也有、2 雙卡共鳴（每個難度都有）
            e=s+p[-1][0];N=[x for x in N if not(s-1<=x[0]<=e+.99)];H.append({'p':[[S(T(s+x)),l] for x,l in p],**({'duo':1} if easy==2 else {})})
        if d=='HARD':N=[x for x in N if x[1]==9 or x[0]%1==0 or A(sn(T(x[0])))>np.percentile(on,60)]
        z=[]
        for w,l in sorted(N):
            t=sn(T(w))
            if not z or t-z[-1][0]>(.17 if d=='HARD' else .3):z.append([S(t),l])
        H.sort(key=lambda h:h['p'][0][0]);RL=[[S(T(r)),S(T(r+n)),{'EASY':5,'NORMAL':9,'HARD':13}[d]] for r,n in rolls];z=[x for x in z if not any(a-.45<x[0]<e+.4 for a,e,_ in RL)];L=[x[0] for x in z if x[1]==9];z=[x for x in z if x[1]!=9];C[d]={'notes':z,'holds':H,**({'claps':L} if L else {}),**({'rolls':RL} if RL else {})};g=np.diff([x[0] for x in z]);print(sid,d,len(z),'音符',len(L),'拍手',len(H),'長軌 間隔',round(float(g.min()),2),'~',round(float(np.median(g)),2),'鼓點強度',round(float(np.mean([A(x[0],2) for x in z])/on.mean()),2))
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

# 第 5 集：每一段畫一頁繪本（pages），接到的星星會把動物的輪廓畫出來
j=json.load(open(D+'/song_05_b.json'));b=np.array(j['beats']);on=onset(D+'/song_05_mono.npy');ix=lambda t:int(np.argmin(abs(b-t)))
v,bk,ch,en=ix(4.0),ix(37.98),ix(48.0),ix(78.0);print('段落（拍）',v,bk,ch,en,len(b))
make('song_05','星光繪本的晚安圓舞曲',on,b,round(60/float(np.median(np.diff(b))),2),[('i',v-4,v),('v',v,bk),('p',bk,ch-2),('c',ch,en-2),('e',en-2,en)],
 [(v+8,[(0,1),(2,0),(4,1),(6,2),(8,1)],1),(v+32,[(0,2),(2,1),(4,0),(6,1)],1),(v+56,[(0,0),(3,2),(6,0)],0),(bk+8,[(0,1),(2,2),(4,1),(6,0)],1),(ch+16,[(0,0),(2,1),(4,2),(6,1)],1),(ch+40,[(0,2),(2,0),(4,2),(6,1)],0)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.5,NORMAL=2.0,HARD=1.55),.04,{'beats':[S(x) for x in b],'pages':[[k,S(b[x]-.2),S(b[y]-.2)] for k,x,y in(('rabbit',v-4,v+24),('owl',v+24,v+48),('squirrel',v+48,bk),('bird',bk,ch),('deer',ch,ch+32),('moon',ch+32,en-1))]})
# 第 6 集：停電清唱，跟著拍手；副歌電力恢復
j=json.load(open(D+'/song_06_b.json'));b=np.array(j['beats']);on=onset(D+'/song_06_mono.npy');ix=lambda t:int(np.argmin(abs(b-t)))
ng,mi,bk,ch,en=ix(j['nagi']),ix(j['mieru']),ix(40.73),ix(56.21),ix(j['end']);print('段落（拍）',ng,mi,bk,ch,en,len(b))
make('song_06','雨夜裡的小小星火',on,b,round(60/float(np.median(np.diff(b))),2),[('a',4,ng),('v',ng,bk),('q',bk,ch-2),('c',ch,en-2),('e',en-2,en)],
 [(ng+8,[(0,1),(2,0),(4,1),(6,2)],1),(mi+12,[(0,2),(2,1),(4,0)],0),(ch+12,[(0,0),(2,1),(4,2),(6,1)],1)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.5,NORMAL=2.0,HARD=1.55),.05,{'beats':[S(x) for x in b],'dark':True},free=j['nagi'])

# 第 7 集：咚咚咔！太鼓連打（rolls）→ 煙火升空
j=json.load(open(D+'/song_07_b.json'));b=np.array(j['beats']);on=onset(D+'/song_07_mono.npy');v,bk,ch,en=8,56,88,152;print('段落（秒）',[round(float(b[x]),2) for x in(v,bk,ch,en)],len(b))
make('song_07','星火夏日祭・太鼓與搖滾！',on,b,round(60/float(np.median(np.diff(b))),2),[('i',v-4,v),('v',v,bk),('p',bk,ch-2),('c',ch,en-2),('e',en-2,en)],
 [(v+6,[(0,1),(2,0),(4,1),(6,2),(8,1)],1),(v+28,[(0,2),(3,0),(6,2)],0),(bk+8,[(0,0),(2,1),(4,2),(6,1)],1),(ch+12,DU,2),(ch+42,DU,2)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.5,NORMAL=2.0,HARD=1.55),.04,{'beats':[S(x) for x in b]},rolls=[(24,6),(48,6),(80,6),(ch+28,6),(ch+56,6)])

# 第 8 集：奇蹟覺醒。65 秒起樂團安靜下來，左右快速搖晃卡片（miracle）；79 秒全曲爆發，卡片覺醒
def load8(n):
    j=json.load(open(f'{D}/{n}_b.json'));return j,np.array(j['beats']),onset(f'{D}/{n}_mono.npy')
j,b,on=load8('song_08');ch,en=184,232
make('song_08','星辰交響・奇蹟覺醒之夜',on,b,140.03,[('i',4,16),('v',16,52),('p',52,88),('c',88,148),('e',148,152),('c',ch,en-4),('e',en-4,en)],
 [(20,[(0,1),(2,0),(4,1),(6,2),(8,1)],1),(48,[(0,0),(3,2),(6,0)],0),(72,[(0,2),(2,1),(4,0),(6,1)],1),(104,DU,2),(134,DU,2),(151,[(0,1),(3,0),(6,1)],1),(ch+16,[(0,0),(2,1),(4,2),(6,1),(8,0)],1)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='M'),dict(EASY=2.4,NORMAL=1.9,HARD=1.45),.04,{'beats':[S(x) for x in b],'mode':'miracle','miracle':[S(b[159]),S(b[182])]})
# 第 9 集：邊跑邊接星星，作業本衝過來就點一下跳過去（claps）；副歌擊掌（共鳴）
j,b,on=load8('song_09');ch,en=112,164
make('song_09','奔跑吧！真實的我們',on,b,120.01,[('i',4,12),('v',12,24),('q',24,80),('i',82,92),('q',92,108),('c',ch,en-2),('e',en-2,en)],
 [(40,[(0,1),(2,0),(4,1),(6,2)],1),(66,[(0,2),(3,0),(6,2)],0),(83,[(0,0),(2,1),(4,2),(6,1)],1),(ch+12,DU,2),(ch+26,[(0,0),(2,1),(4,2),(6,1)],0),(ch+40,DU,2)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.5,NORMAL=2.0,HARD=1.55),.04,{'beats':[S(x) for x in b],'mode':'run','run':S(b[48])})
# 第 10 集（上）：光芒拔河，前三回合比誰接得多（duel）；中間蓄力連點，最後兩邊的光交織成彩虹橋
j,b,on=load8('song_10');ch,en=108,156
make('song_10','皇冠與星光・全力交鋒！',on,b,120.0,[('i',4,12),('c',12,44),('c',44,76),('c',ch,en-2),('e',en-2,en)],
 [(24,[(0,1),(2,0),(4,1),(6,2)],1),(54,[(0,2),(2,0),(4,2),(6,1)],0),(78,[(0,0),(2,1),(4,2),(6,1)],1),(97,DU,2),(ch+14,[(0,0),(2,1),(4,2),(6,1)],1),(ch+36,DU,2)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='H'),dict(EASY=2.5,NORMAL=2.0,HARD=1.55),.04,{'beats':[S(x) for x in b],'mode':'duel','roll_skin':'star','duel':[[S(b[x]-.2),S(b[y]-.2)] for x,y in((12,44),(44,77),(ch,132))]},rolls=[(87,8)])
# 第 10 集（下）：十個人接力唱（relay），最後點畫面把星光送給全城（流星）
j,b,on=load8('song_11');ch,en=56,192
W10=['moe','mei','yu','suzu','mieru','nagi','sara','lilith','rself','kself'];Q=[4,17,30,43,56,69,82,95,108,121,135]
make('song_11','照亮全城的星光！',on,b,140.2,[('v',4,52),('p',52,56),('c',56,134),('i',138,164),('e',188,192)],
 [(20,[(0,1),(2,0),(4,1),(6,2)],1),(46,[(0,0),(3,2),(6,1)],1),(74,[(0,2),(2,1),(4,0),(6,1)],0),(100,DU,2),(126,[(0,0),(2,1),(4,2),(6,1)],1),(146,[(0,1),(3,0),(6,1),(9,2),(12,1)],1)],
 ch,en,j['length'],dict(EASY='E',NORMAL='M',HARD='M'),dict(EASY=2.4,NORMAL=1.9,HARD=1.45),.04,{'beats':[S(x) for x in b],'mode':'relay','roll_skin':'meteor','relay':[[w,S(b[Q[i]]-.2),S(b[Q[i+1]]-.2)] for i,w in enumerate(W10)],'sky':S(b[136])},rolls=[(168,16)])
