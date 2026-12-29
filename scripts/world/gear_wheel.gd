extends Node2D
## まわる歯車。ふちに付いた足場に乗って、上へ運んでもらう。

@export var radius := 62.0       ## 足場がまわる円の半径（ドット）
@export var period := 11.0       ## 1周の秒数。マイナスなら反対まわり

var _t := 0.0
var _steps: Array[Node] = []

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	for c in get_children():
		if c is AnimatableBody2D:
			_steps.append(c)
	_place()


func _physics_process(delta: float) -> void:
	_t += delta
	_place()


func _place() -> void:
	var a := _t / period * TAU
	sprite.rotation = a
	for i in _steps.size():
		var b := a + TAU * i / _steps.size()
		(_steps[i] as Node2D).position = Vector2(cos(b), sin(b)) * radius + Vector2(0, -4)
