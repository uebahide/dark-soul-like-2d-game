"""剣を振る音（鋭い「しゃん」）と、当たる・防ぐ・たたきつける音（重くてリアル）を、録音から作る【音楽担当のファイル】
使い方：python3 tools/art/heavy_sfx.py 録音のフォルダ
  swing・swing_heavy・weapon_◯◯_swing：風を切る音＋刃が鳴る「しゃ」＋のびる「ん」
  hit・clang・slam・land・roll・weapon_◯◯_hit：打った瞬間・重い胴鳴り・余韻の3つを重ねる
武器ごとの個性は、装備・錬成担当の weapon_sounds.py の音を小さく混ぜて残している。
だから weapon_sounds.py を回したあとは、こちらも回すこと。
重さは、携帯の小さいスピーカーでも出る 150〜500Hz で作る（それより低い音だけだと、携帯では聞こえない）。
録音はどれも CC0（assets/audio/CREDITS.txt の「剣と打撃の音」）。zip を開いて、音を全部1つのフォルダに入れる
"""
import sys

from sfx_lib import SR, band, np, put, save

folder = sys.argv[1]
sys.argv = ['weapon_sounds.py', '-']                                 # 読みこむだけで、作らせない
import weapon_sounds as W
sys.argv = ['heavy_sfx.py', folder]

# 「しゃ」になる録音：(名前, はじめの秒)。0.06〜0.1秒で、いちばん強くなる所から使う
SHA = {'a': ('sword.4.ogg', .12), 'b': ('sword.1.ogg', .17), 'c': ('sword-unsheathe2.wav', .0), 'd': ('blade_03.ogg', .03),
       'e': ('sword-unsheathe4.wav', .0), 'f': ('sword.7.ogg', .17), 'g': ('sword.5.ogg', .30), 'h': ('blade_02.ogg', .04)}
RING = {'a': 'sword-knife-clash-04.wav', 'b': 'sword-knife-clash-06.wav', 'c': 'sword-knife-clash-09.wav', 'd': 'sword-knife-clash-17.wav'}


def synth(out, x, gain):
    """weapon_sounds.py の音を混ぜる"""
    x = np.array(x, float)[:len(out)].copy()
    k = min(len(x), 1600)
    x[-k:] *= np.linspace(1, 0, k)
    loud = np.sqrt(np.convolve(x ** 2, np.ones(960) / 960, 'same').max())
    out[:len(x)] += x / max(loud, 1e-9) * gain


def swing(name, sec, sha, ring, rate, air, own=None, keep=0.0, sharp=1.0, level=.15):
    """air＝風の録音と高さ、rate＝刃の高さ（小さいほど大きな剣）"""
    x = np.zeros(int(sec * SR))
    put(x, air[0], .0, .55, air[1], lo=120, hi=3500)
    put(x, air[2], .02, .40, air[1] * .8, lo=90, hi=2500)
    n, st = SHA[sha]
    put(x, n, .015, .90 * sharp, rate, st / rate, .20 / rate * .7, lo=900, hi=8500)
    put(x, RING[ring], .05, .80 * sharp, rate * .95, .10, sec - .07, lo=1200, hi=8000)      # 「ん」：打った瞬間は使わず、のびる所だけ
    if own is not None:
        synth(x, own, keep)
    save(name, x, level, sec * .45)


def blow(name, sec, parts, own=None, keep=0.0, level=.26):
    x = np.zeros(int(sec * SR))
    for p in parts:
        put(x, p[0], p[1], p[2], p[3], lo=p[4] if len(p) > 4 else 60, hi=p[5] if len(p) > 5 else 9500, start=p[6] if len(p) > 6 else 0)
    if own is not None:
        synth(x, own, keep)
    save(name, x, level, sec * .4)


AIR_L = ('swish-10.wav', .95, 'swish-1.wav')                         # 軽い・ふつう・重い・とても重い
AIR_M = ('swish-11.wav', .80, 'swish-3.wav')
AIR_H = ('swish-9.wav', .80, 'swish-7.wav')
AIR_X = ('swish-9.wav', .58, 'swish-8.wav')

swing('swing', .34, 'a', 'a', .74, AIR_M)
swing('swing_heavy', .50, 'g', 'b', .58, AIR_X, level=.20)

