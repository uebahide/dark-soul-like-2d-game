# かがり火のそばで野営する人たち（旅の鍛冶屋・魔導士）を、主人公と同じ体と動きの道具で作って写す
#   写す：    python npc.py render smith|mage       → npc/<名前>/<動き>/NN.png（256x192、主人公と同じカメラ）
#   まとめる：python npc.py pack smith|mage         → npc/camp_<名前>.png と npc/camp_<名前>.json（コマの大きさ・足もとの位置）
# 体は knight.py の部品をそのまま使い、材質を入れかえ、よろいの板をかくす。頭だけ ここで作る
import sys, math, os, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np, knight as K, moves
import anims as A
V = K.V
OUT = os.environ.get('NPC_OUT', os.path.join(HERE, 'npc'))
W, H, CZ = A.W, A.H, A.CZ
cb = lambda p: p + V(.018 * math.sin(max(0, min(1, p[2] / .36)) * math.pi), 0, 0)      # 胸のふくらみ（knight.py の build と同じ）

# 名前: 着る物（knight.OUTFIT にそのまま入れる）、動き（名前, コマ数, くり返す, 姿）、コマの切り出し（x0, y0, はば, 高さ）
NPCS = {
    'smith': dict(
        outfit=dict(armor=dict(paul=0, fauld=0, plates=0, skirt=.50, pal=dict(steel='linen', steel2='trouser', gold='brass', red='apron', leather='hide2')),
                    shoes=dict(pal=dict(steel='hide', steel2='hide2', gold='hide2')), helmet=dict(kind='hood', plume=0)),
        anims=[('idle', 8, 1, 'Sitting_Idle_Loop', None)], box=(40, 44, 176, 148)),
    'mage': dict(
        outfit=dict(armor=dict(paul=0, fauld=0, plates=0, skirt=.86, pal=dict(steel='robe', steel2='robe2', gold='robetrim', red='robe', leather='robetrim')),
                    shoes=dict(pal=dict(steel='robe2', steel2='robe2', gold='robe2')), helmet=dict(kind='hood', plume=0, pal=dict(steel='robe', steel2='robe2')),
                    cape=dict(pal=dict(red='robe2'))),
        anims=[('idle', 8, 1, 'Idle_FoldArms_Loop', None), ('grow', 8, 0, 'Spell_Simple_Shoot', [(0, 0), (.5, .5)])], box=(48, 12, 160, 180)),
}


def mats():
    K.mat('skin', (.46, .26, .17), 0, .6, .12, scale=30); K.mat('beard', (.60, .58, .56), 0, .9, .6, scale=60); K.mat('linen', (.25, .20, .14), 0, .85, .3, scale=34)
    K.mat('trouser', (.06, .045, .035), 0, .85, .3, scale=30); K.mat('apron', (.10, .045, .02), 0, .6, .4, scale=22)
    K.mat('robe', (.075, .07, .20), 0, .8, .3, scale=30); K.mat('robe2', (.03, .028, .085), 0, .85, .3, scale=30); K.mat('robetrim', (.62, .50, .22), 1, .4, .1); K.mat('paleskin', (.62, .50, .44), 0, .6, .1)
    import bpy
    m = bpy.data.materials.new('eye'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); e = nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (.45, .7, 1, 1); e.inputs[1].default_value = 6
    o = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0], o.inputs[0]); K.MAT['eye'] = m


def setm(o, m): o.data.materials[0] = K.MAT[m]
def hide(*os_):
    for o in os_: o.hide_render = True


def smith_head():
    """ひげの鍛冶屋の頭：はだ・白いひげ・皮のぼうし（原点＝首の上、x＝前）"""
    hb = lambda p: p + V(.012, 0, 0)
    os_ = [K.lathe('he', [(.060, -.07), (.084, -.03), (.098, .03), (.102, .09), (.098, .15), (.080, .20), (.048, .228), (.001, .236)], 'skin', sx=1.06, sy=.90, bend=hb),
           K.solid(K.lathe('brd', [(.040, -.19), (.080, -.13), (.106, -.06), (.113, .0), (.109, .045)], 'beard', sx=1.10, sy=.95, a0=-88, a1=88, bend=hb), .012),
           K.solid(K.lathe('mst', [(.104, .040), (.113, .052), (.106, .066)], 'beard', sx=1.08, sy=.93, a0=-34, a1=34, bend=hb), .008),
           K.solid(K.lathe('cap', [(.107, .105), (.104, .16), (.084, .21), (.050, .238), (.001, .247)], 'hide2', sx=1.07, sy=.92, bend=hb), .006),
           K.ring('band', .106, .112, 'hide', sx=1.07, sy=.92, t=.014, bend=hb),
           K.bevel_box('nose', (.03, .028, .04), 'skin', .008, off=(.118, 0, .066)),
           K.solid(K.lathe('brow', [(.105, .092), (.111, .098), (.105, .104)], 'beard', sx=1.08, sy=.93, a0=-40, a1=40, bend=hb), .006)]
    os_ += [K.bevel_box('eye', (.008, .016, .010), 'dark', .002, off=(.113, y, .083)) for y in (-.036, .036)]
    return os_


