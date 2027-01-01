class_name HeartOfTree
extends Boss
## 大樹の心臓（第3ワールドの さいごのボス）。大樹のてっぺんで うつ心臓。根のあばらと、ねむった木の面に守られている。
## 第1形態は 動かない。あばらが とじている間は、斬っても あまり効かない。
##   左右の「根のこぶ」（heart_knot.gd）を 両方つぶすと、あばらが ひらく（open）＝攻めどき。しばらくすると こぶは また生える
##   どくん（beat）：こどうに合わせて、左右の床を 波が走る。とびこえる。ときどき 2回つづく
##   うで（swipe。黄）   根のとげ（roots。赤）   樹液の雨（rain。赤）
## 第2形態：心臓が 自分で根からちぎれて、あばらを足にして歩きだす。いつでも斬れる。
##   どくんダッシュ（dash。黄）：こどう3回に合わせて、つづけて とびこんでくる
##   はさむ（clamp。赤）：前のあばらを ひらいて、かみあわせる。外すと 地面にささる → 攻めどき
##   ふき出す（spray。黄）：くだから 樹液を まきちらす
## 絵は tools/art/monsters/heart_of_tree.py（b のつく動きが第2形態）、強さの数字は tools/build_enemies.gd

@export_group("大樹の心臓")
@export var wave_damage := 12.0
@export var root_damage := 13.0
@export var sap_damage := 11.0
@export var dash_damage := 14.0
@export var clamp_damage := 19.0
@export var special_every := 2.3
@export var beat_every := 4.2            ## 第1形態の「どくん」の間
@export var rib_guard := 0.3             ## あばらが とじているときの効きめ
@export var knot_hits := 3
@export var open_time := 4.2
@export var stuck_time := 2.0
@export var open_bonus := 1.45

const BEAT := 0.55
const CAST := 0.6
const DASHES := [0.6, 1.2, 1.8]
const CLAMP := 0.75
const SPRAY := 0.6
const TEAR := 1.7
const SAP := Color(0.86, 0.24, 0.2)
const ROOT := Color(0.55, 0.4, 0.28)

var _special := 1.8
var _last_special := ""
var _count := 0
var _behind := 0.0
var _hit := false
var _beat_wait := 3.0
var _beats := 0
var _torn := false
var _knots: Array[HeartKnot] = []
var _regrow := -1.0
var _home := 0.0
static var _hinted := false


func start_fight() -> void:
	super.start_fight()
	_home = global_position.x
	for s in [-1, 1]:
		var x := clampf(_home + s * 134.0 * _size, arena_left + 26.0, arena_right - 26.0)
		_knots.append(HeartKnot.make(self, get_parent(), Vector2(x, global_position.y), knot_hits))


func _physics_process(delta: float) -> void:
	if active:
		_special -= delta
		_beat_wait -= delta
		if _regrow > 0.0 and _move != "open":
			_regrow -= delta
			if _regrow <= 0.0 and not _torn and phase == 1:
				for k in _knots:
					k.regrow()
	super._physics_process(delta)
	if not _torn and active and state != State.DEAD:
		global_position.x = _home       # 根が生えていて 動かない
		velocity.x = 0.0
	_sync_look()


func _look(anim: String) -> String:
	if _torn:
		return "b" + anim if sprite.sprite_frames.has_animation("b" + anim) else anim
	return {"walk": "idle", "stagger": "open", "roar": "beat"}.get(anim, anim)


func _play(anim: String) -> void:
	var a := _look(anim)
	if sprite.animation != a:
		sprite.play(a)


func _sync_look() -> void:
	var want := _look(str(sprite.animation))
	if sprite.animation != want:
		var f := sprite.frame
		sprite.play(want)
		sprite.frame = f


func _bar_height() -> float:
	return 158.0 if not _torn else 116.0


## 第2形態は、体力がへるほど こどうが速い
func _tempo() -> float:
	return 1.0 if phase == 1 else lerpf(1.25, 1.0, clampf(hp / (max_hp * phase2_ratio), 0.0, 1.0))


