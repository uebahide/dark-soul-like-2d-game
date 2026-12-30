"""試作：森の飾り（木・看板・ろうそく・墓）を2倍の細かさで作る → assets/hd/"""
import os,sys,inspect
here=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[os.path.join(here,'..','art'),os.path.join(here,'..','art','monsters')]
import realistic as RL, props_real as PR
D=2
for cls in (RL.Parts,RL.Art):
    def mk(orig):
        def fin(s,*a,**k):
            s.W*=D;s.H*=D
            try: return orig(s,*a,**k)
            finally: s.W//=D;s.H//=D
        return fin
    cls.finish=mk(cls.finish)
PR.P=os.path.join(here,'..','..','assets','hd')+'/'
of=PR.flame
PR.flame=lambda im,cx,by,h,w,f,n,seed=0: of(im,cx*D,by*D,h*D,w*D,f,n,seed)
src=inspect.getsource(PR.bark)
src=src.replace(".reshape(h,K,w,K,3).mean((1,3))",".reshape(h*2,K//2,w*2,K//2,3).mean((1,3))").replace("a.reshape(h,K,w,K).mean((1,3))","a.reshape(h*2,K//2,w*2,K//2).mean((1,3))")
assert src.count('h*2')==2
exec(src,PR.__dict__)
for f in sys.argv[1:]: getattr(PR,f)();print(f,'ok')
