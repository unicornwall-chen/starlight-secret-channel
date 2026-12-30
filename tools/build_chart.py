# 產生 LIVE 譜面：python3 tools/build_chart.py <歌曲.wav> → data/charts/song_01.json
import sys,json,os,numpy as np,librosa
y,sr=librosa.load(sys.argv[1],sr=22050,mono=True);PAD=.25;BPM=120.025;P=60/BPM;PH=.0416
on=librosa.onset.onset_strength(y=y,sr=sr,hop_length=128,n_fft=1024);A=lambda t:float(on[max(0,int((t+PAD-.05)*sr/128)):int((t+PAD+.06)*sr/128)].max())
T=lambda b:PH+b*P                      # b＝拍數；小節頭在 b%4==1
S=lambda t:round(float(t),3)
def build(d):
    N=[];H=[]
    # 每 8 拍一句，圖形重複、換句換形；數字＝軌道（0 左 1 中 2 右），- 休息
    E=dict(v=["1---0---","1---2---","0---1---","2---1---"],p=["1---0-1-","1---2-1-"],c=["1---0---","1---2---","0---1-1-","2---1-1-"],e=["1---1---"])
    M=dict(v=["1-0-1-2-","1-2-1-0-","0-1-0-1-","2-1-2-1-"],p=["0-1-2-1-","2-1-0-1-"],c=["1-0-1-22","1-2-1-00","0-1-2-11","2-1-0-11"],e=["1-1-1---"])
    X=dict(v=["1-011-21","1-211-01","0-010-12","2-212-10"],p=["0-121-10","2-101-12"],c=["10122-21","12100-01","01210-12","21012-10"],e=["1-1-1---"])
    G={'EASY':E,'NORMAL':M,'HARD':X}[d];step={'EASY':1,'NORMAL':1,'HARD':.5}[d]
    # (段落, 起始拍, 結束拍)；歌詞開場 12.5 秒、副歌 36.5 秒、結尾 68.5 秒
    for k,a,b in [('i',9,25),('v',25,57),('p',57,69),('c',73,129),('e',129,141)]:
        q=a;i=0
        while q<b-.01:
            if k=='i': seg=["1-------","1-------"][i%2]
            else: seg=G[k][i%len(G[k])]
            u=.5
            for j,c in enumerate(seg):
                w=q+j*u
                if c!='-' and w<b-.01: N.append((w,int(c)))
            q+=len(seg)*u;i+=1
    # 波浪長軌：[起始拍, [(相對拍, 軌道)…]]
    W=[(41,[(0,1),(2,0),(4,1),(6,2)]),(57,[(0,0),(3,1),(6,2),(8,1)]),(105,[(0,1),(2,2),(4,1),(6,0)])]
    if d!='EASY': W+=[(33,[(0,2),(2,1),(4,0)]),(89,[(0,0),(2,1),(4,2),(6,1)]),(121,[(0,2),(2,0),(4,2),(6,1)])]
    for s,p in W:
        e=s+p[-1][0];N=[n for n in N if not(s-1<=n[0]<=e+.99)];H.append({'p':[[S(T(s+x)),l] for x,l in p]})
    if d=='HARD': N=[n for n in N if n[0]%1==0 or A(T(n[0]))>np.percentile(on,55)]
    seen={};[seen.setdefault(round(w*2),(w,l)) for w,l in sorted(N)]
    return {'notes':[[S(T(w)),l] for w,l in sorted(seen.values())],'holds':H}
C={'song_id':'song_01','title':'放學後的秘密星光！','bpm':BPM,'phase':PH,'length':74.8,'flip_at':S(T(73)),'end':S(T(141)),
   'approach':{'EASY':2.4,'NORMAL':1.9,'HARD':1.5},'charts':{d:build(d) for d in('EASY','NORMAL','HARD')}}
o=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data','charts');os.makedirs(o,exist_ok=True);json.dump(C,open(o+'/song_01.json','w'),ensure_ascii=False)
for d,c in C['charts'].items():
    n=c['notes'];g=[b[0]-a[0] for a,b in zip(n,n[1:])];print(d,len(n),'音符',len(c['holds']),'長軌 最短間隔',round(min(g),2),'拍點強度',round(np.mean([A(t) for t,_ in n])/np.mean(on),2))
print('flip',C['flip_at'],'end',C['end'])
