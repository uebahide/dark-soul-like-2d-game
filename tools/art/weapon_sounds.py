# 武器24本の「ふる音」と「当たる音」を作る。【装備・錬成担当のファイル】
#   python3 tools/art/weapon_sounds.py            … 全部
#   python3 tools/art/weapon_sounds.py coral_sword … 選んだ武器だけ
# できる物：assets/audio/weapon_<武器ID>_swing.wav と _hit.wav（32000Hz・モノラル・16bit）。作ったあと godot --headless --path . --import
# 音は S の (ふる音, 当たる音)。swish＝風を切る音、thud＝重い音、bell＝金属や鈴、cut＝斬る音、crack＝くだける音、bubbles＝あわ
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
S={
'bone_sword':(swish(.2),mix((0,thud(150,.2,.05,.4)),(0,crack(4,.05,600,1300)),(.07,crack(7,.22,700,1700,.025,3)))),
'fang_dagger':(swish(.11,3,16),mix((0,cut()),(.03,cut()),(.06,cut()),(0,thud(180,.15,.04,.3)))),
'iron_sword':(swish(.2),mix((0,bell(820,.35,.09,(1,1.51,2.4,3.9))),(0,cut(.1)),(0,thud(120,.2,.05)))),
'steel_sword':(swish(.18,3,14),mix((0,bell(1900,.8,.28,(1,1.5,2.3),.8)),(0,cut(.12)),(0,thud(140,.2,.05,.4)))),
'silk_rapier':(swish(.14,3,12),mix((0,tone(400,1500,.22,.09)*.7),(.05,bell(1250,.4,.12,(1,2)))),),
'magic_sword':(mix((0,swish(.2)),(0,tone(500,1100,.2,.1)*.25)),mix((0,bell(1320,.7,.25,(1,1.5,2))),(.08,bell(1760,.7,.25,(1,1.5),.7)),(.16,bell(2217,.6,.22,(1,),.5)))),
'spirit_blade':(mix((0,swish(.26,10,60)),(0,tone(700,420,.28,.15,.06)*.3)),(lambda d:(np.sin(2*np.pi*np.cumsum(480+160*np.exp(-t(d)*3)+14*np.sin(38*t(d)))/SR)+.5*lp(nz(d),6))*env(d,.06,.22))(.7)),
'knight_sword':(swish(.34,14,90),mix((0,thud(75,.6,.2,1.6)),(.05,crack(10,.3,150,500,.04,5)))),
'ember_sword':(mix((0,swish(.32,10,70)),(.05,lp(nz(.3),14)*env(.3,.1,.1)*2)),mix((0,lp(nz(.6),10)*env(.6,.02,.18)*4),(0,thud(90,.4,.12)),(.12,crack(16,.5,1500,4200,.006,7)*.9))),
'dragon_sword':(mix((0,swish(.34,12,80)),(0,(lambda d:lp(np.sign(np.sin(2*np.pi*np.cumsum(75+14*np.sin(60*t(d)))/SR)),18)*np.sin(np.pi*t(d)/d))(.42))),mix((0,lp(nz(.9),16)*env(.9,.04,.28)*5),(0,thud(65,.7,.25)),(0,tone(260,90,.6,.2,.02,(1,.6,.4))*.6))),
'pirate_cutlass':(swish(.19,4,24),mix((0,cut(.14)*1.2),(0,thud(140,.2,.05,.4)),(.06,bell(2500,.35,.1,(1,1.48),.6)),(.12,bell(3100,.35,.1,(1,1.48),.6)),(.2,bell(2800,.4,.13,(1,1.48),.5)))),
'shell_dagger':(swish(.11,3,16),mix((0,bell(900,.12,.03,(1,1.6))),(.05,bell(1050,.12,.03,(1,1.6))),(.12,bell(620,.3,.08,(1,2.1))))),
'coral_sword':(swish(.2),mix((0,bubbles(9,.35)),(0,thud(150,.2,.05,.3)*.6),(.4,cut(.05)*.7))),
'pearl_rapier':(swish(.13,3,12),mix((0,bell(2093,.7,.22,(1,2),.8)),(.05,bell(2637,.7,.22,(1,2),.6)),(.1,bell(3136,.7,.25,(1,),.6)))),
'anchor_blade':(swish(.42,18,120),mix((0,bell(130,1.0,.35,(1,2.1,3.2),1.2)),(0,thud(60,.6,.2)),(.08,(lp(nz(1.0),4)-.0)*env(1.0,.14,.25)*2.2))),
'abyss_blade':(mix((0,swish(.24,12,80)),(0,tone(160,60,.3,.2,.05)*.5)),mix((0,(lambda d:np.sin(2*np.pi*np.cumsum(50+90*(t(d)/d)**2)/SR)*(t(d)/d)**1.2)(.38)),(0,lp(nz(.38),20)*np.linspace(0,1,int(SR*.38))*2),(.36,thud(70,.5,.16)*1.1))),
'sea_trident':(mix((0,swish(.24,4,30)),(.02,lp(nz(.2),3)*env(.2,.05,.06))),mix((0,lp(nz(.5),4)*env(.5,.005,.12)*2),(0,tone(900,250,.3,.1)*.7),(0,thud(110,.3,.08,.5)))),
'venom_dagger':(swish(.1,3,14),mix((0,cut(.1)),(.04,(nz(.7)-lp(nz(.7),3))*env(.7,.03,.2)*.6),(.05,bubbles(5,.3,6)*.5))),
'mist_dagger':(swish(.2,12,50)*.8,mix((0,lp(nz(.6),8)*env(.6,.12,.16)*2.4),(.02,tone(900,1300,.5,.2,.1)*.18),(0,cut(.08)*.4))),
'thorn_rapier':(swish(.13,3,14),mix((0,cut(.08)*1.6),(0,tone(1600,300,.1,.03)),(.09,cut(.2)*.7),(.15,crack(12,.2,700,2600,.01,9)))),
'petal_rapier':(swish(.18,6,24)*.8,mix(*[(i*.045,bell(f,.5,.14,(1,2),.6)) for i,f in enumerate((1568,1760,2093,2349,2637,3136))],(0,lp(nz(.35),3)*env(.35,.05,.1)*.6))),
'amber_sword':(swish(.2),mix((0,bell(523,.7,.22,(1,2.0,3.01))),(.14,crack(6,.12,1800,3400,.02,11)),(.27,bell(2100,.2,.04,(1,1.7),.7)))),
'beetle_greatsword':(swish(.32,14,90),mix((0,bell(420,.2,.05,(1,1.7,2.9))),(0,thud(110,.2,.05)),(.2,bell(380,.3,.07,(1,1.7,2.9),1.3)),(.2,thud(90,.3,.08)*1.2))),
'heartwood_sword':(swish(.42,18,120),mix((0,crack(26,.4,140,620,.022,13)*1.1),(.3,thud(58,.7,.22,1.3)*1.4),(.4,bell(784,.6,.2,(1,2),.25)))),
}

import os, sys, wave
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', '')
MAX = {'swing': (.45, .5), 'hit': (.6, .8)}      # (長さの上限（秒）, 大きさ)。長いと、続けて斬ったときに音の再生口が足りなくなる
for k, pair in S.items():
    if sys.argv[1:] and k not in sys.argv[1:]: continue
    for name, x in zip(('swing', 'hit'), pair):
        sec, vol = MAX[name]; n = int(sec * SR); x = np.array(x, float)
        if len(x) > n: x = x[:n]
        f = min(len(x), int(.12 * SR)); x[-f:] *= np.linspace(1, 0, f) ** 1.5       # おわりを短くフェード
        w = wave.open(OUT + 'weapon_%s_%s.wav' % (k, name), 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((norm(x, vol) * 32767).astype('<i2').tobytes()); w.close()
