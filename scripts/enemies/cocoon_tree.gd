class_name CocoonTree
extends Enemy
## みの虫の古木（動く古木）：枝に、人を くるんだ「みの」を ぶらさげた枯れ木。
## ・ただの木のふり（sleep）をして待つ。近づくか斬ると、目をさます（wake）
## ・みののついた枝を ふりまわす（swing。黄）。遠くまでとどく
## ・体をゆすって（shake）、みのを 頭の上に落とす（赤い輪から出る）。1つからは 幼虫が出てくる
##   落としたあとは 枝がからになって つかれる（tired）＝攻めどき。口が開いていて よく効く
## 絵は tools/art/monsters/cocoon_tree.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("みの虫の古木")
@export var drop_damage := 14.0
@export var larva_damage := 7.0
@export var shake_every := 6.0
@export var wake_near := 92.0
@export var tired_time := 1.8
@export var tired_bonus := 1.5
@export var asleep_bonus := 1.5

static var DROP: Texture2D = HdTex.of(preload("res://assets/sprites/cocoon_drop.png"))
const SHAKE_AT := 0.5

var _mode := ""             # wake / shake / tired
var _asleep := true
var _shake_wait := 1.5
var _drops := 0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0
	sprite.play("sleep")
	_bar.visible = false


func _physics_process(delta: float) -> void:
	_shake_wait = maxf(0.0, _shake_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_drops = 0
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func wake() -> void:
	if not _asleep:
		return
	_asleep = false
	_bar.visible = true
	_set_mode("wake")
	EnemyVoice.play(self, "alert", true)
	Game.sfx("slam", -8.0)


func _ai(delta: float) -> void:
	if _asleep and state != State.DEAD:
		velocity.x = 0.0
		_play("sleep")
		if _player_alive():
			var to := player.global_position - global_position
			if absf(to.x) < wake_near * _size and absf(to.y) < 60.0 * _size:
				_set_facing(1 if to.x >= 0.0 else -1)
				wake()
		return
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor() and not _too_far() and _cooldown == 0.0 and _shake_wait == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) < 210.0 * _size and absf(to.y) < sight_height:
			_shake_wait = shake_every * randf_range(0.9, 1.3)
			_set_mode("shake")
			EnemyVoice.play(self, "attack", true)
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"wake":
			if _t >= 0.7:
				_calm(0.3)
		"shake":
			var n := 4 if elite else 3
			if _t >= SHAKE_AT + _drops * 0.42 and _drops < n and _player_alive():
				# 今いる所 → 走る先、の順に落とす
				var x := player.global_position.x + player.velocity.x * 0.35
				var hand := JudgingHand.make(get_parent(), Vector2(x, player.global_position.y if player.is_on_floor() else global_position.y), drop_damage * power * (1.4 if elite else 1.0), DROP)
				hand._hand.modulate = Color(1, 1, 1, 0)
				_drops += 1
				if _drops == n and get_tree().get_nodes_in_group("swamp_brood").size() < 3:
					get_tree().create_timer(0.8, false, true).timeout.connect(_hatch.bind(Vector2(x, global_position.y - 14.0)))
			if _t >= SHAKE_AT + n * 0.42 + 0.35:
				_set_mode("tired")
		"tired":
			if _t >= tired_time:
				_calm(0.5)


func _hatch(at: Vector2) -> void:
	if is_inside_tree() and state != State.DEAD:
		SwampBrood.make(get_parent(), at, Vector2(0, -120), "larva", larva_damage * power)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _asleep and state != State.DEAD:
		var r := super.take_hit(damage * asleep_bonus, from_x, 0.0, 0.0)      # ふいうち
		if state != State.DEAD:
			_set_facing(1 if from_x >= global_position.x else -1)
			wake()
		return r
	if state == State.SPECIAL and _mode == "tired":
		return super.take_hit(damage * tired_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, 0.0 if state == State.SPECIAL else poise_damage, knockback * 0.3)


func _finish_death(dir: float) -> void:
	_asleep = false
	_bar.visible = true
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := SHAKE_AT - _t if _mode == "shake" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "shake" if state == State.SPECIAL else super._tell_red()
