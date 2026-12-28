import numpy as np,wave,os,subprocess
A=os.path.expanduser('~/dark-castle-game/assets/audio/');SR=32000
rs=np.random.RandomState(1)
def t(d): return np.arange(int(SR*d))/SR
def env(n,a=.005,r=.1):
    e=np.ones(n);ai=int(a*SR);e[:ai]=np.linspace(0,1,ai);return e*np.exp(-np.arange(n)/SR/r)
def lp(x,k):
    y=np.copy(x)
    for _ in range(2): y=np.convolve(y,np.ones(k)/k,'same')
    return y
def nz(d): return rs.uniform(-1,1,int(SR*d))
def save(n,x,vol=.8,ogg=False):
    x=x/max(1e-9,np.abs(x).max())*vol;p=A+n+'.wav'
    w=wave.open(p,'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype(np.int16).tobytes());w.close()
    if ogg:
        subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','3',A+n+'.ogg'],check=True);os.remove(p)
def swing(d=.2,f0=900,f1=300):
    x=nz(d);n=len(x);k=np.linspace(4,18,n).astype(int);y=np.zeros(n)
    y=lp(x,6)-lp(x,40);return y*np.sin(np.pi*np.arange(n)/n)**2
save('swing',swing(.2),.5);save('swing_heavy',lp(swing(.34),3)+.5*np.sin(2*np.pi*90*t(.34))*env(int(SR*.34),.05,.2),.7)
def hit():
    d=.22;x=nz(d)*env(int(SR*d),.001,.035)+.8*np.sin(2*np.pi*(140*np.exp(-t(d)*18)+50)*t(d))*env(int(SR*d),.001,.07);return lp(x,3)
save('hit',hit(),.9)
d=.3;save('clang',(np.sin(2*np.pi*1900*t(d))+.6*np.sin(2*np.pi*2870*t(d))+.4*np.sin(2*np.pi*4100*t(d)))*env(int(SR*d),.001,.07)+nz(d)*env(int(SR*d),.001,.01),.6)
d=.3;save('hurt',lp(nz(d),10)*env(int(SR*d),.002,.06)+np.sin(2*np.pi*(220*np.exp(-t(d)*6))*t(d))*env(int(SR*d),.002,.1),.8)
d=.28;save('roll',lp(nz(d),24)*np.sin(np.pi*np.arange(int(SR*d))/int(SR*d)),.45)
d=.09;save('step',lp(nz(d),14)*env(int(SR*d),.002,.02),.3)
d=.16;save('jump',lp(nz(d),20)*env(int(SR*d),.01,.05),.3)
d=.2;save('land',lp(nz(d),18)*env(int(SR*d),.001,.04)+np.sin(2*np.pi*70*t(d))*env(int(SR*d),.001,.05),.5)
d=.9;f=np.linspace(300,900,int(SR*d));save('heal',(np.sin(2*np.pi*np.cumsum(f)/SR)+.5*np.sin(4*np.pi*np.cumsum(f)/SR))*np.sin(np.pi*np.arange(int(SR*d))/int(SR*d))**1.5,.45)
d=1.6;x=sum(np.sin(2*np.pi*f*t(d)+i)*env(int(SR*d),.3,.6)/(i+1) for i,f in enumerate([220,330,440,660]))+lp(nz(d),30)*env(int(SR*d),.02,.5)*.8;save('bonfire',x,.6)
d=.5;f=np.linspace(500,1500,int(SR*d));save('soul',np.sin(2*np.pi*np.cumsum(f)/SR)*env(int(SR*d),.01,.15)+.3*np.sin(2*np.pi*2400*t(d))*env(int(SR*d),.01,.2),.4)
d=.25;save('arrow',(lp(nz(d),4)-lp(nz(d),30))*env(int(SR*d),.001,.05)+np.sin(2*np.pi*(700*np.exp(-t(d)*10))*t(d))*env(int(SR*d),.001,.04)*.4,.45)
d=1.5;f=70+25*np.sin(2*np.pi*5*t(d));x=np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))*.5+lp(nz(d),8);save('roar',lp(x,12)*np.sin(np.pi*np.arange(int(SR*d))/int(SR*d))**.6,.9)
d=.7;save('slam',lp(nz(d),30)*env(int(SR*d),.001,.16)+np.sin(2*np.pi*(90*np.exp(-t(d)*5)+30)*t(d))*env(int(SR*d),.001,.25)*1.5,1)
d=2.4;x=sum(np.sin(2*np.pi*f*t(d))*env(int(SR*d),.02,.9) for f in [73.4,110,146.8,174.6])+.3*lp(nz(d),40)*env(int(SR*d),.01,.5);save('death',x,.7)
d=3.2;x=sum(np.sin(2*np.pi*f*t(d)+i)*env(int(SR*d),.25,1.4)/(1+i*.3) for i,f in enumerate([146.8,220,293.7,370,440,587.3]));save('victory',x,.6)
d=.12;save('ui',np.sin(2*np.pi*880*t(d))*env(int(SR*d),.002,.03),.3)
d=.5;save('enemy_death',lp(nz(d),16)*env(int(SR*d),.01,.14)+np.sin(2*np.pi*(180*np.exp(-t(d)*4))*t(d))*env(int(SR*d),.01,.15),.6)
# ---- 音楽 ----
def note(f,d,kind='str',vib=0):
    tt=t(d);n=len(tt)
    if kind=='str':
        ph=2*np.pi*f*tt+vib*np.sin(2*np.pi*5*tt);x=sum(np.sin(k*ph)/k**1.3 for k in range(1,7));a=int(.12*SR);e=np.ones(n);e[:min(a,n)]=np.linspace(0,1,min(a,n));r=int(.2*SR);e[-min(r,n):]*=np.linspace(1,0,min(r,n));return x*e
    if kind=='pluck':
        ph=2*np.pi*f*tt;return sum(np.sin(k*ph)/k for k in range(1,5))*np.exp(-tt*3.2)
    if kind=='bell': return (np.sin(2*np.pi*f*tt)+.5*np.sin(2*np.pi*f*2.76*tt)+.25*np.sin(2*np.pi*f*5.4*tt))*np.exp(-tt*1.6)
    if kind=='drum': return (np.sin(2*np.pi*(f*np.exp(-tt*9)+38)*tt)+.4*lp(rs.uniform(-1,1,n),10))*np.exp(-tt*7)
