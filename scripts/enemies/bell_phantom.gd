class_name BellPhantom
extends Node2D
## 鐘の司教の まぼろし。青白く すけていて、影がない。近づくと消える。鐘を鳴らすのは本物と同じ

var ring_at := 1.4
var damage := 11.0
var facing := 1
var frames: SpriteFrames
var offset := Vector2.ZERO
var _t := 0.0
var _gone := -1.0
var _rang := false
var dens := 1.0             # 絵の細かさ（enemy.gd の dens）
var _look := AnimatedSprite2D.new()


func _ready() -> void:
	z_index = 1
	add_to_group("bell_phantoms")
	_look.sprite_frames = frames
	_look.position = Vector2(offset.x * facing, offset.y)
	_look.scale = Vector2(facing, 1.0) / dens
	add_child(_look)
	_look.play("cast_2")


func _physics_process(delta: float) -> void:
	_t += delta
	if _gone >= 0.0:
		_gone += delta
	else:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and absf(p.global_position.x - global_position.x) < 30.0 and _t > 0.3:
			vanish()
		if _t < ring_at and _look.frame >= 5:
			_look.frame = 2
		if _t >= ring_at and not _rang:
			_rang = true
			SoundRing.make(get_parent(), global_position + Vector2(facing * 17.0, -60.0), damage, 190.0)
		if _t >= ring_at + 0.5:
			vanish()
	_look.modulate = Color(0.6, 0.85, 1.25, 0.62 * minf(_t / 0.3, 1.0) * clampf(1.0 - _gone / 0.3, 0.0, 1.0))
	if _gone > 0.3:
		queue_free()


func vanish() -> void:
	if _gone < 0.0:
		_gone = 0.0
