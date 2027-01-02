class_name Centipede
extends Enemy
## 百本指の大ムカデ：足が ぜんぶ人の指でできた、人の背たけほどのムカデ（洞窟の敵）。
## ・上に天井があれば はりついて待つ（cling）。気づくと、天井をはって真上まで来る（creep）
## ・真上で きしんで（warn、0.55秒）、ぶら下がって かみつく（strike）→ しばらく ぶら下がったまま（dangle）＝攻めどき → 上へもどる（pull）
## ・天井が高い所では、体ごと落ちてくる（fall）。落ちたあとは 床を はう
## ・天井にいる間に斬るか、床で強い攻撃を当てると、あおむけに ひっくり返る（flip）＝攻めどき
## ・床では、体の前を高くおこして たたきつけるように かみつく（attack）。歯がささって しばらく動けない
## 置くのは道の床でよい（上の天井を自分で見つける）。天井にいる間の global_position は、天井のすぐ下（体のある所）
## 絵は tools/art/monsters3d/centipede.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("大ムカデ")
@export var bite_damage := 16.0         ## ぶら下がって かみつくダメージ
@export var fall_damage := 15.0         ## 体ごと落ちてくるダメージ
@export var warn_time := 0.55           ## きしんでから かみつくまで（合図）
@export var dangle_time := 1.4          ## ぶら下がったままの秒数
@export var flip_time := 1.7
@export var flip_bonus := 1.4           ## あおむけの間に受けるダメージの倍率
@export var creep_speed := 78.0         ## 天井をはう速さ

const UP := 13.0             # 天井から node までの距離
const ART := 112.0           # 絵の中での、足もとから天井までの高さ（centipede.py の CE）
const REACH := 104.0         # ぶら下がった頭が、天井から どこまで届くか
const SEE_UP := 260.0        # どの高さの天井まで はりつくか

var _mode := ""              # cling / creep / warn / strike / dangle / pull / fall / flip / rise
var _set_up := false
var _gap := 0.0              # 天井から床まで
var _heavy := false
var _rect: RectangleShape2D
var _body := Vector2.ZERO


func _ready() -> void:
	super._ready()
	_rect = $Shape.shape.duplicate()
	$Shape.shape = _rect
	_body = _rect.size
	bar_height = 34.0
	combo_chance = 0.0       # 続けては かみつかない（かならず すきを作る）


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _set_up:
		_set_up = true
		_try_cling()


func _ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


## 上の天井の高さ。体の前・まん中・うしろの3か所で、いちばん低い所（無ければ INF）
func _roof(x: float, y: float, far: float) -> float:
	var low := -INF
	for k in [-24.0, 0.0, 24.0]:
		var hit := _ray(Vector2(x + k * _size, y), Vector2(x + k * _size, y - far), 1)
		if hit.is_empty() or (hit.normal as Vector2).y < 0.5:
			return INF
		low = maxf(low, hit.position.y)
	return low


func _try_cling() -> void:
	var y := _roof(global_position.x, global_position.y - 8.0, SEE_UP)
	if y == INF or state not in [State.IDLE, State.CHASE]:
		return
	global_position.y = y + UP
	home = global_position
	_up(true)
	_set_mode("cling", "cling")


## 天井にいる姿勢に する・やめる（絵をずらす。体はすりぬけられる）
func _up(on: bool) -> void:
	visuals.position = Vector2(0.0, (ART - UP) * _size if on else 0.0)
	solid_body = not on
	eye_at = Vector2(facing * 42.0 * _size, -2.0) if on else Vector2.ZERO
	_long(0.0)


## 体の当たりを、ぶら下がった長さに合わせる
func _long(len_: float) -> void:
	if len_ <= 0.0:
		_rect.size = _body
		$Shape.position = Vector2(0, -_body.y * 0.5)
	else:
		_rect.size = Vector2(20.0 * _size, len_)
		$Shape.position = Vector2(facing * 2.0, -UP + 2.0 + len_ * 0.5)


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_hit_done = false
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)
	sprite.play("idle")


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


## 天井にいる時に、下の主人公に気づくか
func _below(far: float) -> bool:
	if not _player_alive():
		return false
	var to := player.global_position - global_position
	return absf(to.x) < far * (SNEAK_FRONT if player.sneaking else 1.0) and to.y > 0.0 and to.y < SEE_UP


