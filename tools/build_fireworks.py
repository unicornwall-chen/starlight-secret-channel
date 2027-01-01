# 第 7 集：煙火的圖案（點陣）。python3 tools/build_fireworks.py [預覽圖]
import sys,os,json,numpy as np
from PIL import Image,ImageDraw,ImageFont
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
def even(c,n):
    c=np.r_[c,c[:1]];d=np.r_[0,np.cumsum(np.hypot(*np.diff(c,axis=0).T))];q=np.linspace(0,d[-1],n,endpoint=False);return np.stack([np.interp(q,d,c[:,j]) for j in(0,1)],1)
def poly_star(n,r=.42): a=np.arange(10)*np.pi/5-np.pi/2;k=np.where(np.arange(10)%2==0,1,r);return even(np.stack([np.cos(a)*k,np.sin(a)*k],1),n)
def ring(n,r): a=np.arange(n)*2*np.pi/n;return np.stack([np.cos(a)*r,np.sin(a)*r],1)
t=np.linspace(0,2*np.pi,90,endpoint=False);heart=np.stack([16*np.sin(t)**3,-(13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t))],1)/17
# 金魚：自己畫的側面輪廓（身體、分叉的尾巴、背鰭、眼睛）
b=np.linspace(.32,2*np.pi-.32,40);body=np.stack([-.25+.55*np.cos(b),.02+.40*np.sin(b)],1)
tail=even(np.array([[.27,.05],[.55,-.16],[.98,-.52],[.90,-.12],[.74,.03],[.94,.24],[.96,.60],[.52,.26]]),34);fin=np.stack([np.linspace(-.45,.15,12),-.38-.30*np.sin(np.linspace(0,np.pi,12))],1);belly=np.stack([np.linspace(-.25,.05,7),.42+.18*np.sin(np.linspace(0,np.pi,7))],1)
eye=np.array([-.58,-.06])+ring(6,.055);gill=np.stack([-.38+.06*np.cos(np.linspace(-1.3,1.3,8)),.02+.2*np.sin(np.linspace(-1.3,1.3,8))],1)
fish=np.r_[body,tail,fin,belly,eye,gill]
S={'star':np.r_[poly_star(70),poly_star(34)*.5],'fish':fish,'heart':np.r_[heart,heart[::3]*.55],'ring':np.r_[ring(56,1),ring(34,.66),ring(16,.33)]}
json.dump({k:[[round(float(x),3),round(float(y),3)] for x,y in v] for k,v in S.items()},open(R+'/data/fireworks.json','w'))
if len(sys.argv)>1:
    im=Image.new('RGB',(1600,400),(15,12,40));d=ImageDraw.Draw(im)
    for i,(k,v) in enumerate(S.items()):
        for x,y in v:d.ellipse([i*400+200+x*150-4,200+y*150-4,i*400+200+x*150+4,200+y*150+4],fill=(255,210,120))
    im.save(sys.argv[1])
