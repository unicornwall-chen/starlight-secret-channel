# 只留遊戲用得到的字，字型從 4.9MB 變小：python3 tools/build_font.py <jf-openhuninn.ttf> [NotoSansTC-Black.otf NotoSerifTC-Black.otf NotoSansTC-Bold.otf]
import sys,os,glob,subprocess
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');t=set(map(chr,range(32,127)))|set('，。！？、；：「」『』（）《》〈〉—…～・★☆♪＋－×％／　①②③０１２３４５６７８９')
for p in ('scripts/*.gd','data/*.json','data/episodes/*.json','data/charts/*.json','story/*.txt'):
    for f in glob.glob(f'{R}/{p}'):t|=set(open(f,encoding='utf-8').read())
t={c for c in t if c.isprintable()};open('/tmp/ch.txt','w').write(''.join(sorted(t)))
subprocess.run(['pyftsubset',sys.argv[1],'--text-file=/tmp/ch.txt',f'--output-file={R}/assets/fonts/huninn.ttf','--layout-features=*','--no-hinting'],check=True)
from fontTools.ttLib import TTFont
m=TTFont(f'{R}/assets/fonts/huninn.ttf').getBestCmap();print(len(t),'字',os.path.getsize(f'{R}/assets/fonts/huninn.ttf')//1024,'KB 缺字：',[c for c in sorted(t) if ord(c) not in m])

if len(sys.argv)>3:
    q=set(map(chr,range(32,127)))|set('　，。！？：「」《》—…・★／＋×▶▸')
    for f in glob.glob(f'{R}/scripts/*.gd')+[f'{R}/data/{x}.json' for x in('episodes_index','songs_db','cards_db')]:q|=set(open(f,encoding='utf-8').read())
    open('/tmp/ch2.txt','w').write(''.join(sorted(c for c in q if c.isprintable())))
    for a,b in((sys.argv[2],'menu_sans'),(sys.argv[3],'menu_serif'),*([(sys.argv[4],'menu_body')] if len(sys.argv)>4 else [])):
        if b=='menu_body':open('/tmp/ch2.txt','w').write(''.join(sorted(t|set('▶‹›'))))
        if b=='menu_serif':open('/tmp/ch2.txt','w').write(''.join(sorted({c for f in('menu','summon') for c in open(f'{R}/scripts/{f}.gd',encoding='utf-8').read()+open(f'{R}/data/episodes_index.json',encoding='utf-8').read() if c.isprintable()}|{'▶'})))
        o=f'{R}/assets/fonts/{b}.otf';subprocess.run(['pyftsubset',a,'--text-file=/tmp/ch2.txt',f'--output-file={o}','--no-hinting'],check=True);print(b,os.path.getsize(o)//1024,'KB')
