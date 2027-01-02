class_name DarkZone
extends Node2D
## 真っ暗な場所。【ステージ担当】position が左上、size が大きさ。
## 見えるのは、松明（player_tools.gd の torch_lit）・火のついた火台（fire_stand.gd）・かがり火・光る魔法の まわりだけ。
## 敵は暗がりの中では目だけが光る（気づかれると赤く、大きくなる）。置き方は build_project.gd の dark_zone()

@export var size := Vector2(320, 160)
@export var fade := Vector4(40, 20, 40, 60)     ## 左・上・右・下の、ぼかしの長さ

const SHADER := preload("res://assets/shaders/darkness.gdshader")
const FAR := 640.0           ## 中にいるときに、まわりも暗くする広さ
const NEAR := 700.0          ## これより遠い火は 数えない（広い洞窟で、一度に出せる16個を こえないように）
const BARE := Vector2(30.0, 0.55)      ## 松明が無いとき、自分のまわりが ぼんやり見える半径と強さ

var inside := 0.0
var lights: Array[Vector4] = []
var _mat := ShaderMaterial.new()
var _eyes := Node2D.new()
var _t := 0.0
var _heads := {}


func _ready() -> void:
	add_to_group("dark_zones")
	z_index = 60
	_mat.shader = SHADER
	_mat.set_shader_parameter("zone", Vector4(position.x, position.y, position.x + size.x, position.y + size.y))
	_mat.set_shader_parameter("fade", fade)
	material = _mat
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eyes.material = m
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)


func _draw() -> void:
	draw_rect(Rect2(-Vector2(FAR, FAR), size + Vector2(FAR, FAR) * 2.0), Color.WHITE)


func rect() -> Rect2:
	return Rect2(global_position, size)


func _process(delta: float) -> void:
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var body := p.global_position + Vector2(0, -16)
	var near := rect().grow(FAR).has_point(body)
	visible = near
	if not near:
		inside = 0.0
		return
	inside = move_toward(inside, 1.0 if rect().grow(-24.0).has_point(body) else 0.0, delta * 1.6)
	_collect(p, body)
	_mat.set_shader_parameter("inside", inside)
	_mat.set_shader_parameter("count", lights.size())
	var list := lights.duplicate()
	list.resize(16)
	_mat.set_shader_parameter("lights", PackedVector4Array(list))
	_eyes.queue_redraw()


func _collect(p: Player, body: Vector2) -> void:
	lights.clear()
	var r := p.tools.torch_radius()
	if r > 0.0:
		lights.append(Vector4(body.x, body.y - 6.0, r * _flicker(0.0), 1.0))
	lights.append(Vector4(body.x, body.y, BARE.x, BARE.y))
	for s: FireStand in get_tree().get_nodes_in_group("fire_stands"):
		if s.lit and s.global_position.distance_squared_to(body) < NEAR * NEAR:
			_add(s.global_position + Vector2(0, -30), 92.0 * s.power * _flicker(s.position.x), 1.0)
	for b: Node2D in get_tree().get_nodes_in_group("bonfires"):
		if b.lit and b.visible:
			_add(b.global_position + Vector2(0, -20), 110.0 * _flicker(b.position.x), 1.0)
	for g: Node in get_tree().get_nodes_in_group("dark_glow"):      # せまってくる大岩・岩の扉の火（glow() が 場所・半径・強さ）
		var q: Vector4 = g.glow()
		if q.w > 0.0:
			_add(Vector2(q.x, q.y), q.z, q.w)
	for c in p.get_parent().get_children():       # 光る魔法・ばくはつなど
		if c is SpellFx and c._light != null and c._light.energy > 0.05:
			_add(c.global_position, 70.0, minf(1.0, c._light.energy))


func _add(at: Vector2, r: float, power: float) -> void:
	if lights.size() < 16 and rect().grow(r + FAR * inside).has_point(at):
		lights.append(Vector4(at.x, at.y, r, power))


func _flicker(seed_: float) -> float:
	return 1.0 + 0.025 * sin(_t * 9.0 + seed_) + 0.018 * sin(_t * 23.0 + seed_ * 1.7)


## その場所の暗さ（0＝明るい、1＝真っ暗）。シェーダーと同じ計算
func dark_at(at: Vector2) -> float:
	if not rect().has_point(at):
		return 0.0
	var d := 1.0
	for l in lights:
		d *= 1.0 - l.w * (1.0 - smoothstep(0.3, 1.0, at.distance_to(Vector2(l.x, l.y)) / l.z))
	return d


## 敵の頭の高さ（当たりの四角の上のはし）
func _head(e: Enemy) -> float:
	if not _heads.has(e):
		var y := -30.0
		for c in e.get_children():
			if c is CollisionShape2D and c.shape != null:
				y = c.position.y + c.shape.get_rect().position.y
				break
		_heads[e] = y
	return _heads[e]


func _draw_eyes() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not e is Enemy or e.state == Enemy.State.DEAD or not e.visible or e.get("eyes_shut") == true:
			continue
		var own = e.get("eye_at")              # 敵が自分で決めた 目の場所（enemy.gd）
		var at: Vector2 = e.global_position + (own if own is Vector2 and own != Vector2.ZERO else Vector2(e.facing * 3.0, _head(e) + 6.0))
		var d := clampf((dark_at(at) - 0.55) * 3.0, 0.0, 1.0)
		if d <= 0.0 or fmod(_t + e.position.x * 0.37, 3.7) < 0.12:       # ときどき まばたきする
			continue
		var awake: bool = e.state != Enemy.State.IDLE
		var c := Color(1.0, 0.28, 0.16, d) if awake else Color(1.0, 0.78, 0.35, d * 0.85)
		var s := Vector2(3, 2) if awake else Vector2(2, 1)
		for k in [-3.0, 2.0]:
			var q := (at + Vector2(k, 0) - global_position).round()
			_eyes.draw_rect(Rect2(q - Vector2(1, 1), s + Vector2(2, 2)), Color(c, d * 0.22))
			_eyes.draw_rect(Rect2(q, s), c)
