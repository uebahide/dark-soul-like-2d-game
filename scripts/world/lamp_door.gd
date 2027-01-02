class_name LampDoor
extends StaticBody2D
## 三つの照明を灯すと開く 岩の扉（第2ステージの洞窟）。【ステージ担当】扉の小さな くぼみの火が、灯した照明の数だけ燃える。
## 一度開くと、ずっと開いたまま。位置は 扉の下のまん中（床の上）。

@export var door_id := ""
@export var lamps: Array[String] = []    ## 灯す照明（fire_stand.gd の stand_id）

const HIGH := 80.0
const SPOTS := [-13.0, 0.0, 13.0]        ## くぼみの横の場所
const SPOT_Y := -58.0

var is_open := false
var _shown := 0
var _pic := Sprite2D.new()
var _fires: Array[Node2D] = []


func _ready() -> void:
	add_to_group("lamp_doors")
	add_to_group("dark_glow")
	collision_layer = 1
	collision_mask = 0
	z_index = -2
	_pic.texture = Art.tex("props/lamp_door")
	_pic.position = Vector2(0, -42.5)          # 絵 110x186（2倍の細かさ）、下の余白 8
	add_child(_pic)
	for x: float in SPOTS:
		var f := Sprite2D.new()
		f.texture = FireStand.WALL
		f.hframes = 9
		f.scale = Vector2.ONE * 0.42
		f.position = Vector2(x, SPOT_Y)
		f.visible = false
		_pic.add_child(f)
		f.position -= _pic.position
		_fires.append(f)
	if Game.collected.has(door_id):
		is_open = true
		_shown = 3
		_pic.position.y -= HIGH - 8.0
		_shape_off()
	else:
		_shown = count()
		_show()


func count() -> int:
	var n := 0
	for s: FireStand in get_tree().get_nodes_in_group("fire_stands"):
		if s.stand_id in lamps and s.lit:
			n += 1
	return n


func glow() -> Vector4:
	return Vector4(global_position.x, global_position.y + SPOT_Y, 30.0 + 12.0 * _shown, 0.75) if _shown > 0 and not is_open else Vector4.ZERO


func _shape_off() -> void:
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)


func _show() -> void:
	for i in 3:
		_fires[i].visible = i < _shown


func _physics_process(_delta: float) -> void:
	for f: Sprite2D in _fires:
		f.frame = 1 + int(Time.get_ticks_msec() * 0.011 + f.position.x) % 8
	if is_open:
		return
	var n := count()
	if n > _shown:
		_shown = n
		_show()
		Game.sfx("sub_torch_hit", -4.0)
	if n >= lamps.size():
		_open()


func _open() -> void:
	is_open = true
	Game.collected.append(door_id)
	Game.save_game()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(4.0)
		p.pop_text("岩の扉が 開いた", Color(1.0, 0.8, 0.5))
	Game.sfx("roll", 0.0)
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(_pic, "position:y", _pic.position.y - HIGH + 8.0, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_shape_off)
	tw.tween_callback(func() -> void: Game.sfx("land", -2.0))
