# 第 8～10 集玩法用的小圖：python3 tools/design/make_finale.py（需要 cairosvg、Pillow）
import math,random,io,os,cairosvg
from PIL import Image,ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..');random.seed(7)
def star(x,y,r,k=.45,a=-90,n=5):return 'M'+' L'.join(f'{x+math.cos(math.radians(a+i*180/n))*(r if i%2==0 else r*k):.1f} {y+math.sin(math.radians(a+i*180/n))*(r if i%2==0 else r*k):.1f}' for i in range(2*n))+'Z'
def save(svg,name,w,glow=0):
    im=Image.open(io.BytesIO(cairosvg.svg2png(svg.encode(),output_width=w))).convert('RGBA')
    if glow:
        g=im.filter(ImageFilter.GaussianBlur(glow));r,gg,b,a=g.split();g=Image.merge('RGBA',(r,gg,b,a.point(lambda v:int(min(255,v*.75)))));im=Image.alpha_composite(g,im)
    im.save(f'{R}/assets/ui/{name}.webp',quality=92,method=6);print(name,im.size,os.path.getsize(f'{R}/assets/ui/{name}.webp')//1024,'KB')
# 光翼（右邊那一片，左邊在遊戲裡鏡射）：根部在左邊中間
F=[]
def feather(a,l,w,c,o):   # 從根部 (70,420) 往角度 a 長出去的羽毛
    F.append(f'<g transform="translate(70 420) rotate({a})"><path d="M20 0 C{l*.3} {-w} {l*.8} {-w*1.05} {l} 0 C{l*.85} {w*.5} {l*.3} {w*.55} 20 0Z" fill="url(#{c})" opacity="{o}"/><path d="M30 0 Q{l*.55} {-w*.28} {l*.93} -2" fill="none" stroke="#fff" stroke-width="3" opacity=".75"/></g>')
for i in range(9):feather(-74+i*15,[470,500,500,470,430,385,335,280,225][i],46,'f3',.80)
for i in range(8):feather(-68+i*15,[335,360,360,340,310,275,235,195][i],40,'f2',.86)
for i in range(6):feather(-58+i*17,[215,230,230,212,190,160][i],34,'f1',.95)
S=''.join(f'<path d="{star(x,y,r)}" fill="{c}" stroke="#fff" stroke-width="3"/>' for x,y,r,c in[(240,70,26,'#ffe27a'),(420,130,20,'#9fe8ff'),(520,300,24,'#ffc2e6'),(430,470,18,'#ffe27a'),(300,250,16,'#fff')])
N=''.join(f'<g transform="translate({x} {y}) scale({s})" fill="#fff" opacity=".95"><ellipse cx="0" cy="40" rx="13" ry="10" transform="rotate(-20 0 40)"/><rect x="9" y="-8" width="5" height="48"/><path d="M14 -8 q20 8 16 28 q-4 -12 -16 -12z"/></g>' for x,y,s in[(330,110,1.1),(470,215,1),(370,380,.9),(200,170,.8)])
save(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -70 600 790"><defs><linearGradient id="f1"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#fff3c8"/></linearGradient><linearGradient id="f2"><stop offset="0" stop-color="#fff6fb"/><stop offset=".6" stop-color="#ffc4e8"/><stop offset="1" stop-color="#e3b6ff"/></linearGradient><linearGradient id="f3"><stop offset="0" stop-color="#f4e9ff"/><stop offset=".55" stop-color="#b7c4ff"/><stop offset="1" stop-color="#7fe6ff"/></linearGradient></defs>{"".join(F)}{S}{N}</svg>','wing',480,9)
# 作業本（第 9 集邊跑邊跳過的障礙物）
save('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffb45e"/><stop offset="1" stop-color="#f0722f"/></linearGradient><linearGradient id="b" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#74c8ff"/><stop offset="1" stop-color="#3c7be0"/></linearGradient></defs>
<g stroke="#3b2358" stroke-width="12" stroke-linejoin="round"><g transform="rotate(-7 256 400)"><rect x="70" y="352" width="372" height="92" rx="16" fill="url(#b)"/><path d="M96 378 H442 V420 H96Z" fill="#fff"/></g>
<g transform="rotate(5 256 210)"><rect x="112" y="40" width="296" height="330" rx="24" fill="url(#a)"/><rect x="112" y="40" width="52" height="330" rx="20" fill="#c8451f"/><rect x="196" y="82" width="178" height="96" rx="12" fill="#fff8e6"/></g></g>
<g transform="rotate(5 256 210)" stroke="#3b2358" stroke-width="9" stroke-linecap="round" fill="none"><path d="M220 112 H350 M220 146 H318"/><path d="M222 226 L258 246 M346 226 L310 246" stroke-width="12"/><circle cx="246" cy="268" r="13" fill="#3b2358"/><circle cx="322" cy="268" r="13" fill="#3b2358"/><path d="M256 322 Q284 296 312 322" stroke-width="12"/></g>
<g transform="rotate(38 410 250)"><rect x="392" y="120" width="40" height="190" fill="#ffe27a" stroke="#3b2358" stroke-width="10"/><path d="M392 310 L412 356 L432 310Z" fill="#ffe6c4" stroke="#3b2358" stroke-width="10" stroke-linejoin="round"/><rect x="392" y="100" width="40" height="30" rx="8" fill="#ff7fae" stroke="#3b2358" stroke-width="10"/></g></svg>''','notebook',300)
# 皇冠（第 10 集拔河條的對手）
save('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff0ae"/><stop offset="1" stop-color="#eb9d25"/></linearGradient></defs><g stroke="#5a1426" stroke-width="10" stroke-linejoin="round"><path d="M34 194 L20 78 L84 128 L128 42 L172 128 L236 78 L222 194Z" fill="url(#g)"/><rect x="34" y="186" width="188" height="34" rx="10" fill="#d42d4a"/><circle cx="20" cy="74" r="14" fill="#ff5f7f"/><circle cx="128" cy="36" r="17" fill="#ff5f7f"/><circle cx="236" cy="74" r="14" fill="#ff5f7f"/></g><path d="M128 120 L146 148 L128 176 L110 148Z" fill="#ff5f7f" stroke="#5a1426" stroke-width="7"/></svg>''','crown',160)
