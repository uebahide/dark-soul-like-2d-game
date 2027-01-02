"""どの装備が、どのステージから作れるか（いちばん新しい素材が初めて取れるステージ）を、ならべて出す。使い方：python3 tools/gear_when.py
同じ武器の攻撃力の順と、作れる順がそろっているかも見る。ボスの素材だけの物は「ボス」と付く。【装備・錬成担当】"""
import contextlib,io,os,re,sys
sys.dont_write_bytecode=True; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
with contextlib.redirect_stdout(io.StringIO()): import gear_check as G
NAME=dict(re.findall(r'"(\w+)": \{"slot": "\w+", "name": "([^"]+)"',G.it)); MAT=dict(re.findall(r'"(\w+)": "([^"]+)"',G.tab('MATERIALS')))
SLOT=dict(re.findall(r'"(\w+)": \{"slot": "(\w+)"',G.it))
FIRST={}
for i,st in enumerate(G.ST):
    m,_,b=G.lap(st)
    for k in m: FIRST.setdefault(k,i+1)
    if b: FIRST.setdefault(b[0],i+1.5)
WHEN={i:max(FIRST.get(x,99) for x in G.raw(e['mats'])[0]) for i,e in G.EQ.items()}
def val(i,k):
    l=re.search(r'^\s*"%s": \{"slot".*$'%i,G.it,re.M)[0]; m=re.search(r'"%s": ([\d.]+)'%k,l); return float(m[1]) if m else 0
if __name__=='__main__':
    for i,st in enumerate(G.ST):
        print(f'{i+1:2} {st}  新しい素材:',' '.join(MAT[k]+('(ボス)' if v%1 else '') for k,v in FIRST.items() if int(v)==i+1) or '-')
        for k in [k for k in WHEN if int(WHEN[k])==i+1]: print('     ',SLOT[k][:6].ljust(7),NAME[k],('攻撃＋%d％'%round(val(k,'atk')*100) if SLOT[k]=='weapon' else ''),'ボス' if WHEN[k]%1 else '')
    W=sorted((k for k in WHEN if SLOT[k]=='weapon'),key=lambda k:(WHEN[k],val(k,'atk')))
    for a in W:
        for b in W:
            if WHEN[a]<WHEN[b] and val(a,'atk')>val(b,'atk'): print('NG 強いのに先に作れる:',NAME[a],'>',NAME[b])
    t=open(G.R+'scripts/core/gear_tree.gd',encoding='utf-8').read()
    for k,p in re.findall(r'"(\w+)": \["(\w+)", \d',t):
        if WHEN[p]>WHEN[k]: print('NG 前の装備のほうが後:',NAME[p],WHEN[p],'→',NAME[k],WHEN[k])
    # 森と城の素材だけで作れる装備は、樹の前の装備に要る物を 全部・同じ数いじょう ふくめる（めずらしい落とし物があっても 順番が逆にならない）
    for k,p in re.findall(r'"(\w+)": \["(\w+)", \d',t):
        if WHEN[k]<3 and '"from"' not in re.search(r'^\s*"%s": \{"slot".*$'%k,G.it,re.M)[0]:
            a,b=G.EQ[p],G.EQ[k]; short=[MAT[m] for m,n in a['mats'].items() if b['mats'].get(m,0)<n]+(['お金'] if b['gold']<a['gold'] else [])
            if short: print('NG 前の装備より先に作れることがある:',NAME[p],'→',NAME[k],short)
    # 魔法とサブ武器：手に入るステージと、育てる素材がそろうステージ
    import json
    at={f['what']:i+1 for i,lv in enumerate(json.load(open(G.R+'resources/travel.json'))['levels']) for f in lv.get('finds',[]) if f['kind'] in('sub','spell')}
    g=open(G.R+'scripts/core/game.gd',encoding='utf-8').read(); g=g[g.index('const SUBWEAPONS'):g.index('const SPELLS')]; c=G.sp[G.sp.index('const COST_MATS'):]
    up=[(k,re.findall(r'"mats": (\{[^}]*\})',v)) for k,v in re.findall(r'\t"(\w+)": \{"name".*?"cost": \[(.*?)\]\}',g,re.S)]+[(k,re.findall(r'\{[^}]*\}',v)) for k,v in re.findall(r'\t"(\w+)": \[(\{.*)\]',c[:c.index('\n}')])]
    for k,cs in up:
        w=[int(max(FIRST.get(x,99) for x in G.raw({a:int(b) for a,b in re.findall(r'"(\w+)": (\d+)',m)})[0])) for m in cs]
        print(k.ljust(12),'手に入る',at.get(k),' 育つ',w,'NG 取ってすぐ最大' if w[-1]<=at.get(k,0) and at[k]<17 else '','NG 順番' if w!=sorted(w) else '')
