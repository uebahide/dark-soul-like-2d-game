class_name DrownedOctopus
extends Boss
## 溺れ首の大ダコ（第2ワールド・ステージ2のボス）。のみこんだ船乗りの顔が、頭の中でまだ口を動かしている。
##   たたきつけ（slam。赤）：長い足を ふりあげて、床にたおす。とびこえる → 足が のびたまま（攻めどき）
##   足を斬りつづけると、斬り落とせる → 本体がくずれる（_on_stagger）。足は しばらくすると はえてくる
##   かみつき（bite。黄）・墨（ink）：黒い水たまりの中では足がおそくなる
##   床から足（under。赤）：足もとの輪から 突き出す・水夫なげ（corpse。黄）
## 第2形態：頭の顔が目をあける。たたきつけが2回つづき、天井にはりついて ふってくる（drop。赤）
## 絵は tools/art/monsters/drowned_octopus.py（_2 のついた動きが第2形態）、足は octo_arm.gd、強さの数字は tools/build_enemies.gd

@export_group("溺れ首の大ダコ")
@export var slam_damage := 22.0
@export var under_damage := 16.0
@export var ink_damage := 9.0
@export var corpse_damage := 18.0
@export var drop_damage := 26.0
@export var arm_hp := 110.0             ## 足を斬り落とすまでのダメージ
@export var arm_back := 15.0            ## 足がはえてくるまでの秒数
@export var arm_bonus := 1.25
@export var lie_time := 1.5
@export var special_every := 4.6

const RAISE := 0.72         ## ふりあげてから落ちるまで
const REACH := 205.0
const SPEW_AT := 0.44
const THROW_AT := 0.62
const LEAP := 0.42
const HANG := 1.15          ## 天井にいる時間
const FALL := 0.2
const LAND := 1.6

var arms: Array[OctoArm] = []
var _part: EnemyPart
var _arm_dmg: Array[float] = [0.0, 0.0]
var _gone: Array[float] = [0.0, 0.0]        # 足がはえてくるまでの残り時間
var _arm := 0
var _dir := 1
var _slams := 0
var _count := 0
var _special := 3.0
var _last := ""
var _last_special := ""
var _clock := 0.0
var _corpse := Sprite2D.new()
static var _hinted := false


func _ready() -> void:
	super._ready()
	for i in 2:
		var a := OctoArm.new()
		a.scale = Vector2.ONE * _size
		add_child(a)
		arms.append(a)
	move_child(arms[1], 0)          # 1本は体のうしろ
	_part = EnemyPart.make(self, Vector2(REACH - 40.0, 26.0), arm_bonus)
	_part.on_hit = _arm_hit
	_corpse.texture = ThrownCorpse.TEX
	_corpse.visible = false
	add_child(_corpse)
	_rest()
	for a in arms:
		a.snap_to_goal()


func _physics_process(delta: float) -> void:
	_clock += delta
	if active:
		_special -= delta
	super._physics_process(delta)
	_sync_look()
	for i in 2:
		if _gone[i] > 0.0 and state != State.DEAD:
			_gone[i] = maxf(0.0, _gone[i] - delta)
			if _gone[i] == 0.0:
				_arm_dmg[i] = 0.0
		arms[i].cut = move_toward(arms[i].cut, 1.0 if _gone[i] > 0.0 else 0.0, delta * (30.0 if _gone[i] > 0.0 else 1.2))
	if not _move in ["slam", "corpse", "drop", "under"]:
		_rest()
	var up := visuals.position.y
	for i in 2:
		arms[i].position.y = up
		arms[i].modulate = visuals.modulate * (Color(1.6, 0.75, 0.7) if i == _arm and _move == "slam" and _tell() > 0.0 else Color.WHITE)
	queue_redraw()


