class_name AbyssAngler
extends Boss
## 迷い灯の大口（第2ワールド・ステージ5のボス）。深海の底をはう 巨大なあんこう。灯の先は、いのる娘の形をした にせものの人。
##   かみつき（bite。黄）
##   いのり（lure。赤）：灯が強く光り、体が引きよせられる。口がとじる前に はなれるか、転がってくぐる
##   とびこみ（leap。黄）：高くとんで おしつぶす。落ちると左右に衝撃波
##   のみこんだ灯（spit）：追いかけてくる人の灯（lost_soul.gd）。斬れば消える
## 第2形態：灯が赤くなり、あたりを まっくらにする（dark。abyss_dark.gd）。3つの灯のうち、赤くまたたいた所から おそってくる
## 大きな技のあとは 灯が床に落ちて ぼんやりする（open）＝攻めどき
## 絵は tools/art/monsters/abyss_angler.py（_2 のついた動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("迷い灯の大口")
@export var swallow_damage := 22.0
@export var flop_damage := 21.0
@export var wave_damage := 13.0
@export var soul_damage := 11.0
@export var rush_damage := 21.0
@export var pull_speed := 92.0
@export var rush_speed := 350.0
@export var special_every := 3.4
@export var open_time := 2.0
@export var open_bonus := 1.45

const LURE := 0.6
const PULL := 1.5
const CROUCH := 0.55
const SPIT := 0.45
const LIGHTS := 0.55        # まっくらになって 灯が出るまで
const BLINK := 1.15         # 本物が 赤くまたたきはじめる
const STRIKE := 1.8         # おそってくる

var _special := 1.8
var _last_special := ""
var _count := 0
var _behind := 0.0
var _dark: AbyssDark
var _dark_wait := 0.0
var _start_x := 0.0


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
		_dark_wait -= delta
	super._physics_process(delta)
	_sync_look()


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
	if to * facing < -10.0:
		_behind += delta
		if _behind > (0.45 if phase == 1 else 0.25):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 110.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.5), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif dist < 132.0 * _size:
		_begin(_find_attack("bite"))


func _choose(dist: float) -> String:
	if phase >= 2 and _dark_wait <= 0.0:
		_last_special = "dark"
		return "dark"
	var s: Array = ["lure", "leap", "spit"]
	s.erase(_last_special)
	if dist > 230.0 * _size:
		s.erase("lure")
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


# ---------- 特別な動き ----------
func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"lure":
			sprite.play("lure")
			Game.sfx("magic", -4.0)
		"leap": sprite.play("crouch")
		"spit":
			sprite.play("spit")
			EnemyVoice.play(self, "attack", true)
		"dark":
			_dark_wait = 11.0
			sprite.play("idle")
			EnemyVoice.play(self, "alert", true)
			_dark = AbyssDark.make(get_parent())
			call_out("灯が消えた", "赤く またたいた灯から おそってくる", Color(1.0, 0.6, 0.5))
		"open":
			_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + open_time
			sprite.play("stagger")


func _do_move(delta: float) -> void:
	if not (_move in ["leap", "dark"]):
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"lure": _lure(delta)
		"leap": _leap()
		"spit": _spit()
		"dark": _do_dark(delta)
		"open":
			if _t >= open_time * (1.0 if phase == 1 else 0.85):
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > 20.0:
		return false
	return player.take_hit(damage * power, global_position.x, 230.0, red)


func _lure(delta: float) -> void:
	queue_redraw()
	if _t < LURE + PULL:
		if _t > LURE and _player_alive():
			var to := player.global_position.x - global_position.x
			if to * facing > 62.0 and absf(to) < 270.0 * _size:
				player.move_and_collide(Vector2(-facing * pull_speed * (1.0 if phase == 1 else 1.12) * delta, 0))
		return
	if not _move_flag:
		_move_flag = true
		sprite.play("bite")
		sprite.set_frame_and_progress(3, 0.0)
		Game.sfx("clang", 0.0)
		_strike(-10.0, 134.0, 62.0, swallow_damage, true)
	if _t > LURE + PULL + 0.4:
		_start_move("open")


## 引きよせる光の輪
func _draw() -> void:
	if _move != "lure" or _t > LURE + PULL:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _size)
	var o := Vector2(facing * 104.0, -52.0)
	var c := Color(0.55, 0.92, 1.0) if phase == 1 else Color(1.0, 0.45, 0.35)
	for i in 4:
		var u := fmod(_t * 0.9 + i * 0.25, 1.0)
		var r := 190.0 * (1.0 - u)
		var mid := 0.0 if facing > 0 else PI
		draw_arc(o, r + 8.0, mid - 0.75, mid + 0.75, 20, Color(c, 0.6 * sin(u * PI) * minf(1.0, _t / LURE)), 2.5)