# ---------- 技えらび ----------
func _boss_move(delta: float) -> void:
	if not _player_alive():
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		return
	var to := player.global_position.x - global_position.x
	var dist := absf(to)
	if to * facing < -8.0:
		_behind += delta
		if _behind > 0.25:
			_set_facing(-facing)
	else:
		_behind = 0.0
	if _torn and dist > 84.0 * _size:
		velocity.x = move_toward(velocity.x, facing * move_speed * _tempo(), 340.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or not is_on_floor() or _behind > 0.0:
		return
	if not _torn and _beat_wait <= 0.0:
		_start_move("beat")
	elif _special <= 0.0:
		_start_move(_choose(dist))
	elif not _torn and dist < 120.0 * _size:
		_begin(_find_attack("swipe"))


func _choose(dist: float) -> String:
	var s: Array = ["roots", "rain"] if not _torn else ["dash", "clamp", "spray", "beat"]
	if _torn and dist > 170.0 * _size:
		s.erase("clamp")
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
	_count = 0
	_enter(State.RECOVER)
	velocity.x = 0.0
	match m:
		"beat":
			_beats += 1
			sprite.play("bspray" if _torn else "beat")
			Game.sfx("bell", -14.0)
		"roots", "rain":
			sprite.play("cast")
			EnemyVoice.play(self, "attack", true)
		"dash": sprite.play("bdash")
		"clamp":
			sprite.play("bclamp")
			EnemyVoice.play(self, "attack", true)
		"spray":
			sprite.play("bspray")
			EnemyVoice.play(self, "attack", true)
		"tear":
			sprite.play("tear")
			EnemyVoice.play(self, "death", true)
		"open":
			sprite.play("open")
			Game.sfx("clang", 0.0)
			_rest(0.5)
		"stuck":
			sprite.play("bstagger")
			_rest(0.4)
	if not (m in ["open", "stuck"]):
		sprite.pause()
		sprite.frame = 0


func _rest(more := 0.0) -> void:
	_special = special_every * (1.0 if phase == 1 else 0.85) / _tempo() * randf_range(0.85, 1.15) + more


func _do_move(delta: float) -> void:
	if _move != "dash" and _move != "clamp":
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _move:
		"beat": _beat()
		"roots": _roots()
		"rain": _rain()
		"dash": _dash()
		"clamp": _clamp()
		"spray": _spray()
		"tear": _tear()
		"open":
			if _t >= open_time:
				_regrow = 5.0
				_end_move()
		"stuck":
			if _t >= stuck_time:
				_end_move()


## 相手が 前 near〜far・高さ high の中にいれば当てる
func _strike(near: float, far: float, high: float, damage: float, red: bool, push := 200.0) -> bool:
	if not _player_alive():
		return false
	var to := (player.global_position - global_position) / _size
	var x := to.x * facing
	if x < near or x > far or to.y < -high or to.y > 20.0:
		return false
	return player.take_hit(damage * power, global_position.x, push, red)


## 根のこぶが つぶれた。両方つぶれたら あばらが ひらく
func knot_broken() -> void:
	for k in _knots:
		if k.alive:
			return
	if _torn or state == State.DEAD or _move == "tear":
		return
	_cancel_move()
	EnemyVoice.play(self, "hurt", true)
	if _player_alive():
		player.shake(5.0)
	_start_move("open")


## どくん：左右へ波。3回に1回（第2形態は いつも）は 2つ つづく
func _beat() -> void:
	var twice := _torn or _beats % 3 == 0
	if _t >= BEAT + _count * 0.3 and _count < (2 if twice else 1):
		_count += 1
		sprite.frame = 1
		Game.sfx("slam", 0.0)
		if _player_alive():
			player.shake(4.0)
		for dir in [-1, 1]:
			var s := shockwave.instantiate()
			get_parent().add_child(s)
			s.global_position = global_position + Vector2(dir * 40.0, 0.0) * _size
			s.launch(Vector2(dir, 0), wave_damage * power)
	if _t >= BEAT + (0.95 if twice else 0.6):
		_beat_wait = beat_every * randf_range(0.9, 1.1)
		_end_move()
		if _torn:
			_rest()


func _roots() -> void:
	if not _move_flag and _t >= CAST:
		_move_flag = true
		sprite.frame = 1
		Game.sfx("slam", -2.0)
		var px := player.global_position.x if _player_alive() else global_position.x
		for wave in 2:
			for i in range(-3, 4):
				var x := px + (i + 0.5 * wave) * 72.0
				if x > arena_left + 6.0 and x < arena_right - 6.0:
					BossHazard.make(get_parent(), Vector2(x, global_position.y), "spike", root_damage * power, ROOT, {"delay": wave * 0.8, "warn": 0.75, "height": 56.0})
	if _t >= CAST + 1.7:
		_end_move()
		_rest()


func _rain() -> void:
	if _t >= CAST and _count < 7 and _t >= CAST + _count * 0.22:
		sprite.frame = 0
		var px := player.global_position.x if _player_alive() else global_position.x
		var x := px if _count % 3 == 0 else randf_range(arena_left + 12.0, arena_right - 12.0)
		SporeOrb.make(get_parent(), Vector2(x, global_position.y - 150.0), "ink", sap_damage * power, {"warn": 0.62, "floor_y": global_position.y, "tint": SAP})
		_count += 1
	if _t >= CAST + 2.0:
		_end_move()
		_rest()


# ---------- 第2形態 ----------
## こどう3回に合わせた とびこみ
func _dash() -> void:
	var k := _tempo()
	if _count >= 3:
		velocity.x = move_toward(velocity.x, 0.0, 30.0)
		if _t >= DASHES[2] / k + 0.75:
			_end_move()
			_rest()
		return
	var at: float = DASHES[_count] / k
	if _t < at:
		if _t < at - 0.36:
			sprite.frame = 2 if _count > 0 else 0
		else:
			sprite.frame = 0
		if _t < at - 0.12 and _player_alive():
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
		velocity.x = move_toward(velocity.x, 0.0, 40.0)
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 1
		velocity.x = facing * 430.0
		Game.sfx("slam", -5.0)
	if not _hit:
		_hit = _strike(-30.0, 62.0, 56.0, dash_damage, false, 150.0)
	if _t >= at + 0.22:
		_count += 1
		_move_flag = false
		_hit = false


func _clamp() -> void:
	if _t < CLAMP:
		sprite.frame = 0 if _t < 0.35 else 1
		velocity.x = 0.0
		return
	if not _move_flag:
		_move_flag = true
		sprite.frame = 2
		velocity.x = facing * 260.0
		Game.sfx("foe_rush", 1.0)
		EnemyVoice.play(self, "attack", true)
	velocity.x = move_toward(velocity.x, 0.0, 26.0)
	if _t < CLAMP + 0.16 and not _hit:
		_hit = _strike(0.0, 112.0, 66.0, clamp_damage, true, 230.0)
	if _t >= CLAMP + 0.35:
		if _hit:
			_end_move()
			_cooldown = 1.0
			_rest()
		else:
			Game.sfx("clang", -2.0)
			_start_move("stuck")


func _spray() -> void:
	if _t >= SPRAY and _count < 9 and _t >= SPRAY + _count * 0.09:
		sprite.frame = 1
		var o := SporeOrb.make(get_parent(), global_position + Vector2(randf_range(-20.0, 20.0), -96.0), "glob", sap_damage * power, {"floor_y": global_position.y, "tint": SAP})
		o.velocity = Vector2((_count - 4) * 48.0 + randf_range(-12.0, 12.0), randf_range(-330.0, -230.0))
		if _count % 3 == 0:
			Game.sfx("foe_light", -4.0)
		_count += 1
	if _t >= SPRAY + 1.3:
		_end_move()
		_rest()


## 自分で根から ちぎれる。ぬけがらは その場に のこる
func _tear() -> void:
	visuals.position.x = sin(_t * 48.0) * 1.6 if _t < 1.35 else 0.0
	sprite.frame = 0 if _t < 0.6 else 1 if _t < 1.35 else 2
	if _t >= 1.35 and not _move_flag:
		_move_flag = true
		Game.sfx("slam", 3.0)
		if _player_alive():
			player.shake(9.0)
		_leave_husk()
	if _t >= TEAR:
		_torn = true
		_end_move()
		_special = 0.8


func _leave_husk() -> void:
	var h := Sprite2D.new()
	h.texture = sprite.sprite_frames.get_frame_texture("husk", 0)
	h.scale = Vector2.ONE / dens
	h.material = HeartKnot.dark()
	h.modulate = Color(0.84, 0.82, 0.88)
	h.z_index = -1
	get_parent().add_child(h)
	h.global_position = global_position + Vector2(0, -79) * _size
	h.add_to_group("heart_husk")


# ---------- おわり方 ----------
func _end_move() -> void:
	super._end_move()
	visuals.position.x = 0.0
	_play("idle")


func _cancel_move() -> void:
	visuals.position.x = 0.0
	if _move == "open" and not _torn:
		_regrow = 5.0
	super._cancel_move()


func _start_phase(new_phase: int) -> void:
	_cancel_move()
	super._start_phase(new_phase)
	for k in _knots:
		k.wither()
	_start_move("tear")


# ---------- 合図とダメージ ----------
func _tell() -> float:
	var left := -1.0
	match _move:
		"": return super._tell()
		"beat": left = BEAT - _t
		"roots", "rain": left = CAST - _t
		"dash": left = DASHES[_count] / _tempo() - _t if _count < 3 else -1.0
		"clamp": left = CLAMP - _t
		"spray": left = SPRAY - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move in ["roots", "rain", "clamp"] if _move != "" else super._tell_red()


func is_open() -> bool:
	return _move in ["open", "stuck"]


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _move == "tear":
		return false
	if is_open():
		damage *= open_bonus
	elif not _torn and state != State.DEAD:
		damage *= rib_guard
		poise_damage = 0.0
		if active and not _hinted:
			_hinted = true
			call_out("あばらが かたい", "左右の「根のこぶ」を 両方つぶせ", Color(1.0, 0.75, 0.6))
	return super.take_hit(damage, from_x, poise_damage, knockback)
