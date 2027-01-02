class_name RockBeetle
extends Enemy
## 岩かつぎの甲虫：こうらが岩そっくりの、角のある大きな甲虫（洞窟の敵）。
## ・岩に化けて待つ（rock）。近づくか斬ると起きる（wake）。見失うと、また岩にもどる（hide）
## ・正面は かたい。弱い攻撃は ほとんど効かない。強い攻撃・魔法・うしろからなら効く。向きを変えるのは遅い
## ・地面をかいて（ready）角で突進（charge）。かべに ぶつかると ひっくり返る（tip → flip）＝大きな攻めどき。
##   からぶりでも、つんのめって しばらく動けない（tired）
## ・近くでは 角で すくい上げる（attack）
## 絵は tools/art/monsters3d/beetle.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("岩の甲虫")
@export var wake_range := 62.0
@export var turn_time := 0.4            ## 向きを変えるのにかかる秒数
@export var ready_time := 0.75          ## 突進の合図
@export var charge_speed := 215.0
@export var charge_damage := 16.0
@export var tired_time := 1.1           ## 突進が からぶりした後の すき
@export var flip_time := 2.3
@export var flip_bonus := 1.7
@export var front_armor := 0.5         ## 正面からの弱い攻撃を防ぐ割合

var _mode := ""              # rock / wake / hide / guard / ready / charge / tired / tip / flip / rise
var _set_up := false
var _turn := 0.0
var _charge_wait := 0.6


func _ready() -> void:
	super._ready()
	combo_chance = 0.0       # 続けては突かない（かならず すきを作る）


func _physics_process(delta: float) -> void:
	_charge_wait = maxf(0.0, _charge_wait - delta)
	super._physics_process(delta)
	if not _set_up:
		_set_up = true
		if state in [State.IDLE, State.CHASE]:
			_set_mode("rock")


func _set_mode(m: String) -> void:
	_mode = m
	_hit_done = false
	visuals.position.x = 0.0
	eyes_shut = m in ["rock", "hide"]
	_enter(State.SPECIAL)
	sprite.play({"tired": "idle"}.get(m, m))


func _calm(wait: float) -> void:
	_mode = ""
	visuals.position.x = 0.0
	_cooldown = maxf(_cooldown, wait)
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.position.x = 0.0
	super._ai(delta)


func _state_idle(delta: float) -> void:
	super._state_idle(delta)
	if state == State.IDLE and _t > 2.0 and is_on_floor():
		home = global_position
		_set_mode("hide")


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var side := 1 if to.x >= 0.0 else -1
	if side != facing and dist > 4.0:
		_turn += delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("walk")
		if _turn >= turn_time:
			_turn = 0.0
			_set_facing(side)
		return
	_turn = 0.0
	if dist > 40.0 * _size and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")
	if _cooldown > 0.0 or absf(to.y) > sight_height or not is_on_floor():
		return
	if dist > 62.0 * _size and dist < 210.0 and _charge_wait == 0.0:
		_charge_wait = randf_range(2.6, 4.0)
		_set_mode("ready")
		EnemyVoice.play(self, "attack", true)
		return
	var a := _pick_attack(dist)
	if a != null:
		_start_attack(a)


