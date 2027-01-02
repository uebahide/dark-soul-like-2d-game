class_name TrainingDummy
extends Enemy
## 格闘場の わらの人形。何度斬っても倒れない。当たるたびに ゆれて、ダメージなどを struck で知らせる（combat_arena.gd が受けとる）。
## hang を true にすると、天井から つるした人形になる（とびながらの攻撃を ためす用）

signal struck(at: Vector2, damage: float, poise_damage: float, knockback: float)

@export var hang := false

const SPRING := 190.0         ## もとに もどろうとする強さ
const DAMP := 5.5             ## ゆれの おさまりやすさ
const ROPE := 30.0            ## つるした人形の、頭の輪から上のくさりの長さ

var _tilt := 0.0
var _spin := 0.0


func _ready() -> void:
	super._ready()
	hp = max_hp


func _physics_process(delta: float) -> void:
	hp = max_hp
	_bar_time = 0.0
	if not hang:
		velocity.x = 0.0
		velocity.y = 0.0 if is_on_floor() else minf(velocity.y + gravity * delta, 520.0)
		move_and_slide()
	_spin += (-_tilt * SPRING * (0.35 if hang else 1.0) - _spin * (DAMP * (0.4 if hang else 1.0))) * delta
	_tilt = clampf(_tilt + _spin * delta, -0.6, 0.6)
	visuals.rotation = _tilt
	_update_flash(delta)
	_update_body()
	if hang:
		queue_redraw()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	damage *= Elements.scale(self)
	_flash = 1.0
	_spawn_spark()
	var dir := 1.0 if global_position.x >= from_x else -1.0
	_spin += dir * (3.2 + minf(poise_damage, 4.0) * 1.1) * (-0.7 if hang else 1.0)
	struck.emit(global_position + visuals.position + Vector2(0, -34 if not hang else 20), damage, poise_damage, knockback)
	return true


func _draw() -> void:
	if not hang:
		return
	var a := visuals.position
	for i in int(ROPE / 4.0):
		draw_rect(Rect2(a + Vector2(-1.0 - float(i % 2), -4.0 * i - 4.0), Vector2(2 + (i % 2) * 2, 3)), Color(0.17, 0.15, 0.16) if i % 2 else Color(0.34, 0.30, 0.29))
