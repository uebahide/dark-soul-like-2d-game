# 主人公の絵を「立体の人形」から作る道具

主人公（assets/sprites/player.png）は、Blender で作った立体の騎士を動かして写した絵です。
ゲームは 2D のままで、写した絵をコマとして使います。

## 用意
1. Python 3.13 で venv を作り、`pip install bpy pillow numpy`（bpy ＝ Blender が Python の部品として入る）
2. 動きのデータを `tools/art3d/mo/` に置く（大きいので git には入れていない）
   - `ual1.glb`・`ual2.glb`：Quaternius「Universal Animation Library」1・2（CC0。だれでも自由に使える）
   - `cmu/16_45.bvh` など：カーネギーメロン大学の動きの記録（mocap.cs.cmu.edu。製品に使える。データそのものは配らない）
   - 別の場所に置くときは、環境変数 `MOCAP_DIR` で場所を教える

## 作り直す手順
```
cd tools/art3d
# 1) 全部の動きを写す（4つに分けて同時に。右向き・左向きそれぞれ 約1分半）
for k in 0 1 2 3; do python anims.py render $k 4 & done; wait
for k in 0 1 2 3; do SIDE=L python anims.py render $k 4 & done; wait      # 左向き用（hero/L/ にできる）
# 2) 絵にまとめる → hero/player.png（右向き）・hero/player_l.png（左向き用）と hero/meta.json
python anims.py pack
# 3) ゲームに入れる
cp hero/player.png ../../assets/sprites/player.png
cp hero/player_l.png ../../assets/sprites/player_l.png
#    hero/meta.json の "meta" を tools/sprite_meta.json の "player" に写す
godot --headless --path ../.. --import
godot --headless --path ../.. -s tools/hero_frames.gd      # resources/player_frames.tres を作り直す
```
一部の動きだけ写し直すときは `python anims.py render 0 1 jump,fall` のように名前を書きます。
`python anims.py view out.png idle,run` で、コマを横にならべた確かめ用の絵ができます。

## どこを直すと何が変わるか
- `anims.py` の `ANIMS`：動きの表（名前・コマ数・速さ・くり返すか・もとの動きと時間の対応）。
  攻撃は、ゲームの当たりが出る時間（scripts/player/player.gd の ATTACKS の hit_from〜hit_to）に剣がふりぬかれるよう、時間を合わせてあります
- 名前の後ろに `_g` が付く動きは大剣用（武器の kind が "greatsword" のとき player.gd が使う）
- 名前の後ろに `_r` が付く動きは「戻り」：攻撃の最後の姿から立ち姿へ なめらかに戻る（`recover()`。ふり終わった後、動かなければ player.gd が出す）
- `turn`：ふり向き（`turn()`）。右のカメラで、体を回す姿を写す。右向きの絵には「左 → 右」（turn_b）、左向きの絵には「右 → 左」を入れる
- 左向き用の絵（`SIDE=L`）：カメラと光を 体の左前へ回して写し、左右を うら返して入れる。ゲームは左を向くと この絵を うら返して出すので、
  左を向いても剣は右手・盾は左手のまま（scripts/player/player.gd の `_use_sheet`、scripts/core/game.gd の `hero_texture(…, left)`）
- `moves.py` の `front()`：走る・立つ時の剣の持ち方（1＝正面にかまえる、2＝立てる、3＝突きのかまえ）
- `moves.py` の `MovePlan`：走り方（A 力強い走り、B 盾をかまえた突進）
- `knight.py`：騎士の形・色・マントの布・カメラと光
- `hero/meta.json` の "points"：コマごとの手と剣の位置。絵を作り直したら、次の表に写します
  - scripts/player/subs.gd の HAND_AIM・HAND_THROW（左手。aim と throw）
  - scripts/ui/get_show.gd の HAND（get の最後のコマの左手）
  - scripts/player/spells.gd の FLAME_BLADE（heavy・heavy_g の [手の x, 手の y, 刃の角度]）
  - 左向き用の絵での位置は "points_l"：spells.gd の FLAME_BLADE_L、subs.gd の HAND_THROW_L

