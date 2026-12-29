class_name TornCorpse
extends Enemy
## 這いずる屍：腰から下がちぎれた死体。長いうでで はい寄って、足首をつかむ。
## ・死体のふりをして待つ（fake）。近づくと、目をあける（wake）。気づいて先に斬れば、大きなダメージ
## ・ゆっくりはって来て、近くなると急に速くなる
## ・体を起こしてから、低くつかみかかる（attack。赤い合図＝防御できない）。ジャンプか回避でよける
## ・つかまると、かみつかれる（hold）。ボタンを連打すると、ふりほどける
## ・外すと、つめが地面にささって動けない（stuck）＝攻めどき
## ・倒しても、一度だけはね起きる（fallen）。強攻撃でとどめをさすか、たおれている間に斬れば、もう起きない
## 絵は tools/art/monsters/crawler.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("這いずる屍")
@export var play_dead := true           ## 死んだふりをする（置いた場所のマス番号で、5つに3つがふりをする。ほかは、はじめから はっている）
@export var wake_range := 74.0          ## 死んだふりから起きる距離
@export var ambush_bonus := 2.0         ## 死んだふりの間に斬ったときの、ダメージの倍率
@export var rush_speed := 118.0         ## 近くなったときの速さ
@export var stuck_time := 1.25          ## つめがささって動けない秒数
@export var stuck_bonus := 1.4          ## その間に受けるダメージの倍率
@export var bite_damage := 9.0          ## かみつき1回のダメージ
@export var bites := 3                  ## ふりほどかないと、この回数かまれる
@export var mash_need := 5              ## ふりほどくのに必要な、ボタンを押す回数
@export var fallen_time := 1.7          ## 倒れてから、はね起きるまでの秒数

const BITE_GAP := 0.62
const HOLD_DIST := 38.0                 # つかんでいるときの、主人公との距離

static var _hinted := false             # 「連打」の説明を出したか（1回だけ）
static var _holder: TornCorpse = null   # いま主人公をつかんでいる屍（1体だけ）

var _mode := ""             # fake / wake / hold / stuck / fallen
var _set_up := false
var _twitch := 1.0
var _mash := 0
var _bitten := 0
var _hold_x := 0.0
var _rose := false
var _heavy := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0      # つづけて つかみかからない（外したときは、必ずすきができる）


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _set_up:
		_set_up = true
		if play_dead and int(global_position.x / 16.0) % 5 < 3 and state != State.DEAD:
			_set_mode("fake", "dead")


func _exit_tree() -> void:
	_let_go()


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim)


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
		_let_go()
	super._ai(delta)


func _do_mode(delta: float) -> void:
	if _mode != "hold":
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	match _mode:
		"fake":
			# ときどき、指がぴくっと動く（よく見れば、見やぶれる）
			_twitch -= delta
			if _twitch <= 0.0:
				_twitch = randf_range(1.6, 3.2)
				sprite.play("twitch")
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < wake_range and absf(to.y) < 40.0:
					_wake()
		"wake":
			if _t >= 0.55:
				_calm(0.0)
		"hold":
			_do_hold()
		"stuck":
			if _t >= stuck_time:
				_calm(0.5)
		"fallen":
			if _t > fallen_time - 0.45 and sprite.animation != "twitch":
				sprite.play("twitch")
			if _t >= fallen_time:
				_rise()


func _wake() -> void:
	_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("wake", "wake")
	EnemyVoice.play(self, "alert", true)


# ---------- はい寄る ----------
func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)
	if _cooldown == 0.0 and absf(to.y) < sight_height and is_on_floor():
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)
			return
	if dist > HOLD_DIST and _can_walk(float(facing)):
		# 近くなると、急に速くなる。つかんだあとの休みの間は、ゆっくり
		var fast := dist < 120.0 and _cooldown < 0.3
		var speed := rush_speed if fast else move_speed * (0.55 + 0.75 * absf(sin(_t * 4.0)))
		velocity.x = move_toward(velocity.x, facing * speed, 700.0 * delta)
		_play("walk")
		sprite.speed_scale = 1.8 if fast else 0.8
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _enter(new_state: State) -> void:
	super._enter(new_state)
	sprite.speed_scale = 1.0


