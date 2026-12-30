class_name MaidenKnight
extends Enemy
## 鉄の処女の騎士（黒鉄の重騎士）：中が空のよろい。胸が扉になっていて、内がわに針がならぶ。
## ・ふりおろし（cleave）、なぎはらい（sweep）。どちらも防御できる
## ・胸の扉を開いて（open。赤い合図）つっこみ（lunge）、当たると主人公をとじこめる（closed。連打で出る）
## ・よけると、しばらく胸が開いたまま（miss）＝攻めどき。中はやわらかい
## ・胸が閉じている間、前からの弱攻撃は よろいに はじかれて あまり効かない。後ろか、強攻撃か、開いた胸をねらう
## ・体勢をくずすと、ひざをついて胸が開く（kneel）
## 絵は tools/art/monsters/maiden_knight.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("鉄の処女")
@export var needle_damage := 9.0        ## とじこめている間、1回のダメージ（0.5秒ごとに3回）
@export var mash_need := 8              ## ぬけ出すのに いる連打の数
@export var open_time := 0.7            ## 扉を開いてから つっこむまで（合図）
@export var lunge_speed := 190.0
@export var miss_time := 1.4            ## 外したあと、胸が開いたままの秒数
@export var kneel_time := 2.2
@export var open_bonus := 1.6           ## 胸が開いている間に受けるダメージの倍率
@export var armor := 0.45               ## 前からの弱攻撃を、この割合だけへらす

var _mode := ""             # open / lunge / closed / miss / kneel
var _behind := 0.0
var _grab_cool := 2.0
var _mash := 0
var _pricks := 0
static var _hinted := false     # 連打の説明を出したか


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_grab_cool = maxf(0.0, _grab_cool - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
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
		_let_go()
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	# 重いので、ふり向くのが少しおそい
	if to.x * facing < -4.0 * _size:
		_behind += delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		if _behind < 0.35:
			return
	_behind = 0.0
	if _cooldown == 0.0 and _grab_cool == 0.0 and absf(to.x) < 120.0 * _size and absf(to.x) > 30.0 * _size and absf(to.y) < 40.0 * _size and not is_instance_valid(holder):
		_grab_cool = 5.5
		_set_facing(1 if to.x >= 0.0 else -1)
		_set_mode("open")
		EnemyVoice.play(self, "attack", true)
		Game.sfx("clang", -10.0)
		return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	if _mode != "lunge":
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"open":
			if _t >= open_time:
				_set_mode("lunge")
				Game.sfx("swing_heavy", -4.0)
		"lunge":
			velocity.x = facing * lunge_speed if _can_walk(float(facing)) else 0.0
			if _player_alive():
				var to := player.global_position - global_position
				if to.x * facing > -8.0 * _size and to.x * facing < 36.0 * _size and absf(to.y) < 44.0 * _size:
					if not is_instance_valid(holder) and player.take_hit(needle_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, true) and player.state == Player.State.HURT and _player_alive():
						_swallow()
						return
			if _t >= 0.55:
				_set_mode("miss")
		"closed": _hold()
		"miss":
			if _t >= miss_time:
				_calm(0.3)
		"kneel":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.3)


## 主人公を胸の中へ
func _swallow() -> void:
	holder = self
	_mash = 0
	_pricks = 0
	velocity.x = 0.0
	_set_mode("closed")
	Game.sfx("slam", -4.0)
	player.shake(4.0)
	player.visible = false
	if not _hinted:
		_hinted = true
		Game.banner.emit("鉄の処女に とじこめられた", "攻撃ボタン（A）を連打して ぬけ出す", Color(1.0, 0.7, 0.6))


func _hold() -> void:
	velocity.x = 0.0
	if not _player_alive():
		_let_go()
		_calm(1.0)
		return
	# つかんでいる間：主人公は動けず、姿も見えない
	player.global_position.x = global_position.x + facing * 10.0
	player.velocity = Vector2.ZERO
	player._t = 0.0
	player.visible = false
	for b in ["attack", "heavy", "roll", "jump", "guard", "move_left", "move_right"]:
		if InputMap.has_action(b) and Input.is_action_just_pressed(b):
			_mash += 1
			visuals.position.x = 2.0 if _mash % 2 else -2.0
	if _mash >= mash_need:
		_spit(false)
		return
	if _t >= 0.5 * (_pricks + 1):
		_pricks += 1
		player._invincible = 0.0
		player.take_hit(needle_damage * power * (1.4 if elite else 1.0), global_position.x, 0.0, true)
		player.shake(2.5)
		if _pricks >= 3:
			_spit(true)


## はき出す。連打でぬけ出したときは、騎士が大きくひるむ
func _spit(done: bool) -> void:
	var p := player
	_let_go()
	if is_instance_valid(p) and p.state != Player.State.DEAD:
		p._invincible = 0.9
		p.velocity = Vector2(facing * 190.0, -140.0)
	Game.sfx("clang", -2.0)
	_set_mode("miss")
	if done:
		_t = miss_time * 0.5


func _let_go() -> void:
	visuals.position.x = 0.0
	if holder == self:
		holder = null
		if is_instance_valid(player):
			player.visible = true


func _exit_tree() -> void:
	_let_go()


# ---------- ダメージ ----------
func _is_open() -> bool:
	return state == State.SPECIAL and _mode in ["open", "lunge", "miss", "kneel"]


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	var front := (from_x - global_position.x) * facing >= 0.0
	if _is_open() and front:
		damage *= open_bonus
	elif front and poise_damage < 2.5:
		damage *= 1.0 - armor
		Game.sfx("clang", -12.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode in ["kneel", "closed"] else super._can_flinch(poise_damage)


func _on_stagger(dir: float, _knockback: float) -> void:
	velocity.x = dir * 30.0
	_let_go()
	_set_mode("kneel")
	Game.sfx("clang", 0.0)


func _finish_death(dir: float) -> void:
	_let_go()
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "open":
		var left := open_time - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "open") or super._tell_red()