func _do_mode(delta: float) -> void:
	if _mode not in ["fall", "flip", "rise"]:
		velocity.y = 0.0
	match _mode:
		"cling":
			velocity.x = 0.0
			if _t > 0.3 and _below(sight_range):
				_set_mode("creep", "creep")
				EnemyVoice.play(self, "alert")
		"creep":
			_creep(delta)
		"warn":
			velocity.x = 0.0
			visuals.position.x = sin(_t * 70.0) * 0.8
			if _t >= warn_time:
				visuals.position.x = 0.0
				if _gap <= (REACH + 26.0) * _size:
					_set_mode("strike", "strike")
					Game.sfx("foe_bite", -6.0)
				else:
					_drop()
		"strike":
			velocity.x = 0.0
			_long(minf(REACH * clampf(_t / 0.28, 0.2, 1.0) * _size, _gap - 6.0))
			eye_at = Vector2(facing * 6.0, $Shape.position.y + _rect.size.y * 0.5 - 8.0)
			if not _hit_done and _t >= 0.18 and _t <= 0.36 and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x - facing * 6.0) < 19.0 * _size and to.y < (REACH + 30.0) * _size and to.y > 20.0:
					_hit_done = player.take_hit(bite_damage * power * (1.4 if elite else 1.0), global_position.x, 90.0, false)
			if _t >= 0.55:
				_set_mode("dangle", "dangle")
		"dangle":
			velocity.x = 0.0
			if _t >= dangle_time:
				_set_mode("pull", "pull")
		"pull":
			velocity.x = 0.0
			_long(maxf(REACH * (1.0 - _t / 0.4) * _size, 12.0))
			if _t >= 0.55:
				_up(true)
				_set_mode("creep", "creep")
				_cooldown = attack_cooldown * randf_range(0.9, 1.4)
		"fall":
			velocity.x = 0.0
			if not _hit_done and not _heavy and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < 34.0 * _size and to.y < 34.0 and to.y > -14.0:
					_hit_done = player.take_hit(fall_damage * power * (1.4 if elite else 1.0), global_position.x, 110.0, false)
			if is_on_floor() and _t > 0.05:
				home = global_position
				Game.sfx("land", -4.0)
				_set_mode("flip", "flip")
				if not _heavy:          # 自分から落ちた時は、早く起きる
					_t = flip_time - 0.75
		"flip":
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if _t >= flip_time:
				_set_mode("rise", "rise")
		"rise":
			velocity.x = 0.0
			if _t >= 0.45:
				_poise = 0.0
				_steady = steady_time
				if _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_calm(0.5)


## 天井をはって、主人公の真上へ
func _creep(delta: float) -> void:
	if not _below(sight_range * 1.9) or absf(global_position.x - home.x) > leash:
		velocity.x = 0.0
		if sprite.animation != "cling":
			sprite.play("cling")
		if _t > 2.5:
			home.x = global_position.x
			_set_mode("cling", "cling")
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 10.0 and (1 if dx > 0.0 else -1) != facing and absf(dx) > 20.0:
		_set_facing(1 if dx > 0.0 else -1)
		_up(true)
	# 天井の でこぼこに そって動く。大きな段や 天井の切れ目では止まる
	var go := signf(dx) if absf(dx) > 9.0 else 0.0
	var y := _roof(global_position.x + go * 3.0, global_position.y + 4.0, 60.0)
	if y == INF or absf(y + UP - global_position.y) > 26.0:
		go = 0.0
	else:
		global_position.y = move_toward(global_position.y, y + UP, 90.0 * delta)
	velocity.x = move_toward(velocity.x, go * creep_speed, 600.0 * delta)
	var want := "creep" if absf(velocity.x) > 8.0 else "cling"
	if sprite.animation != want:
		sprite.play(want)
	if absf(dx) < 16.0 and _cooldown <= 0.0:
		var hit := _ray(global_position, global_position + Vector2(0, SEE_UP + 40.0), 9)
		_gap = (hit.position.y - global_position.y + UP) if not hit.is_empty() else 999.0
		_set_mode("warn", "warn")
		Game.sfx("step", -3.0)
		EnemyVoice.play(self, "attack", true)
	elif _t > 2.5:
		_t = 0.0


## 天井から はなれて落ちる
func _drop() -> void:
	_up(false)
	global_position.y += 16.0 * _size
	_set_mode("fall", "fall")
	velocity = Vector2(0, 90.0)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _mode == "flip":
		damage *= flip_bonus
	var hung := _mode in ["strike", "dangle", "pull"]
	var high := hung or _mode in ["cling", "creep", "warn"]
	_heavy = poise_damage >= 2.5
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	# 天井にいる間：はりついている時は どの攻撃でも、ぶら下がっている時は 強い攻撃か 続けて4回で落ちる
	if ok and high and state != State.DEAD:
		_poise += poise_damage
		if not hung or _heavy or _poise >= 4.0:
			_poise = 0.0
			_heavy = true
			_drop()
			EnemyVoice.play(self, "hurt")
	return ok


func _can_flinch(poise_damage: float) -> bool:
	return false if _mode != "" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, knockback: float) -> void:
	if _heavy:
		velocity.x = dir * knockback
		_set_mode("flip", "flip")
	else:
		super._on_stagger(dir, knockback)


func parried() -> void:
	if state != State.DEAD and _mode == "":
		_heavy = true
		super.parried()
		_t = -0.4


func _finish_death(dir: float) -> void:
	if visuals.position.y > 1.0:
		_up(false)
		global_position.y += 16.0 * _size
	_mode = ""
	super._finish_death(dir)


## 天井にいる間は、HPバーと名前を 体の下に出す（上は岩の中）
func _bar_height() -> float:
	return -30.0 if visuals.position.y > 1.0 else super._bar_height()


func _tell() -> float:
	if state == State.SPECIAL:
		# 光るのは、いつも当たる直前（0.28秒前から）。転がるのが早すぎて 当たらないように
		var left := 9.0
		if _mode in ["warn", "strike"] and _gap <= (REACH + 26.0) * _size:
			left = 0.18 - _t + (warn_time if _mode == "warn" else 0.0)
		elif _mode == "fall" and not _heavy and not _hit_done and _player_alive():
			left = (player.global_position.y - global_position.y - 34.0) / maxf(velocity.y, 120.0)
		return 0.35 + 0.4 * (1.0 - left / 0.28) if left > 0.0 and left < 0.28 else 0.0
	return super._tell()
