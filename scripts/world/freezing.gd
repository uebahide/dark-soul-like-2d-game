extends Area2D
## こおるほど冷たい水。つかっている間、少しずつ HP がへる。位置は 左上。深い水（pool "deep_water"）に重ねて置く。

@export var size := Vector2(100, 60)
@export var damage := 7.0

var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = size
	s.position = size / 2.0
	add_child(s)


func _physics_process(delta: float) -> void:
	for b in get_overlapping_bodies():
		if b is Player:
			_t += delta
			if _t > 0.9:
				_t = 0.0
				b.take_hit(damage, b.global_position.x, 0.0, true)
			return
	_t = 0.4