## ふだんの足：体の左右で ゆっくりうねる
func _rest() -> void:
	var low := 1.0 if state in [State.HURT, State.DEAD] else 0.0
	for i in 2:
		var s := float(facing) * (1.0 if i == 0 else -1.0)
		var w := sin(_clock * 1.7 + i * 2.0)
		arms[i].speed = 6.0
		arms[i].wave = 5.0 - 3.0 * low
		var root := Vector2(s * 20.0, -36.0 + 14.0 * low)
		arms[i].goal = [root, root + Vector2(s * 34.0, -34.0 + w * 8.0).lerp(Vector2(s * 40, 6), low),
			root + Vector2(s * (74.0 + w * 6.0), -86.0).lerp(Vector2(s * 80, 26), low), root + Vector2(s * (62.0 - w * 12.0), -46.0 - w * 10.0).lerp(Vector2(s * 122, 16), low)]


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
	return 150.0


# ---------- 技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if dist > 20.0 * _size:
		_set_facing(1 if to >= 0.0 else -1)
	if dist > 84.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.35), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor():
		return
	var m := _choose(dist)
	if m == "":
		return
	_last = m
	if m == "bite":
		_begin(_find_attack("bite"))
	else:
		_start_move(m)


func _choose(dist: float) -> String:
	if _special <= 0.0:
		var s: Array = ["ink", "under", "corpse"] if phase == 1 else ["ink", "under", "corpse", "drop", "drop"]
		while s.has(_last_special):
			s.erase(_last_special)
		_last_special = s.pick_random()
		_special = special_every * (1.0 if phase == 1 else 0.8) * randf_range(0.85, 1.15)
		return _last_special
	var list: Array[String] = []
	if dist < (REACH - 20.0) * _size and _free_arm() >= 0:
		list.append("slam")
	if dist < 92.0 * _size:
		list.append("bite")
	if list.size() > 1 and randf() < 0.7:
		list.erase(_last)
	if list.is_empty() and dist < REACH * _size:
		list.append("under")
	return list.pick_random() if not list.is_empty() else ""


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _free_arm() -> int:
	for i in 2:
		if _gone[i] == 0.0 and arms[i].cut < 0.1:
			return i
	return -1


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"slam":
			_slams = 0
			_raise_arm(_free_arm())
			EnemyVoice.play(self, "attack", true)
			if not _hinted:
				_hinted = true
				Game.banner.emit("長い足は 斬り落とせる", "たおれた足を 斬りつづけよう", Color(1.0, 0.7, 0.6))
		"ink":
			sprite.play("ink")
		"under":
			sprite.play("under")
			Game.sfx("land", -4.0)
		"corpse":
			sprite.play("raise")
			_arm = maxi(_free_arm(), 0)
			_corpse.visible = true
			EnemyVoice.play(self, "attack", true)
		"drop":
			sprite.play("leap")
			EnemyVoice.play(self, "alert", true)


func _raise_arm(i: int) -> void:
	_arm = maxi(i, 0)
	_t = 0.0
	_move_flag = false
	_dir = facing
	if _player_alive():
		_dir = 1 if player.global_position.x >= global_position.x else -1
		_set_facing(_dir)
	sprite.play("raise")


