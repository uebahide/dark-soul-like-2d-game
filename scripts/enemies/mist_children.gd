class_name MistChildren
extends Enemy
## 霧の子ら（霧の精霊）：森で いなくなった子どもたちが、霧になって くっついたもの。魔法でしか傷つかない。
## ・3つに分かれて 主人公のまわりを回る（ring）。胸に火の芯があるのが 本物。順番に つっこんでくる（dash。黄）。本物は さいご
##   回っている間に 本物に魔法を当てると、にせものが消えて、火の芯が むき出しになる（core）＝攻めどき
## ・近いと、長い手で はさむ（clap。赤）
## ・剣で斬ると ちって（scatter）、うしろに集まる。ちった所に つめたい霧がのこるので、斬らないほうがいい
## 絵は tools/art/monsters/mist_children.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("霧の子ら")
@export var dash_damage := 11.0
@export var clap_damage := 14.0
@export var fog_damage := 6.0
@export var ring_every := 6.5
@export var core_time := 2.2
@export var core_bonus := 1.7

const RING := 1.5           ## 回っている長さ
const STEP := 0.62          ## つっこむ間かく
const DASH := 0.42
const CLAP_AT := 0.6
const FOG := Color(0.75, 0.85, 1.0)

var _mode := ""             # ring / dash / clap / scatter / core
var _ring_wait := 1.0
var _side := 1.0
var _spin := 0.0
var _done := false
var _dir := Vector2.RIGHT
var _fakes: Array[AnimatedSprite2D] = []
var _fake_dir: Array[Vector2] = []
var _fake_hit: Array[bool] = []


func _ready() -> void:
	super._ready()
	_side = -1.0 if randf() < 0.5 else 1.0
	visuals.modulate.a = 0.93


func _physics_process(delta: float) -> void:
	_ring_wait = maxf(0.0, _ring_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play({"ring": "idle"}.get(m, m))


func _calm(wait: float) -> void:
	_clear()
	_mode = ""
	_cooldown = wait
	_side = -_side if randf() < 0.5 else _side
	_enter(State.CHASE)


func _clear() -> void:
	for f in _fakes:
		if is_instance_valid(f):
			f.queue_free()
	_fakes.clear()
	_fake_dir.clear()
	_fake_hit.clear()


func _exit_tree() -> void:
	_clear()


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_clear()
		_mode = ""
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	var target := player.global_position + Vector2(_side * 84.0, -54.0 + sin(_t * 1.7) * 10.0)
	var gap := target - global_position
	velocity = velocity.move_toward(gap.limit_length(1.0) * move_speed * (1.0 if gap.length() > 16.0 else 0.3), 180.0 * delta)
	_set_facing(1 if to.x >= 0.0 else -1)
	_play("idle")
	if _cooldown > 0.0 or absf(to.y) > 110.0 * _size:
		return
	if _ring_wait == 0.0 and absf(to.x) < 170.0 * _size:
		_ring_wait = ring_every * randf_range(0.9, 1.3)
		_start_ring()
	elif absf(to.x) < 74.0 * _size:
		_set_mode("clap")
		EnemyVoice.play(self, "attack")
	else:
		_cooldown = 0.1
		_side = signf(-to.x)


# ---------- 3つに分かれる ----------
func _start_ring() -> void:
	_set_mode("ring")
	EnemyVoice.play(self, "alert", true)
	_spin = (global_position - _center()).angle()
	for i in 2:
		var f := AnimatedSprite2D.new()
		f.sprite_frames = sprite.sprite_frames
		f.play("fake")
		f.modulate = Color(1, 1, 1, 0)
		f.top_level = true
		f.material = sprite.material
		f.z_index = z_index
		add_child(f)
		_fakes.append(f)
		_fake_dir.append(Vector2.ZERO)
		_fake_hit.append(false)


func _center() -> Vector2:
	return player.global_position + Vector2(0, -52.0) if _player_alive() else global_position


func _spot(i: int, t: float) -> Vector2:
	var a := _spin + t * 2.6 + TAU * i / 3.0
	return _center() + Vector2(cos(a) * 104.0, sin(a) * 40.0 - 14.0)


func _place(i: int, pos: Vector2, face: float) -> void:
	var f := _fakes[i]
	f.scale = Vector2(face * _size, _size) / (look * dens)
	f.global_position = pos + Vector2(sprite.position.x * face, sprite.position.y) * _size


func _ring(delta: float) -> void:
	if not _player_alive():
		_calm(1.0)
		return
	var c := _center()
	# 本物は さいごに つっこむ
	velocity = ((_spot(0, minf(_t, RING)) if _t < RING else _spot(0, RING)) - global_position) * 7.0
	velocity = velocity.limit_length(330.0)
	_set_facing(1 if c.x >= global_position.x else -1)
	for i in _fakes.size():
		var f := _fakes[i]
		var start := RING + STEP * i
		if _t < start:
			var pos := _spot(i + 1, minf(_t, RING))
			f.modulate.a = minf(0.9, _t * 2.5)
			_place(i, pos, 1.0 if c.x >= pos.x else -1.0)
			if _t > start - 0.25:
				f.modulate = Color(1.6, 1.4, 0.8, 0.95)       # つっこむ合図
		elif _t < start + DASH:
			var at := f.global_position - Vector2(sprite.position.x * signf(f.scale.x), sprite.position.y) * _size
			if _fake_dir[i] == Vector2.ZERO:
				_fake_dir[i] = (c + Vector2(0, 30) - at).normalized()
				f.modulate = Color(1, 1, 1, 0.9)
				f.play("dashf")
				Game.sfx("foe_light", -8.0)
			at += _fake_dir[i] * 400.0 * delta
			_place(i, at, signf(_fake_dir[i].x) if _fake_dir[i].x != 0.0 else 1.0)
			if not _fake_hit[i]:
				_fake_hit[i] = _touch(at, _fake_dir[i])
		else:
			f.modulate.a = maxf(0.0, f.modulate.a - delta * 4.0)
	if _t >= RING + STEP * 2.0:
		_dir = (c + Vector2(0, 30) - global_position).normalized()
		_set_facing(1 if _dir.x >= 0.0 else -1)
		_set_mode("dash")
		Game.sfx("foe_rush", -6.0)
		EnemyVoice.play(self, "attack", true)


func _touch(at: Vector2, dir: Vector2) -> bool:
	if not _player_alive():
		return false
	var to := player.global_position + Vector2(0, -18) - at
	if absf(to.x) < 26.0 * _size and absf(to.y) < 34.0 * _size:
		return player.take_hit(dash_damage * power * (1.4 if elite else 1.0), at.x - dir.x * 20.0, 130.0)
	return false


func _do_mode(delta: float) -> void:
	match _mode:
		"ring":
			_ring(delta)
		"dash":
			velocity = _dir * 400.0
			if is_on_floor() or is_on_wall():
				_dir.y = minf(_dir.y, 0.0)
			if not _done:
				_done = _touch(global_position, _dir)
			if _t >= DASH:
				_calm(randf_range(1.3, 2.0))
		"clap":
			velocity = velocity.move_toward(Vector2(facing * 26.0, 14.0) if _t < CLAP_AT else Vector2.ZERO, 260.0 * delta)
			sprite.pause()
			sprite.frame = 0 if _t < 0.25 else 1 if _t < CLAP_AT else 2
			if _t >= CLAP_AT and _t - delta < CLAP_AT:
				Game.sfx("clang", -10.0)
			if _t >= CLAP_AT and _t < CLAP_AT + 0.14 and not _done and _player_alive():
				var to := player.global_position + Vector2(0, -18) - global_position
				if to.x * facing > -14.0 * _size and to.x * facing < 84.0 * _size and absf(to.y) < 52.0 * _size:
					_done = player.take_hit(clap_damage * power * (1.4 if elite else 1.0), global_position.x, 170.0, true)
			if _t >= CLAP_AT + 0.6:
				_calm(randf_range(1.0, 1.6))
		"scatter":
			velocity = Vector2.ZERO
			visuals.modulate.a = maxf(0.0, 0.93 - _t * 2.6)
			if _t >= 0.75:
				_gather()
		"core":
			var low := not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 40.0), 1)).is_empty()
			velocity = velocity.move_toward(Vector2(0, -30.0 if low else 26.0), 500.0 * delta)
			if _t >= core_time:
				_calm(0.8)