# ---------- つかむ ----------
func _state_attack(delta: float) -> void:
	super._state_attack(delta)
	if state == State.RECOVER and not _hit_done:
		_set_mode("stuck", "stuck")
		Game.sfx("land", -8.0)


func _check_hit(a: AttackData) -> void:
	super._check_hit(a)
	# バリアで防がれたときなどは、つかめない
	if _hit_done and player.state == Player.State.HURT and not is_instance_valid(_holder):
		_holder = self
		_mash = 0
		_bitten = 0
		_hold_x = player.global_position.x
		_set_mode("hold", "hold")
		EnemyVoice.play(self, "attack", true)
		if not _hinted:
			_hinted = true
			Game.banner.emit("足首をつかまれた", "攻撃ボタン（A）を連打して ふりほどく", Color(1.0, 0.7, 0.6))


func _do_hold() -> void:
	if not _player_alive() or absf(player.global_position.y - global_position.y) > 40.0 or absf(player.global_position.x - _hold_x) > 60.0:
		_let_go()
		_calm(0.8)
		return
	# 主人公を その場にとめておく
	player.global_position.x = _hold_x
	player.velocity = Vector2(0.0, maxf(player.velocity.y, 0.0))
	velocity.x = clampf((_hold_x - facing * HOLD_DIST - global_position.x) * 10.0, -160.0, 160.0)
	for b in ["attack", "heavy", "roll", "jump"]:
		if Input.is_action_just_pressed(b):
			_mash += 1
			visuals.position.x = 2.0 if _mash % 2 else -2.0
	if _mash >= mash_need:
		_shaken_off()
		return
	if _t >= BITE_GAP * (_bitten + 1):
		_bitten += 1
		var last := _bitten >= bites
		if player._invincible < 2.0:     # つかまっている間は、当たったあとの無敵がない
			player._invincible = 0.0
		if player.take_hit(bite_damage * power * (1.4 if elite else 1.0), global_position.x, 170.0 if last else 0.0, true):
			Game.sfx("hit", -4.0)
		if last:
			_let_go()
			_calm(1.1)


## ふりほどかれた：後ろへはじかれて、しばらく動けない
func _shaken_off() -> void:
	_let_go()
	player._invincible = maxf(player._invincible, 0.4)
	Game.sfx("swing_heavy", -6.0)
	EnemyVoice.play(self, "hurt")
	_poise = 0.0
	_cooldown = 0.6
	_mode = ""
	_on_stagger(-float(facing), 150.0)
	_t = -0.5


func _let_go() -> void:
	visuals.position.x = 0.0
	if _holder == self:
		_holder = null


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	_heavy = poise_damage >= 2.5
	if _mode == "fallen" and state == State.SPECIAL and _t < 0.35:
		return false            # 倒した勢いの続きでは、とどめにならない
	var was := _mode if state == State.SPECIAL else ""
	if was == "fake":
		damage *= ambush_bonus
	elif was == "stuck":
		damage *= stuck_bonus
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and was == "fake" and state == State.SPECIAL and _mode == "fake":
		_wake()
	return ok


func _can_flinch(poise_damage: float) -> bool:
	if state == State.SPECIAL and _mode in ["fake", "wake", "hold"]:
		return false
	return super._can_flinch(poise_damage)


func _die(dir: float) -> void:
	_let_go()
	if _rose or _heavy:
		_finish_death(dir)      # 頭をつぶした。もう起きない
		return
	_rose = true
	_down = true
	velocity = Vector2(dir * 60.0, -50.0)
	_set_mode("fallen", "death")
	Game.sfx("enemy_death", -8.0)


## はね起きて、すぐに つかみかかる
func _rise() -> void:
	_down = false
	_mode = ""
	hp = max_hp * 0.35
	hp_changed.emit()
	_steady = 0.8
	_bar_time = 4.0
	EnemyVoice.play(self, "alert", true)
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
	if _player_alive() and absf(player.global_position.x - global_position.x) < 110.0:
		_start_attack(attacks[0])
	else:
		_enter(State.CHASE)
