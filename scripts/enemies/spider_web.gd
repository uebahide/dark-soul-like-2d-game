class_name SpiderWeb
extends Area2D
## 墓蜘蛛がはく糸。当たると、しばらく足がおそくなる。剣をふると切れる（飛んでいる間も、からまってからも）

const SPEED := 185.0
const STICK := 2.4          ## からまっている秒数
const SLOW := 0.5           ## その間の足の速さ

static var _stuck: SpiderWeb = null   # いま主人公にからまっている糸（1つだけ）

var _dir := Vector2.RIGHT
var _damage := 5.0
var _time := 0.0
var _on: Player = null


static func is_stuck(_p: Player) -> bool:
	return is_instance_valid(_stuck)


func _ready() -> void:
	z_index = 4
	collision_layer = 0
	collision_mask = 3
	add_to_group("enemy_shots")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)


func launch(dir: Vector2, damage: float) -> void:
	_dir = dir.normalized()
	_damage = damage
	Game.sfx("arrow", -10.0)


## 鏡の盾ではね返された：ちぎれて消える
func reflect(_power := 1.5) -> void:
	_break()


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _on != null:
		if not is_instance_valid(_on) or _on.state == Player.State.DEAD:
			queue_free()
			return
		global_position = _on.global_position + Vector2(0, -13)
		if _time > STICK or (_on.state == Player.State.ATTACK and _time > 0.15):
			_break()
		return
	position += _dir * SPEED * delta
	rotation += 4.0 * delta
	if _time > 1.6:
		queue_free()
		return
	for b in get_overlapping_bodies():
		if b is Player:
			# 剣をふっていれば、切りはらえる
			if b.state == Player.State.ATTACK and (global_position.x - b.global_position.x) * b.facing > 0.0:
				_break()
			elif b.take_hit(_damage, global_position.x - _dir.x * 8.0, 30.0, false):
				_stick(b)
			return
		_break()
		return


func _stick(p: Player) -> void:
	if is_instance_valid(_stuck):
		queue_free()
		return
	_stuck = self
	_on = p
	_time = 0.0
	rotation = 0.0
	if p.speed_mult == 1.0:      # 水や毒の沼の中では、そちらの遅さのまま
		p.speed_mult = SLOW


func _break() -> void:
	if is_queued_for_deletion():
		return
	ShotCut.burst(self, "web", -signf(_dir.x))
	queue_free()


## 剣で切れるか（shot_cut.gd）
func cut_kind() -> String:
	return "web" if _on == null else ""


func cut() -> void:
	queue_free()


func _exit_tree() -> void:
	if _on != null and is_instance_valid(_on) and _on.speed_mult == SLOW:
		_on.speed_mult = 1.0
	if _stuck == self:
		_stuck = null


func _draw() -> void:
	var c := Color(0.86, 0.88, 0.94, 0.9)
	var size := 12.0 if _on != null else minf(5.0 + _time * 12.0, 9.0)
	var tall := 1.25 if _on != null else 1.0
	if _on != null and STICK - _time < 0.5:
		c.a = 0.4 + 0.4 * sin(_time * 40.0)      # もうすぐ切れる
	var pts := []
	for k in 7:
		pts.append(Vector2(cos(k * TAU / 7.0), sin(k * TAU / 7.0) * tall))
	for k in 7:
		draw_line(Vector2.ZERO, pts[k] * size, c, 1.0)
		for r in [0.4, 0.75]:
			draw_line(pts[k] * size * r, pts[(k + 1) % 7] * size * r, c, 1.0)
