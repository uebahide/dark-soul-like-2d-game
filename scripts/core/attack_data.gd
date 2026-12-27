class_name AttackData
extends Resource
## 攻撃1つ分のデータ。敵やボスのインスペクターで数字を変えられる。

## 再生するアニメーションの名前
@export var anim := "attack"
## 与えるダメージ
@export var damage := 15.0
## この距離より近いときに使う（ピクセル）
@export var use_range := 40.0
## この距離より遠いときだけ使う（0なら制限なし）
@export var min_range := 0.0
## 攻撃全体の長さ（秒）
@export var total := 0.8
## 当たり判定が出はじめる時間（秒）。ここまでが「予備動作」
@export var hit_from := 0.35
## 当たり判定が消える時間（秒）
@export var hit_to := 0.5
## 当たり判定の中心（キャラの足元から。右向きのとき）
@export var hit_offset := Vector2(22, -16)
## 当たり判定の大きさ
@export var hit_size := Vector2(34, 30)
## 攻撃中に前へ踏み込む速さ
@export var lunge := 0.0
## 当たった相手を押し飛ばす強さ
@export var knockback := 140.0
## 盾で防げない攻撃なら true
@export var unblockable := false
## 飛び道具を撃つ攻撃なら true（hit_from の時間に撃つ）
@export var ranged := false
## 効果音の名前（assets/audio のファイル名）
@export var sfx := "swing"
