class_name ChainedDragon
extends Enemy
## 鎖の火竜：炉に火を入れるために つながれた、やせた竜。のどと腹の中で 火が燃えている。
## ・かみつき（bite）は防御できる
## ・火をはく（breath。赤）：のどが白く光ったら合図。前の床が燃える。首の下にもぐるか、後ろへ回ればよい
## ・はいたあとは 火が消えて、ぐったり頭をたれる（tired）＝大きなすき
## ・後ろに回られたり、くっつかれると、つばさで ふきとばして さがる（buffet）
## 絵は tools/art/monsters/chained_dragon.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("鎖の火竜")
@export var breath_every := 5.5
@export var breath_damage := 15.0
@export var fire_damage := 8.0
@export var tired_time := 2.2
@export var open_bonus := 1.5
@export var buffet_damage := 9.0

const WARN := 0.85
const FIRE := 1.15
const MOUTH := Vector2(98, -52)          # 火をはくときの口の場所（右向き）
const LONG := 128.0

var _mode := ""             # breath / tired / buffet
var _wait := 2.0
var _behind := 0.0
var _made := 0
var _burn := 0.0
var _buffet_wait := 0.0
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	_buffet_wait = maxf(0.0, _buffet_wait - delta)
	super._physics_process(delta)
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_made = 0
	_burn = 0.0
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor():
		var to := player.global_position - global_position
		# 体が大きいので、ふりむくのが おそい
		if to.x * facing < -8.0 * _size:
			_behind += delta
			if _buffet_wait == 0.0 and absf(to.x) < 70.0 * _size and absf(to.y) < 60.0 * _size and _behind > 0.35:
				_buffet()
				return
			if _behind < 0.6:
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
				_play("idle")
				return
		_behind = 0.0
		if absf(to.y) < 70.0 * _size:
			if _buffet_wait == 0.0 and absf(to.x) < 34.0 * _size and _cooldown == 0.0:
				_buffet()
				return
			if _wait == 0.0 and _cooldown == 0.0 and absf(to.x) > 60.0 * _size and absf(to.x) < 230.0 * _size:
				_set_facing(1 if to.x >= 0.0 else -1)
				_set_mode("breath")
				EnemyVoice.play(self, "alert", true)
				if not _hinted:
					_hinted = true
					Game.banner.emit("のどが 光っている", "首の下か、後ろへ もぐりこむ", Color(1.0, 0.75, 0.4))
				return
	super._state_chase(delta)


func _buffet() -> void:
	_buffet_wait = 4.0
	_behind = 0.0
	_set_mode("buffet")
	EnemyVoice.play(self, "attack", true)


func _do_mode(delta: float) -> void:
	match _mode:
		"breath":
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			sprite.pause()
			sprite.frame = mini(3, int(_t / WARN * 4.0)) if _t < WARN else 4 + int(_t * 9.0) % 4
			if _t >= WARN and _t < WARN + FIRE:
				if _t - delta < WARN:
					Game.sfx("roar", -4.0)
					Game.sfx("bonfire", 0.0)
				_burn -= delta
				_breathe()
				# 火が とどいた床が、近い所から順に燃える
				if _made < 5 and _t >= WARN + 0.22 + _made * 0.16:
					FirePatch.make(get_parent(), global_position + Vector2(facing * (128.0 + _made * 25.0) * _size, 0), fire_damage * power, {"width": 14.0, "life": 2.6, "warn": 0.1})
					_made += 1
			if _t >= WARN + FIRE:
				_wait = breath_every
				_set_mode("tired")
		"tired":
			velocity.x = 0.0
			if _t >= tired_time:
				_steady = steady_time
				_calm(0.4)
		"buffet":
			if _t >= 0.44 and _made == 0:
				_made = 1
				Game.sfx("swing_heavy", 1.0)
				if _player_alive():
					var to := player.global_position - global_position
					if absf(to.x) < 86.0 * _size and absf(to.y) < 70.0 * _size:
						player.take_hit(buffet_damage * power, global_position.x, 330.0)
			if _t >= 0.44 and _t < 0.66 and _player_alive():
				# はなれながら ふりむく
				var away := -signf(player.global_position.x - global_position.x)
				velocity.x = away * 150.0 if _can_walk(away) else 0.0
			else:
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t >= 0.85:
				if _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_calm(0.3)


func _fire_line() -> Array:
	var a := Vector2(MOUTH.x * facing, MOUTH.y) * _size
	return [a, a + Vector2(cos(0.36) * facing, sin(0.36)) * LONG * _size]


func _breathe() -> void:
	if _burn > 0.0 or not _player_alive():
		return
	var l := _fire_line()
	var reach := clampf((_t - WARN) / 0.25, 0.1, 1.0)
	var a: Vector2 = global_position + l[0]
	var b: Vector2 = global_position + (l[0] as Vector2).lerp(l[1], reach)
	var p := player.global_position + Vector2(0, -16)
	var q := Geometry2D.get_closest_point_to_segment(p, a, b)
	if q.distance_to(p) < 14.0 + 16.0 * a.distance_to(q) / LONG:
		if player.take_hit(breath_damage * power * (1.4 if elite else 1.0), global_position.x, 70.0, true):
			_burn = 0.45


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "tired":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL else super._can_flinch(poise_damage)


func _tell() -> float:
	if state == State.SPECIAL:
		match _mode:
			"breath":
				return 0.3 + 0.4 * _t / WARN if _t > WARN - 0.4 and _t < WARN else 0.0
			"buffet":
				return 0.4 if _t > 0.16 and _t < 0.44 else 0.0
		return 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "breath" if state == State.SPECIAL else super._tell_red()


func _draw() -> void:
	if state != State.SPECIAL or _mode != "breath":
		return
	var l := _fire_line()
	var a: Vector2 = l[0]
	var b: Vector2 = l[1]
	if _t < WARN:
		return
	var out := clampf((WARN + FIRE - _t) / 0.2, 0.0, 1.0)
	var dir := (b - a).normalized()
	var side := dir.orthogonal()
	var far := a.distance_to(b)
	# 火の玉を たくさん流す（外＝赤、中＝だいだい、しん＝黄色）
	for layer in 3:
		for i in 26:
			var u := fmod(_t * (2.3 + 0.2 * layer) + i / 26.0, 1.0)
			if u > (_t - WARN) / 0.25:
				continue
			var w: float = (3.0 + 17.0 * u) * [1.0, 0.74, 0.42][layer]
			var at: Vector2 = a + dir * far * u * [1.08, 1.0, 0.86][layer] + side * sin(i * 5.1 + _t * 14.0) * w * 0.55
			at.y = minf(at.y, -2.0)
			draw_circle(at, w * 0.62 * out, [Color(0.78, 0.17, 0.05, 0.5), Color(1.0, 0.48, 0.12, 0.6), Color(1.0, 0.9, 0.5, 0.75)][layer])
