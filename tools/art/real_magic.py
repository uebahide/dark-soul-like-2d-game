"""魔法とサブ武器の音を、録音から作る（重くてリアルに）【音楽担当のファイル】
使い方：python3 tools/art/real_magic.py 録音のフォルダ [名前の一部…]  →  assets/audio/spell_◯◯_◯◯.wav・sub_◯◯_◯◯.wav
前の音（計算だけの音。魔法は装備・錬成担当の spell_sounds.py、サブ武器は録音のフォルダの orig_sub_◯◯.wav）を小さく混ぜて、個性と長さを残している。
spell_sounds.py を回したあとは、こちらも回すこと。魔法やサブ武器を足したら、下の表に1つ足す。
大きさは、もとの音の「150Hz より上」とそろえる（ゲームの側の音量は変えなくてよい）。
録音はどれも CC0（assets/audio/CREDITS.txt の「魔法とサブ武器の音」）。zip を開いて、音を全部1つのフォルダに入れる
"""
import sys

from sfx_lib import OUT, SR, band, np, save

folder, only = sys.argv[1], sys.argv[2:]
import spell_sounds as M

raw = {}


def rec(name):
    if name not in raw:
        import os
        import subprocess
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(folder, name), '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                           capture_output=True, check=True)
        raw[name] = np.frombuffer(r.stdout, 'f4').astype(float)
    return raw[name]


