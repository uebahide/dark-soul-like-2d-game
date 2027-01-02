class_name GraveHand
extends Enemy
## つかむ手：墓の土からのびる、巨大なうで。手のひらに目がある。歩かないが、土の中を動く。
## ・指だけ出して、草のふりをする（hide）。近づくと、いっきにのびる（rise）
## ・手を上げて、たたきつける（slam）。そのあと手が地面にのびたまま（flat）＝手のひらの目を斬る、攻めどき
## ・指をわきわきさせて つかみ（grab。赤い合図＝防御できない）、投げ飛ばす（hold）
## ・目を強く斬られるか、何度も斬られると、苦しんで（pain）土にもぐる（burrow）。
##   土がもり上がって主人公を追い（mound）、足もとでふるえて（burst）、つき出してくる
## 絵は tools/art/monsters/hand.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("つかむ手")
@export var wake_range := 78.0          ## 指だけの状態から、のびてくる距離
@export var flat_time := 1.3            ## たたきつけのあと、手が地面にのびている秒数
@export var eye_bonus := 1.8            ## その間に受けるダメージの倍率（目が弱点）
@export var throw_damage := 12.0        ## 投げられたときのダメージ
@export var erupt_damage := 15.0        ## 足もとから つき出したときのダメージ
@export var burst_time := 0.6           ## 土がふるえてから、つき出すまでの秒数（合図）
@export var dig_speed := 150.0          ## 土の中を動く速さ
@export var dig_range := 150.0          ## はじめの場所から、ここまで動ける

const MASH_NEED := 5                   # つかまれた時、投げられる前に A をこの回数 押すと ふりほどける
const RELEASE := 0.72                   # つかんでから投げるまでの秒数
## つかんでいるときの手のひらの場所［秒, 前へ, 上へ］。絵の hold に合わせてある
const PALM := [[0.0, 36.0, 28.0], [0.18, 22.0, 54.0], [0.5, 22.0, 54.0], [0.62, -24.0, 58.0], [0.72, 34.0, 46.0]]

var _mash := 0
var _mode := ""             # hide / rise / flat / lift_up / hold / pain / burrow / mound / burst
var _rooted := false
var _eye_hits := 0.0
var _dig_x := 0.0
var _thrown := false
var _palm_shape: CollisionShape2D


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	solid_body = false      # 地面から出た手。横を すり抜けられる
	# のびた手のひらの、当たり判定（たたきつけのあとだけ使う）
	_palm_shape = CollisionShape2D.new()
	_palm_shape.shape = RectangleShape2D.new()
	_palm_shape.shape.size = Vector2(56, 16) * _size
	_palm_shape.disabled = true
	add_child(_palm_shape)


func _exit_tree() -> void:
	_let_go()


func _set_mode(m: String, anim := "") -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim if anim != "" else m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if not _rooted:
		# 地面に着いたら、そこに根をはる
		if is_on_floor():
			_rooted = true
			collision_mask = 0
			home = global_position
			_set_mode("hide")
		return
	velocity = Vector2.ZERO
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_let_go()
	if state != State.ATTACK:
		_palm(false)
	super._ai(delta)
	velocity = Vector2.ZERO if state != State.DEAD else velocity


func _state_dead(delta: float) -> void:
	super._state_dead(delta)
	velocity = Vector2.ZERO


func _palm(on: bool) -> void:
	if _palm_shape.disabled == on:
		_palm_shape.position = Vector2(facing * 50.0, -9.0) * _size
		_palm_shape.set_deferred("disabled", not on)


