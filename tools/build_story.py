# 把 story/*.txt 轉成遊戲讀的 data/episodes/*.json：python3 tools/build_story.py
import re,json,glob,os,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');bad=0
def err(f,i,m):
    global bad;bad+=1;print(f'{f}:{i} {m}')
for f in sorted(glob.glob(R+'/story/*.txt')):
    N={};order=[];meta={};labels={};pend=[];cid=[0];stack=[]
    def new(d):
        cid[0]+=1;k='n%03d'%cid[0];N[k]=d;order.append(k)
        for p,key in pend:p[key]=k
        pend.clear();pend.append((d,'next'));return k
    for i,raw in enumerate(open(f,encoding='utf-8'),1):
        if raw.lstrip().startswith('#') or not raw.strip():continue
        l=raw.strip()
        if l.startswith('? '):
            d={'type':'choice','prompt':l[2:],'options':[]};new(d);pend.clear();stack=[d,[]];continue
        if l=='?end':
            stack[1]+=list(pend);pend[:]=stack[1];stack=[];continue
        if l.startswith('- ') and stack:
            stack[1]+=list(pend);pend.clear();e,t=[x.strip() for x in l[2:].split('|',1)]
            o={'label':t,'effects':{k:int(v) for k,v in re.findall(r'(\w+)\+(\d+)',e)}};stack[0]['options'].append(o);pend.append((o,'next'));continue
        if l.startswith('> '):new({'type':'say','speaker':'','text':l[2:]});continue
        if l.startswith('@'):
            a=l[1:].split();c=a[0];v=a[1:]
            if c=='id':meta['episode_id']=v[0]
            elif c=='name':meta['title']=v[0]
            elif c=='bg':new({'type':'bg','bg_id':v[0]})
            elif c=='cg':new({'type':'cg','cg_id':v[0]})
            elif c=='place':new({'type':'place','text':' '.join(v)})
            elif c=='bgm':new({'type':'audio','channel':'bgm','audio_id':v[0] if v else '','vol':float(v[1]) if len(v)>1 else 1.0})
            elif c=='sfx':new({'type':'audio','channel':'sfx','audio_id':v[0]})
            elif c=='char':new({'type':'char','slot':v[0],'art':v[1],'anim':v[2] if len(v)>2 else ''} if len(v)>1 else {'type':'char','slot':v[0],'hide':True})
            elif c=='hide':new({'type':'char','slot':v[0],'hide':True})
            elif c=='hideall':new({'type':'char','slot':'all','hide':True})
            elif c=='transform':new({'type':'transform','slot':v[0],'art':v[1]})
            elif c=='prop':new({'type':'prop','prop_id':v[0]} if v else {'type':'prop','hide':True})
            elif c=='flag':new({'type':'flag','key':v[0],'value':v[1]})
            elif c=='dim':new({'type':'dim','a':float(v[0])})
            elif c=='rain':new({'type':'rain','on':v[0]=='on'})
            elif c in('shake','flash'):new({'type':'fx','fx':c,'long':'long' in v})
            elif c=='title':new({'type':'title','no':int(v[0]),'text':meta['title']})
            elif c=='secret':t=l.split(' ',1)[1].split('|');new({'type':'secret','text':t[0],'sub':t[1] if len(t)>1 else ''})
            elif c=='fin':t=l.split(' ',1)[1].split('|');new({'type':'fin','text':t[0],'sub':t[1] if len(t)>1 else ''})
            elif c=='glitch':new({'type':'glitch'})
            elif c=='lineup':new({'type':'lineup','on':v[0]=='on'})
            elif c=='danmaku':new({'type':'danmaku','messages':l.split(' ',1)[1].split('|')})
            elif c=='card':new({'type':'card','cards':v})
            elif c=='live':new({'type':'live','song_id':v[0],'stage_id':v[1],'difficulty':v[2]})
            elif c=='check':new({'type':'branch','rule':'backstage_check','min_rating':float(v[0]),'need':v[3] if len(v)>3 else '','T':v[1],'F':v[2]});pend.clear()
            elif c=='ending':new({'type':'branch','rule':'s1_ending','A':v[0],'B':v[1]});pend.clear()
            elif c=='goto':
                new({'type':'goto','G':v[0]});pend.clear()
            elif c=='label':labels[v[0]]=new({'type':'label','name':v[0]})
            elif c=='end':new({'type':'end'});pend.clear()
            else:err(f,i,'不認得的指令 '+c)
            continue
        m=re.match(r'([^：]{1,14})：(.+)',l)
        if not m:err(f,i,'看不懂這行 '+l);continue
        new({'type':'say','speaker':m[1],'text':m[2]})
        if len(m[2])>78:err(f,i,f'台詞太長（{len(m[2])} 字）')
    for d in N.values():
        for s,t in(('T','true_next'),('F','false_next'),('A','route_a_next'),('B','route_b_next'),('G','next')):
            if s in d:
                k=d.pop(s)
                if k not in labels:err(f,0,'找不到標籤 '+k)
                d[t]=labels.get(k,'')
    # 檢查素材都存在
    for d in N.values():
        for key,folder in(('art','chars'),('bg_id','bg'),('cg_id','cg'),('prop_id','props')):
            if key in d and not os.path.exists(f"{R}/assets/{folder}/{d[key]}.webp"):err(f,0,f'缺圖 {folder}/{d[key]}')
        if d['type']=='audio' and d['audio_id'] and not os.path.exists(f"{R}/web/music/{d['audio_id']}.mp3" if d['channel']=='bgm' else f"{R}/assets/sfx/{d['audio_id']}.wav"):err(f,0,'缺音檔 '+d['audio_id'])
        for c in d.get('cards',[]):
            if not os.path.exists(f'{R}/assets/cards/{c}.webp'):err(f,0,'缺卡片 '+c)
    os.makedirs(R+'/data/episodes',exist_ok=True);out={**meta,'start_node':order[0],'nodes':N}
    json.dump(out,open(f"{R}/data/episodes/{meta['episode_id']}.json",'w',encoding='utf-8'),ensure_ascii=False,indent=1)
    print(meta['episode_id'],len(N),'節點',sum(d['type']=='say' for d in N.values()),'句',sum(d['type']=='choice' for d in N.values()),'選項')
sys.exit(bad>0)
