"""盾を構えた音 guard_up.wav【音楽担当のファイル】
使い方：python3 tools/art/guard_sound.py 録音のフォルダ（real_magic.py と同じ録音）
ユーザー「防御した時に盾を構えた音を入れて欲しい」（2027-01-02）
うでが動く布の音 → 皮のベルトがしまる音 → 盾と鎧が止まる「ガチャッ」。敵の攻撃を受けた時の音（clang）より小さく、響かせない
"""
from sfx_lib import SR, np, save
from real_magic import lay

x = np.zeros(int(.30 * SR))
lay(x, 'cloth-heavy.wav', .0, .32, 1.1, lo=150, hi=4000, length=.14, a=.01, z=.06)
lay(x, 'quiver-leather-squeeze-02.wav', .0, .28, 1.1, start=.14, length=.12, lo=150, hi=5000, a=.01, z=.06)
lay(x, 'mw_metal_sheet_01.ogg', .055, .62, .85, lo=180, hi=6500, length=.16, z=.10)      # 盾の板
lay(x, 'mw_metal_sheet_05.ogg', .055, .50, .90, lo=150, hi=3000, length=.12, z=.08)      # 重み
lay(x, 'armor-light.wav', .065, .40, 1.0, start=.055, length=.20, lo=380, hi=9000, z=.12)  # 鎧のゆれ
lay(x, 'belt-buckle-02.wav', .10, .16, .9, lo=900, hi=9000, length=.05, z=.03)           # 金具
save('guard_up', x, .13, .12)
