class_name ChaseBoulder
extends Node2D
## 後ろから追ってくる大岩（第2ステージの洞窟）。【ステージ担当】
## 主人公が trigger_x を右へこえると、この場所の天井から大岩が落ちて、右へ転がりはじめる。stop_x をこえて たて穴に落ちると くだける。
## 走って逃げるか、とびこえられないので たて穴へ逃げこむ。敵もつぶす。ステージを読みなおすと 1度だけ また落ちてくる。

@export var trigger_x := 0.0          ## ここを右へこえたら落ちる（ステージの x、ドット）
@export var stop_x := 0.0             ## ここから先は たて穴（ドット）
@export var speed := 158.0            ## 主人公は 走る100・ダッシュ160
@export var damage := 30.0
@export var high := 120.0             ## どれだけ上から落ちてくるか

const R := 30.0
const WAIT := 0.55                    ## 砂がこぼれてから 落ちるまで

var state := 0                        # 0＝待つ、1＝砂がこぼれる、2＝転がる、3＝くだけた
var _t := 0.0
var _v := Vector2.ZERO
var _hits := []
var _pic := Sprite2D.new()
var _dust := CPUParticles2D.new()
var _ground := false
var _before := INF


func _ready() -> void:
	add_to_group("dark_glow")
	_pic.texture = Art.tex("props/boulder")
	_pic.scale *= R * 2.0 / 32.0
	_pic.visible = false
	_pic.z_index = 1
	add_child(_pic)
	_dust.amount = 26
	_dust.lifetime = 0.7
	_dust.emitting = false
	_dust.local_coords = false
	_dust.direction = Vector2.UP
	_dust.spread = 80.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(18, 3)
	_dust.initial_velocity_min = 15.0
	_dust.initial_velocity_max = 60.0
	_dust.gravity = Vector2(0, 160)
	_dust.scale_amount_min = 1.5
	_dust.scale_amount_max = 4.0
	_dust.color = Color(0.55, 0.50, 0.46, 0.7)
	add_child(_dust)


## 真っ暗な所でも、せまってくる岩の形が うっすら見えるように（dark_zone.gd）：場所・半径・強さ
func glow() -> Vector4:
	return Vector4(_pic.global_position.x, _pic.global_position.y, 74.0, 0.6) if state == 2 else Vector4.ZERO


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or state == 3:
		return
	_t += delta
	match state:
		0:
			var x := p.global_position.x
			if _before < trigger_x and x >= trigger_x and x - _before < 40.0 and absf(p.global_position.y - global_position.y) < 60.0:
				state = 1
				_t = 0.0
				_pic.position = Vector2(0, -high)
				_dust.position = Vector2(0, -high)
				_dust.gravity = Vector2(0, 420)
				_dust.emitting = true
				p.shake(3.0)
				Game.sfx("roll", -4.0)
			_before = x
		1:
			if _t > WAIT:
				state = 2
				_pic.visible = true
				_v = Vector2.ZERO
		2:
			_roll(p, delta)


func _roll(p: Player, delta: float) -> void:
	var at := _pic.global_position
	_v.y = minf(_v.y + 780.0 * delta, 460.0)
	var space := get_world_2d().direct_space_state
	var ny := at.y + _v.y * delta
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(at, Vector2(at.x, ny + R), 1))
	var was := _ground
	_ground = not hit.is_empty()
	if _ground:
		if _v.y > 200.0:
			p.shake(7.0 if at.distance_to(p.global_position) < 420.0 else 3.0)
			Game.sfx("land", 0.0)
		ny = hit.position.y - R
		_v.y = 0.0
		_v.x = speed
		if ny > global_position.y + 190.0:                 # たて穴の底
			_smash(p)
			return
	elif was and at.x > stop_x - 40.0:      # 穴へ飛び出す：いきおいよく 岩だなの上をこえて、そこへ逃げた主人公には当たらない
		_v.x = 260.0
	var nx := at.x + _v.x * delta
	if at.x > stop_x and not space.intersect_ray(PhysicsRayQueryParameters2D.create(at, Vector2(nx + R * 0.8, at.y), 1)).is_empty():
		_v.x = 0.0
		nx = at.x
	_pic.global_position = Vector2(nx, ny)
	_pic.rotation += _v.x * delta / R
	_dust.global_position = Vector2(nx, ny + R)
	_dust.gravity = Vector2(0, 160)
	_dust.emitting = _ground
	if _ground and fmod(_t, 0.28) < delta:
		p.shake(clampf(4.0 - at.distance_to(p.global_position) / 90.0, 0.0, 3.0))
		Game.sfx("roll", clampf(-3.0 - at.distance_to(p.global_position) / 30.0, -24.0, -3.0))
	for b: Node2D in [p] + get_tree().get_nodes_in_group("enemies"):
		if b in _hits or b.global_position.y < ny - R - 6.0 or b.global_position.y - 44.0 > ny + R or absf(b.global_position.x - nx) > R + 4.0:
			continue
		if b == p:
			if p.take_hit(damage, nx - 20.0, 260.0, true):
				_hits.append(p)
		else:
			_hits.append(b)
			(b as Enemy).take_hit(80.0, nx, 9.0, 200.0)


func _smash(p: Player) -> void:
	state = 3
	_pic.visible = false
	_dust.emitting = false
	p.shake(6.0)
	Game.sfx("land", 2.0)
	Game.sfx("clang", -12.0, 0.3)
	for k in 9:
		var s := Sprite2D.new()
		s.texture = _pic.texture
		s.scale = _pic.scale * randf_range(0.16, 0.34)
		s.global_position = _pic.global_position
		get_parent().add_child(s)
		s.global_position = _pic.global_position
		var tw := s.create_tween()
		var to := s.position + Vector2(randf_range(-60, 60), R - 4.0)
		tw.tween_property(s, "position:x", to.x, 0.7)
		tw.parallel().tween_property(s, "position:y", s.position.y - randf_range(20, 55), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "position:y", to.y, 0.45).set_delay(0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "rotation", randf_range(-6, 6), 0.7)
		tw.tween_property(s, "modulate:a", 0.0, 1.5).set_delay(2.0)
		tw.tween_callback(s.queue_free)
