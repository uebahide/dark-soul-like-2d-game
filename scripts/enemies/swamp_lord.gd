class_name SwampLord
extends Boss
## 村を背おう沼の主（第3ワールド・ステージ1のボス）。しずんだ村を 背中にのせた ひきがえる。舌の先は のみこまれた女の人。
##   前足（claw。黄）
##   舌の女（lash。赤）：女の人が まっすぐ とびついてくる。そのあと 床にのびて動けない（open）＝攻めどき。女の人も斬れる
##   とびのり（hop。黄）：とびあがって おしつぶす。落ちると左右に衝撃波
##   毒の雨（rain）：毒のかたまりを ばらまく。落ちた所に しばらく毒がのこる
##   すいこみ（inhale。赤）：息をすって引きよせ、のみこむ。はなれて しのげば、むせて攻めどき
##   なき声（croak。黄）：のどを ふくらませて、音の輪を出す。盾か ローリング
## 第2形態：女の人が 口から出たままになり、舌は2回つづく。家から子ガエルが出る。
##   沼にもぐる（sink。赤）：背中の木だけを見せて近づき、足もとから とび出す
## 絵は tools/art/monsters/swamp_lord.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("村を背おう沼の主")
@export var lash_damage := 17.0
@export var hop_damage := 19.0
@export var wave_damage := 12.0
@export var poison_damage := 6.0
@export var swallow_damage := 22.0
@export var croak_damage := 12.0
@export var rise_damage := 20.0
@export var child_damage := 7.0
@export var pull_speed := 96.0
@export var special_every := 3.0
@export var open_time := 2.0
@export var open_bonus := 1.4

const LASH := 0.4
const CROUCH := 0.5
const SPIT := 0.36
const BREATH := 0.55
const PULL := 1.6
const CROAK := 0.52
const SINK := 0.5
const RISE_WARN := 0.55
const POISON := Color(0.38, 1.7, 0.75)

var _special := 1.6
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
var _sink_wait := 0.0
var _part: EnemyPart        # 舌の先の女の人（ここも斬れる）


func _ready() -> void:
	super._ready()
	_part = EnemyPart.make(self, Vector2(96, 44))


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
		_sink_wait -= delta
	super._physics_process(delta)
	_sync_look()
	_part.position = Vector2(facing * 140.0, -30.0) * _size
	_part.on = is_open() or state == State.HURT or (_move == "lash" and _t > LASH)


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("_2" if phase >= 2 else "")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


func _bar_height() -> float:
	return 210.0


# ---------- 技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -10.0:
		_behind += delta
		if _behind > (0.5 if phase == 1 else 0.3):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 105.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.4), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif dist < 122.0 * _size:
		_begin(_find_attack("claw"))


func _choose(dist: float) -> String:
	if phase >= 2 and _sink_wait <= 0.0:
		_last_special = "sink"
		return "sink"
	var s: Array = ["hop", "rain", "croak", "inhale", "lash", "lash"]
	if dist > 200.0 * _size:
		s = ["hop", "rain", "inhale"]
	while s.has(_last_special) and s.size() > 1:
		s.erase(_last_special)
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_hit = false
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"lash":
			_count = 0
			sprite.play("lash")
			EnemyVoice.play(self, "attack", true)
		"hop":
			_count = 0
			sprite.play("crouch")
		"rain": sprite.play("spit")
		"inhale":
			sprite.play("inhale")
			Game.sfx("swing_heavy", -4.0)
		"croak": sprite.play("croak")
		"sink":
			_count = 0
			_sink_wait = 11.0
			sprite.play("sink")
			EnemyVoice.play(self, "alert", true)
		"open":
			sprite.play("stagger")
			_rest(open_time)


func _rest(more := 0.0) -> void:
	_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + more


