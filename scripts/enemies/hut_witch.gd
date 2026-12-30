class_name HutWitch
extends Boss
## 小屋を着た大魔女（第3ワールド・ステージ3のボス）。かまどのある小屋を スカートのように着て、鳥の足で歩く。
##   けり（kick。黄）
##   かまどの火（oven。赤）：前の床を 火でなめる。うしろへ回りこむ。ふいたあとは ふたが開いたまま（open）＝攻めどき
##   焼き人形（dolls）：かまどから 焼けた わら人形が走ってくる
##   大きな のろい（curse。赤）：主人公の わら人形に くぎを打つ。輪が ちぢみきったら ころがる。打つ間かくが ふぞろい
##   木の葉おとし（drop。赤）：木の葉になって消え、頭の上から 小屋ごと落ちてくる。影が止まったら にげる → 攻めどき
## 第2形態：小屋に火がつく。燃えながら かけぬける（run。赤）が ふえ、木の葉おとしが 2回つづく
## 絵は tools/art/monsters/hut_witch.py（_2 が第2形態）、強さの数字は tools/build_enemies.gd

@export_group("小屋を着た大魔女")
@export var fire_damage := 17.0
@export var doll_damage := 9.0
@export var nail_damage := 12.0
@export var drop_damage := 21.0
@export var wave_damage := 12.0
@export var run_damage := 18.0
@export var special_every := 2.6
@export var open_time := 2.1
@export var open_bonus := 1.4

const OVEN := 0.7
const BLOW := 1.0
const DOLLS := 0.55
const NAILS := [[0.95, 1.5, 2.3], [0.95, 1.4, 2.15, 2.6]]
const FOLLOW := 0.85
const LOCK := 0.52
const RUN := 0.7

var _special := 1.5
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
var _run_wait := 0.0
var _trail := 0.0
var _part: EnemyPart        # かまど（攻めどきは ここが よく効く）


func _ready() -> void:
	super._ready()
	_part = EnemyPart.make(self, Vector2(44, 56), 1.15)


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
		_run_wait -= delta
	super._physics_process(delta)
	_sync_look()
	_part.position = Vector2(facing * 44.0, -30.0) * _size
	_part.on = is_open()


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
	return 178.0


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
		if _behind > (0.45 if phase == 1 else 0.28):
			_set_facing(-facing)
	else:
		_behind = 0.0
	if dist > 80.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * (1.0 if phase == 1 else 1.35), 300.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if _special <= 0.0:
		_start_move(_choose(dist))
	elif dist < 96.0 * _size:
		_begin(_find_attack("kick"))


func _choose(dist: float) -> String:
	if phase >= 2 and _run_wait <= 0.0:
		_last_special = "run"
		return "run"
	var s: Array = ["oven", "drop", "curse", "dolls"]
	if dist > 180.0 * _size:
		s = ["drop", "curse", "dolls"]
	if get_tree().get_nodes_in_group("oven_dolls").size() >= 3:
		s.erase("dolls")
	s.erase(_last_special)
	_last_special = s.pick_random()
	return _last_special


func _begin(a: AttackData) -> void:
	super._begin(a)
	_combo_left = 0


func _start_move(m: String) -> void:
	_move = m
	_move_flag = false
	_hit = false
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"oven":
			sprite.play("oven")
			EnemyVoice.play(self, "attack", true)
		"dolls": sprite.play("oven")
		"curse":
			sprite.play("curse")
			EnemyVoice.play(self, "alert", true)
			if _player_alive():
				for at in NAILS[phase - 1]:
					CurseNail.make(self, player, at, nail_damage * power)
		"drop":
			_count = 0
			sprite.play("gone")
			Game.sfx("roll", 0.0)
		"run":
			_run_wait = 10.0
			sprite.play("hurt")
			EnemyVoice.play(self, "attack", true)
		"open":
			sprite.play("stagger")
			_rest(open_time)


func _rest(more := 0.0) -> void:
	_special = special_every * (1.0 if phase == 1 else 0.7) * randf_range(0.85, 1.15) + more


func _do_move(delta: float) -> void:
	if not (_move in ["run", "drop"]):
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"oven": _oven()
		"dolls": _dolls()
		"curse": _curse()
		"drop": _drop(delta)
		"run": _run(delta)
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