func _leap() -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= CROUCH:
				_count = 1
				var air := 0.9
				var goal := clampf(player.global_position.x if _player_alive() else global_position.x, arena_left + 40.0, arena_right - 40.0)
				velocity = Vector2((goal - global_position.x) / air, -gravity * air * 0.5)
				sprite.play("leap")
				Game.sfx("swing_heavy", 0.0)
		1:
			if _t > CROUCH + 0.2 and is_on_floor():
				_count = 2
				_land()
		2:
			velocity.x = 0.0
			if _t >= 0.4:
				_start_move("open")


func _land() -> void:
	_t = 0.0
	velocity.x = 0.0
	sprite.play("flop")
	Game.sfx("slam", 2.0)
	if not _player_alive():
		return
	player.shake(9.0)
	var to := player.global_position - global_position
	if absf(to.x) < 82.0 * _size and to.y > -60.0 * _size:
		player.take_hit(flop_damage * power, global_position.x, 240.0, false)
	for dir in [-1, 1]:
		var s := shockwave.instantiate()
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(dir * 84.0, 0.0) * _size
		s.launch(Vector2(dir, 0), wave_damage * power)


func _spit() -> void:
	if not _move_flag and _t >= SPIT:
		_move_flag = true
		Game.sfx("magic", -2.0)
		var n := 3 if phase == 1 else 4
		for i in n:
			var v := Vector2.from_angle(lerpf(-1.25, 0.1, float(i) / (n - 1))) * 150.0
			LostSoul.make(get_parent(), global_position + Vector2(facing * 74.0, -52.0) * _size, Vector2(v.x * facing, v.y), soul_damage * power, Color(0.5, 0.9, 1.0) if phase == 1 else Color(1.0, 0.45, 0.35))
	if _t >= SPIT + 0.7:
		_end_move()
		_special = special_every * 0.8


func _do_dark(delta: float) -> void:
	match _count:
		0:
			velocity.x = 0.0
			if _t >= LIGHTS:
				_count = 1
				collision_layer = 0
				visuals.visible = false
				var px := player.global_position.x if _player_alive() else global_position.x
				var y := global_position.y
				_dark.lights = [Vector2(clampf(px - 128.0, arena_left, arena_right), y - 54.0), Vector2(clampf(px + 128.0, arena_left, arena_right), y - 54.0), Vector2(px, y - 128.0)]
				var can: Array = [2]
				if px - 128.0 > arena_left: can.append_array([0, 0])
				if px + 128.0 < arena_right: can.append_array([1, 1])
				_dark.real = can.pick_random()
				_dark.show_lights = true
		1:
			velocity.x = 0.0
			if _t >= BLINK and not _dark.red:
				_dark.red = true
				Game.sfx("bell", -8.0)
			if _t >= STRIKE:
				_count = 2
				_appear()
		2:      # 横から つっこむ
			velocity.x = move_toward(velocity.x, facing * rush_speed, 2200.0 * delta)
			if not _move_flag:
				_move_flag = _strike(-30.0, 104.0, 66.0, rush_damage, true)
			var end := arena_right - global_position.x if facing > 0 else global_position.x - arena_left
			if absf(global_position.x - _start_x) > 330.0 or end < 8.0 or is_on_wall() or _t > STRIKE + 1.4:
				Game.sfx("slam", -2.0)
				_start_move("open")
		3:      # 上から おちる
			if is_on_floor() and _t > 0.1:
				_count = 4
				_land()
		4:
			if _t >= 0.4:
				_start_move("open")


func _appear() -> void:
	var at := _dark.lights[_dark.real]
	_dark.closing = true
	_dark.show_lights = false
	visuals.visible = true
	collision_layer = 4
	_move_flag = false
	EnemyVoice.play(self, "attack", true)
	if _dark.real == 2:
		_count = 3
		_t = 0.0
		global_position = Vector2(clampf(at.x, arena_left + 40.0, arena_right - 40.0), global_position.y - 170.0)
		velocity = Vector2(0, 330.0)
		sprite.play("leap")
		return
	# 灯は口の前にあるので、体は そのうしろ
	_set_facing(1 if _dark.real == 0 else -1)
	global_position.x = clampf(at.x - facing * 70.0 * _size, arena_left, arena_right)
	_start_x = global_position.x
	sprite.play("rush_2")
	Game.sfx("swing_heavy", 1.0)


func _light_up() -> void:
	if is_instance_valid(_dark):
		_dark.closing = true
	_dark = null
	visuals.visible = true
	collision_layer = 4


func _end_move() -> void:
	super._end_move()
	sprite.play("idle")
	queue_redraw()


func _cancel_move() -> void:
	if _move == "dark":
		_light_up()
	super._cancel_move()
	queue_redraw()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.6
	_dark_wait = 0.0
	super._start_phase(new_phase)


func _exit_tree() -> void:
	if is_instance_valid(_dark):
		_dark.closing = true


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"lure": left = LURE + PULL - _t if _t > LURE else LURE - _t
		"leap": left = CROUCH - _t if _count == 0 else -1.0
		"spit": left = SPIT - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["lure", "dark"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "dark" and _count == 1:
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


## とびこんで来る体
func _body_danger() -> float:
	return flop_damage if _move == "leap" and _count == 1 else 0.0
