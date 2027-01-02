# 敵の絵を「立体の人形」から作る道具

第1ステージ（森）の敵とボスの絵は、Blender で作った立体の体を動かして写した絵です。ゲームは 2D のままで、写した絵をコマとして使います。
動きの名前・秒数・当たりは、前の絵（tools/art/monsters/）と同じです。変わるのは絵（assets/sprites）とコマの表（resources/*_frames.tres）だけなので、敵のシーンは作り直しません。

## 用意
Python 3.13 の venv に `pip install bpy pillow numpy scikit-image`。主人公の道具（tools/art3d/knight.py・moves.py・mocap.py）と、そこに書いてある動きのデータも使います。

## 作り直す手順
```
python tools/art/monsters3d/wolf.py look idle walk 4     # 見本だけ（4コマおき）→ /tmp/m3/look.png。環境変数 Z＝拡大、BIG＝細かく写す、COLS＝横の数
python tools/art/monsters3d/wolf.py                      # 全部写して assets/sprites/hungry_wolf.png と sprite_meta.json を書きかえる
godot --headless --path . --import
godot --headless --path . res://tools/builder.tscn -- assets   # resources/hungry_wolf_frames.tres を作り直す（ほかの敵の表が変わったら git で もどす）
```

## ファイル
- `m3.py`：道具（色、形を盛る Sdf、布、毛、骨に合わせて曲げる Skin、写す run、色の仕上げ finish、剣の光 swoosh）
- `skeleton.py` 骨の兵士／`fiend.py` 血ぬれの怨骨／`archer.py` 弓兵／`orc.py` オーク／`troll.py` トロール／`crawler.py` 這いずる屍（`flesh.py`＝肉のある人の体）
- `wolf.py` 狼／`gravewolf.py` 墓守の大狼（`beast.py`＝四つ足の体）／`gravearm.py` ボスが地面から出す うで／`crow.py` カラス／`spider.py` くも／`ghand.py` つかむ手

## 決まり
- カメラは主人公と同じ（横から24度、7度上から、2倍の絵で 1m＝44.9ドット）。色20段・1ドットの暗いふち
- ゲームの flash.gdshader は「色×色」で暗く出すので、finish() が先に平方根をとっています
- 剣の持ち方（ユーザーの決まり）：骨の敵は、剣を右の肩口に立てて持つ。ほかの敵も逆手に見えないようにする

## なめらかな動き（motion.py・2027-01-01）
- ふつうの敵＝「本物の動き」（人の記録 UAL を retarget で敵の体へ。四つ足・くも・手などは、時間を決めた曲線）、強い敵とボス＝「怪物の動き」（ねじってためて止まり、一気にはじける）。
- どの動きも、始まりと終わりが立ち姿（idle の0コマ目）。攻撃の絵は 攻撃の長さ＋約0.25秒（`enemy.gd` の `_hold_pose` が、戻りきるまで絵を変えない）。ほかの技の絵は、その技の秒数の中で立ち姿まで戻す。
- 道具：`tl(秒,fps,[(秒,ポーズ)…],lag,step,add)`＝1回の動き、`gloop(ポーズ,コマ数,fps,lag)`＝くり返し（輪のようにつながる）、`gline`＝その中身。数字が組（足の場所など）でも使える。lag＝部分ごとの遅れ（頭・しっぽ・指は後から）。
- `turn`＝ふり向き（`m3.turning`。6分の1秒）。ふり向いてすぐ攻撃する時は、先に体を回しきる（攻撃の時間は同じ）。
- 左向きの絵：`SIDE=L` で写すと `<名前>_l` になる（武器が右手のまま）。`enemy.gd` の `LEFT` に足す。左右が同じ体（狼・カラス・くも・手・這いずる屍・ボスの大狼）は要らない。
- トロールの墓石は `_g0`〜`_g2`（石だけの小さな絵）を体の上にかさねる（`troll.gd` の `_stones_on`）。4組を1組にしてメモリーを減らすため。
- 絵を入れかえたら `--import` → `godot -s tools/enemy_frames.gd -- 名前…`。絵を書いている途中に `--import` しないこと（.import が valid=false になり、絵が消える）。
- 見る：`test foe_film stage1_forest <シーン> 9`（頭なし＝記録、画面あり＝背景の写真）→ `film.py <シーン> 出す.gif`。
- コマごとに、`reset_()` で親（ROOT_）の回転と うら返しを もどしてから部品を置く。もどさないと、左向きの絵で武器の手が入れかわり、ふり向きの次のコマがずれる（2027-01-01 に直した）。
- 大きいボスは、`run(..., same=)` で ゆっくりな所を2コマに1枚にして、1枚 4096 におさめる。

## 墓蜘蛛の待ち場所（もう森にある木・枝・天井）
- **くも専用の木は生やさない**（ユーザーの決まり 2027-01-01）。scripts/enemies/spider_nest.gd が、くもを置いた場所の近く（横 90 ドットまで）で選ぶ：天井の下なら天井の巣、乗れる枝の木（BoughTree、高さ 120 以上の枝）なら枝の巣、絵に描きこまれた木なら幹、何もなければ上から糸。ステージには くもだけ置く
- 絵の木の場所は resources/trees.json。**地面の絵を作り直したら `python3 tools/art/monsters3d/trees.py stage1_forest [見る絵.png]` を回す**（できた絵から幹を見つける。1秒）。高い木では、地面から 116 ドットの所までおりて つかまる（画面からはみ出さないように。spider_nest.gd の TALL）。そのあと `test spider_stage` で、どのくもが何を使うか見る
- 巣の絵は `spider_nest.py` → assets/props/spider_web・spider_web_torn・spider_web_roof。BoughTree の形を変えたら spider_nest.gd の BOUGHS も直す
- はりつく姿は spider.py の `cl`（1＝背中をこちらへ、頭を下へ。0＝立ち姿）。動きは 巣＝cling・wake、幹＝grip・grip_wake、落ちる＝fall
- 森の敵との戦いは `test forest_fight <敵> <何番め> [撮る秒…]`（落ちないか・倒せるか・何発当たるか）
- 確かめ：`test spider_nest`（巣・幹・倒したあと）、`spider_film web`／`spider_film trunk`（動く絵のコマ。画面あり、1枚 約4秒。「0 39」「39 78」のように分けて同時にとれる）

## 待っている間の動き（enemy.gd の _roam）
- 敵のスクリプトの _ready で `roam`（歩く広さ）・`roam_speed`・`roam_rest`（止まる秒数）・`roam_acts`（しぐさの絵の名前。1回で終わり、立ち姿で始まり終わる）を入れる。0 なら立っているだけ。狼は sniff（地面をかぐ）と look（見回す）
- 気づき方（_sees_player・しのび足）は本体の担当。こちらは facing を絵と同じ向きにしておく
- 確かめ：`test roam`（森ぜんぶ、60秒）・`roam_film <種> <から> <まで>`（狼の動く絵）

## 赤眼の人喰い狼（第1ステージのボス、2027-01-02）
- `redwolf.py`：飢えた狼（wolf.py）と同じ体を、墓守の大狼と同じ大きさで写したもの。頭の毛・長い牙（fang・jfang）・赤い目を足してある
- 動きは `scripts/enemies/red_wolf.gd`。技は かみつき・突進・とびかかり の3つだけで、どれも あとに息を切らす（攻めどき）
- 墓守の大狼（gravewolf.py・grave_wolf.gd・boss_grave_wolf.tscn）は、別のステージで使うので消さない
- テスト：`red_wolf`（技とすき）・`red_wolf_stage`（森のボス部屋）・`red_wolf_save`（前のセーブ）・`boss_duel <シーン名> <種> <斬る回数>`（自動操作で くらべる）