# ---------- かまどの火 ----------
func _reach() -> float:
	return 56.0 + 156.0 * clampf((_t - OVEN) / 0.45, 0.0, 1.0) * (1.0 if phase == 1 else 1.2)


func _oven() -> void:
	queue_redraw()
	if not _move_flag and _t >= OVEN:
		_move_flag = true
		Game.sfx("bonfire", 2.0)
		Game.sfx("swing_heavy", -2.0)
		if _player_alive():
			player.shake(4.0)
	if _t >= OVEN and _t < OVEN + BLOW and not _hit:
		_hit = _strike(30.0, _reach(), 64.0, fire_damage, true)
	if _t >= OVEN + BLOW + 0.15:
		if phase >= 2:
			for i in 3:
				FirePatch.make(get_parent(), global_position + Vector2(facing * (90.0 + i * 50.0), 0) * _size, doll_damage * 0.7 * power, {"width": 15.0, "life": 1.6, "warn": 0.1})
		_start_move("open")


func _draw() -> void:
	if _move != "oven" or _t < OVEN or _t > OVEN + BLOW + 0.12:
		return
	var a := clampf((OVEN + BLOW + 0.12 - _t) / 0.2, 0.0, 1.0)
	var far := _reach()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _size)
	for layer in 3:
		var c: Color = [Color(0.8, 0.2, 0.06, 0.75), Color(1.0, 0.55, 0.14, 0.85), Color(1.0, 0.94, 0.62, 0.95)][layer]
		c.a *= a
		var k: float = [1.0, 0.68, 0.36][layer]
		for i in 22:
			var u := fmod(i / 22.0 + _t * 2.3, 1.0)
			var x := lerpf(46.0, far, u)
			# 口（高さ54）から ななめに おりて、床をはう
			var y := lerpf(-54.0, -14.0, minf(1.0, u * 2.6)) + sin(_t * 31.0 + i * 1.7) * 5.0
			draw_circle(Vector2(facing * x, y - 4.0 * layer * u), (9.0 + 12.0 * u) * k * (1.0 - 0.35 * absf(sin(i * 2.3 + _t * 20.0))), c)


func _dolls() -> void:
	if not _move_flag and _t >= DOLLS:
		_move_flag = true
		Game.sfx("bonfire", -4.0)
		for i in (2 if phase == 1 else 3):
			OvenDoll.make(get_parent(), global_position + Vector2(facing * 52.0, -46.0) * _size, Vector2(facing * (70.0 + i * 70.0), -150.0 - i * 40.0), doll_damage * power)
	if _t >= DOLLS + 0.7:
		_end_move()
		_rest()


# ---------- 大きな のろい ----------
func _curse() -> void:
	var list: Array = NAILS[phase - 1]
	var f := 0
	for at in list:
		if _t > at - 0.32 and _t < at:
			f = 1
		elif _t >= at and _t < at + 0.16:
			f = 2
	sprite.pause()
	sprite.frame = f
	if _t >= list[-1] + 0.45:
		_end_move()
		_rest()


# ---------- 木の葉おとし ----------
func _drop(_delta: float) -> void:
	match _count:
		0:      # 消える
			velocity = Vector2.ZERO
			if _t >= 0.38:
				_count = 1
				_t = 0.0
				visuals.visible = false
				collision_layer = 0
				_mark = DropMark.new()
				_mark.follow = player
				_mark.z_index = 6
				get_parent().add_child(_mark)
				_mark.global_position = Vector2(global_position.x, global_position.y)
		1:      # 影が おいかける → 止まる
			velocity = Vector2.ZERO
			if _t < FOLLOW and _player_alive():
				_mark.global_position.x = clampf(move_toward(_mark.global_position.x, player.global_position.x, 9.0), arena_left + 50.0, arena_right - 50.0)
			_mark.locked = clampf((_t - FOLLOW) / LOCK, 0.0, 1.0)
			if _t >= FOLLOW + LOCK:
				var floor_y := global_position.y
				global_position = Vector2(_mark.global_position.x, floor_y - 120.0)
				_mark.queue_free()
				_mark = null
				_count = 2
				_t = 0.0
				visuals.visible = true
				collision_layer = 4
				velocity = Vector2(0, 500.0)
				if _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				sprite.play("fall")
				Game.sfx("swing_heavy", 0.0)
		2:
			velocity.y = 520.0
			if _t > 0.05 and is_on_floor():
				_count = 3
				_t = 0.0
				velocity = Vector2.ZERO
				_slam()
		3:
			if phase >= 2 and not _hit and _t >= 0.5:
				_hit = true         # もう1回
				_count = 0
				_t = 0.0
				sprite.play("gone")
				Game.sfx("roll", 0.0)
				return
			if _t >= 0.5:
				_start_move("open")