func _do_move(delta: float) -> void:
	if not (_move in ["hop", "sink"]):
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"lash": _lash()
		"hop": _hop()
		"rain": _rain()
		"inhale": _inhale(delta)
		"croak": _croak()
		"sink": _sink(delta)
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.85):
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool, push := 220.0) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > 20.0:
		return false
	return player.take_hit(damage * power, global_position.x, push, red)


func _lash() -> void:
	if not _move_flag and _t >= LASH:
		_move_flag = true
		Game.sfx("swing_heavy", 0.0)
	if _t >= LASH and _t < LASH + 0.16 and not _hit:
		_hit = _strike(20.0, 212.0, 56.0, lash_damage, true)
	if _t >= LASH + 0.42:
		if phase >= 2 and _count == 0 and _player_alive():
			# もう1回。向きも なおす
			_count = 1
			_move_flag = false
			_hit = false
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
			_t = 0.12
			sprite.play("lash_2")
			sprite.set_frame_and_progress(1, 0.0)
			return
		_start_move("open")


func _hop() -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= CROUCH:
				_count = 1
				var air := 0.86
				var goal := clampf(player.global_position.x if _player_alive() else global_position.x, arena_left + 50.0, arena_right - 50.0)
				velocity = Vector2((goal - global_position.x) / air, -gravity * air * 0.5)
				sprite.play("leap")
				Game.sfx("swing_heavy", 0.0)
		1:
			if _t > CROUCH + 0.2 and is_on_floor():
				_count = 2
				_land(hop_damage, 88.0 * _size)
		2:
			velocity.x = 0.0
			if _t >= 0.75:
				_end_move()
				_rest()


func _land(damage: float, wide: float) -> void:
	_t = 0.0
	velocity.x = 0.0
	sprite.play("land")
	Game.sfx("slam", 2.0)
	if not _player_alive():
		return
	player.shake(9.0)
	var to := player.global_position - global_position
	if absf(to.x) < wide and to.y > -60.0 * _size:
		player.take_hit(damage * power, global_position.x, 240.0, false)
	for dir in [-1, 1]:
		var s := shockwave.instantiate()
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(dir * 90.0, 0.0) * _size
		s.modulate = POISON         # 毒のしぶき
		s.launch(Vector2(dir, 0), wave_damage * power)


func _rain() -> void:
	if not _move_flag and _t >= SPIT:
		_move_flag = true
		Game.sfx("magic", -3.0)
		var from := global_position + Vector2(facing * 74.0, -104.0) * _size
		var n := 4 if phase == 1 else 6
		var px := player.global_position.x if _player_alive() else global_position.x + facing * 120.0
		for i in n:
			# ねらった場所に 落ちるように、横の速さを決める（重さ520・落ちる速さは330まで）
			var up := randf_range(170.0, 250.0)
			var time := up / 520.0 + 0.66
			var goal := px + (i - (n - 1) * 0.5) * 52.0 + randf_range(-10.0, 10.0)
			var f := FirePatch.make(get_parent(), from, poison_damage * power, {"vel": Vector2((goal - from.x) / (time + up / 700.0), -up), "width": 17.0, "life": 2.6, "warn": 0.35})
			f.modulate = POISON
		if phase >= 2:
			_children(2)
	if _t >= SPIT + 0.75:
		_end_move()
		_rest()


## 背中の家から、子ガエルが とび出す
func _children(n: int) -> void:
	for i in n:
		if get_tree().get_nodes_in_group("swamp_brood").size() < 5:
			SwampBrood.make(get_parent(), global_position + Vector2(-facing * (i * 60.0), -118.0) * _size, Vector2(randf_range(-90.0, 90.0), -170.0), "toad", child_damage * power)


