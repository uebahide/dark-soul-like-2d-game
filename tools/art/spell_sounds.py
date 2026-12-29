"""魔法の音を作る。【装備・錬成担当のファイル】
使い方：python3 tools/art/spell_sounds.py  →  assets/audio/spell_<id>_cast.wav・_hit.wav（32000Hz・モノラル・16bit）
C の中の式を直すと音が変わる。左が となえた音、右が 当たった音。
"""
import os, wave
import numpy as np
SR=32000;rs=np.random.RandomState(4)
def t(d): return np.arange(int(SR*d))/SR
def env(d,a=.003,r=.1):
    x=t(d);return np.minimum(1,x/a)*np.exp(-x/r)
def lp(x,k): 
    for _ in range(2): x=np.convolve(x,np.ones(k)/k,'same')
    return x
def nz(d): return rs.uniform(-1,1,int(SR*d))
def tone(f0,f1,d,r=.1,a=.003,h=(1,)):
    x=t(d);f=f1+(f0-f1)*np.exp(-x*12/d*.4);p=2*np.pi*np.cumsum(f)/SR;return sum(g*np.sin((i+1)*p) for i,g in enumerate(h))*env(d,a,r)
def bell(f,d,r=.2,ps=(1,2.76,5.4),g=1): return g*sum(np.sin(2*np.pi*f*p*t(d))*env(d,.001,r/(1+i*.8))/(1+i) for i,p in enumerate(ps))
def swish(d,lo=6,hi=40): x=nz(d);return (lp(x,lo)-lp(x,hi))*np.sin(np.pi*np.arange(len(x))/len(x))**2*3
def thud(f=110,d=.3,r=.1,n=.8): return tone(f*1.8,f*.6,d,r)*1.2+lp(nz(d),12)*env(d,.001,.04)*n*2
def cut(d=.16): return lp(nz(d),2)*env(d,.001,.035)
def mix(*p):
    L=max(int(a*SR)+len(x) for a,x in p);b=np.zeros(L)
    for a,x in p: i=int(a*SR);b[i:i+len(x)]+=x
    return b
def norm(x,v): return x/max(1e-9,np.abs(x).max())*v
def crack(n,d,lo=500,hi=2500,k=.03,seed=1):
    q=np.random.RandomState(seed);return mix(*[(q.uniform(0,d),bell(q.uniform(lo,hi),k*3,k,(1,1.7),q.uniform(.3,1))) for _ in range(n)])
def bubbles(n,d,seed=2):
    q=np.random.RandomState(seed);return mix(*[(q.uniform(0,d),(lambda f:tone(f,f*2.2,.09,.04))(q.uniform(300,800))) for _ in range(n)])
def rev(x,d=.9,wet=.35,k=3,seed=7):
    q=np.random.RandomState(seed);h=lp(q.uniform(-1,1,int(SR*d)),k)*np.exp(-t(d)/(d*.28));h/=np.sqrt((h**2).sum())
    n=len(x)+len(h);w=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(h,n),n);b=w*wet;b[:len(x)]+=x;return b
def sweep(f0,f1,d,h=(1,),vib=0):   # なめらかに高さが変わる音
    x=t(d);f=f0*(f1/f0)**(x/d)*(1+vib*np.sin(2*np.pi*7*x));p=2*np.pi*np.cumsum(f)/SR;return sum(g*np.sin((i+1)*p) for i,g in enumerate(h))
def shape(x,a,b):  # だんだん大きく→消える
    n=len(x);u=np.arange(n)/n;return x*np.minimum(1,u/a)*np.minimum(1,(1-u)/b)