func _do_mode(delta: float) -> void:
	match _mode:
		"hide":
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < wake_range and absf(to.y) < 60.0 * _size:
					EnemyVoice.play(self, "alert", true)
					_come_out()
		"rise":
			if _t >= 0.45:
				_calm(0.35)
		"flat":
			if _t >= flat_time:
				_palm(false)
				_set_mode("lift_up")
		"lift_up":
			if _t >= 0.3:
				_calm(0.6)
		"hold":
			_do_hold(delta)
		"pain":
			if _t >= 0.55:
				Game.sfx("land", -6.0)
				_set_mode("burrow")
				set_deferred("collision_layer", 0)
		"burrow":
			if _t >= 0.5:
				_dig_x = _pick_spot()
				_set_mode("mound")
		"mound":
			# 主人公の足もとへ向かう。地面のとぎれる所や、かべの中へは行かない
			if _t < 1.1 and _player_alive():
				_dig_x = _pick_spot()
			var next := move_toward(global_position.x, _dig_x, dig_speed * delta)
			if _spot_ok(next):
				global_position.x = next
			if (absf(global_position.x - _dig_x) < 2.0 and _t > 0.5) or _t > 1.8 or not _spot_ok(next):
				_set_mode("burst")
				Game.sfx("step", -2.0)
		"burst":
			visuals.position.x = sin(_t * 70.0) * 1.0
			if _t >= burst_time:
				visuals.position.x = 0.0
				_erupt()


func _come_out() -> void:
	_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("rise")
	Game.sfx("land", -6.0)


func _erupt() -> void:
	set_deferred("collision_layer", 4)
	_eye_hits = 0.0
	if _player_alive():
		var to := player.global_position - global_position
		if absf(to.x) < 20.0 * _size and absf(to.y) < 50.0 * _size:
			player.take_hit(erupt_damage * power * (1.4 if elite else 1.0), global_position.x, 150.0, false)
	_come_out()


## 出る場所：主人公の足もと。だめなら、近い所から順にさがす
func _pick_spot() -> float:
	var want := clampf(player.global_position.x if _player_alive() else home.x, home.x - dig_range, home.x + dig_range)
	for k in 12:
		var x := move_toward(want, global_position.x, k * 14.0)
		if _spot_ok(x):
			return x
	return global_position.x


## 平らな地面があって、かべの中でもない場所か
func _spot_ok(x: float) -> bool:
	var space := get_world_2d().direct_space_state
	for dx in [-12.0, 0.0, 12.0]:
		var q := PhysicsPointQueryParameters2D.new()
		q.collision_mask = 1
		q.position = Vector2(x + dx, global_position.y - 10.0)
		if not space.intersect_point(q, 1).is_empty():
			return false
		q.collision_mask = 9
		q.position = Vector2(x + dx, global_position.y + 5.0)
		if space.intersect_point(q, 1).is_empty():
			return false
	return true


# ---------- 待つ・攻撃する ----------
func _state_idle(_delta: float) -> void:
	_play("idle")
	if _sees_player():
		_enter(State.CHASE)
	elif _t > 2.5:
		_set_mode("hide")       # 主人公が行ってしまったら、また土にかくれる


func _state_chase(_delta: float) -> void:
	if not _player_alive() or not _sees_player():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	_set_facing(1 if to.x >= 0.0 else -1)
	_play("idle")
	if _cooldown > 0.0 or absf(to.y) > sight_height:
		return
	var a := _pick_attack(absf(to.x))
	if a != null:
		_start_attack(a)
	elif _t > 1.6 and absf(to.x) > 84.0 * _size:
		# とどかない所にいる：土の中から追いかける
		_palm(false)
		_set_mode("burrow")
		set_deferred("collision_layer", 0)


func _state_attack(delta: float) -> void:
	var slam := _attack.anim == "slam"
	super._state_attack(delta)
	if state == State.SPECIAL or state == State.DEAD:
		return
	if slam and _t >= _attack.hit_from and _t - delta < _attack.hit_from:
		_palm(true)
		Game.sfx("land", 0.0)
		if player != null and is_instance_valid(player) and absf(player.global_position.x - global_position.x) < 160.0 * _size:
			player.shake(3.0)
	if slam and state == State.RECOVER:
		_palm(true)
		_set_mode("flat")


func _check_hit(a: AttackData) -> void:
	super._check_hit(a)
	if a.anim == "grab" and _hit_done and player.state == Player.State.HURT and not is_instance_valid(holder):
		holder = self
		_thrown = false
		_mash = 0
		sprite.z_index = 6       # 指が主人公の手前に来るように
		_set_mode("hold")


