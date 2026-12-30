# 音效全部用程式合成：python3 tools/build_sfx.py
import numpy as np,os,wave
SR=32000;O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','sfx');R=np.random.default_rng(7)
def T(d): return np.arange(int(d*SR))/SR
def mix(d,*p):
    o=np.zeros(int(d*SR))
    for t0,x,g in p:
        i=int(t0*SR);n=min(len(x),len(o)-i)
        if n>0:o[i:i+n]+=x[:n]*g
    return o
def tone(f,d,dec=6,h=((1,1),),att=.003): t=T(d);return sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-t*dec*(1+.35*(k-1))) for k,a in h)*np.minimum(1,t/att)
def bell(f,d=1.2,dec=4): return tone(f,d,dec,((1,1),(2,.45),(3.01,.22),(4.2,.12),(5.4,.06)))
def noise(d,lo,hi):
    n=int(d*SR);F=np.fft.rfft(R.standard_normal(n));f=np.fft.rfftfreq(n,1/SR);F[(f<lo)|(f>hi)]=0;x=np.fft.irfft(F,n);return x/np.abs(x).max()
def sweep(f0,f1,d,p=1): t=T(d);f=f0*(f1/f0)**((t/d)**p);return np.sin(2*np.pi*np.cumsum(f)/SR)
def env(d,a,r): t=T(d);return np.minimum(1,t/a)*np.minimum(1,(d-t)/r)
def rev(x,s=.25,d=.5): n=int(d*SR);ir=R.standard_normal(n)*np.exp(-np.arange(n)/SR*7);ir/=np.sqrt((ir**2).sum());y=np.fft.irfft(np.fft.rfft(x,len(x)+n)*np.fft.rfft(ir,len(x)+n));y[:len(x)]+=0;o=y*s;o[:len(x)]+=x;return o
def save(n,x,g=.8):
    x=x/np.abs(x).max()*g;k=min(len(x),int(.01*SR));x[-k:]*=np.linspace(1,0,k);w=wave.open(f'{O}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
N=lambda m:440*2**((m-69)/12)
save('select',mix(.18,(0,tone(N(88),.15,22),1),(.05,tone(N(93),.13,22),.8)),.45)
save('confirm',rev(mix(.5,(0,bell(N(82),.4,9),.8),(.07,bell(N(86),.4,8),.8),(.14,bell(N(89),.36,7),1)),.15),.55)
save('back',mix(.25,(0,tone(N(84),.2,18),1),(.07,tone(N(79),.18,18),.9)),.45)
save('knock',mix(.5,*[(t,tone(210,.1,45)+.6*noise(.1,800,3500)*np.exp(-T(.1)*70),1) for t in(0,.17)]),.7)
save('bump',mix(1.1,(0,tone(95,.3,14)+.4*noise(.3,100,700)*np.exp(-T(.3)*22),1),*[(.22+i*.055+R.random()*.03,tone(1400+R.random()*1600,.09,50),.22) for i in range(12)]),.8)
save('school_bell',rev(mix(5.2,*[(i*.55,bell(N(m),1.9,1.9),.8) for i,m in enumerate([72,68,70,63])],*[(2.55+i*.55,bell(N(m),1.9,1.9),.8) for i,m in enumerate([63,70,72,68])]),.3,.9),.6)
save('ding',rev(mix(1.4,(0,bell(N(93),1.2,4),1),(.06,bell(N(100),1.1,4.5),.7),(.13,bell(N(105),1,5),.4)),.3,.7),.6)
b=[(t,tone(N(m),.11,10,((1,1),(2,.3))),1) for t,m in((0,88),(.14,83),(.34,88),(.48,83),(.6,90))];save('beep',mix(.8,*b),.55)
t=T(1.5);z=(np.sign(np.sin(2*np.pi*60*t))*.4+noise(1.5,1500,8000)*.6)*(R.random(len(t)//640+1).repeat(640)[:len(t)]**2)*env(1.5,.02,.4);save('tv_buzz',z,.5)
save('thud',mix(.7,(0,sweep(260,60,.25)*np.exp(-T(.25)*12),1),(0,noise(.12,300,3000)*np.exp(-T(.12)*40),.5),(.12,sweep(500,900,.12)*np.exp(-T(.12)*14),.35),(.3,sweep(420,700,.1)*np.exp(-T(.1)*16),.2)),.85)
def run(n0,n,st,d=.6): pent=[0,2,4,7,9];return [(i*st,bell(N(n0+pent[i%5]+12*(i//5)),d,6),.5+.5*i/n) for i in range(n)]
w=noise(1.6,500,9000)*np.sin(np.pi*T(1.6)/1.6)**2
save('transport',rev(mix(2.4,(0,w,.5),(0,sweep(200,1600,1.5)*env(1.5,.5,.4),.25),*run(70,14,.09)),.35,.9),.7)
save('transform',rev(mix(2.4,*run(75,12,.07,.8),(.9,bell(N(87),1.4,2.6),.8),(.9,bell(N(91),1.4,2.6),.8),(.9,bell(N(94),1.4,2.6),.9),(.85,noise(1.2,4000,12000)*np.exp(-T(1.2)*3),.25)),.35,.9),.7)
save('count',mix(.2,(0,tone(N(81),.16,18,((1,1),(2,.2))),1)),.5);save('count_go',rev(mix(.7,(0,bell(N(93),.6,5),1),(0,bell(N(86),.6,5),.7)),.2),.6)
cl=lambda d,n:mix(d,*[(R.random()**.8*(d-.1),noise(.03,700,5000)*np.exp(-T(.03)*130),.3+R.random()*.7) for _ in range(n)])
c=cl(3.6,900)*env(3.6,.15,1.6);save('applause',rev(mix(3.8,(0,c/np.abs(c).max(),1),(0,noise(.5,500,7000)*np.exp(-T(.5)*9),.5),(.05,sweep(700,1500,.5)*env(.5,.05,.3),.12)),.25,.7),.6)
save('get',rev(mix(2.2,*[(t,tone(N(m),d,4,((1,1),(2,.5),(3,.25))),.7) for t,m,d in((0,79,.25),(.13,82,.25),(.26,86,.25),(.39,91,1.2),(.39,86,1.2),(.39,82,1.2))],*[(.45+i*.06,bell(N(98+[0,4,7,12][i%4]),.5,7),.25) for i in range(8)]),.3,.8),.65)
save('machine',mix(1.3,*[(i*.16,tone(320-20*(i%2),.1,30,((1,1),(2.7,.5)))+.5*noise(.1,600,4000)*np.exp(-T(.1)*50),.6) for i in range(5)],(.92,tone(80,.35,12)+.4*noise(.35,60,500)*np.exp(-T(.35)*14),1.3)),.8)
save('remote',mix(.15,(0,noise(.03,1500,8000)*np.exp(-T(.03)*150),1),(.06,noise(.02,1000,5000)*np.exp(-T(.02)*200),.6)),.5)
save('curtain',mix(1.2,(0,noise(1.1,200,2600)*np.sin(np.pi*T(1.1)/1.1),.6),(.75,tone(N(82),.4,8,((1,1),(2,.4))),.5)),.6)
save('pop',mix(.16,(0,sweep(420,1100,.09)*np.exp(-T(.09)*18),1)),.45)
save('freeze',rev(mix(.9,(0,sweep(2400,300,.35)*np.exp(-T(.35)*5),.6),(.3,bell(N(103),.5,9),.7)),.2),.55)
save('type',mix(.04,(0,tone(N(91),.035,60),1)),.18)
save('flip',rev(mix(1.6,(0,sweep(300,2400,.4)*env(.4,.1,.1),.35),*run(82,9,.045,.7),(.4,bell(N(94),1.1,3),.9),(.4,bell(N(98),1.1,3),.7),(.38,noise(.9,5000,13000)*np.exp(-T(.9)*4),.25)),.35,.8),.75)
save('ready',rev(mix(.8,(0,bell(N(94),.6,6),.8),(.1,bell(N(98),.6,6),.8),(.2,bell(N(101),.6,5),1)),.25),.5)
for i,m in enumerate([82,84,86,89,91,94]): save(f'hit{i}',mix(.42,(0,tone(N(m),.4,9,((1,1),(2,.35),(4,.12))),1),(0,noise(.03,3000,9000)*np.exp(-T(.03)*160),.25)),.5)
save('miss',mix(.18,(0,sweep(300,170,.14)*np.exp(-T(.14)*16),1)),.35)
save('tick',mix(.09,(0,tone(N(101),.08,34),1)),.25)
print(len(os.listdir(O)),'sfx')
