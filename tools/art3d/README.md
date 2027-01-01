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
# 1) 全部の動きを写す（4つに分けて同時に。256コマで約1分）
for k in 0 1 2 3; do python anims.py render $k 4 & done; wait
# 2) 1枚の絵にまとめる → hero/player.png と hero/meta.json
python anims.py pack
# 3) ゲームに入れる
cp hero/player.png ../../assets/sprites/player.png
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
- `moves.py` の `front()`：走る・立つ時の剣の持ち方（1＝正面にかまえる、2＝立てる、3＝突きのかまえ）
- `moves.py` の `MovePlan`：走り方（A 力強い走り、B 盾をかまえた突進）
- `knight.py`：騎士の形・色・マントの布・カメラと光
- `hero/meta.json` の "points"：コマごとの手と剣の位置。絵を作り直したら、次の表に写します
  - scripts/player/subs.gd の HAND_AIM・HAND_THROW（左手。aim と throw）
  - scripts/ui/get_show.gd の HAND（get の最後のコマの左手）
  - scripts/player/spells.gd の FLAME_BLADE（heavy・heavy_g の [手の x, 手の y, 刃の角度]）

## 決まり
- 2倍の絵で 1m ＝ 44.9 ドット。1コマ 256×192（ゲームでは 128×96）、足もとは上から 176
- カメラは真横から24度まわして、7度上から
- ゲームのシェーダー（player_look.gdshader）は色を「色×色」で暗く出すので、pack で先に平方根をとって明るくしてあります
- 装備の重ね絵（assets/sprites/hero/）は前の手描きの主人公用です。立体の主人公用ができるまで、ゲームは重ねません
