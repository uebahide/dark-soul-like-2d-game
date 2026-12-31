class_name FirstKing
extends Boss
## 最初の王（第6ステージのボス）。姿が3つある。
## 第1「玉座の王」：死者の手が はえた氷の玉座に乗っている
##   手のなぎはらい（swipe）・ふみつけ（stomp。赤。氷の波）・氷の槍を3本ずつ飛ばす（cast）
##   突進（run。赤）：壁にぶつかると玉座がかたむく（tilt）＝攻めどき
## 第2「立ち上がった王」：玉座がくだけて、長い体が立ち上がる
##   2回斬り（slash）・遠くからの突き（thrust）・とび上がって落ちる（leap。赤）
##   床に剣をさす（plant。赤）：氷のとげが左右へ2回走る。とびこえる。剣がぬけない間（stuck）が攻めどき
## 第3「冠の王」：冠のとげが つばさになる。上の技に、つぎの2つが加わる
##   つららの雨（float）：はしから順に落ちてくる。落ちない すきまへ入る
##   3回突進（dash。赤）：床の線が合図。転がって くぐる。そのあと ひざをつく（tired）＝攻めどき
## 絵は tools/art/monsters/first_king.py（_2・_3 が あとの姿）、強さの数字は tools/build_enemies.gd

@export_group("最初の王")
@export var lance_damage := 17.0
@export var run_damage := 32.0
@export var leap_damage := 34.0
@export var spike_damage := 20.0
@export var icicle_damage := 19.0
@export var dash_damage := 26.0
@export var special_every := 6.0
@export var open_bonus := 1.35

const CAST_AT := 0.44
const RUN_AT := 0.75
const JUMP_AT := 0.36
const AIR := 0.82
const PLANT_AT := 0.42
const DASH_WARN := 0.5
const DASH_TIME := 0.34
const ICE := [Color(0.6, 0.83, 0.95), Color(0.85, 0.96, 1.0), Color(0.25, 0.45, 0.68), Color(0.8, 0.64, 0.33)]

var _behind := 0.0
var _special := 4.0
var _last := ""
var _last_special := ""
var _count := 0
var _hit := false
var _dash_from := 0.0
var _dash_to := 0.0
var _side := 1
var _long_roar := false
var _shards: Array = []
var _shard_t := 9.0


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()
	if _shard_t < 0.0:
		_shard_t += delta
	elif _shard_t < 1.8:
		_shard_t += delta
		for s in _shards:
			s[1].y += 480.0 * delta
			s[0] += s[1] * delta
			if s[0].y > -2.0:
				s[0].y = -2.0
				s[1] *= Vector2(0.45, -0.3)
	queue_redraw()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	if phase == 1:
		return
	var want := "%s_%d" % [_base(), phase]
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		var on := sprite.is_playing()
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)
		if not on:
			sprite.pause()


func _bar_height() -> float:
	return 120.0


func is_open() -> bool:
	return _move in ["tilt", "stuck", "tired"]


