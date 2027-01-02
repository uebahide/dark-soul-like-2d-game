extends Node2D
## 下ろす木の橋。石の橋の くずれた所の上に くさりでつられていて、向こう岸の的（bow_switch.gd）を弓でうつと下りてくる。
## 置く場所（position）＝切れ目の まん中・橋の床の高さ。下りたことは Game.collected の link に残る。
## 上がっている間に落ちたら、少しだけ体力がへって 手前の岸に戻る。
## 絵：tools/art3d/more4.py の drop_span / hoist_frame

@export var link := ""
@export var gap := 160.0             ## 切れ目の幅（ドット）
const UP := 104.0                    ## つり上げている高さ
const TIME := 1.7                    ## 下りるのに かかる秒
const HURT := 12.0                   ## 落ちた時に へる体力（％）
const BEAM := 130.0                  ## 滑車の高さ
const CHAIN_X := 69.0                ## くさりの横の場所（まん中から）

var _span: AnimatableBody2D
var _shape: CollisionShape2D
var _grabs: Array[Area2D] = []
var _catch: Area2D
var _down := false
var _back := false
var _chain: Texture2D


func _ready() -> void:
	add_to_group("drop_bridges")
	_chain = load("res://assets/props/chain.tres")
	z_index = -4
	var f := Sprite2D.new()
	f.texture = load("res://assets/props/hoist_frame.tres")
	f.position = Vector2(0, 8 - f.texture.get_height() / 2.0)
	f.show_behind_parent = true
	add_child(f)
	_span = AnimatableBody2D.new()
	_span.collision_layer = 1
	_span.collision_mask = 0
	_span.sync_to_physics = false
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(gap - 2.0, 12)
	_shape.shape = r
	_shape.position = Vector2(0, 6)
	_span.add_child(_shape)
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/drop_span.tres")
	s.position = Vector2(0, 17 - s.texture.get_height() / 2.0)
	_span.add_child(s)
	add_child(_span)
	# 崖つかみで よじ登れないように
	for side in [-1, 1]:
		_grabs.append(_area(Vector2(side * gap / 2.0, 20), Vector2(40, 70), 0))
		_grabs[-1].add_to_group("no_ledge")
		_grabs[-1].collision_layer = 1 << 15
		_grabs[-1].monitoring = false
	_catch = _area(Vector2(0, 92), Vector2(gap + 60, 50), 2 | 4)
	_catch.body_entered.connect(_fell)
	_set_down(Game.collected.has(link))


func _area(at: Vector2, size: Vector2, mask: int) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = mask
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	a.add_child(c)
	a.position = at
	add_child(a)
	return a


func is_down() -> bool:
	return _down


func _set_down(on: bool) -> void:
	_down = on
	_span.position.y = 0.0 if on else -UP
	_shape.set_deferred("disabled", not on)
	if on:
		for g in _grabs:
			g.queue_free()
		_grabs.clear()
	queue_redraw()


## 的に矢が当たった（bow_switch.gd から）
func lower() -> void:
	if _down:
		return
	_down = true
	Game.collected.append(link)
	Game.save_game()
	Game.sfx("clang", -4.0, 0.2)
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_method(_move, 0.0, 1.0, TIME)
	t.tween_callback(_landed)
	for i in 5:
		get_tree().create_timer(0.35 + i * 0.3).timeout.connect(Game.sfx.bind("clang", -16.0, 0.25))


## くさりが すべって、少しずつ速く下りる（左右に すこし かたむく）
func _move(k: float) -> void:
	_span.position.y = -UP * (1.0 - k * k)
	_span.rotation = sin(k * 11.0) * 0.022 * (1.0 - k)
	queue_redraw()


func _landed() -> void:
	_set_down(true)
	Game.sfx("land", 2.0)
	Game.sfx("clang", -2.0, 0.0)
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		p.shake(4.0)
	Game.banner.emit("木の橋が下りた", "", Color(0.9, 0.85, 0.7))
	var d := CPUParticles2D.new()
	d.emitting = true
	d.one_shot = true
	d.explosiveness = 1.0
	d.amount = 36
	d.lifetime = 0.9
	d.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	d.emission_rect_extents = Vector2(gap / 2.0, 2)
	d.direction = Vector2(0, -1)
	d.spread = 80.0
	d.gravity = Vector2(0, 50)
	d.initial_velocity_min = 8.0
	d.initial_velocity_max = 34.0
	d.scale_amount_min = 1.0
	d.scale_amount_max = 2.5
	d.color = Color(0.55, 0.47, 0.38, 0.5)
	d.z_index = 6
	add_child(d)
	d.finished.connect(d.queue_free)


func _fell(body: Node2D) -> void:
	var edge := global_position + Vector2(-gap / 2.0 - 30.0, -2)
	if body is Enemy:
		if body.state != Enemy.State.DEAD:
			body.set_deferred("global_position", edge - Vector2(20, 0))
		return
	if not body is Player or _back or body.state == Player.State.DEAD:
		return
	_back = true
	var l := CanvasLayer.new()
	l.layer = 50
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(r)
	add_child(l)
	var t := create_tween()
	t.tween_property(r, "color:a", 1.0, 0.22)
	t.tween_callback(func() -> void:
		body.global_position = edge
		body.velocity = Vector2.ZERO
		body.last_safe_pos = edge
		body.camera.reset_smoothing()
		body.hp = maxf(1.0, body.hp - Game.max_hp() * HURT / 100.0)
		Game.sfx("land", -2.0))
	t.tween_interval(0.25)
	t.tween_property(r, "color:a", 0.0, 0.35)
	t.tween_callback(func() -> void:
		l.queue_free()
		_back = false)


func _draw() -> void:
	# くさり：滑車から 木の橋の輪まで
	var w := float(_chain.get_width())
	var h := float(_chain.get_height())
	for side in [-1, 1]:
		var top := Vector2(side * CHAIN_X, -BEAM)
		var bottom := _span.position + Vector2(side * CHAIN_X, -3).rotated(_span.rotation)
		var y := bottom.y
		while y > top.y:
			var k := minf(h, y - top.y)
			draw_texture_rect_region(_chain, Rect2(top.x - w / 2.0, y - k, w, k), Rect2(0, h - k, w, k))
			y -= k
