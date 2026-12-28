extends AnimatableBody2D
## 動く足場。最初の位置から move ぶんだけ動いて、もどってくる。

@export var move := Vector2(64, 0)   ## 動く幅（ピクセル）。縦に動かすなら (0, -64) など
@export var period := 4.0            ## 行って帰ってくるまでの秒数
@export var phase := 0.0             ## 動きはじめをずらす（0〜1）

var _start := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	_start = position
	_t = phase * period


func _physics_process(delta: float) -> void:
	_t += delta
	var k := 0.5 - cos(_t / period * TAU) * 0.5
	position = _start + move * k