def loud(x, n=1600):
    return max(1e-9, np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same').max()))


def lay(out, name, at, gain, rate=1.0, start=None, length=9.0, lo=60, hi=11000, a=.0015, z=.12, back=False):
    """録音を at 秒に重ねる。start＝録音の何秒目から（なければ、音が鳴りはじめる所）、a・z＝出だしと終わりのなめらかさ（秒）、back＝逆回し"""
    x = rec(name)
    if start is None:
        start = max(0, np.flatnonzero(np.abs(x) > .25 * np.abs(x).max())[0] / SR - .004)
    x = x[int(start * SR):int((start + length * rate) * SR)]
    if back:
        x = x[::-1]
    x = band(np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x), lo, hi)
    i = int(at * SR)
    x = x[:len(out) - i].copy()
    k, m = max(2, min(len(x) // 2, int(a * SR))), min(len(x) // 2, int(z * SR))
    x[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    x[-m:] *= np.linspace(1, 0, m) ** 1.5
    out[i:i + len(x)] += x / loud(x) * gain


# 名前：(もとの音を混ぜる大きさ, 響き, [(録音, 何秒に, 大きさ, 高さ, そのほか)])
T = {
    # ── 魔法 ──
    'spell_fire_ball_cast': (.35, .15, [('flame_0.ogg', .0, .9, .9, {}), ('ignition.flac', .03, .6, 1.0, dict(start=.45, a=.05, z=.3)),
                                        ('spell_fire_04.ogg', .05, .5, .9, dict(a=.05, z=.4)), ('fire-1_0.ogg', .2, .35, 1.0, dict(lo=500, a=.1, z=.5))]),
    'spell_fire_ball_hit': (.30, .25, [('cannon_hit_cannon_1.ogg', .0, 1.0, .95, dict(start=0, lo=45, z=.9)), ('cannon_01.ogg', .0, .7, .85, dict(z=.4)),
                                       ('bang_09.ogg', .0, .55, .8, dict(lo=140, hi=5000)), ('spell_fire_06.ogg', .06, .45, .85, dict(a=.03, z=.5)),
                                       ('fire-1_0.ogg', .35, .30, 1.0, dict(start=.4, lo=400, a=.2, z=.9)), ('cave_in_-_starninjas_0.ogg', .30, .22, 1.1, dict(start=.4, lo=300, a=.15, z=.9))]),
    'spell_flame_sword_cast': (.35, .15, [('sword-unsheathe2.wav', .0, .55, .95, dict(lo=700)), ('flame_0.ogg', .36, 1.0, .95, {}), ('ignition.flac', .15, .55, 1.1, dict(start=.3, a=.15, z=.25))]),
    'spell_flame_sword_swing': (.35, .18, [('qubodup-megaswosh1.wav', .03, .8, .85, dict(a=.03)), ('flame_0.ogg', .03, .9, 1.0, dict(a=.03, z=.2)),
                                           ('sword.4.ogg', .05, .45, .8, dict(lo=900, hi=8000)), ('spell_fire_05.ogg', .1, .45, .9, dict(start=.3, a=.08, z=.6))]),
    'spell_flame_sword_hit': (.30, .22, [('cannon_04.ogg', .0, .8, .9, dict(lo=70)), ('bang_02.ogg', .0, .7, .85, dict(lo=130, hi=6000)), ('sword-knife-clash-06.wav', .0, .45, .75, dict(lo=500)),
                                         ('flame_0.ogg', .05, .7, 1.05, dict(a=.02)), ('spell_fire_06.ogg', .08, .45, .9, dict(a=.03, z=.5)), ('fire-1_0.ogg', .3, .25, 1.0, dict(start=.4, lo=500, a=.1, z=.8))]),
    'spell_ice_spear_cast': (.35, .25, [('ice.wav', .0, .8, .85, dict(start=.0, a=.02)), ('freeze.wav', .0, .55, 1.0, dict(start=.9, length=1.0, lo=250, a=.25, z=.3)),
                                        ('sfx100v2_air_03.ogg', .42, .35, .8, dict(lo=300)), ('LedasLuzta4.ogg', .1, .3, 1.1, dict(z=.3))]),
    'spell_ice_spear_hit': (.28, .28, [('bang_07.ogg', .0, .75, .9, dict(lo=120, hi=2500)), ('glass_breaking.wav', .0, .8, .8, dict(z=.4)), ('LedasLuzta.ogg', .01, .7, .8, dict(z=.3)),
                                       ('bfh1_glass_breaking_01.ogg', .02, .45, .75, {}), ('stones_03.ogg', .10, .35, .8, dict(z=.4))]),
    'spell_ice_spear_break': (.30, .25, [('LedasLuzta2.ogg', .0, .8, .85, dict(z=.3)), ('bang_08.ogg', .0, .40, 1.0, dict(lo=160, hi=2000)), ('glass_breaking.wav', .01, .6, .95, dict(z=.4)),
                                         ('bfh1_glass_falling_01.ogg', .22, .35, .85, {}), ('bfh1_glass_falling_04.ogg', .45, .22, .9, {})]),
    'spell_thunder_cast': (.35, .12, [('continuousspark.wav', .0, .45, .9, {}), ('continuousspark.wav', .2, .6, 1.0, {}), ('continuousspark.wav', .40, .8, 1.1, {}),
                                      ('buzz_0.ogg', .0, .7, 1.0, dict(start=.35, a=.3, z=.1))]),
    'spell_thunder_hit': (.30, .25, [('bang_06.ogg', .0, .9, .9, dict(lo=90)), ('shot_02.ogg', .0, .5, .8, dict(lo=300)), ('spark.wav', .0, .35, .9, dict(lo=1000)),
                                     ('rain-thunder.ogg', .0, .95, 1.15, dict(start=21.9, lo=70, z=1.2)), ('sfx100v2_thunder_01.ogg', .25, .7, 1.0, dict(start=.7, lo=110, a=.15, z=.8))]),
    'spell_heal_cast': (.75, .35, [('bell_ding3.wav', .0, .40, .9, dict(z=.8)), ('bell_ding4.wav', .7, .32, 1.2, dict(z=.8)), ('s1_gong_02.ogg', .0, .18, .7, dict(hi=1500, a=.02, z=.6))]),
    'spell_heal_hit': (.75, .35, [('bell_ding4.wav', .0, .42, 1.35, dict(z=.6)), ('bell_ding2.wav', .1, .22, 1.2, dict(z=.6))]),
    'spell_barrier_cast': (.55, .35, [('s1_gong_01.ogg', .0, .55, .8, dict(length=.8, back=True, a=.3, z=.06)), ('s1_gong_02.ogg', .72, .55, .9, dict(z=.4)), ('sfx100v2_glass_01.ogg', .74, .25, .8, {})]),
    'spell_barrier_hit': (.28, .30, [('s1_gong_02.ogg', .0, .6, .75, dict(z=.5)), ('bang_07.ogg', .0, .6, .85, dict(lo=130, hi=2500)), ('glass_breaking.wav', .0, .85, .9, dict(z=.4)),
                                     ('bfh1_glass_breaking_01.ogg', .01, .5, .9, {}), ('bfh1_glass_falling_02.ogg', .38, .4, .85, dict(z=.3))]),
    'spell_wind_blade_cast': (.45, .15, [('wind_woosh_loop.ogg', .0, .7, 1.25, dict(start=.3, lo=110, a=.4, z=.7)), ('short_wind_sound.wav', .1, .7, .9, dict(start=2.2, a=.4, z=.6)),
                                         ('sfx100v2_air_01.ogg', .2, .20, .7, dict(start=.3, lo=800, a=.5, z=.7)), ('qubodup-slomo1.wav', .0, .35, 1.0, dict(a=.2))]),
    'spell_wind_blade_hit': (.35, .15, [('qubodup-megaswosh1.wav', .0, .9, 1.0, {}), ('swish_3.wav', .0, .6, .9, {}), ('sword.1.ogg', .01, .35, .9, dict(lo=900)), ('qubodupPunch02.flac', .02, .5, .9, dict(lo=100))]),
    'spell_light_blade_cast': (.50, .28, [('sword-unsheathe3.wav', .0, .6, .85, dict(lo=500, hi=7000)), ('bell_ding2.wav', .22, .30, 1.0, dict(z=.7)), ('qubodup-megaswosh2.wav', .12, .45, 1.1, dict(a=.03))]),
    'spell_light_blade_hit': (.38, .30, [('sword-knife-clash-04.wav', .0, .7, .8, dict(lo=500)), ('bang_02.ogg', .0, .6, .95, dict(lo=130, hi=3500)), ('bell_ding1.wav', .0, .45, .8, dict(z=.8)), ('s1_gong_02.ogg', .0, .4, .8, dict(z=.5))]),
    # ── サブ武器 ──
    'sub_bow_use': (.28, .08, [('Bow.wav', .0, 1.0, .92, {}), ('s1_spring_04.ogg', .0, .30, .8, dict(length=.15, hi=3500)), ('swish-5.wav', .03, .35, 1.0, dict(lo=500))]),
    'sub_bow_hit': (.30, .10, [('mw_wood_hit_03.ogg', .0, .7, .9, {}), ('qubodupPunch01.flac', .0, .7, 1.0, dict(lo=100)), ('knife-unsheathe-02.wav', .0, .15, 1.2, dict(length=.08, lo=1500))]),
    'sub_boomerang_use': (.55, .08, [('swing3.wav', t, .55 * g, 1.1, {}) for t, g in ((.0, .6), (.12, .9), (.24, 1), (.36, .95), (.48, .7), (.6, .4))]),
    'sub_boomerang_hit': (.30, .10, [('mw_wood_hit_05.ogg', .0, .9, .9, {}), ('qubodupPunch03.flac', .0, .6, 1.0, dict(lo=100))]),
    'sub_whip_use': (.40, .06, [('sfx100v2_air_03.ogg', .0, .6, .9, dict(a=.06)), ('swish-9.wav', .06, .7, .9, dict(a=.03))]),
    'sub_whip_hit': (.35, .28, [('s1_shot_02.ogg', .0, .9, 1.0, dict(lo=200)), ('bang_08.ogg', .0, .6, 1.2, dict(lo=180)), ('qubodupPunch04.flac', .006, .5, 1.0, dict(lo=120))]),
    'sub_gun_use': (.25, .25, [('cannon_05.ogg', .0, .9, .95, {}), ('bang_09.ogg', .0, .8, .95, dict(lo=80)), ('shot_02.ogg', .0, .6, .9, {}), ('mw_tools_03.ogg', .40, .10, 1.0, {})]),
    'sub_gun_hit': (.30, .12, [('bfh1_hit_03.ogg', .0, .8, .9, {}), ('qubodupPunch05.flac', .0, .7, .9, dict(lo=90)), ('bfh1_metal_hit_02.ogg', .0, .35, 1.0, {})]),
    'sub_hookshot_use': (.35, .10, [('chain_03.ogg', .0, .6, .75, dict(start=.02, lo=600)), ('mw_keys_03.ogg', .0, .6, .9, {}), ('mw_metal_hit_02.ogg', .0, .5, .9, dict(length=.12)), ('swish-4.wav', .04, .4, .9, {})]),
    'sub_hookshot_hit': (.30, .22, [('mw_metal_hit_04.ogg', .0, .8, .85, {}), ('sword-knife-clash-09.wav', .0, .6, .75, dict(lo=400)), ('mw_metal_slam_01.ogg', .0, .6, 1.0, {}), ('mw_keys_03.ogg', .08, .25, .9, {})]),
    'sub_bomb_use': (.30, .05, [('fuse_0.ogg', .03, .8, .72, dict(a=.03, z=.2)), ('swish-7.wav', .0, .6, .85, {})]),
    'sub_bomb_hit': (.28, .25, [('cannon_hit_wall_no_splash.ogg', .0, .9, .95, dict(lo=50, z=.7)), ('cannon_01.ogg', .0, .8, .8, dict(z=.4)), ('bang_06.ogg', .0, .6, .8, dict(lo=130)),
                               ('cave_in_-_starninjas_0.ogg', .18, .35, 1.0, dict(start=.4, a=.1, z=.8))]),
    'sub_knife_use': (.30, .05, [('swish-12.wav', .0, .7, 1.0, {}), ('knife-unsheathe-03.wav', .0, .35, 1.1, dict(length=.18, lo=1200))]),
    'sub_knife_hit': (.30, .08, [('qubodupPunch02.flac', .0, .7, 1.1, dict(lo=110)), ('sword-knife-clash-17.wav', .0, .45, 1.05, dict(lo=800, length=.16)), ('animal_melee_sound.wav', .0, .35, 1.1, {})]),
    'sub_torch_use': (.35, .08, [('flame_0.ogg', .0, .9, 1.05, dict(a=.03)), ('ignition.flac', .0, .5, 1.1, dict(start=.6, a=.08, z=.2))]),
    'sub_torch_hit': (.35, .10, [('flame_0.ogg', .0, .8, 1.15, {}), ('mw_wood_hit_07.ogg', .0, .6, .9, {}), ('fire-1_0.ogg', .05, .35, 1.0, dict(start=.4, lo=500))]),
    'sub_hammer_use': (.35, .08, [('qubodup-slomo1.wav', .0, .6, 1.4, dict(start=.3, a=.1)), ('qubodup-megaswosh1.wav', .16, .8, .8, dict(a=.05))]),
    'sub_hammer_hit': (.28, .22, [('cannon_03.ogg', .0, .8, .8, dict(lo=70)), ('mw_metal_slam_01.ogg', .0, .7, .85, {}), ('bfh1_hit_08.ogg', .0, .7, .8, {}), ('bfh1_metal_hit_04.ogg', .0, .35, .8, {}),
                                 ('cave_in_-_starninjas_0.ogg', .08, .35, 1.0, dict(start=.4, a=.06, z=.6))]),
    'sub_mirror_use': (.65, .30, [('bell_ding4.wav', .0, .40, 1.3, dict(z=.5)), ('mw_metal_sheet_06.ogg', .0, .20, 1.1, {})]),
    'sub_mirror_hit': (.45, .28, [('sword-knife-clash-04.wav', .0, .8, .9, dict(lo=400)), ('mw_metal_sheet_04.ogg', .0, .5, .9, {}), ('bell_ding1.wav', .0, .5, 1.0, dict(z=.5)), ('bang_08.ogg', .0, .35, 1.0, dict(lo=150, hi=1500))]),
}


def own(name):
    """計算だけの、もとの音。もとの作り方と同じ長さ・同じ消え方にする"""
    kind, rest = name.split('_', 1)
    key, part = rest.rsplit('_', 1)
    if kind == 'sub':                                                # sub_sounds.py は今は動かない（古い道具を使っている）ので、作ってあった音を読む
        return rec(f'orig_{name}.wav')
    f, d, v = next(p[1:] for p in M.C[key] if p[0] == part)
    x = M.band(f(), 28, 14000)[:int(SR * d)].copy()
    n = int(len(x) * .35)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    return x / np.abs(x).max() * v


if __name__ == '__main__':
    for name, (keep, wet, layers) in T.items():
        if only and not any(o in name for o in only):
            continue
        base = own(name)
        x = np.zeros(len(base))
        for r, at, g, rate, more in layers:
            lay(x, r, at, g, rate, **more)
        mine = loud(x)
        x = x / mine + base / loud(base) * keep
        x = M.room(x, .9, wet, 3000)[:len(x)]
        want = loud(band(base, 150, 14000)) * 1.1                    # もとの音と、携帯でも聞こえる高さの大きさをそろえる
        level = want * loud(x) / loud(band(x, 150, 14000))
        save(name, x, min(level, .30), min(.35 * len(x) / SR, .6))