def put(buf,x,at,g=1):
    i=int(at*SR);n=min(len(x),len(buf)-i)
    if n>0: buf[i:i+n]+=x[:n]*g
    if len(x)>n: buf[:len(x)-n]+=x[n:]*g   # ループの頭へ回す
N=dict(D2=73.42,E2=82.41,F2=87.31,G2=98,A2=110,Bb2=116.54,C3=130.81,D3=146.83,E3=164.81,F3=174.61,G3=196,A3=220,Bb3=233.08,C4=261.63,Cs4=277.18,D4=293.66,E4=329.63,F4=349.23,G4=392,A4=440,Bb4=466.16,D5=587.33)
# 城の環境曲（ゆっくり・暗い）
L=48;b=np.zeros(L*SR)
ch=[('D2','D3','A3','F4'),('Bb2','D3','F3','D4'),('G2','D3','G3','Bb3'),('A2','E3','A3','Cs4')]
for i in range(4):
    for j,nn in enumerate(ch[i]): put(b,note(N[nn],12.6,'str',.02),i*12,[.9,.6,.5,.4][j])
mel=[(2,'A4',3),(6,'F4',3),(9,'E4',2.5),(14,'D4',4),(20,'F4',2),(22,'G4',2),(26,'D4',5),(33,'G4',2),(38,'E4',3),(42,'Cs4',4)]
for at,nn,d in mel: put(b,note(N[nn],d+2,'bell'),at,.35)
wind=lp(rs.uniform(-1,1,L*SR),60)*(0.5+0.5*np.sin(2*np.pi*np.arange(L*SR)/SR/12))
b=b/np.abs(b).max()+wind/np.abs(wind).max()*.25;save('music_castle',lp(b,3),.55,True)
# ボス戦（速い・重い）
bpm=132;q=60/bpm;bars=16;L=bars*4*q;b=np.zeros(int(L*SR))
prog=['D2','D2','Bb2','A2','D2','D2','G2','A2']*2
for bar in range(bars):
    r=N[prog[bar]];t0=bar*4*q
    for k in range(8):
        put(b,note(r*(2 if k%4==3 else 1),q*.5,'pluck'),t0+k*q/2,.9)
        put(b,note(r*2,q*.45,'str'),t0+k*q/2,.25)
    for k,g in[(0,1),(1.5,.7),(2,1),(3,.8),(3.5,.6)]: put(b,note(70,.3,'drum'),t0+k*q,g*1.1)
    put(b,note(r*4,4*q,'str',.03),t0,.3);put(b,note(r*4*1.189 if prog[bar]!='A2' else r*4*1.26,4*q,'str',.03),t0,.25);put(b,note(r*6,4*q,'str',.03),t0,.22)
m=[('D4',1.5),('F4',.5),('A4',2),('G4',1),('F4',1),('E4',2),('D4',1.5),('E4',.5),('F4',1),('D4',1),('Cs4',2),('E4',2),
   ('D5',1.5),('A4',.5),('F4',2),('G4',1),('A4',1),('Bb4',2),('A4',1.5),('G4',.5),('F4',1),('E4',1),('D4',4)]
at=0
for rep in range(2):
    for nn,d in m: put(b,note(N[nn]*2,d*q,'str',.05),at,.42);put(b,note(N[nn],d*q,'str',.05),at,.3);at+=d*q
    at=8*4*q
save('music_boss',lp(b,2),.6,True)
