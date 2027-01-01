"""主人公の足音（鎧のガシャン）を、録音から作る【音楽担当のファイル】
使い方：python3 tools/art/armor_steps.py 録音のフォルダ
  step_armor1〜6.wav：走る1歩（かたい足の「ガ」＋少しおくれて鎧がゆれる「シャン」）
  step_dash1〜4.wav ：ダッシュの1歩（重く、短く）
  land_armor1〜2.wav：高い所からの着地（鎧ぜんぶが鳴る）
  armor_move1〜3.wav：足音なしの、鎧がこすれる音（よじ登る・転がる など）
音量は 0dB で鳴らしてちょうどよいように、ファイルの側で決めてある
録音はどれも CC0（くわしくは assets/audio/CREDITS.txt）。下からダウンロードして開き、wav を全部1つのフォルダに入れる：
  https://opengameart.org/content/metal-footsteps-on-concrete （metal_steps_*.wav）
  https://opengameart.org/content/rpg-sound-pack （inventory の chainmail・armor-light・metal-small）
  https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library （boots-leather-*.wav）
"""
from sfx_lib import SR, np, put, rs, save


def foot(n): return f'metal_steps_{n:02d}.wav'
def boot(n): return f'boots-leather-step-{n:02d}.wav'


CHAIN = ('chainmail1.wav', 'chainmail2.wav', 'armor-light.wav')
SMALL = ('metal-small1.wav', 'metal-small2.wav', 'metal-small3.wav')

for i, (f, b, c, s) in enumerate(((1, 1, 0, 0), (12, 2, 1, 1), (16, 3, 2, 2), (22, 1, 0, 1), (4, 2, 1, 0), (13, 3, 2, 1))):
    x = np.zeros(int(.42 * SR))                                      # 走る：右足と左足で、高さを少し変える
    r = (.86, .80)[i % 2] + rs.uniform(-.02, .02)
    put(x, foot(f), .0, .80, r)
    put(x, boot(b), .0, .55, 1.0, length=.16, hi=1200)
    put(x, CHAIN[c], .045, .85, r + .12, (.05, .0, .03)[c], .26)
    put(x, SMALL[s], .085, .16, r + .05, length=.18, hi=7000)
    save(f'step_armor{i + 1}', x, .058, .14)

for i, (f, b, c) in enumerate(((25, 1, 1), (24, 2, 0), (11, 3, 1), (18, 1, 2))):
    x = np.zeros(int(.36 * SR))                                      # ダッシュ：足は重く、鎧はすぐ鳴る
    r = (.76, .70)[i % 2]
    put(x, foot(f), .0, .95, r)
    put(x, boot(b), .0, .80, .9, length=.16, hi=1200)
    put(x, CHAIN[c], .025, .95, r + .18, (.05, .0, .03)[c], .22)
    put(x, SMALL[i % 3], .06, .18, r + .1, length=.14, hi=7000)
    save(f'step_dash{i + 1}', x, .078, .12)

for i in range(2):
    x = np.zeros(int(.75 * SR))                                      # 着地：両足がつづけて着いて、鎧ぜんぶが落ちる
    put(x, foot((9, 10)[i]), .0, 1.0, .62)
    put(x, foot((23, 7)[i]), .035, .7, .70)
    put(x, f'boots-leather-jump-{(1, 3)[i]:02d}.wav', .0, 1.0, .85, length=.3, hi=1200)
    put(x, 'chainmail2.wav', .03, 1.0, .78)
    put(x, 'armor-light.wav', .07, .7, .85)
    put(x, SMALL[i], .13, .2, .8, hi=7000)
    save(f'land_armor{i + 1}', x, .13, .25)

for i, c in enumerate(CHAIN):
    x = np.zeros(int(.5 * SR))                                       # 足音なし：鎧がこすれる
    put(x, c, .0, .9, .92)
    put(x, CHAIN[(i + 1) % 3], .12, .45, 1.0, length=.3)
    save(f'armor_move{i + 1}', x, .05, .2)
