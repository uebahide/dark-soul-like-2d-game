# 絵と音を作るスクリプト（Python）

ゲームの絵と音は、ここのスクリプトで作りました。ふだんは使いません。
絵は `assets/` の画像を直接描きかえても大丈夫です。

- `rig.py` `chars.py`：キャラクターとボスの絵（`assets/sprites/`）
- `env.py` `themes.py`：タイルと遠景（`assets/tiles/` `assets/background/`）
- `props2.py`：飾りと仕掛けの絵（`assets/props/`）
- `audio.py` `audio2.py`：効果音と音楽（`assets/audio/`）

動かすには Python と Pillow・numpy・ffmpeg が必要です。
スクリプトの中の `~/dark-castle-game` と `~/work` は、自分のフォルダの場所に直してください。
`chars.py` を動かしたあとは、できた `meta.json` を `tools/sprite_meta.json` に上書きします。