func _inhale(delta: float) -> void:
	queue_redraw()
	if _move_flag:
		if _t > 0.5:
			_end_move()
			_rest()
		return
	if _t > BREATH and _player_alive():
		var to := player.global_position - global_position
		var gap := to.x * facing
		if gap > 60.0 * _size and gap < 280.0 * _size:
			player.move_and_collide(Vector2(-facing * pull_speed * (1.0 if phase == 1 else 1.12) * delta, 0))
		if gap > -10.0 * _size and gap < 88.0 * _size and absf(to.y) < 70.0 * _size:
			_strike(-20.0, 100.0, 70.0, swallow_damage, true, 260.0)
			_move_flag = true
			_t = 0.0
			sprite.play("gulp")
			Game.sfx("clang", -2.0)
			return
	if _t > BREATH + PULL:
		_start_move("open")         # むせる


## すいこむ風
func _draw() -> void:
	if _move != "inhale" or _move_flag:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _size)
	var a := minf(1.0, _t / BREATH)
	for i in 14:
		var u := fmod(_t * 1.3 + i * 0.381, 1.0)
		var x := lerpf(270.0, 80.0, u)
		var y := -44.0 + (fmod(i * 23.7, 90.0) - 50.0) * (1.0 - u * 0.75)
		draw_line(Vector2(facing * x, y), Vector2(facing * (x + 20.0), y + (y + 44.0) * 0.1), Color(0.78, 0.9, 0.6, 0.65 * a * sin(u * PI)), 1.6)


func _croak() -> void:
	if _t >= CROAK and not _move_flag:
		_move_flag = true
		_ring()
	if phase >= 2 and not _hit and _t >= CROAK + 0.55:
		_hit = true
		_ring()
	if _t >= CROAK + (0.7 if phase == 1 else 1.0):
		_end_move()
		_rest()


func _ring() -> void:
	SoundRing.make(get_parent(), global_position + Vector2(facing * 70.0, -40.0) * _size, croak_damage * power, 280.0, 215.0).modulate = Color(0.7, 1.15, 0.6)
	EnemyVoice.play(self, "attack", true)


func _sink(delta: float) -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= SINK:
				_count = 1
				_t = 0.0
				collision_layer = 0
		1:      # 背中の木だけを見せて 近づく
			var to := player.global_position.x - global_position.x if _player_alive() else 0.0
			velocity.x = move_toward(velocity.x, signf(to) * (190.0 if absf(to) > 12.0 * _size else 0.0), 900.0 * delta)
			if (absf(to) < 14.0 * _size and _t > 0.7) or _t > 2.4:
				_count = 2
				_t = 0.0
				velocity.x = 0.0
				Game.sfx("bell", -8.0)
		2:      # 木がふるえたら にげる
			velocity.x = 0.0
			visuals.position.x = sin(_t * 70.0) * 2.5
			if _t >= RISE_WARN:
				visuals.position.x = 0.0
				_count = 3
				_t = 0.0
				collision_layer = 4
				velocity = Vector2(0, -250.0)
				sprite.play("leap")
				Game.sfx("slam", 1.0)
				EnemyVoice.play(self, "attack", true)
		3:
			if not _hit and _t < 0.25 and _player_alive() and absf(player.global_position.x - global_position.x) < 78.0 * _size:
				_hit = player.take_hit(rise_damage * power, global_position.x, 260.0, true)
			if _t > 0.2 and is_on_floor():
				_count = 4
				_land(0.0, 0.0)
		4:
			if _t >= 0.3:
				_start_move("open")


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")
	queue_redraw()


func _cancel_move() -> void:
	collision_layer = 4 if state != State.DEAD else 0
	visuals.position.x = 0.0
	super._cancel_move()
	queue_redraw()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.6
	_sink_wait = 0.0
	super._start_phase(new_phase)
	_children(3)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"lash": left = LASH - _t
		"hop": left = CROUCH - _t if _count == 0 else -1.0
		"rain": left = SPIT - _t
		"inhale": left = BREATH - _t if not _move_flag else -1.0
		"croak": left = CROAK - _t
		"sink": left = RISE_WARN - _t if _count == 2 else -1.0
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["lash", "inhale", "sink"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "sink" and _count in [1, 2]:
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


## とんでいる体
func _body_danger() -> float:
	return hop_damage if _move == "hop" and _count == 1 else 0.0
