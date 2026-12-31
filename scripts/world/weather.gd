class_name Weather
extends Node2D
## 天気と、外に出たときの明るさ。areas（外の範囲、ドット）の中にいるときだけ、天気が見えて画面が明るくなる。
## areas が空なら、ステージ全体が外になる。

@export_enum("none", "leaves", "rain", "snow", "ash", "fireflies", "bubbles", "spores", "embers", "petals", "greenleaves") var kind := "leaves"
@export var areas: Array[Rect2] = []
@export var outside := Color(1, 1, 1)      ## 外にいるときの明るさと色
@export var wind := 60.0                   ## 風の速さ（マイナスは左へ）
@export var amount := 60
@export var thunder := false               ## ときどき、かみなりが光る

const KINDS := {   # 色, 重力, 落ちる速さ, 大きさ, 寿命
	"leaves": [Color(0.95, 0.55, 0.25), 14.0, 30.0, 2.0, 7.0],
	"rain": [Color(0.75, 0.84, 1.0, 0.75), 500.0, 420.0, 1.5, 1.2],
	"snow": [Color(0.95, 0.97, 1.0, 0.9), 6.0, 40.0, 2.2, 8.0],
	"ash": [Color(1.0, 0.55, 0.25, 0.9), -8.0, -18.0, 1.4, 6.0],
	"bubbles": [Color(0.75, 0.95, 1.0, 0.55), -10.0, -22.0, 1.8, 7.0],
	"spores": [Color(0.55, 1.0, 0.9, 0.85), -2.0, -8.0, 1.6, 7.0],
	"embers": [Color(1.0, 0.78, 0.35, 0.9), -3.0, -8.0, 1.5, 7.0],
	"petals": [Color(1.0, 0.72, 0.84, 0.95), 8.0, 26.0, 2.2, 7.0],
	"greenleaves": [Color(0.62, 0.86, 0.34), 10.0, 28.0, 2.0, 7.0],
	"fireflies": [Color(0.8, 1.0, 0.5, 0.9), 0.0, 6.0, 1.6, 6.0],
}
var _p: CPUParticles2D = null
var _base := Color.WHITE
var _k := 0.0
var _flash := 0.0
var _next := 6.0
var _bolt: Sprite2D = null      # 稲妻の絵（遠景の空に重ねる）


func _ready() -> void:
	z_index = 12
	_base = (get_parent().get("darkness") as Color)
	var sky := get_parent().get_node_or_null("Background/Sky")
	if thunder and sky != null:
		_bolt = Sprite2D.new()
		_bolt.texture = load("res://assets/background/bolt.tres")
		_bolt.centered = false
		_bolt.visible = false
		var um := CanvasItemMaterial.new()
		um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		um.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_bolt.material = um
		sky.add_child(_bolt)
	if not KINDS.has(kind):
		return
	var d: Array = KINDS[kind]
	_p = CPUParticles2D.new()
	_p.amount = amount
	var life := minf(d[4], 760.0 / Vector2(wind, d[2]).length())      # 風が強いほど、早く画面を通りぬける
	_p.lifetime = life
	_p.preprocess = life
	_p.local_coords = false
	_p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p.emission_rect_extents = Vector2(420, 150)
	_p.direction = Vector2(wind, d[2]).normalized()
	_p.spread = 12.0
	_p.initial_velocity_min = Vector2(wind, d[2]).length() * 0.7
	_p.initial_velocity_max = Vector2(wind, d[2]).length() * 1.3
	_p.gravity = Vector2(0, d[1])
	_p.scale_amount_min = d[3] * 0.6
	_p.scale_amount_max = d[3]
	_p.color = d[0]
	if kind == "rain":
		_p.texture = load("res://assets/props/rain.png")
		_p.particle_flag_align_y = true
	elif kind in ["leaves", "petals", "greenleaves"]:
		_p.angular_velocity_min = -200.0
		_p.angular_velocity_max = 200.0
	add_child(_p)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	var out := areas.is_empty()
	for r in areas:
		out = out or r.has_point(c)
	_k = move_toward(_k, 1.0 if out else 0.0, delta * 1.6)
	if _p != null:
		_p.global_position = c + Vector2(-clampf(wind * 1.2, -230.0, 230.0), 0)
		_p.modulate.a = _k
	if thunder:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(5.0, 13.0)
			_flash = 1.0
			if _bolt != null:
				_bolt.flip_h = randf() < 0.5
		_flash = move_toward(_flash, 0.0, delta * 2.2)
		if _bolt != null:       # ぱっ、ぱぱっと 2回光る
			_bolt.visible = _flash > 0.05
			_bolt.modulate.a = _flash if _flash > 0.8 or _flash < 0.65 else 0.25
	var level := get_parent()
	if level.get("canvas_modulate") != null:
		level.canvas_modulate.color = _base.lerp(outside, _k) * (1.0 + _flash * _k * 0.9)
