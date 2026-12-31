class_name RisingLava
extends Area2D
## せり上がる溶岩。たて穴に入ると 下から溶岩が上がってくる。上まで登りきると止まって、二度と上がらない。
## 位置は 穴の左下のかど（はじめの表面）。rise＝いちばん上まで上がる高さ。

@export var width := 200.0
@export var rise := 1000.0
@export var depth := 40.0          ## はじめの深さ
@export var damage := 26.0
@export var done_id := ""
@export var door := Vector2.ZERO   ## 入口をふさぐ鉄のとびらの足もと（溶岩が上がっている間だけ とじる）

var state := 0          # 0＝しずか、1＝上がっている、2＝終わった
var level := 0.0        # いまの高さ
var _rect: ColorRect
var _shape := CollisionShape2D.new()
var _light := Hot.glow(1.2, 3.4)
var _rumble := 0.0
var _door := StaticBody2D.new()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = 4
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_rect = Hot.molten(Vector2(width, rise + depth), false)
	add_child(_rect)
	_light.position.x = width / 2.0
	add_child(_light)
	_door.collision_layer = 0
	_door.collision_mask = 0
	_door.position = door + Vector2(0, -24)
	_door.z_index = -2
	var ds := CollisionShape2D.new()
	ds.shape = RectangleShape2D.new()
	ds.shape.size = Vector2(16, 48)
	_door.add_child(ds)
	var dp := Sprite2D.new()
	dp.texture = Art.tex("props/gate")
	_door.add_child(dp)
	_door.visible = false
	add_child(_door)
	if Game.collected.has(done_id):
		state = 2
	_place()


func _place() -> void:
	_rect.position.y = -level
	_rect.size.y = level + depth
	(_rect.material as ShaderMaterial).set_shader_parameter("size", Vector2(width, level + depth))
	_shape.shape.size = Vector2(width, level + depth - 3.0)
	_shape.position = Vector2(width / 2.0, (depth - level + 3.0) / 2.0)
	_light.position.y = -level - 12.0


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var at := p.global_position - global_position
	var inside := at.x > 0.0 and at.x < width and at.y < depth and at.y > -rise - 60.0
	match state:
		0:
			if inside and at.x > 40.0 and p.state != Player.State.DEAD:
				state = 1
				_shut(true)
				Game.sfx("roar", -10.0, 0.0)
				p.shake(6.0)
				Game.banner.emit("溶岩が せまってくる！", "上へ にげろ", Color(1.0, 0.62, 0.3))
		1:
			var gap := -at.y - level              # 主人公と溶岩の はなれ具合
			level = minf(level + clampf(remap(gap, 60.0, 260.0, 26.0, 84.0), 26.0, 84.0) * delta, rise)
			_rumble -= delta
			if _rumble <= 0.0:
				_rumble = 1.6
				p.shake(1.8)
				Game.sfx("slam", -20.0, 0.2)
			if -at.y > rise + 6.0 and not inside or (-at.y > rise + 6.0 and p.is_on_floor()):
				state = 2
				_shut(false)
				if done_id != "" and not Game.collected.has(done_id):
					Game.collected.append(done_id)
					Game.save_game()
				Game.banner.emit("溶岩から にげきった", "", Color(1.0, 0.86, 0.6))
			elif not inside and at.y > -80.0:     # 下の入口から もどった
				state = 0
				_shut(false)
		2:
			level = move_toward(level, 0.0, 60.0 * delta)
	if state == 0:
		level = move_toward(level, 0.0, 120.0 * delta)
	_place()
	for b in get_overlapping_bodies():
		if b is Player and b.take_hit(damage, b.global_position.x - b.facing, 60.0, true):
			b.velocity.y = -340.0


func _shut(on: bool) -> void:
	if door == Vector2.ZERO:
		return
	_door.visible = on
	_door.set_deferred("collision_layer", 1 if on else 0)
	Game.sfx("clang", -6.0)