var _mark: DropMark = null


func _slam() -> void:
	sprite.play("land")
	Game.sfx("slam", 3.0)
	if not _player_alive():
		return
	player.shake(10.0)
	var to := player.global_position - global_position
	if absf(to.x) < 52.0 * _size and to.y > -80.0 * _size:
		player.take_hit(drop_damage * power, global_position.x, 250.0, true)
	for dir in [-1, 1]:
		var s := shockwave.instantiate()
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(dir * 58.0, 0.0) * _size
		s.launch(Vector2(dir, 0), wave_damage * power)


# ---------- 燃えながら かけぬける ----------
func _run(delta: float) -> void:
	if _t < RUN:
		visuals.position.x = sin(_t * 60.0) * 1.6
		if _player_alive():
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
		return
	if not _move_flag:
		_move_flag = true
		visuals.position.x = 0.0
		_trail = 0.0
		sprite.play("walk", 2.2)
		Game.sfx("bonfire", 0.0)
	velocity.x = facing * 285.0
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.17
		FirePatch.make(get_parent(), global_position + Vector2(-facing * 38.0, 0) * _size, doll_damage * 0.7 * power, {"width": 14.0, "life": 1.3, "warn": 0.2})
	if not _hit:
		_hit = _strike(-6.0, 50.0, 80.0, run_damage, true)
	var goal := arena_right - 60.0 if facing > 0 else arena_left + 60.0
	if (goal - global_position.x) * facing <= 0.0 or is_on_wall() or _t > RUN + 3.0:
		velocity.x = 0.0
		Game.sfx("slam", 0.0)
		if _player_alive():
			player.shake(6.0)
		_start_move("open")


func _clean() -> void:
	visuals.visible = true
	visuals.position.x = 0.0
	sprite.speed_scale = 1.0
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null
	CurseNail.cancel(self)


func _end_move() -> void:
	super._end_move()
	_clean()
	sprite.play("idle")
	queue_redraw()


func _cancel_move() -> void:
	_clean()
	collision_layer = 4 if state != State.DEAD else 0
	super._cancel_move()
	queue_redraw()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	_special = 0.8
	_run_wait = 0.0
	super._start_phase(new_phase)


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"oven": left = OVEN - _t
		"dolls": left = DOLLS - _t
		"curse": left = NAILS[0][0] - _t
		"run": left = RUN - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["oven", "curse", "run"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move == "open"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "drop" and _count < 2 and (_count == 1 or _t > 0.15):
		return false
	if is_open():
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


## 落ちてくる場所の影と、まい落ちる木の葉
class DropMark:
	extends Node2D
	var follow: Player = null
	var locked := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var red := locked > 0.0
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, 32.0 + 18.0 * minf(1.0, _t), Color(0.02, 0.02, 0.05, 0.6))
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 40, Color(1.0, 0.3, 0.25, 0.4 + 0.6 * locked) if red else Color(0.9, 0.7, 0.4, 0.5), 5.0)
		draw_set_transform(Vector2.ZERO)
		for i in 26:
			var u := fmod(_t * (0.9 + 0.8 * locked) + i * 0.317, 1.0)
			var r := 64.0 - 14.0 * sin(u * 5.0 + i)
			var pos := Vector2(sin(i * 2.4 + _t * 4.0) * r, -170.0 * (1.0 - u))
			var c: Color = [Color(0.62, 0.36, 0.16), Color(0.5, 0.46, 0.24), Color(0.68, 0.25, 0.12)][i % 3]
			if red:
				c = c.lerp(Color(1.0, 0.3, 0.2), 0.5)
			var d := Vector2.from_angle(_t * 6.0 + i) * 4.5
			var s := d.orthogonal() * 0.5
			draw_colored_polygon(PackedVector2Array([pos - d, pos + s, pos + d, pos - s]), c)
