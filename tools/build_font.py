# 只留遊戲用得到的字，字型從 4.9MB 變小：python3 tools/build_font.py <jf-openhuninn.ttf>
import sys,os,glob,subprocess
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');t=set(map(chr,range(32,127)))|set('，。！？、；：「」『』（）《》〈〉—…～・★☆♪＋－×％／　①②③０１２３４５６７８９')
for p in ('scripts/*.gd','data/*.json','data/episodes/*.json','data/charts/*.json','story/*.txt'):
    for f in glob.glob(f'{R}/{p}'):t|=set(open(f,encoding='utf-8').read())
t={c for c in t if c.isprintable()};open('/tmp/ch.txt','w').write(''.join(sorted(t)))
subprocess.run(['pyftsubset',sys.argv[1],'--text-file=/tmp/ch.txt',f'--output-file={R}/assets/fonts/huninn.ttf','--layout-features=*','--no-hinting'],check=True)
from fontTools.ttLib import TTFont
m=TTFont(f'{R}/assets/fonts/huninn.ttf').getBestCmap();print(len(t),'字',os.path.getsize(f'{R}/assets/fonts/huninn.ttf')//1024,'KB 缺字：',[c for c in sorted(t) if ord(c) not in m])
