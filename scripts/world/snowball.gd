class_name Snowball
extends Node2D
## 斜面をころがってくる大きな雪玉（look で 火のついた樽にもなる）。位置は ころがりはじめる所（床の上）。speed がマイナスなら左へ。
## とびこえるか、剣でくだく。

@export var speed := -105.0
@export var travel := 600.0
@export var every := 3.4
@export var damage := 24.0
@export var delay := 0.0
@export var range_x := 760.0      ## 主人公が この近さにいる間だけ ころがす

@export var range_y := 220.0
@export var look := "snowball"    ## "barrel_roll" なら 火のついた樽、"boulder" なら岩

const R := 15.0

var _t := 0.0
var _balls: Array = []


class Ball extends StaticBody2D:
	var vy := 0.0
	var gone := 0.0
	var pic := Sprite2D.new()
	var dust := Color(0.92, 0.96, 1.0)

	func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
		smash()
		return true

	func arrow_hit() -> void:
		smash()

	func smash() -> void:
		if gone > 0.0:
			return
		gone = 0.7
		collision_layer = 0
		pic.visible = false
		Game.sfx("land", -4.0)
		var c := CPUParticles2D.new()
		c.position.y = -R
		c.amount = 26
		c.one_shot = true
		c.explosiveness = 1.0
		c.lifetime = 0.6
		c.spread = 180.0
		c.initial_velocity_min = 40.0
		c.initial_velocity_max = 130.0
		c.gravity = Vector2(0, 380)
		c.scale_amount_min = 1.5
		c.scale_amount_max = 4.0
		c.color = dust
		add_child(c)


func _ready() -> void:
	add_to_group("snowballs")
	_t = every - 0.5 - delay


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var d := p.global_position - global_position
	if d.x * signf(speed) > -10.0 and absf(d.x) < range_x and absf(d.y) < range_y:
		_t += delta
		if _t >= every and not _seen():
			_t = 0.0
			_spawn()
	for b: Ball in _balls:
		_roll(b, p, delta)
	_balls = _balls.filter(func(b): return not b.is_queued_for_deletion())


## ころがり出す所が 画面に映っている（か、もうすぐ映る）間は 出さない。何も無い所から 急に岩が わいて見えないように（ユーザー 2027-01-01）
func _seen() -> bool:
	if look != "boulder":
		return false
	var c := get_viewport().get_camera_2d()
	if c == null:
		return false
	var half := get_viewport().get_visible_rect().size / c.zoom / 2.0
	var d := global_position + Vector2(0, -R) - c.get_screen_center_position()
	return absf(d.x) < half.x + R + 24.0 and absf(d.y) < half.y + R + 24.0


func _spawn() -> void:
	var b := Ball.new()
	b.collision_layer = 4          # 主人公の攻撃だけが当たる
	b.collision_mask = 0
	var s := CollisionShape2D.new()
	s.shape = CircleShape2D.new()
	s.shape.radius = R
	s.position.y = -R
	b.add_child(s)
	b.pic.texture = Art.tex("props/" + look)
	b.pic.position.y = -R
	b.add_child(b.pic)
	if look == "boulder":
		b.dust = Color(0.62, 0.55, 0.48)
	elif look != "snowball":
		b.dust = Color(1.0, 0.55, 0.2)
		var l := PointLight2D.new()
		l.texture = load("res://assets/props/light.png")
		l.color = Color(1.0, 0.6, 0.3)
		l.texture_scale = 0.9
		l.position.y = -R
		b.add_child(l)
		var f := CPUParticles2D.new()
		f.position.y = -R
		f.amount = 14
		f.lifetime = 0.5
		f.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 11.0
		f.gravity = Vector2(0, -160)
		f.scale_amount_min = 1.0
		f.scale_amount_max = 3.0
		f.color = Color(1.0, 0.5, 0.15, 0.8)
		b.add_child(f)
	add_child(b)
	_balls.append(b)
	Game.sfx("roll", -10.0)


func _roll(b: Ball, p: Player, delta: float) -> void:
	if b.gone > 0.0:
		b.gone -= delta
		if b.gone <= 0.0:
			b.queue_free()
		return
	var space := get_world_2d().direct_space_state
	var at := b.global_position
	var nx := at.x + speed * delta
	if not space.intersect_ray(PhysicsRayQueryParameters2D.create(at + Vector2(0, -R), Vector2(nx + signf(speed) * R * 0.8, at.y - R), 1)).is_empty() or absf(nx - global_position.x) > travel:
		b.smash()
		return
	b.vy = minf(b.vy + 780.0 * delta, 420.0)
	var ny := at.y + b.vy * delta
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(nx, at.y - R), Vector2(nx, maxf(ny, at.y + 1.0)), 1))
	if not hit.is_empty():
		ny = hit.position.y
		b.vy = 60.0
	b.global_position = Vector2(nx, ny)
	b.pic.rotation += speed * delta / R
	if absf(p.global_position.x - nx) < R + 3.0 and p.global_position.y > ny - R * 2.0 + 5.0 and p.global_position.y - 26.0 < ny:
		if p.take_hit(damage, nx - signf(speed) * 4.0, 170.0):
			b.smash()
