"""主人公の足音（鎧のシャンシャン）を、録音から作る【音楽担当のファイル】
使い方：python3 tools/art/armor_steps.py 録音のフォルダ
  step_armor1〜6.wav：走る1歩（本物の鎧が軽くゆれる「シャッ」。足の音はごく小さく）
  step_dash1〜4.wav ：ダッシュの1歩（少し強く、短く）
  land_armor1〜2.wav：高い所からの着地（鎧ぜんぶが鳴る）
  armor_move1〜3.wav：足音なしの、鎧がこすれる音（よじ登る・転がる など）
音量は 0dB で鳴らしてちょうどよいように、ファイルの側で決めてある
録音はどれも CC0（くわしくは assets/audio/CREDITS.txt）。下からダウンロードして開き、wav を全部1つのフォルダに入れる：
  https://opengameart.org/content/metal-footsteps-on-concrete （metal_steps_*.wav）
  https://opengameart.org/content/rpg-sound-pack （inventory の chainmail・armor-light・metal-small）
  https://opengameart.org/content/80-cc0-rpg-sfx （chain_01・chain_02）
  https://opengameart.org/content/footsteps-leather-cloth-armor （step_metal の4つを worn_1〜4.ogg に名前を変える）
"""
from sfx_lib import SR, np, put, rs, save


def foot(n): return f'metal_steps_{n:02d}.wav'


CHAIN = ('chainmail1.wav', 'chainmail2.wav', 'armor-light.wav')
JINGLE = ('chain_01.ogg', 'chain_02.ogg')
SMALL = ('metal-small1.wav', 'metal-small2.wav', 'metal-small3.wav')

WORN = ('worn_1.ogg', 'worn_2.ogg', 'worn_3.ogg', 'worn_4.ogg')     # 鎧を着た人が、ほんとうに歩いた録音

PRE = (.02, .01, .055)                                               # 出だしの弱い所（足が着くコマに、いちばん強い所を合わせる）
LOW = (380, 560, 380)                                                # これより低い音は切る（重く聞こえないように）

# ユーザー（2027-01-01）：「もっと軽い音で。今のはめちゃくちゃ重い音に聞こえる」→「シャンシャンシャン、という感じで」→「もうちょっとリアルな鎧の音にして、でも軽いやつで」→「ちょっとじゃらじゃらすぎるから、もう少しじゃらじゃらを減らせる？ちょっとだけ」（2つめのゆれと鎖を半分にし、ゆれを短くした）
# 鎧の録音を、もとの高さのまま・消えぎわまで切らずに主役にする。1歩は「足が着く → 鎧がゆれる → おさまる」。鎖は、かくし味だけ
for i, (w, f, c, c2, r) in enumerate(((1, 2, 2, 0, 1.00), (2, 13, 0, 2, 1.07), (0, 17, 1, 2, 1.10), (1, 8, 2, 1, 1.08), (2, 19, 0, 1, .99), (3, 14, 2, 0, 1.13))):
    x = np.zeros(int(.44 * SR))                                      # 走る
    put(x, WORN[w], .0, .48, r, lo=260)
    put(x, foot(f), .0, .12, 1.05, lo=300, hi=6000)
    put(x, CHAIN[c], .004, .78, r, PRE[c], .27, lo=LOW[c], hi=9000)
    put(x, CHAIN[c2], .085 + rs.uniform(-.012, .012), .16, r + .05, length=.20, lo=500, hi=9000)
    put(x, JINGLE[i % 2], .03, .05, .85, hi=12000)
    save(f'step_armor{i + 1}', x, .040, .14)

for i, (w, f, c, c2, r) in enumerate(((2, 21, 2, 1, 1.05), (1, 6, 0, 2, 1.12), (3, 3, 2, 0, 1.14), (2, 7, 1, 2, 1.16))):
    x = np.zeros(int(.36 * SR))                                      # ダッシュ：少しだけ強く、短く
    put(x, WORN[w], .0, .58, r, lo=240)
    put(x, foot(f), .0, .18, 1.0, lo=280, hi=6500)
    put(x, CHAIN[c], .0, .82, r, PRE[c], .22, lo=LOW[c], hi=9000)
    put(x, CHAIN[c2], .06, .16, r + .08, length=.16, lo=500, hi=9000)
    put(x, JINGLE[i % 2], .02, .05, .9, hi=12000)
    save(f'step_dash{i + 1}', x, .050, .14)

for i in range(2):
    x = np.zeros(int(.70 * SR))                                      # 着地：両足がつづけて着いて、鎧ぜんぶがゆれて、おさまる
    put(x, WORN[1 + i], .0, .55, .95, lo=200)
    put(x, foot((9, 10)[i]), .0, .28, .95, lo=250)
    put(x, WORN[2 - i], .045, .35, 1.02, lo=240)
    put(x, CHAIN[(2, 0)[i]], .01, .90, .98, (.055, .02)[i], lo=300, hi=12000)
    put(x, CHAIN[(0, 2)[i]], .07, .42, 1.04, lo=340, hi=12000)
    put(x, 'chainmail2.wav', .15, .20, 1.1, lo=420, hi=12000)
    put(x, JINGLE[i], .05, .06, .8, hi=12000)
    save(f'land_armor{i + 1}', x, .085, .25)

for i, c in enumerate(CHAIN):
    x = np.zeros(int(.5 * SR))                                       # 足音なし：鎧がこすれる
    put(x, c, .0, .9, 1.03, lo=320, hi=12000)
    put(x, CHAIN[(i + 1) % 3], .11, .45, 1.08, lo=350, hi=12000)
    save(f'armor_move{i + 1}', x, .035, .2)
