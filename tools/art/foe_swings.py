"""刃物を持たない敵の、攻撃の音（金属の鳴りが無い、重い風切り）【音楽担当のファイル】
使い方：python3 tools/art/foe_swings.py 録音のフォルダ（real_magic.py と同じ録音）
ユーザー「鈍器を使っているトロール（棍棒）も音が尖った剣の音になっている」（2027-01-01）→ swing・swing_heavy は刃物だけで使い、ほかの敵は下を使う
  foe_club  ：棍棒・槌・大きな鍵など、重い鈍器をふる
  foe_cleaver：肉切り包丁・斧（ユーザー「オークの武器は肉切り包丁だから、剣とはまた違う多分短剣系の音が合うと思う」。短い刃の「シャッ」だけで、のびる「ん」は無し。下に重い風）
  foe_claw  ：つめ・うで・はさみ
  foe_bite  ：かみつき
  foe_rush  ：体あたり・とびかかり・しっぽ・触手・大きなうで
  foe_chain ：くさりのついた物をふる・投げる（いかり、首）
  foe_thrust：やり・針・角でつく
  foe_light ：小さい物・軽い動き（羽、投げる、よける）
録音はどれも CC0（assets/audio/CREDITS.txt の「魔法とサブ武器の音」「剣と打撃の音」）
"""
from sfx_lib import SR, np, save
from real_magic import lay

MEGA, SLOW = 'qubodup-megaswosh1.wav', 'qubodup-slomo1.wav'
# 名前：(長さ, 大きさ, [(録音, 何秒に, 大きさ, 高さ, そのほか)])
T = {
    # きしむ音（creak2.ogg）は1つの高さだけの音で、「電子音が入っている」と言われた → 使わない
    'foe_club': (.52, .17, [(MEGA, .03, 1.0, .72, dict(a=.05, z=.2)), ('swish_4.wav', .0, .60, .75, dict(lo=90, hi=3000, a=.03)),
                            ('cloth-heavy.wav', .03, .30, .7, dict(hi=2500, a=.03)), ('swing2.wav', .08, .40, .55, dict(hi=1600))]),
    'foe_cleaver': (.34, .16, [(MEGA, .0, .60, 1.0, dict(a=.03, z=.12)), ('swish-7.wav', .0, .45, .8, dict(hi=6000)),
                               ('knife-unsheathe-03.wav', .03, .62, .78, dict(length=.14, lo=900, hi=8000, a=.01, z=.06)), ('seax-unsheathe-02.wav', .03, .35, .8, dict(length=.12, lo=700, hi=7000, a=.01, z=.06))]),
    'foe_claw': (.34, .14, [('swing3.wav', .01, .8, .95, {}), ('swish-7.wav', .0, .40, .85, dict(hi=4500)), ('swish-9.wav', .05, .40, .8, dict(hi=4500)), ('qubodup-megaswosh2.wav', .0, .5, 1.1, dict(a=.02))]),
    'foe_bite': (.36, .16, [('qubodup-megaswosh2.wav', .0, .55, 1.0, dict(a=.03)), ('chop.ogg', .09, .55, .75, dict(hi=3500)), ('mw_wood_hit_04.ogg', .09, .55, .9, dict(hi=3000)), ('Wet_Break_3.wav', .10, .40, .85, dict(hi=5000))]),
    'foe_rush': (.60, .15, [(SLOW, .0, .70, 1.5, dict(start=.35, a=.12)), (MEGA, .10, .9, .85, dict(a=.08, z=.25)), ('cloth-heavy.wav', .05, .25, .8, dict(hi=3000, a=.03))]),
    'foe_chain': (.60, .17, [(MEGA, .04, .9, .78, dict(a=.05, z=.2)), ('chain_03.ogg', .05, .40, .62, dict(start=.02, lo=350, hi=7000, a=.02)), ('mw_keys_03.ogg', .10, .45, .7, dict(hi=6000))]),
    'foe_thrust': (.30, .13, [('swish-5.wav', .0, .55, .8, dict(hi=5000)), ('swing2.wav', .02, .75, .85, {}), ('qubodup-megaswosh2.wav', .0, .45, 1.25, dict(a=.015))]),
    'foe_light': (.26, .11, [('swish-2.wav', .0, .6, .9, dict(hi=5000)), ('swing3.wav', .01, .55, 1.15, {}), ('cloth1.ogg', .0, .25, 1.1, dict(length=.15, hi=4000))]),
}

if __name__ == '__main__':
    for name, (sec, level, layers) in T.items():
        x = np.zeros(int(sec * SR))
        for r, at, g, rate, more in layers:
            lay(x, r, at, g, rate, **more)
        save(name, x, level, sec * .4)
