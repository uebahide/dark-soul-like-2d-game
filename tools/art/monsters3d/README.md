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
