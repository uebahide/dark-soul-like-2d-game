extends AnimatableBody2D
## 水にうかぶ いかだ。水の高さに ついて動く。位置は 上の面の まん中。

@export var width := 144.0

var _t := 0.0
var _art := Sprite2D.new()


func _ready() -> void:
	add_to_group("raft")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(width, 8)
	s.position.y = 4
	s.one_way_collision = true
	add_child(s)
	_art.texture = Art.tex("props/raft")
	_art.position.y = 9
	add_child(_art)


func _physics_process(delta: float) -> void:
	_t += delta
	var w := get_tree().get_first_node_in_group("water_level") as WaterLevel
	if w != null:
		global_position.y = w.global_position.y + w.level - 5.0
		_art.rotation = sin(_t * 1.3) * 0.012