## 主人公の うしろ（かべの中でない所）に 集まる
func _gather() -> void:
	visuals.modulate.a = 0.93
	if _player_alive():
		var back := -float(player.facing)
		for dx in [84.0 * back, -84.0 * back, 50.0 * back]:
			var from := player.global_position + Vector2(0, -50)
			var at := from + Vector2(dx, 0)
			if get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, at + Vector2(signf(dx) * 20.0, 0), 1)).is_empty():
				global_position = at
				_side = signf(dx)
				break
	_calm(0.55)
	_ring_wait = maxf(_ring_wait, 0.8)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD or _mode == "scatter":
		return false
	if not Game.magic_hit:
		var r := super.take_hit(damage, from_x, poise_damage, knockback)     # 「剣が すりぬける」の知らせ
		if _mode != "core" and _mode != "dash":
			BossHazard.make(get_parent(), global_position, "cloud", fog_damage * power, FOG, {"warn": 0.5, "life": 2.4, "radius": 30.0})
			_clear()
			_set_mode("scatter")
			Game.sfx("roll", -4.0)
		return r
	if _mode == "core":
		return super.take_hit(damage * core_bonus, from_x, 0.0, 0.0)
	var ring := _mode == "ring"
	var hit := super.take_hit(damage, from_x, 0.0 if ring else poise_damage, 0.0 if ring else knockback)
	if ring and state != State.DEAD:
		_clear()
		_set_mode("core")
		Game.sfx("clang", -6.0)
		EnemyVoice.play(self, "hurt", true)
	return hit


func _finish_death(dir: float) -> void:
	_clear()
	visuals.modulate.a = 0.93
	super._finish_death(dir)


func _tell() -> float:
	if state != State.SPECIAL:
		return super._tell()
	var left := -1.0
	match _mode:
		"ring": left = RING + STEP * 2.0 - _t
		"clap": left = CLAP_AT - _t
	return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0


func _tell_red() -> bool:
	return _mode == "clap" if state == State.SPECIAL else super._tell_red()