def dress(P, who):
    """よろいの板をかくして、布の服にする"""
    for s in 'LR':
        th, cu, cr = P['thigh' + s].os; hide(cu, cr)
        kn, fan = P['knee' + s].os; hide(fan); setm(kn, th.data.materials[0].name)
        ua, rer = P['uarm' + s].os; hide(rer)
        el, ef = P['elbow' + s].os; hide(ef)
        fa, cuff, cf = P['farm' + s].os; hide(cf)
        if who == 'smith':
            setm(ua, 'linen'); setm(el, 'linen'); setm(fa, 'skin'); setm(cuff, 'hide2'); setm(P['hand' + s].os[0], 'skin')
        else:
            setm(ua, 'robe'); setm(el, 'robe'); setm(cuff, 'robetrim'); setm(P['hand' + s].os[0], 'paleskin')
        hide(*P['sword'].os, *P['shield'].os)
    cu, cw, gor, gorg = P['chest'].os[:4]
    if who == 'smith':
        setm(cw, 'hide2'); hide(gor); setm(gorg, 'skin')
        bib = K.solid(K.lathe('bib', [(.124, -.03), (.132, .03), (.156, .10), (.184, .19), (.196, .27), (.188, .325)], 'apron', sx=.78, sy=1.02, bend=cb, a0=-62, a1=62), .008)
        strap = [K.solid(K.lathe('strap', [(.192, .30), (.184, .345), (.146, .40), (.095, .43)], 'apron', sx=.78, sy=1.02, bend=cb, a0=a, a1=a + 16), .008) for a in (-52, 36)]
        P['chest'] = K.Part(*P['chest'].os, bib, *strap)
        for o in P['head'].os: o.hide_render = True
        P['head_old'] = P['head']; P['head'] = K.Part(*smith_head()); P['head'].k = 1.16
        P['chest'].k = 1.06; P['uarmL'].k = P['uarmR'].k = 1.14; P['farmL'].k = P['farmR'].k = 1.14
    else:
        setm(gor, 'robetrim')
        he, face, cowl = P['head'].os[:3]
        eyes = [K.bevel_box('eye', (.006, .020, .009), 'eye', .002, off=(.104, y, .066)) for y in (-.034, .034)]
        P['head'] = K.Part(he, face, cowl, *eyes); P['head'].k = 1.14


def render(who):
    import bpy
    sp = NPCS[who]; K.reset(); K.mats(); mats(); K.OUTFIT.clear(); K.OUTFIT.update(sp['outfit']); P = K.build(); dress(P, who)
    K.scene(W, H, 5.7, 64, cz=CZ); r = bpy.context.scene.render; r.threads_mode = 'FIXED'; r.threads = 4
    for name, n, loop, clipname, keys in sp['anims']:
        g = moves.G1 if clipname in moves.G1.an else moves.G2; T = g.clip(clipname)[1] if loop else keys[-1][0]
        fn = A.clip(clipname, keys, loop=bool(loop)); sim = K.Sim(); d = f'{OUT}/{who}/{name}'; os.makedirs(d, exist_ok=True); sub = 12
        for f in range(-n, n):
            for k in range(sub):
                t = (f + (k + 1) / sub) * T / n; t = t % T if loop else min(max(t, 0), T)
                J = moves.toJ(fn(t), t); cape = sim.step(J, V(-.5, 0, 0), T / n / sub, 1)
            J['lag'] = V(-.1, 0, 0)
            if f < 0: continue
            if 'head_old' in P: P['head_old'].put(V(0, 0, -50), np.eye(3))
            K.place(P, J, cape)
            if who == 'smith' and 'cape' in K.DYN: K.DYN['cape'].hide_render = True
            r.filepath = f'{d}/{f:02d}.png'; bpy.ops.render.render(write_still=True)
        print('done', who, name, n, T, flush=True)


def pack(who):
    from PIL import Image
    sp = NPCS[who]; x0, y0, w, h = sp['box']; rows = []; meta = dict(size=[w, h], foot=175 - y0, cx=128 - x0, anims={})
    for name, n, loop, clipname, keys in sp['anims']:
        g = moves.G1 if clipname in moves.G1.an else moves.G2; T = g.clip(clipname)[1] if loop else keys[-1][0]
        fs = [A.fin(f'{OUT}/{who}/{name}/{f:02d}.png').crop((x0, y0, x0 + w, y0 + h)) for f in range(n)]; meta['anims'][name] = [len(rows) * 8, n, round(n / T, 2), bool(loop)]; rows.append(fs)
        full = [np.asarray(A.fin(f'{OUT}/{who}/{name}/{f:02d}.png'))[..., 3] > 0 for f in range(n)]; u = np.any(full, 0); ys, xs = np.where(u); print(who, name, 'bbox x %d..%d y %d..%d' % (xs.min(), xs.max(), ys.min(), ys.max()))
    s = Image.new('RGBA', (w * 8, h * len(rows)))
    for j, fs in enumerate(rows):
        for i, f in enumerate(fs): s.paste(f, (i * w, j * h))
    s.save(f'{OUT}/camp_{who}.png'); json.dump(meta, open(f'{OUT}/camp_{who}.json', 'w')); print('packed', who, s.size, meta)


if __name__ == '__main__':
    globals()[sys.argv[1]](sys.argv[2])
