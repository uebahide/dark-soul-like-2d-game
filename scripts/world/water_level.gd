class_name WaterLevel
extends Node2D
## 大空洞の水の高さ。レバー（water_lever.gd）を動かすと、水がへる・ふえる。へった高さはセーブに残る。
## 位置は、空洞の左のはし・行0。高さは この Node からの y（ドット）。

@export var water: NodePath                 ## 深い水（deep_water.gd の Area2D）
@export var levels: Array[float] = []       ## はじめ、1つ目のレバーのあと、2つ目のあと …
@export var raised := 0.0                   ## さいごのレバーで、いっぱいに上がった高さ
@export var bottom := 0.0
@export var width := 900.0
@export var stage := ""
@export var gates: Array[Vector3] = []      ## 水門 [x, 床の y, とじる向きの はば]。水が床より上なら とじている

var level := 0.0
var rising := false
var _goal := 0.0
var _step := 0
var _away := 0.0
var _gates: Array = []
var _sfx := 0.0

@onready var _w: Area2D = get_node(water)


func _ready() -> void:
	add_to_group("water_level")
	while _step + 1 < levels.size() and Game.collected.has("%s_water_%d" % [stage, _step + 1]):
		_step += 1
	level = levels[_step]
	_goal = level
	for g in gates:
		var b := StaticBody2D.new()
		b.collision_mask = 0
		b.position = Vector2(g.x, g.y - 32.0)
		var s := CollisionShape2D.new()
		s.shape = RectangleShape2D.new()
		s.shape.size = Vector2(16, 64)
		b.add_child(s)
		var p := Sprite2D.new()
		p.texture = Art.tex("props/water_gate")
		b.add_child(p)
		add_child(b)
		_gates.append([b, g.y, true])
	_apply(true)


## レバーから呼ばれる。step＝何番目の高さにするか。0 なら いっぱいまで上げる
func move_to(step: int) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if step == 0:
		rising = true
		_away = 0.0
		_goal = raised
	else:
		_step = maxi(_step, step)
		_goal = levels[_step]
		for k in _step:
			var id := "%s_water_%d" % [stage, k + 1]
			if not Game.collected.has(id):
				Game.collected.append(id)
		Game.save_game()
	Game.sfx("splash", 0.0)
	if p != null:
		p.shake(5.0)


func _physics_process(delta: float) -> void:
	if rising:                      # 空洞から出たら、しばらくして もとの高さへもどる
		var p := get_tree().get_first_node_in_group("player") as Player
		var dx := p.global_position.x - global_position.x if p != null else 0.0
		_away = 0.0 if dx > -8.0 and dx < width + 8.0 else _away + delta
		if _away > 4.0:
			rising = false
			_goal = levels[_step]
	if is_equal_approx(level, _goal):
		return
	level = move_toward(level, _goal, (46.0 if rising else 150.0) * delta)
	_sfx -= delta
	if _sfx <= 0.0:
		_sfx = 1.5
		Game.sfx("splash", -16.0, 0.2)
	_apply(false)


func _apply(first: bool) -> void:
	var h := bottom - level
	_w.position.y = global_position.y + level
	for c in _w.get_children():
		if c is CollisionShape2D:
			(c.shape as RectangleShape2D).size.y = h
			c.position.y = h / 2.0
		elif c is ColorRect and c.name == "Body":
			c.size.y = h
			(c.material as ShaderMaterial).set_shader_parameter("size", Vector2(width, h))
	for g in _gates:
		var shut: bool = rising or level < g[1] - 4.0
		if shut != g[2] or first:
			g[2] = shut
			g[0].set_deferred("collision_layer", 1 if shut else 0)
			g[0].visible = shut
			if not first:
				Game.sfx("clang", -10.0)
