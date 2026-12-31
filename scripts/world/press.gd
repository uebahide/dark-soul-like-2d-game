class_name Press
extends Node2D
## つぶす機械。上から鉄のかたまりが落ちてくる。落ちる前に ふるえて湯気が出る。位置は、下の床の まん中。敵もつぶす。

@export var height := 128.0      ## 上がっているときの、床からのすき間（ドット）
@export var rod := 160.0         ## 天井までの高さ
@export var damage := 42.0
@export var wait := 1.5          ## 上で待つ秒数
@export var delay := 0.0         ## となりとずらす秒数

const HALF := 22.0               ## 当たる はばの半分
const WARN := 0.5
const DOWN := 0.13
const HOLD := 0.45
const UP := 1.1

var _t := 0.0
var _gap := 0.0
var _hit: Array = []
var _head := Sprite2D.new()
var _pole := Sprite2D.new()
var _steam := CPUParticles2D.new()


func _ready() -> void:
	z_index = 1
	_t = -delay
	_gap = height
	_pole.texture = Art.tex("props/press_rod")
	_pole.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_pole.region_enabled = true
	add_child(_pole)
	_head.texture = Art.tex("props/press_head")
	add_child(_head)
	Hot.steam(_steam, 14)
	_steam.position.y = -4
	_steam.emitting = false
	add_child(_steam)


func _physics_process(delta: float) -> void:
	_t += delta
	var c := fposmod(_t, wait + WARN + DOWN + HOLD + UP)
	var was := _gap
	var shake := 0.0
	if c < wait:
		_gap = height
	elif c < wait + WARN:
		shake = sin(_t * 80.0) * 1.2
		_gap = height + 3.0
	elif c < wait + WARN + DOWN:
		var k := (c - wait - WARN) / DOWN
		_gap = height * (1.0 - k * k)
	elif c < wait + WARN + DOWN + HOLD:
		if was > 0.0:
			_slam()
		_gap = 0.0
	else:
		_gap = height * smoothstep(0.0, 1.0, (c - wait - WARN - DOWN - HOLD) / UP)
	if was > _gap or _gap < 1.0:
		_crush()
	else:
		_hit.clear()
	_head.position = Vector2(shake, -_gap - 20.0)
	var h := rod - _gap - 38.0
	_pole.visible = h > 0.0
	_pole.region_rect = Rect2(0, 0, 14, h)
	_pole.position = Vector2(shake, -rod + h / 2.0)


func _slam() -> void:
	_steam.restart()
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var d := p.global_position.distance_to(global_position)
		if d < 330.0:
			Game.sfx("slam", -4.0 - d / 22.0, 0.05)
		if d < 90.0:
			p.shake(2.5)


func _crush() -> void:
	for n in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("player"):
		var b := n as Node2D
		if b == null or b in _hit or absf(b.global_position.x - global_position.x) > HALF + 5.0:
			continue
		var up := global_position.y - b.global_position.y          # 足もとの高さ
		if up < -12.0 or up > height or up + 24.0 < _gap:
			continue
		_hit.append(b)
		if b is Player:
			if b.take_hit(damage, global_position.x, 170.0, true):
				b.velocity.y = -90.0
		elif b is Enemy and not b is Boss:
			b.take_hit(maxf(damage, b.max_hp * (0.25 if b.elite or b.is_in_group("key_foe") else 0.7)), global_position.x, 5.0, 120.0)