# ---------- ふだんの動きと、技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -6.0:
		_behind += delta
		if _behind > [0.0, 0.5, 0.2, 0.1][phase]:
			_behind = 0.0
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 72.0 * _size and _behind == 0.0:
		var speed: float = move_speed * [1.0, 1.0, 1.9, 2.4][phase]
		velocity.x = move_toward(velocity.x, facing * speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	var m := _choose(dist)
	if m == "":
		return
	_last = m
	var a := _find_attack(m)
	if a != null:
		_begin(a)
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	if _special <= 0.0:
		var s: Array = [[], ["cast", "run"], ["plant", "leap"], ["float", "dash", "plant"]][phase]
		s.erase(_last_special)
		_last_special = s.pick_random()
		_special = special_every * [1.0, 1.0, 0.9, 0.8][phase]
		return _last_special
	var list: Array[String] = []
	for a in attacks:
		if (phase == 1) == not a.anim.ends_with("_2") and dist <= a.use_range and dist >= a.min_range:
			list.append(a.anim)
	if phase == 1 and dist > 170.0 * _size:
		list.append("cast")
	if phase == 3 and dist > 90.0 * _size:
		list.append("leap")
	if list.size() > 1:
		list.erase(_last)
	return list.pick_random() if not list.is_empty() else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _boss_attack(delta: float) -> void:
	var a := _attack
	if a.anim == "slash_2":
		# 2回斬り：間では当たらない。2回目の前に ふり向く
		if _t >= 0.54 and _t - delta < 0.54:
			_hit_done = true
			if phase == 3 and _player_alive():
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
		if _t >= 0.8 and _t - delta < 0.8:
			_hit_done = false
			Game.sfx("swing_heavy", -4.0)
	super._boss_attack(delta)
	if state == State.ATTACK and a.anim == "stomp" and _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx("slam", 1.0)
		_shake(6.0)
		_spawn_shockwaves()


func _shake(k: float) -> void:
	if _player_alive():
		player.shake(k)


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_hit = false
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"cast":
			sprite.play("cast")
		"run":
			sprite.play("roar")
			EnemyVoice.play(self, "alert", true)
		"tilt", "tired":
			sprite.play("stagger" if phase == 1 else "stagger_%d" % phase)
			Game.sfx("clang", -2.0)
		"leap":
			sprite.play("leap_2")
			sprite.pause()
		"plant":
			sprite.play("plant_2")
			EnemyVoice.play(self, "attack", true)
		"stuck":
			sprite.play("stagger_%d" % phase)
		"float":
			sprite.play("float")
			_side = 1 if randf() < 0.5 else -1
			EnemyVoice.play(self, "alert", true)
			call_out("つららの雨", "床の輪が出ない すきまへ", Color(0.7, 0.9, 1.0))
		"dash":
			sprite.play("dash")
			sprite.pause()
			_aim_dash()


func _do_move(delta: float) -> void:
	if not _move in ["run", "leap", "dash"]:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"cast": _cast()
		"run": _run(delta)
		"leap": _leap()
		"plant": _plant()
		"float": _float()
		"dash": _dash()
		"tilt":
			if _t >= 2.1:
				_end_move()
		"stuck":
			if _t >= (1.3 if phase == 2 else 0.9):
				_end_move()
		"tired":
			if _t >= 1.9:
				_end_move()


## 氷の槍を3本ずつ。2回つづける
func _cast() -> void:
	if _count < 2 and _t >= CAST_AT + _count * 0.62:
		_count += 1
		var from := global_position + Vector2(facing * 58.0, -88.0) * _size
		var aim := Vector2(facing, 0.3)
		if _player_alive():
			aim = player.global_position + Vector2(0, -16) - from
		for i in 3:
			IceLance.make(get_parent(), from, aim.normalized().rotated((i - 1) * 0.2) * 310.0, lance_damage * power)
		Game.sfx("swing_heavy", -6.0)
		if _count == 1:
			sprite.set_frame_and_progress(1, 0.0)
	if _t >= CAST_AT + 1.15:
		_end_move()


## 玉座ごと突進。壁にぶつかると かたむく
func _run(delta: float) -> void:
	if _t < RUN_AT:
		velocity.x = -facing * 24.0
		return
	if _t - delta < RUN_AT:
		sprite.play("walk")
		sprite.speed_scale = 2.6
	velocity.x = move_toward(velocity.x, facing * 340.0, 1500.0 * delta)
	if _player_alive() and not _hit:
		var to := player.global_position - global_position
		if absf(to.x + facing * -8.0 * _size) < 46.0 * _size and to.y > -110.0 * _size and to.y < 14.0 * _size:
			_hit = player.take_hit(run_damage * power, global_position.x - facing * 10.0, 270.0, true)
	var end := global_position.x <= arena_left + 6.0 if facing < 0 else global_position.x >= arena_right - 6.0
	if end or is_on_wall() or _t > 3.4:
		sprite.speed_scale = 1.0
		velocity.x = 0.0
		Game.sfx("slam", 1.0)
		_shake(7.0)
		_start_move("tilt")


func _leap() -> void:
	if _t < JUMP_AT:
		sprite.frame = 0
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 1
		Game.sfx("swing_heavy", 0.0)
		var x := global_position.x + facing * 110.0
		if _player_alive():
			x = player.global_position.x
		x = clampf(x - facing * 34.0 * _size, arena_left + 24.0, arena_right - 24.0)
		velocity = Vector2((x - global_position.x) / AIR, -gravity * AIR * 0.5)
		return
	if _t > JUMP_AT + 0.2 and is_on_floor() and _count == 0:
		_count = 1
		velocity.x = 0.0
		sprite.play("slam_%d" % phase)
		Game.sfx("slam", 1.0)
		_shake(7.0)
		_spawn_shockwaves()
		if _player_alive():
			var to := player.global_position - global_position
			if absf(to.x - facing * 34.0 * _size * _size) < 66.0 * _size and absf(to.y) < 46.0 * _size:
				player.take_hit(leap_damage * power, global_position.x, 250.0, true)
		_t = 10.0
	if _count == 1 and _t > 10.55:
		_end_move()


## 剣を床にさす：とげが左右へ走る。もう1回、少しおくれて走る
func _plant() -> void:
	if _count < 2 and _t >= PLANT_AT + _count * 0.72:
		_count += 1
		Game.sfx("slam", -1.0)
		_shake(4.0)
		var at := global_position + Vector2(facing * 34.0, 0) * _size
		for dir: float in [-1.0, 1.0]:
			var room := (arena_right - at.x if dir > 0.0 else at.x - arena_left) / 30.0
			FrostSpikes.row(get_parent(), at + Vector2(dir * 16.0, 0), dir, clampi(int(room), 1, 12), spike_damage * power, {"warn": 0.3, "life": 0.28}, 30.0, 0.075)
	if _t >= PLANT_AT + 1.25:
		_start_move("stuck")


## つららの雨：はしから順に落ちる。2か所だけ すきまがある
func _float() -> void:
	if _count < 2 and _t >= 0.5 + _count * 1.75:
		var n := int((arena_right - arena_left) / 42.0) + 1
		var safe := randi_range(1, n - 3)
		if _player_alive():
			# すきまは、走れば間に合う所に作る
			var near := int((player.global_position.x - arena_left) / 42.0)
			safe = clampi(near + ([-3, 2] as Array).pick_random(), 1, n - 3)
		for i in n:
			if i == safe or i == safe + 1:
				continue
			var order := i if _side > 0 else n - 1 - i
			var h := JudgingHand.make(get_parent(), Vector2(arena_left + 21.0 + i * 42.0, global_position.y), icicle_damage * power, JudgingHand.ICICLE)
			h.delay = order * 0.045
		_side = -_side
		_count += 1
		Game.sfx("clang", -4.0)
	if _t >= 4.0:
		_end_move()


func _aim_dash() -> void:
	_hit = false
	_dash_from = global_position.x
	var dir := float(facing)
	if _player_alive():
		dir = 1.0 if player.global_position.x >= global_position.x else -1.0
	_set_facing(int(dir))
	var reach := 200.0
	if _player_alive():
		reach = clampf(absf(player.global_position.x - global_position.x) + 120.0, 170.0, 420.0)
	_dash_to = clampf(global_position.x + dir * reach, arena_left + 10.0, arena_right - 10.0)


func _dash() -> void:
	var u := _t - _count * (DASH_WARN + DASH_TIME)
	if u < DASH_WARN:
		sprite.frame = 0
		velocity.x = 0.0
		return
	if u < DASH_WARN + DASH_TIME:
		if sprite.frame == 0:
			sprite.frame = 1
			Game.sfx("swing_heavy", 0.0)
		velocity.x = (_dash_to - _dash_from) / DASH_TIME
		if _player_alive() and not _hit:
			var to := player.global_position - global_position
			if absf(to.x - facing * 20.0 * _size) < 52.0 * _size and to.y > -64.0 * _size and to.y < 14.0 * _size:
				_hit = player.take_hit(dash_damage * power, global_position.x - facing * 20.0, 180.0, true)
		return
	velocity.x = 0.0
	_count += 1
	if _count >= 3:
		_start_move("tired")
	else:
		sprite.frame = 0
		_aim_dash()


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")


# ---------- 姿が変わる ----------
func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	_long_roar = true
	_special = 1.5
	_last_special = "leap" if new_phase == 2 else "plant"
	sprite.play("rise" if new_phase == 2 else "burst")
	Game.sfx("clang", 4.0)
	_shards.clear()
	for i in (40 if new_phase == 2 else 22):
		_shards.append([Vector2(randf_range(-44, 26), randf_range(-130, -20)), Vector2(randf_range(-190, 190), randf_range(-230, 10)), ICE.pick_random(), randf_range(2.5, 7.0)])
	_shard_t = -0.55 if new_phase == 2 else -0.25


func _boss_roar(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _t >= (1.7 if _long_roar else 0.9):
		_long_roar = false
		_enter(State.CHASE)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"":
			if state == State.ATTACK and _attack.anim == "slash_2" and _t > 0.56 and _t < 0.8:
				return 0.35 + 0.4 * (_t - 0.56) / 0.24
			return super._tell()
		"cast":
			left = CAST_AT + _count * 0.62 - _t if _count < 2 else -1.0
		"run":
			left = RUN_AT - _t
		"leap":
			left = JUMP_AT - _t
		"plant":
			left = PLANT_AT + _count * 0.72 - _t if _count < 2 else -1.0
		"dash":
			left = DASH_WARN - (_t - _count * (DASH_WARN + DASH_TIME))
	return 0.35 + 0.4 * (1.0 - left / 0.32) if left > 0.0 and left < 0.32 else 0.0


func _tell_red() -> bool:
	return _move != "cast" if _move != "" else super._tell_red()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


# ---------- 突進の線・落ちてくる影・くだけた氷 ----------
func _draw() -> void:
	if _move == "dash" and _t - _count * (DASH_WARN + DASH_TIME) < DASH_WARN:
		var k := clampf((_t - _count * (DASH_WARN + DASH_TIME)) / DASH_WARN, 0.0, 1.0)
		var far := _dash_to - global_position.x
		draw_rect(Rect2(minf(0.0, far), -2.0, absf(far), 4.0), Color(1.0, 0.25, 0.2, 0.3 + 0.5 * k))
		draw_rect(Rect2(minf(0.0, far * k), -1.0, absf(far * k), 2.0), Color(1.0, 0.85, 0.8, 0.9))
	if _move == "leap" and _move_flag and _count == 0:
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), global_position + Vector2(0, 260), 1))
		if not hit.is_empty():
			draw_set_transform(hit.position - global_position + Vector2(facing * 34.0, 0) * _size, 0.0, Vector2(1.0, 0.18))
			draw_circle(Vector2.ZERO, 58.0 * _size, Color(0.6, 0.08, 0.1, 0.45))
			draw_set_transform(Vector2.ZERO)
	if _shard_t > 0.0 and _shard_t < 1.8:
		for i in _shards.size():
			var s: Array = _shards[i]
			var r: Vector2 = Vector2.from_angle(_shard_t * 5.0 + i) * float(s[3])
			draw_colored_polygon(PackedVector2Array([s[0] + r * 1.3, s[0] + r.orthogonal() * 0.5, s[0] - r]), Color(s[2], clampf((1.8 - _shard_t) * 2.0, 0.0, 1.0)))


## とび上がる体。着地は防御できないので、落ちる間は入れない
func _body_danger() -> float:
	return leap_damage if _move == "leap" and _move_flag and _count == 0 and velocity.y < 0.0 else super._body_danger()
