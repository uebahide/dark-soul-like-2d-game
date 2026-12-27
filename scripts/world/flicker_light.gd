extends PointLight2D
## たいまつの光を、ゆらゆらさせる。

@export var base_energy := 1.0
@export var flicker := 0.12

var _seed := 0.0


func _ready() -> void:
	_seed = randf() * 10.0


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _seed
	energy = base_energy + sin(t * 9.0) * flicker * 0.5 + sin(t * 23.0) * flicker * 0.5
