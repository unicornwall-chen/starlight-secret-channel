# 第 5、6 集新增的音效：python3 tools/build_sfx2.py
import os,re
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'build_sfx.py')).read();exec(src[:src.index("save('select'")])
def lowrumble(d): 
    x=noise(d,28,260);t=T(d);return x*np.minimum(1,t/.02)*np.exp(-t*1.5)*(1+.5*np.sin(2*np.pi*3.1*t+1))
save('thunder',rev(mix(3.4,(0,noise(.18,300,6000)*np.exp(-T(.18)*22),.55),(.05,noise(.3,120,1800)*np.exp(-T(.3)*9),.7),(.06,lowrumble(3.2),1.2),(.7,lowrumble(2.4),.7)),.25,.9),.62)
save('power_off',mix(1.5,(0,noise(.05,600,6000)*np.exp(-T(.05)*70),.7),(.02,sweep(620,38,1.2,.7)*np.exp(-T(1.2)*2.2),.8),(.02,sweep(310,30,1.1,.7)*np.exp(-T(1.1)*2),.5),(.5,tone(70,.5,9),.5)),.7)
save('power_on',rev(mix(2.2,(0,sweep(60,900,.9,1.6)*env(.9,.25,.12),.45),(0,noise(.9,400,9000)*(T(.9)/.9)**2*.5,.5),(.88,bell(N(82),1.2,3),.8),(.88,bell(N(86),1.2,3),.7),(.88,bell(N(89),1.2,3),.8),(.9,noise(.8,5000,13000)*np.exp(-T(.8)*4),.25)),.35,.9),.72)
hand=lambda s:noise(.09,700,2600)*np.exp(-T(.09)*55)*.9+noise(.05,1800,6000)*np.exp(-T(.05)*110)*.7
def hand(): x=noise(.1,650,2700)*np.exp(-T(.1)*50);y=noise(.1,1800,6500)*np.exp(-T(.1)*120);return x+.7*y
save('clap',rev(mix(.4,(0,hand(),1),(.007,hand(),.5),(.013,hand(),.35)),.16,.25),.75)
save('claps',rev(mix(.55,*[(R.random()*.05,hand(),.3+.5*R.random()) for _ in range(9)]),.25,.35),.6)
pent=[62,66,69,74,78,81,86,90,93,98]
save('harp',rev(mix(3,*[(i*.055,tone(N(62+[0,2,4,7,9][i%5]+12*(i//5)),1.4,3.2,((1,1),(2,.4),(3,.18),(4,.08))),.55+.02*i) for i in range(19)],(1.05,bell(N(98),1.4,2.4),.45)),.4,1.),.62)
save('crystal',rev(mix(2.8,*[(i*.02,tone(N(m),2.4,1.7,((1,1),(2,.55),(3,.12),(4.02,.2),(7,.06))),.6) for i,m in enumerate([70,74,77,82,86])],(.35,bell(N(94),1.6,2.4),.4),(.52,bell(N(98),1.6,2.4),.35)),.45,1.1),.62)
save('page',rev(mix(1.3,(0,noise(.4,1200,8000)*np.sin(np.pi*T(.4)/.4)**2*(1+.6*np.sin(2*np.pi*23*T(.4))),.5),*[(.3+i*.06,bell(N(86+[0,3,7,10,12][i]),.7,5),.5) for i in range(5)]),.3,.7),.5)
save('page_done',rev(mix(1.8,*[(i*.07,bell(N(m),1.0,3.5),.7) for i,m in enumerate([79,83,86,91,95,98])],(.42,noise(.8,5000,13000)*np.exp(-T(.8)*4),.18)),.35,.8),.62)
# 第 7 集：太鼓、鼓框、煙火
def don(f=72,d=.7): t=T(d);return np.sin(2*np.pi*(f*t+ (f*.9)*(1-np.exp(-t*32))/32))*np.exp(-t*6.5)+.45*np.sin(2*np.pi*f*2.3*t)*np.exp(-t*15)+.5*noise(d,90,900)*np.exp(-t*45)
save('don',rev(mix(.9,(0,don(),1),(0,noise(.03,800,5000)*np.exp(-T(.03)*130),.35)),.18,.45),.85)
save('ka',rev(mix(.35,(0,tone(820,.16,34,((1,1),(2.7,.5),(4.1,.25))),.7),(0,noise(.05,1500,8000)*np.exp(-T(.05)*95),.6)),.14,.25),.62)
save('fw_up',mix(1.0,(0,sweep(700,2300,.9,1.1)*np.exp(-T(.9)*1.2)*np.minimum(1,T(.9)/.06)*(1+.25*np.sin(2*np.pi*17*T(.9))),.45),(0,noise(.9,2500,9000)*np.exp(-T(.9)*2.2),.2)),.35)
save('fw_boom',rev(mix(2.4,(0,don(48,1.3),1.1),(0,noise(.5,150,4000)*np.exp(-T(.5)*11),.8),*[(.14+R.random()*1.1,noise(.05,3000,12000)*np.exp(-T(.05)*80),.12+.22*R.random()) for _ in range(46)]),.35,1.1),.72)
