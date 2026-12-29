class_name HeadlessKnight
extends Enemy
## 首なしの騎士：自分の首を くさりの先につけて ふりまわす。首はまだ生きている。
## ・ふりまわし（whirl）：頭の上で首を回しながら近づく。回っている間は前からの剣と矢をはじく。そのあと たたきつける
## ・たたきつけ（slam。赤い合図）：遠くまでのびる。外すと首が地面にめりこんで、引きもどすまで動けない（stuck）＝攻めどき。首をねらうと もっと効く
## ・横なぎ（swing）：近い相手に
## ・さけび（scream。赤い合図）：首をかかげて さけぶ。首と目が合う向き（騎士のほうを向いている）だと しびれる。背を向ければ平気
## ・体勢をくずすと、ひざをつく（kneel）
## 絵は tools/art/monsters/headless_knight.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("首なしの騎士")
@export var whirl_time := 1.5           ## ふりまわしている秒数
@export var whirl_damage := 12.0
@export var stuck_time := 1.2           ## 首がめりこんでいる秒数
@export var scream_time := 0.8          ## 首をかかげてから さけぶまで（合図）
@export var scream_range := 170.0
@export var scream_damage := 14.0
@export var kneel_time := 2.0
@export var open_bonus := 1.4           ## すきの間に受けるダメージの倍率

const HEAD_X := 108.0                   # めりこんだ首までの距離

var _mode := ""             # whirl / stuck / scream / kneel
var _whirl_cool := 1.0
var _scream_cool := 4.0
var _whirl_hit := 0.0
var _done := false
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_whirl_cool = maxf(0.0, _whirl_cool - delta)
	_scream_cool = maxf(0.0, _scream_cool - delta)
	_whirl_hit = maxf(0.0, _whirl_hit - delta)
	super._physics_process(delta)
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and _cooldown == 0.0 and is_on_floor():
		var to := player.global_position - global_position
		if absf(to.y) < 50.0:
			if _scream_cool == 0.0 and absf(to.x) < scream_range * 0.8:
				_set_facing(1 if to.x >= 0.0 else -1)
				_scream_cool = 11.0
				_set_mode("scream")
				return
			if _whirl_cool == 0.0 and absf(to.x) > 70.0 and absf(to.x) < 190.0:
				_set_facing(1 if to.x >= 0.0 else -1)
				_whirl_cool = 6.0
				_set_mode("whirl")
				EnemyVoice.play(self, "attack", true)
				return
	super._state_chase(delta)


func _state_attack(delta: float) -> void:
	var slam := _attack.anim == "slam"
	super._state_attack(delta)
	if slam and state == State.ATTACK and _t >= _attack.hit_to and _t - delta < _attack.hit_to:
		Game.sfx("slam", -5.0)
		if _player_alive() and absf(player.global_position.x - global_position.x) < 200.0:
			player.shake(3.5)
	if slam and state == State.RECOVER:
		_set_mode("stuck")


func _do_mode(delta: float) -> void:
	if _mode != "whirl":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"whirl":
			var far := 0.0
			if _player_alive():
				var to := player.global_position - global_position
				far = to.x * facing
				# 回る首は、頭の高さから上。低くは とどかない（転がればくぐれる）
				if _whirl_hit == 0.0 and _t > 0.25 and absf(to.x) < 50.0 * _size and absf(to.y) < 60.0:
					if player.take_hit(whirl_damage * power * (1.4 if elite else 1.0), global_position.x, 190.0):
						_whirl_hit = 0.6
			velocity.x = facing * move_speed * 1.5 if far > 40.0 and _can_walk(float(facing)) else 0.0
			if fmod(_t, 0.44) < delta:
				Game.sfx("swing", -10.0, 0.05)
			if _t >= whirl_time:
				if _player_alive():
					_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_mode = ""
				_start_attack(attacks[0])
				_t = 0.12
		"stuck":
			if _t >= stuck_time:
				_calm(0.4)
		"scream":
			if _player_alive() and _t < scream_time * 0.5:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= scream_time and not _done:
				_done = true
				_shriek()
			if _t >= scream_time + 0.5:
				_calm(0.5)
		"kneel":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.3)


func _shriek() -> void:
	if not EnemyVoice.play(self, "alert", true):
		Game.sfx("roar", -6.0)
	if not _player_alive():
		return
	var to := player.global_position - global_position
	if to.length() > scream_range:
		return
	player.shake(4.0)
	if not _hinted:
		_hinted = true
		Game.banner.emit("首のさけび", "さけぶ瞬間に、背を向ければ平気", Color(0.7, 0.9, 1.0))
	# こちらを向いているときだけ、しびれる
	if player.facing * to.x < 0.0:
		if player.take_hit(scream_damage * power * (1.4 if elite else 1.0), global_position.x, 40.0, true):
			player._t = -0.45       # ふつうより長く よろける


# ---------- さけびの輪 ----------
func _draw() -> void:
	if state != State.SPECIAL or _mode != "scream":
		return
	var c := Vector2(facing * 26.0, -58.0) * _size
	if _t < scream_time:
		var k := _t / scream_time
		draw_arc(c, lerpf(60.0, 10.0, k), 0.0, TAU, 40, Color(1.0, 0.4, 0.35, 0.2 + 0.5 * k), 1.5)
	else:
		for i in 3:
			var k := (_t - scream_time) / 0.5 - i * 0.14
			if k > 0.0:
				draw_arc(c, 12.0 + k * (scream_range - 12.0), 0.0, TAU, 60, Color(0.75, 0.92, 1.0, clampf(0.8 - k, 0.0, 1.0)), 2.0)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	var side := (from_x - global_position.x) * facing
	if state == State.SPECIAL:
		if _mode == "whirl" and side > 0.0 and poise_damage < 2.5:
			Game.sfx("clang", -4.0)       # 回る首に はじかれる
			_flash = 0.4
			return false
		if _mode in ["stuck", "kneel"]:
			damage *= open_bonus * (1.25 if _mode == "stuck" and absf(side - HEAD_X * _size) < 40.0 else 1.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode == "kneel" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, _knockback: float) -> void:
	velocity.x = dir * 40.0
	_set_mode("kneel")
	Game.sfx("clang", -2.0)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "scream":
		var left := scream_time - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left < 0.35 and left > 0.0 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "scream") or super._tell_red()