def noise(d,lo,hi): z=nz(d);return lp(z,lo)-lp(z,hi)
def boom(d=1.2,f=52): return np.tanh(tone(f*3.2,f*.75,d,d*.24,.002,(1,.4,.2))*2.2)
def choir(fs,d,a=.25): return shape(sum(sweep(f*(1+q),f*(1+q),d,(1,.35,.15),.004) for f in fs for q in(-.004,0,.005)),a,.6)
C={
'light_blade':(rev(mix((0,choir((523,659,784),.4)*.12),(0,shape(noise(.35,2,9),.7,.25)*2),(.22,bell(2093,.5,.16,(1,2,3),.5)),(.2,sweep(900,2600,.12)*.25)),1.0,.5),
  rev(mix((0,cut(.12)),(0,thud(150,.3,.08,.5)),(0,bell(1047,1.0,.35,(1,1.5,2,3),.7)),(.05,bell(1568,.9,.3,(1,2),.5)),(.1,bell(2093,.8,.3,(1,2),.4))),1.3,.6)),
'fire_ball':(rev(mix((0,shape(noise(.5,5,60),.35,.6)*3.5),(0,shape(sweep(70,190,.45,(1,.5,.3)),.5,.4)*.4),(.05,crack(10,.35,1500,3500,.006,4)*.5)),.6,.25),
  rev(mix((0,boom(1.2,48)*1.1),(0,lp(nz(1.1),7)*env(1.1,.004,.22)*4),(.08,shape(noise(.9,9,80),.15,.8)*3),(.15,crack(26,.8,1200,3800,.006,7)*.7)),1.0,.3)),
'ice_spear':(rev(mix((0,shape(noise(.3,1,4),.6,.3)*1),*[(.06+i*.06,bell(1760*1.189**i,.35,.09,(1,2.3,3.9),.6)) for i in range(3)],*[(.1+i*.06,swish(.12,2,10)*.7) for i in range(3)]),.9,.45,1),
  rev(mix((0,cut(.08)*1.5),(0,thud(170,.25,.07,.4)),(0,crack(22,.28,1500,5200,.03,5)*.7),(.02,bell(1245,.8,.25,(1,2.76,4.1),.6)),(.3,crack(14,.35,2600,6500,.02,8)*.4)),1.1,.5,1)),
'thunder':(rev(mix((0,shape(np.sign(sweep(90,240,.5))*(rs.uniform(0,1,int(SR*.5))>.35),.8,.1)*.25),(0,shape(sweep(200,1500,.5),.85,.08)*.25),(.1,crack(18,.38,2500,6000,.004,3)*.5)),.6,.25),
  rev(mix((0,nz(.09)*env(.09,.0005,.03)*2.2),(.05,nz(.14)*env(.14,.0005,.04)*1.5),(.02,boom(1.7,40)*1.2),(.04,lp(nz(1.7),14)*env(1.7,.02,.45)*5),(.16,lp(nz(.25),2)*env(.25,.001,.05)),(.3,lp(nz(.25),2)*env(.25,.001,.04)*.7)),1.6,.4)),
'heal':(rev(mix((0,choir((392,494,587),1.3,.35)*.16),*[(.05+i*.11,bell(f,.9,.28,(1,2,3),.4)) for i,f in enumerate((784,988,1175,1568,1976))]),1.6,.6),
  rev(mix((0,bell(1568,.8,.25,(1,2),.5)),(.09,bell(1976,.8,.25,(1,2),.4)),(.18,bell(2349,.8,.3,(1,2),.35))),1.4,.6)),
'barrier':(rev(mix((0,shape(sweep(110,330,.5,(1,.5,.35,.2)),.6,.3)*.35),(.28,bell(660,.9,.3,(1,1.5,2.25),.6)),(.34,bell(990,.8,.3,(1,2.0),.4)),(0,shape(noise(.4,3,14),.7,.3))),1.0,.45),
  rev(mix((0,thud(95,.5,.14,1.2)*1.1),(0,crack(34,.35,1200,5200,.035,12)*.9),(0,nz(.2)*env(.2,.001,.03)),(.1,shape(sweep(700,130,.4),.02,.9)*.35),(.3,crack(16,.5,2500,6000,.02,13)*.35)),1.1,.45,2)),
'wind_blade':(rev(shape(sum(noise(1.5,l,l*7)*(.55+.45*np.sin(2*np.pi*(3+i)*t(1.5)*(1+.25*t(1.5))+i*2)) for i,l in enumerate((4,9,20)))*2+sweep(170,330,1.5,(1,.4),.05)*.12,.3,.35),.8,.3),
  rev(mix((0,swish(.16,3,18)*1.3),(0,cut(.1)*.8),(0,thud(130,.2,.05,.4)*.7)),.6,.3)),
}
LEN = {'thunder': 2.0, 'fire_ball': 1.6}      # 長さの上限（秒）。ほかは1.4
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/audio')
if __name__ == '__main__':
    for k, pair in C.items():
        for part, x, v in (('cast', pair[0], .5), ('hit', pair[1], .85)):
            x = x[:int(SR * LEN.get(k, 1.4))].copy(); n = int(SR * .35); x[-n:] *= np.linspace(1, 0, n) ** 2
            x = norm(x, v)
            w = wave.open(os.path.join(OUT, f'spell_{k}_{part}.wav'), 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
