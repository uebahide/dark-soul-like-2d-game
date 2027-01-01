"""主人公の足音（鎧のシャンシャン）を、録音から作る【音楽担当のファイル】
使い方：python3 tools/art/armor_steps.py 録音のフォルダ
  step_armor1〜6.wav：走る1歩（鎧がゆれる「シャン」。足の音はごく小さく）
  step_dash1〜4.wav ：ダッシュの1歩（少し強く、短く）
  land_armor1〜2.wav：高い所からの着地（鎧ぜんぶが鳴る）
  armor_move1〜3.wav：足音なしの、鎧がこすれる音（よじ登る・転がる など）
音量は 0dB で鳴らしてちょうどよいように、ファイルの側で決めてある
録音はどれも CC0（くわしくは assets/audio/CREDITS.txt）。下からダウンロードして開き、wav を全部1つのフォルダに入れる：
  https://opengameart.org/content/metal-footsteps-on-concrete （metal_steps_*.wav）
  https://opengameart.org/content/rpg-sound-pack （inventory の chainmail・armor-light・metal-small）
  https://opengameart.org/content/80-cc0-rpg-sfx （chain_01・chain_02）
"""
from sfx_lib import SR, np, put, rs, save


def foot(n): return f'metal_steps_{n:02d}.wav'


CHAIN = ('chainmail1.wav', 'chainmail2.wav', 'armor-light.wav')
JINGLE = ('chain_01.ogg', 'chain_02.ogg')
SMALL = ('metal-small1.wav', 'metal-small2.wav', 'metal-small3.wav')

# ユーザー「もっと軽い音で。今のはめちゃくちゃ重い音に聞こえる」（2027-01-01）→ 革ぐつの低い「ドッ」をやめ、つづけて「シャンシャンシャン、という感じで」→ 細い鎖が鳴る音を主役に、足の「カ」はほとんど消した
for i, (f, c, s) in enumerate(((2, 0, 0), (13, 2, 1), (17, 1, 2), (8, 0, 1), (19, 2, 0), (14, 1, 1))):
    x = np.zeros(int(.34 * SR))                                      # 走る：右足と左足で、高さを少し変える
    r = (1.16, 1.08)[i % 2] + rs.uniform(-.03, .03)
    put(x, foot(f), .0, .16, r, lo=400, hi=6000)
    put(x, CHAIN[c], .0, .50, r + .22, (.05, .03, .0)[c], .18, lo=700)
    put(x, JINGLE[i % 2], .004, .80, (.66, .60, .70)[i % 3], (.10, .05)[i % 2], .22, lo=900, hi=9500)   # 「シャン」の主役
    put(x, SMALL[s], .05, .26, r, length=.16, hi=8000)
    save(f'step_armor{i + 1}', x, .038, .12)

for i, (f, c) in enumerate(((21, 0), (6, 2), (3, 1), (7, 2))):
    x = np.zeros(int(.30 * SR))                                      # ダッシュ：少しだけ強く、短く
    r = (1.06, .99)[i % 2]
    put(x, foot(f), .0, .22, r, lo=350, hi=6000)
    put(x, CHAIN[c], .0, .55, r + .26, (.05, .03, .0)[c], .15, lo=650)
    put(x, JINGLE[i % 2], .0, .85, (.64, .70)[i // 2], (.10, .05)[i % 2], .18, lo=900, hi=9500)
    put(x, SMALL[i % 3], .04, .26, r + .1, length=.13, hi=8000)
    save(f'step_dash{i + 1}', x, .050, .10)

for i in range(2):
    x = np.zeros(int(.55 * SR))                                      # 着地：両足がつづけて着いて、鎧ぜんぶがゆれる
    put(x, foot((9, 10)[i]), .0, .40, .95, lo=250)
    put(x, foot((23, 7)[i]), .035, .25, 1.05, lo=300)
    put(x, 'chainmail2.wav', .02, .9, 1.02, lo=260)
    put(x, 'armor-light.wav', .06, .7, 1.05, lo=260)
    put(x, JINGLE[i], .02, .8, .62, .05, .4, lo=800)
    put(x, SMALL[i], .11, .25, 1.0, hi=8000)
    save(f'land_armor{i + 1}', x, .085, .2)

for i, c in enumerate(CHAIN):
    x = np.zeros(int(.5 * SR))                                       # 足音なし：鎧がこすれる
    put(x, c, .0, .9, 1.10, lo=350)
    put(x, CHAIN[(i + 1) % 3], .11, .45, 1.18, length=.3, lo=350)
    save(f'armor_move{i + 1}', x, .035, .2)