func _do_move(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"slam": _slam()
		"ink": _ink()
		"under": _under()
		"corpse": _throw()
		"drop": _drop(delta)


func _slam() -> void:
	var a := arms[_arm]
	var d := float(_dir)
	var root := Vector2(d * 20.0, -40.0)
	if _t < RAISE:
		# 高く ふりあげる
		a.speed = 9.0
		a.wave = 6.0
		var back := clampf((_t - RAISE + 0.25) / 0.25, 0.0, 1.0) * 26.0
		a.goal = [root, root + Vector2(d * 6.0 - d * back, -62.0), root + Vector2(d * 12.0 - d * back, -122.0), root + Vector2(d * 62.0 - d * back * 2.0, -146.0)]
		return
	a.speed = 34.0
	a.wave = 1.5
	a.goal = [root, Vector2(d * 74.0, -50.0), Vector2(d * 118.0, -8.0), Vector2(d * REACH, -9.0)]
	if not _move_flag and _t >= RAISE + 0.09:
		_move_flag = true
		Game.sfx("slam", 1.0)
		_part.position = Vector2(d * (REACH + 40.0) * 0.5, -13.0) * _size
		_part.on = true
		if _player_alive():
			player.shake(6.0)
			var to := player.global_position - global_position
			if to.x * d > 16.0 * _size and to.x * d < (REACH + 8.0) * _size and to.y > -24.0 * _size and to.y < 30.0 * _size:
				player.take_hit(slam_damage * power, global_position.x, 200.0, true)
	if phase >= 2 and _slams == 0 and _t >= RAISE + 0.35 and _other_arm() >= 0:
		_part.on = false
		_slams = 1
		_raise_arm(_other_arm())
		_t = 0.12
		return
	if _t >= RAISE + 0.09 + lie_time * (1.0 if phase == 1 else 0.8):
		_end_move()


func _other_arm() -> int:
	var o := 1 - _arm
	return o if _gone[o] == 0.0 and arms[o].cut < 0.1 else -1


## のびた足が斬られた
func _arm_hit(damage: float) -> void:
	_arm_dmg[_arm] += damage
	if _arm_dmg[_arm] < arm_hp or _gone[_arm] > 0.0 or hp <= 0.0:
		return
	_gone[_arm] = arm_back
	OctoArm.severed(get_parent(), global_position, arms[_arm].pts, _size)
	arms[_arm].cut = 1.0
	Game.sfx("slam", 0.0)
	Game.hitstop(0.12)
	EnemyVoice.play(self, "hurt", true)
	if _player_alive():
		player.shake(6.0)
	call_deferred("_collapse")


func _collapse() -> void:
	if state == State.DEAD or state == State.SPECIAL:
		return
	_cancel_move()
	_on_stagger(1.0, 0.0)


func _ink() -> void:
	if not _move_flag and _t >= SPEW_AT:
		_move_flag = true
		Game.sfx("magic", -4.0)
		var n := 4 if phase == 1 else 6
		for i in n:
			var v := Vector2(facing * (70.0 + 62.0 * i + randf_range(-12, 12)), -190.0 - randf_range(0, 40.0))
			InkBlob.make(get_parent(), global_position + Vector2(facing * 34.0, -46.0) * _size, v, ink_damage * power)
	if _t >= SPEW_AT + 0.65:
		_end_move()


func _under() -> void:
	for i in 2:
		var s := float(facing) * (1.0 if i == 0 else -1.0)
		arms[i].speed = 9.0
		arms[i].goal = [Vector2(s * 20, -36), Vector2(s * 40, -78), Vector2(s * 74, -60), Vector2(s * 70, 0)]
	var n := 3 if phase == 1 else 5
	if _count < n and _t >= 0.4 + _count * 0.42 and _player_alive():
		var x := player.global_position.x + player.velocity.x * 0.25
		OctoArm.burst(get_parent(), Vector2(clampf(x, arena_left, arena_right), global_position.y), under_damage * power)
		_count += 1
	if _t >= 0.4 + n * 0.42 + 0.7:
		_end_move()


func _throw() -> void:
	var a := arms[_arm]
	var d := float(facing)
	var root := Vector2(d * 20.0, -40.0)
	var n := 1 if phase == 1 else 2
	if _t < THROW_AT:
		a.speed = 9.0
		a.goal = [root, root + Vector2(-d * 20.0, -60.0), root + Vector2(-d * 40.0, -110.0), root + Vector2(-d * 66.0, -96.0)]
	else:
		a.speed = 26.0
		a.goal = [root, root + Vector2(d * 16.0, -50.0), root + Vector2(d * 60.0, -80.0), root + Vector2(d * 104.0, -56.0)]
	_corpse.position = a.tip() * _size
	_corpse.rotation = _t * 2.0
	if not _move_flag and _t >= THROW_AT + 0.05:
		_move_flag = true
		_corpse.visible = false
		_count += 1
		Game.sfx("swing_heavy", 0.0)
		var from := global_position + (root + Vector2(d * 60.0, -90.0)) * _size
		var x := from.x + d * 120.0
		if _player_alive():
			x = player.global_position.x + player.velocity.x * 0.2
		var air := 0.62
		ThrownCorpse.make(get_parent(), from, Vector2((x - from.x) / air, 105.0 / air - 0.5 * 560.0 * air), corpse_damage * power)
	if _t >= THROW_AT + 0.45:
		if _count < n:
			_t = 0.1
			_move_flag = false
			_corpse.visible = true
			if _player_alive():
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
		else:
			_end_move()


## 天井へ とびあがって、上から ふってくる
func _drop(delta: float) -> void:
	for i in 2:
		var s := float(facing) * (1.0 if i == 0 else -1.0)
		var r := Vector2(s * 20, -36)
		arms[i].speed = 12.0
		arms[i].goal = [r, r + Vector2(s * 40, -30), r + Vector2(s * 70, -70), r + Vector2(s * 100, -104)]
	if _t < LEAP:
		return
	var u := _t - LEAP
	if u < HANG:
		if collision_layer != 0:
			collision_layer = 0
			Game.sfx("jump", 0.0)
		visuals.position.y = maxf(-420.0, visuals.position.y - 1500.0 * delta)
		if u > 0.25 and u < HANG - 0.4 and _player_alive():
			global_position.x = move_toward(global_position.x, clampf(player.global_position.x, arena_left + 30.0, arena_right - 30.0), 420.0 * delta)
		return
	u -= HANG
	if u < FALL:
		_play("fall")
		visuals.position.y = lerpf(-420.0, 0.0, u / FALL)
		return
	if not _move_flag:
		_move_flag = true
		visuals.position.y = 0.0
		collision_layer = 4
		sprite.play("land")
		Game.sfx("slam", 4.0)
		_spawn_shockwaves()
		if _player_alive():
			player.shake(10.0)
			var to := player.global_position - global_position
			if absf(to.x) < 72.0 * _size and to.y > -110.0 * _size and to.y < 30.0 * _size:
				player.take_hit(drop_damage * power, global_position.x, 260.0, true)
	if u >= FALL + LAND:
		_end_move()


func _end_move() -> void:
	_part.on = false
	super._end_move()
	sprite.play("idle")


func _cancel_move() -> void:
	_part.on = false
	_corpse.visible = false
	visuals.position.y = 0.0
	collision_layer = 4
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.6
	_last_special = "ink"
	super._start_phase(new_phase)


func _finish_death(dir: float) -> void:
	_part.on = false
	_corpse.visible = false
	visuals.position.y = 0.0
	super._finish_death(dir)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"slam": left = RAISE - _t
		"ink": left = SPEW_AT - _t
		"corpse": left = THROW_AT - _t
		"drop": left = LEAP + HANG - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["slam", "drop"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "drop" and _move_flag


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "drop" and not _move_flag and _t > LEAP:
		return false
	if is_open():
		damage *= 1.35
	return super.take_hit(damage, from_x, poise_damage, knockback)


## 床のしるし：たたきつけの落ちる所と、天井からの影
func _draw() -> void:
	if _move == "slam" and _t < RAISE:
		var k := _t / RAISE
		draw_rect(Rect2(minf(_dir * 20.0, _dir * REACH) * _size, -2.0, (REACH - 20.0) * _size, 3.0), Color(1.0, 0.25, 0.2, 0.15 + 0.5 * k))
	elif _move == "drop" and _t > LEAP and not _move_flag:
		var k := clampf((_t - LEAP) / HANG, 0.0, 1.0)
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.16))
		draw_circle(Vector2.ZERO, (26.0 + 48.0 * k) * _size, Color(0.02, 0.0, 0.04, 0.3 + 0.5 * k))
		draw_arc(Vector2.ZERO, 74.0 * _size, 0.0, TAU, 40, Color(1.0, 0.3, 0.25, 0.2 + 0.7 * k), 3.0)
		draw_set_transform(Vector2.ZERO)
