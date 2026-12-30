"""落とし物の音を作る。【装備・錬成担当のファイル】
使い方：python3 tools/art/loot_sounds.py  →  assets/audio/loot_<種類>.wav（32000Hz・モノラル・16bit）
落ちてはねる音（coin1〜3・bone・metal・gem・soft・wet・wood・air）と、拾う音（get_coin・get）。道具は spell_sounds.py。
"""
import sys;sys.dont_write_bytecode=True
from spell_sounds import *
def ting(f,d=.35,r=.09): return modes([f,f*1.012,f*1.58,f*2.31,f*2.94],[r,r*.9,r*.6,r*.4,r*.25],d,[1,.6,.7,.45,.3])   # 小さい金属の円ばん：近い高さが2つあって、うなる
def tap(d,lo,hi,r): return unit(band(nz(d),lo,hi))*dec(d,r,.0004)
def coin(f): return mix((0,ting(f)),(0,tap(.05,2500,9000,.004)*.7),(.055,ting(f*1.03,.2,.05)*.35),(.092,ting(f*1.05,.15,.035)*.2),(.118,ting(f*1.06,.12,.025)*.13))
C={
'coin1':(coin(2850),.45),'coin2':(coin(3300),.42),'coin3':(coin(2450),.45),
'bone':(mix((0,modes([820,1730,2650],[.022,.014,.008],.12)),(0,tap(.06,400,3500,.006)*.8),(.07,modes([960,1900],[.014,.008],.08)*.35)),.5),
'metal':(mix((0,modes([610,1420,2260,3390],[.07,.06,.04,.03],.3)),(0,tap(.08,250,4000,.01)*.9),(.08,modes([680,1530,2380],[.03,.03,.02],.15)*.3)),.5),
'gem':(mix((0,modes([3650,5480,7900],[.06,.035,.02],.3)*.8),(0,modes([1400,2300],[.012,.01],.08)),(0,tap(.03,2000,9000,.003)*.5),(.075,modes([3900,5800],[.03,.02],.15)*.3)),.42),
'soft':(mix((0,tap(.2,120,1100,.03)),(.02,unit(band(nz(.18),1200,4500)*curve(.18,40,.1,1))*swell(.18,.2,.8)*.25)),.5),
'wet':(mix((0,tap(.18,180,1400,.022)),(.012,unit(np.sin(6.2832*np.cumsum(420+700*t(.1)/.1)/SR))*dec(.1,.025)*.5),(.03,crackle(.14,60,900,3500)*.12)),.5),
'wood':(mix((0,modes([430,980,1610],[.03,.02,.012],.15)),(0,tap(.07,300,3000,.007)*.7),(.08,modes([500,1100],[.015,.01],.08)*.3)),.5),
'air':(mix((0,unit(moving(nz(.6),lambda f,s:np.exp(-((np.log(f/(700+900*s)))/.4)**2)))*swell(.6,.3,.7)*.5),(.05,modes([1320,1980],[.16,.12],.5)*.25)),.4),
'get_coin':(room(mix(*[(a,ting(f,.4,.1)*g) for a,f,g in ((0,2600,.8),(.035,3150,.7),(.06,2850,.6),(.1,3600,.8),(.135,3300,.45),(.18,4100,.4))],(0,tap(.12,2500,9000,.03)*.35)),.5,.15,5000),.5),
'get':(room(mix((0,unit(band(nz(.2),500,3800)*curve(.2,35,.1,1))*swell(.2,.3,.7)*.8),(.03,tap(.1,200,900,.02)*.7),(.09,modes([1175,1762,2350],[.14,.1,.06],.45)*.3)),.5,.18,4000),.5)}
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/audio')
if __name__=='__main__':
    for k,(x,v) in C.items():
        x=x[:int(SR*.7)].copy();n=len(x)//4;x[-n:]*=np.linspace(1,0,n)**2;x=unit(x)*v
        f=np.abs(np.fft.rfft(x))**2;q=np.fft.rfftfreq(len(x),1/SR);print(k,round(len(x)/SR,2),'高さの中心',int((f*q).sum()/f.sum()))
        w=wave.open(os.path.join(OUT,f'loot_{k}.wav'),'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