## 決まり
- 2倍の絵で 1m ＝ 44.9 ドット。1コマ 256×192（ゲームでは 128×96）、足もとは上から 176
- カメラは真横から24度まわして、7度上から
- ゲームのシェーダー（player_look.gdshader）は色を「色×色」で暗く出すので、pack で先に平方根をとって明るくしてあります
- 前の手描きの主人公用の重ね絵（assets/sprites/hero/）は もう使いません（書き出しにも入れていません）

## 装備の見た目（重ね絵）
装備ごとに主人公を全部写すと多すぎるので、「体」と「着ける物」を別々に写して、ゲームが重ねます。
- 形は `knight.py` の `FORMS`（名前は scripts/core/items.gd の装備の "form" と同じ。slot＝どの枠か）。`wear("iron_helm", …)` で着せる
- 写す（1つの形で 右 約2分・左 約2分）：
```bash
SIDE=R python anims.py layer 0 1 base          # 体だけ（剣・盾なし）。これは必ず要る
SIDE=R python anims.py layer 0 1 def_weapon    # 何も装備していない時の剣（def_shield も）
SIDE=R python anims.py layer 0 1 iron_helm     # 形ごと。SIDE=L でも同じように写す
python anims.py pack_layers                    # まとめる → hero/lay/r・l/*.hpng、hero/lay/layers.json、hero/player.png・player_l.png
cp hero/lay/r/*.hpng ../../assets/sprites/hero3d/r/ ; cp hero/lay/l/*.hpng ../../assets/sprites/hero3d/l/
cp hero/lay/layers.json ../../assets/sprites/hero3d/layers.json
```
- よろい・くつ・かぶと：体だけの絵との「ちがう所だけ」の絵になる（色分けの絵で、その装備の所だけに しぼる）
- 剣・盾：それだけを写して、「体の後ろに置く絵（名前_b）」と「体の前に重ねる絵」に分ける。剣のふりの光も前の絵に入る
- マント：写さない。体の絵のマントの所だけ色を変える（`anims.py` の `CAPES`）
- `.hpng` は中身が PNG の絵（コマごとの四角だけを つめてある）。Godot に取りこませず、ゲームが じかに読む（export_presets.cfg の include_filter）
- 重ねる所：scripts/core/game.gd の `hero_texture`（体 → ちがう所 → 後ろの絵 → 前の絵。約0.1〜0.2秒、4つまで おぼえる）
- 形の無い装備（まだ作っていない物）は、何も着けていない時の見た目で出ます。足すときは `FORMS` に形を書いて、上の手順で写す
- 確かめ：`godot --headless … res://tools/test.tscn -- hero_layers`（組み合わせをならべた絵が /tmp/shots/hero_layers_r.png・_l.png に出る）

## 開発室（dev3.py）
開発室（dev_room）も、第2ステージの城と同じ石づくり（castle3.py の石・床・光）で写しています。1枚＝32列、0〜13 の14枚。
部屋を足した・動かした時は、FLAT=1 で開発室を作る → `test dump3d dev_room` → dev3.py の表（窓・柱・旗など）を直す → `python dev3.py <番号>` → --import → 開発室を作る。

## 松明（盾のかわりに左手に持つ絵）
- `hand_torch`（knight.py の FORMS）＝盾の枠の形。松明をふる動きは anims.py の TORCH（torch・torch_r の16コマ）。絵の本体（4096×4032）は いっぱいなので、ふだんの絵には入れず、ゲームが松明を持った絵を作る時だけ「防御」のコマの場所に入れる（game.gd の _hero_at）
- 写す：`torch_run.sh`（hand_torch の全部の動き＋ほかの形の torch・torch_r。約8分）→ `python anims.py pack_layers R`・`L`（2つ同時で約5分）→ `SIDE=R python anims.py torch_points torch.json`・`SIDE=L …`（炎の場所。assets/sprites/hero3d/torch.json）
- **装備の形を足した時は、その形の torch・torch_r も写す**（`anims.py layer 0 1 <形>` なら いっしょに写る）。テスト torch_look
