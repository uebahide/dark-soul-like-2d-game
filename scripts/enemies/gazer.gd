class_name StaringEye
extends Enemy
## またたかぬ目：地下牢で死んだ者たちの目が集まった、大きな目玉。
## ・主人公が こちらを向いている間は、じっと見ているだけで近づかない。背を向けると、口を開けて音もなく近づき、かみつく（bite）
## ・長く見つめあうと、目が赤くなって光をためる（charge）。細い線が ねらっている場所。少し前に向きが決まるので、動けばよけられる
## ・光（beam。防御できない）を出したあとは、目がつかれて下へ落ちてくる（daze）＝攻めどき
## 絵は tools/art/monsters/staring_eye.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("またたかぬ目")
@export var creep_speed := 120.0        ## 背を向けたときに近づく速さ
@export var stare_time := 2.0           ## 見つめあって、この秒数で光をためはじめる
@export var charge_time := 0.95
@export var beam_damage := 24.0
@export var beam_length := 260.0
@export var daze_time := 1.9
@export var open_bonus := 1.5

const LOCK := 0.32                      # 光を出す何秒前に、向きが決まるか

var _mode := ""             # charge / beam / daze
var _stare := 0.0
var _dir := Vector2.RIGHT
var _done := false
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_stare = 0.0
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _eye() -> Vector2:
	return Vector2(facing * 9.0, -1.0) * _size


func _target() -> Vector2:
	return player.global_position + Vector2(0, -16)


## 主人公が こちらを向いているか
func _watched() -> bool:
	return (global_position.x - player.global_position.x) * player.facing > 0.0


func _state_chase(delta: float) -> void:
	if not _player_alive() or global_position.distance_to(home) > leash:
		super._state_chase(delta)
		return
	var to := _target() - global_position
	if absf(to.x) > sight_range * 1.5 or absf(to.y) > sight_height * 1.6:
		super._state_chase(delta)
		return
	_set_facing(1 if to.x >= 0.0 else -1)
	if _watched():
		# 近すぎるときだけ、目をそらさずに ゆっくり下がる
		var back := Vector2(-signf(to.x) * 55.0, -14.0 if to.y < 40.0 * _size else 0.0) if absf(to.x) < 85.0 * _size else Vector2.ZERO
		velocity = velocity.move_toward(back, 600.0 * delta)
		if sprite.animation != "idle":
			sprite.play("idle")
		_stare += delta
		if _stare >= stare_time and _cooldown == 0.0 and to.length() < beam_length * 0.9:
			_set_mode("charge")
			Game.sfx("magic", -8.0)
	else:
		_stare = maxf(0.0, _stare - delta * 2.0)
		if not _hinted and to.length() < 110.0 * _size:
			_hinted = true
			Game.banner.emit("うしろに 目がある", "見ている間は 近づいてこない", Color(1.0, 0.7, 0.7))
		velocity = velocity.move_toward(to.normalized() * creep_speed, 500.0 * delta)
		if sprite.animation != "walk":
			sprite.play("walk")
		if to.length() < attacks[0].use_range * _size / look and _cooldown == 0.0:
			_start_attack(attacks[0])


func _do_mode(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	match _mode:
		"charge":
			if _player_alive() and _t < charge_time - LOCK:
				var to := _target() - global_position
				_set_facing(1 if to.x >= 0.0 else -1)
				_dir = (_target() - (global_position + _eye())).normalized()
			if _t >= charge_time:
				_set_mode("beam")
				Game.sfx("magic", 0.0)
		"beam":
			if not _done and _player_alive():
				var a := global_position + _eye()
				var b := a + _dir * _reach()
				var p := _target()
				if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 12.0:
					_done = player.take_hit(beam_damage * power * (1.4 if elite else 1.0), global_position.x, 170.0, true)
			if _t >= 0.32:
				_set_mode("daze")
		"daze":
			# つかれて、床の近くまで落ちてくる
			velocity.y = 70.0 if _t < daze_time - 0.4 and not test_move(global_transform, Vector2(0, 16)) else 0.0
			if _t >= daze_time:
				_calm(1.0)


## 光がとどく長さ（かべで止まる）
func _reach() -> float:
	var a := global_position + _eye()
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, a + _dir * beam_length, 1))
	return a.distance_to(hit.position) if not hit.is_empty() else beam_length


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "daze":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "charge":
		var left := charge_time - _t
		return 0.35 + 0.4 * (1.0 - left / LOCK) if left < LOCK and left > 0.0 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "charge") or super._tell_red()


func _draw() -> void:
	if state != State.SPECIAL or not _mode in ["charge", "beam"]:
		return
	var a := _eye()
	var b := a + _dir * _reach()
	if _mode == "charge":
		var k := _t / charge_time
		var lock := _t > charge_time - LOCK
		draw_line(a, b, Color(1.0, 0.25, 0.2, 0.25 + (0.5 if lock else 0.2 * k)), 2.0 if lock else 1.0)
		draw_arc(a, lerpf(26.0, 6.0, k), 0.0, TAU, 28, Color(1.0, 0.5, 0.35, 0.2 + 0.5 * k), 1.5)
	else:
		var w := 1.0 - _t / 0.32
		draw_line(a, b, Color(0.9, 0.12, 0.1, 0.5 * w), 15.0 * w)
		draw_line(a, b, Color(1.0, 0.45, 0.25, 0.9), 8.0 * w)
		draw_line(a, b, Color(1.0, 0.95, 0.8), 3.5 * w)
		draw_circle(b, 9.0 * w, Color(1.0, 0.6, 0.35, 0.8))