# 武器：(長さ, しゃ, ん, 刃の高さ, 風, 元の音を残す量, 鋭さ)
SWING = {
    'iron_sword': (.34, 'a', 'a', .74, AIR_M, .0, 1.0), 'steel_sword': (.36, 'c', 'b', .80, AIR_M, .0, 1.1),
    'knight_sword': (.45, 'g', 'd', .60, AIR_X, .0, 1.0), 'silk_rapier': (.28, 'e', 'c', .95, AIR_L, .0, 1.0),
    'fang_dagger': (.22, 'd', 'a', .98, AIR_L, .0, .9), 'bone_sword': (.30, 'h', 'd', .62, AIR_M, .35, .6),
    'magic_sword': (.38, 'f', 'b', .84, AIR_M, .35, .9), 'spirit_blade': (.38, 'f', 'c', .76, AIR_M, .45, .7),
    'ember_sword': (.42, 'b', 'a', .68, AIR_H, .45, .9), 'dragon_sword': (.45, 'g', 'd', .56, AIR_X, .40, .9),
    'pirate_cutlass': (.32, 'b', 'a', .82, AIR_M, .0, 1.1), 'shell_dagger': (.22, 'h', 'c', .92, AIR_L, .0, .8),
    'coral_sword': (.32, 'b', 'd', .70, AIR_M, .30, .8), 'pearl_rapier': (.28, 'c', 'b', 1.0, AIR_L, .0, .9),
    'anchor_blade': (.45, 'g', 'd', .50, AIR_X, .30, .9), 'abyss_blade': (.40, 'f', 'd', .58, AIR_H, .50, .8),
    'sea_trident': (.34, 'e', 'a', .72, AIR_H, .35, .8), 'venom_dagger': (.22, 'd', 'c', .90, AIR_L, .0, .9),
    'mist_dagger': (.28, 'f', 'c', .86, AIR_L, .50, .6), 'thorn_rapier': (.28, 'h', 'b', .88, AIR_L, .0, .9),
    'petal_rapier': (.30, 'e', 'c', .90, AIR_L, .40, .7), 'amber_sword': (.34, 'd', 'b', .72, AIR_M, .25, .9),
    'beetle_greatsword': (.45, 'b', 'd', .56, AIR_X, .25, .9), 'heartwood_sword': (.45, 'h', 'd', .52, AIR_X, .40, .7),
}
assert set(SWING) == set(W.S), set(SWING) ^ set(W.S)
BIG = {'knight_sword', 'dragon_sword', 'anchor_blade', 'beetle_greatsword', 'heartwood_sword'}
SMALL = {'fang_dagger', 'shell_dagger', 'venom_dagger', 'mist_dagger', 'silk_rapier', 'pearl_rapier', 'thorn_rapier', 'petal_rapier'}
for i, (k, (sec, sha, ring, rate, air, keep, sharp)) in enumerate(SWING.items()):
    swing(f'weapon_{k}_swing', sec, sha, ring, rate, air, W.S[k][0], keep, sharp, .17 if k in BIG else .13 if k in SMALL else .15)
    # 当たる音：刃が食いこむ「ザッ」＋肉と骨＋重い胴鳴り。大きな剣ほど低く長い
    big, small = k in BIG, k in SMALL
    r = .66 if big else 1.0 if small else .82
    blow(f'weapon_{k}_hit', .6 if big else .42 if small else .5, [
        (f'qubodupPunch0{i % 5 + 1}.flac', .0, .95 if big else .6 if small else .8, r * 1.15, 110, 5000),
        ('melee sound.wav', .0, .75 if big else .45 if small else .6, r * 1.25, 120, 2500),
        (('sword sound.wav', 'knifeSlice.ogg')[i % 2], .0, .45, r, 400, 8000),
        (f'Wet Break {(4, 9, 5, 8, 2)[i % 5]}.wav', .015, .30, r, 300, 7000),
    ], W.S[k][1], .42, .30 if big else .22 if small else .26)

blow('hit', .42, [('qubodupPunch05.flac', .0, .9, .95, 110), ('melee sound.wav', .0, .75, 1.05, 120, 2500), ('sword sound.wav', .0, .4, .9, 400, 8000),
                  ('Wet Break 9.wav', .01, .3, .85, 300, 7000)], level=.28)
# 防ぐ・はじく：鉄と鉄。低い鉄の胴鳴りを足して、かるい「カン」にしない
blow('clang', .60, [('sword-knife-clash-06.wav', .0, .55, .52, 500, 7500), ('sword-thermos-hit-01.wav', .0, .55, .55, 250, 5000),
                    ('metal_steps_25.wav', .0, .85, .55, 120), ('qubodupPunch04.flac', .0, .45, .9, 130, 3000)], level=.20)
# たたきつけ・地ひびき：くだける石と、腹にくる低い音
blow('slam', 1.0, [('qubodupPunch02.flac', .0, 1.0, .62, 55), ('boots-leather-jump-02.wav', .0, .9, .50, 55, 1500, .33), ('animal melee sound.wav', .0, .9, .70, 90, 2000),
                   ('item_stone_01.ogg', .01, .5, .55, 120, 5000, .44), ('stones_02.ogg', .06, .28, .55, 200, 5000, .30), ('stones_03.ogg', .16, .16, .6, 300, 5000)], level=.42)
blow('land', .34, [('boots-leather-jump-03.wav', .0, 1.0, .85, 80, 1500), ('metal_steps_22.wav', .0, .4, .7), ('qubodupPunch03.flac', .0, .4, 1.0, 110, 2500)], level=.20)
blow('roll', .48, [('cloth-heavy.wav', .0, .7, .8, 100, 5000), ('boots-leather-step-03.wav', .05, .6, .8, 80, 1200), ('chainmail1.wav', .04, .5, .85, 200, 8000),
                   ('armor-light.wav', .20, .4, .85, 200, 8000)], level=.15)