func _do_mode(delta: float) -> void:
	if _mode not in ["charge", "tip"]:
		velocity.x = move_toward(velocity.x, 0.0, (330.0 if _mode == "tired" else 800.0) * delta)
	match _mode:
		"rock":
			if _player_alive():
				var to := player.global_position - global_position
				var near := wake_range * (0.5 if player.sneaking else 1.0)
				# よく見ると、ときどき 小さく ふるえる
				visuals.position.x = sin(_t * 50.0) * 0.5 if absf(to.x) < 130.0 and fmod(_t, 2.3) < 0.14 else 0.0
				if absf(to.x) < near and absf(to.y) < 46.0:
					_wake()
		"wake":
			if _t >= 0.6:
				_calm(0.35)
		"hide":
			if _sees_player() and _t > 0.5:
				_wake()
			elif _t >= 0.5:
				_set_mode("rock")
		"guard":
			if _t >= 0.3:
				_calm(0.0)
		"ready":
			if _t >= ready_time:
				_set_mode("charge")
				Game.sfx("foe_rush", -6.0)
		"charge":
			velocity.x = move_toward(velocity.x, facing * charge_speed, 1500.0 * delta)
			if not _hit_done and _player_alive():
				var to := player.global_position - global_position
				if to.x * facing > -8.0 * _size and to.x * facing < 42.0 * _size and absf(to.y) < 30.0 * _size:
					if player.take_hit(charge_damage * power * (1.4 if elite else 1.0), global_position.x, 210.0, false):
						_hit_done = true
						_t = maxf(_t, 0.8)
			if state != State.SPECIAL or _mode != "charge":
				return                # 受け流されて、ひっくり返った
			if _wall_ahead() and _t > 0.08:
				Game.sfx("slam", -5.0)
				_tip(-facing * 70.0)
			elif _t >= 1.0 or not _floor_next():
				velocity.x *= 0.5
				_set_mode("tired")
		"tired":
			if _t >= tired_time:
				_calm(0.3)
		"tip":
			velocity.x = move_toward(velocity.x, 0.0, 150.0 * delta)
			if _t >= 0.45:
				_set_mode("flip")
		"flip":
			if _t >= flip_time:
				_set_mode("rise")
		"rise":
			if _t >= 0.45:
				_poise = 0.0
				_steady = steady_time
				_calm(0.5)


func _wake() -> void:
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
	home = global_position
	_set_mode("wake")
	Game.sfx("land", -6.0)
	EnemyVoice.play(self, "alert", true)


func _tip(speed: float) -> void:
	velocity = Vector2(speed, -60.0)
	_set_mode("tip")


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _mode in ["tip", "flip"]:
		return super.take_hit(damage * flip_bonus, from_x, poise_damage, 0.0)
	if _mode in ["rock", "hide"]:
		var ok := super.take_hit(damage * (0.4 if poise_damage < 2.5 and not Game.magic_hit else 1.0), from_x, 0.0, 0.0)
		if ok and state != State.DEAD:
			Game.sfx("clang", -6.0)
			_wake()
		return ok
	var front := (from_x - global_position.x) * facing > 0.0
	if front and poise_damage < 2.5 and not Game.magic_hit and state != State.HURT and _mode not in ["tired", "rise"] and not (state == State.ATTACK and _t > 0.7):
		Game.sfx("clang", -4.0)
		if _mode == "" and state in [State.IDLE, State.CHASE, State.RECOVER]:
			_set_mode("guard")
		return super.take_hit(damage * (1.0 - front_armor), from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if _mode in ["tip", "flip", "rock", "wake", "rise"] else super._can_flinch(poise_damage)


## 強い攻撃で姿勢がくずれると、ひっくり返る
func _on_stagger(dir: float, knockback: float) -> void:
	_tip(dir * knockback * 0.5)


func parried() -> void:
	if state != State.DEAD and _mode not in ["tip", "flip"]:
		_flash = 1.0
		_poise = 0.0
		_on_stagger(-float(facing), 120.0)


func _finish_death(dir: float) -> void:
	_mode = ""
	eyes_shut = false
	visuals.position.x = 0.0
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL:
		# 光るのは、いつも当たる直前（0.28秒前から）。地面をかくのが「来るぞ」の合図
		var left := 9.0
		if _mode in ["ready", "charge"] and not _hit_done and _player_alive():
			var dx := (player.global_position.x - global_position.x) * facing
			if dx > 0.0 and absf(player.global_position.y - global_position.y) < 40.0:
				left = maxf(dx - 42.0 * _size, 1.0) / charge_speed + (ready_time + 0.06 - _t if _mode == "ready" else 0.0)
		return 0.35 + 0.4 * (1.0 - left / 0.28) if left < 0.28 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