# ---------- つかんで投げる ----------
func _do_hold(delta: float) -> void:
	if not _thrown:
		if not _player_alive():
			_let_go()
			_calm(1.0)
			return
		# 持ち上げて にぎっている間（ゆっくり）に 連打すると、ふりほどける
		var squeeze := _t > 0.2 and _t < 0.5
		if squeeze:
			_t -= delta * 0.62
		sprite.speed_scale = 0.38 if squeeze else 1.0
		for b in ["attack", "heavy", "roll", "jump"]:
			if Input.is_action_just_pressed(b):
				_mash += 1
				visuals.position.x = 2.0 if _mash % 2 else -2.0
		MashMark.tell(player, float(_mash) / MASH_NEED)
		if _mash >= MASH_NEED:
			_shaken_off()
			return
		# 主人公を、手のひらの動きに合わせて運ぶ（かべにはめりこまない）
		var i := 0
		while i < PALM.size() - 2 and _t > PALM[i + 1][0]:
			i += 1
		var k := clampf((_t - PALM[i][0]) / (PALM[i + 1][0] - PALM[i][0]), 0.0, 1.0)
		var palm := Vector2(lerpf(PALM[i][1], PALM[i + 1][1], k) * facing, 22.0 - lerpf(PALM[i][2], PALM[i + 1][2], k)) * _size
		player.velocity = Vector2.ZERO
		var move := (global_position + palm - player.global_position).limit_length(900.0 * delta)
		var hit := player.move_and_collide(move)
		if hit != null:
			player.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		if player.state == Player.State.HURT:
			player._t = 0.0        # つかまれている間は動けない
		if _t >= RELEASE:
			_throw()
	elif _t >= 1.0:
		_calm(1.2)


## ふりほどかれた：手が苦しんで、土へもぐる（攻めどき）
func _shaken_off() -> void:
	_let_go()
	player._invincible = maxf(player._invincible if player._invincible < 2.0 else 0.0, 0.5)
	player.velocity = Vector2(facing * 90.0, -120.0)
	Game.sfx("foe_rush", -6.0)
	_suffer()


func _throw() -> void:
	_thrown = true
	if player._invincible < 2.0:
		player._invincible = 0.0
	player.take_hit(throw_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, true)
	# 前に穴があるときは、弱く投げる（投げられて即死しないように）
	var far := true
	for d in [40.0, 80.0, 120.0]:
		far = far and _floor_near(player.global_position.x + facing * d)
	if _player_alive():
		player.velocity = Vector2(facing * (290.0 if far else 40.0), -150.0)
	Game.sfx("foe_rush", -2.0)
	_let_go()


func _floor_near(x: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 20.0), Vector2(x, global_position.y + 70.0), 9)
	q.hit_from_inside = true
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _let_go() -> void:
	if holder == self:
		holder = null
		sprite.z_index = 0
	sprite.speed_scale = 1.0
	visuals.position.x = 0.0


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var was := _mode if state == State.SPECIAL else ""
	if was in ["burrow", "mound", "burst"]:
		return false
	if was == "flat":
		damage *= eye_bonus
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if not ok or state == State.DEAD:
		return ok
	if was == "hide":
		_come_out()
	elif was == "flat":
		_eye_hits += poise_damage
		if _eye_hits >= 3.0:
			_suffer()
	return ok


func _can_flinch(poise_damage: float) -> bool:
	return false if _mode != "" and state == State.SPECIAL else super._can_flinch(poise_damage)


## 目を斬られて苦しみ、土へもぐる
func _suffer() -> void:
	_palm(false)
	_eye_hits = 0.0
	_set_mode("pain")
	EnemyVoice.play(self, "hurt", true)


func _on_stagger(dir: float, knockback: float) -> void:
	_palm(false)
	super._on_stagger(dir, knockback)


func _finish_death(dir: float) -> void:
	_let_go()
	_palm(false)
	super._finish_death(dir)
	velocity = Vector2.ZERO


# ---------- 合図の光 ----------
func _tell() -> float:
	if _mode == "burst" and state == State.SPECIAL:
		return 0.3 + 0.4 * minf(_t / burst_time, 1.0)
	return super._tell()


func _tell_red() -> bool:
	return state == State.ATTACK and super._tell_red()
