class_name SkullEel
extends Enemy
## どくろ宿のうつぼ：さんごのはえた大きな頭の骨に すみついている。骨は動けないが、首は遠くまでのびる。
## ・はじめは ただの骨に見える（hidden）。近づくと目の穴から顔を出す（peek）
## ・低くかみつく（low。とびこえる）→ のびきって しばらく もどれない（loose）。のびた体を斬ると よく効く
## ・高くかみつく（high。すぐもどる）。骨をたたいても、ほとんど効かない
## ・弱ると骨がくだけて（crack）、外へ出る（_free）。床をはって すばやく追ってくる（freebite）
## 絵は tools/art/monsters/skull_eel.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("どくろ宿のうつぼ")
@export var wake_range := 120.0
@export var turn_time := 0.6
@export var loose_time := 1.4
@export var body_bonus := 1.5           ## のびた体を斬ったときの倍率
@export var skull_guard := 0.75         ## 骨が ふせぐ割合（強攻撃なら半分だけ）
@export var free_ratio := 0.45          ## 体力がこの割合より へると、骨がくだける
@export var free_speed := 82.0

var _mode := "hidden"       # hidden / peek / loose / back / crack
var _free := false
var _turn := 0.0
var _away := 0.0
var _part: EnemyPart
var _by_part := false
var _begun := false


func _ready() -> void:
	super._ready()
	_part = EnemyPart.make(self, Vector2(104, 22))
	_part.on_hit = func(_d: float) -> void: _by_part = true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _begun:
		_begun = true
		_set_mode("hidden")
	_part.position = Vector2(facing * 78.0, -17.0) * _size
	_part.on = not _free and (_mode == "loose" or (state == State.ATTACK and _attack.anim == "low" and _t > _attack.hit_from))


func _play(anim: String) -> void:
	if _free and anim in ["idle", "walk"]:
		anim = "free" + anim
	super._play(anim)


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
			_do_mode()
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _free:
		super._state_chase(delta)
		return
	velocity.x = 0.0
	_play("idle")
	if not _player_alive():
		_set_mode("hidden")
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_away = _away + delta if dist > wake_range * 1.7 or absf(to.y) > 90.0 * _size else 0.0
	if _away > 2.5:
		_away = 0.0
		_set_mode("hidden")
		return
	var side := 1 if to.x >= 0.0 else -1
	if side != facing and dist > 6.0 * _size:
		_turn += delta
		visuals.position.x = sin(_t * 40.0) * 0.8
		if _turn >= turn_time:
			_turn = 0.0
			visuals.position.x = 0.0
			_set_facing(side)
			Game.sfx("land", -12.0)
			_cooldown = maxf(_cooldown, 0.25)
		return
	_turn = 0.0
	visuals.position.x = 0.0
	if _cooldown == 0.0 and absf(to.y) < sight_height:
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)


func _pick_attack(dist: float) -> AttackData:
	var list: Array[AttackData] = []
	for a in attacks:
		if a.anim.begins_with("free") == _free and dist <= a.use_range:
			list.append(a)
	return list.pick_random() if not list.is_empty() else null


func _do_mode() -> void:
	match _mode:
		"hidden":
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < wake_range and absf(to.y) < 60.0 * _size:
					_wake()
		"peek":
			if _t >= 0.4:
				_calm(0.25)
		"loose":
			if _t >= loose_time:
				_set_mode("back")
		"back":
			if _t >= 0.2:
				_calm(0.7)
		"crack":
			if _t >= 0.62:
				_free = true
				move_speed = free_speed
				_calm(0.2)


func _wake() -> void:
	_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("peek")
	EnemyVoice.play(self, "alert", true)


func _state_attack(delta: float) -> void:
	if _attack.anim == "low" and _t >= _attack.hit_to:
		_set_mode("loose")
		return
	super._state_attack(delta)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var part := _by_part
	_by_part = false
	if _mode == "crack" and state == State.SPECIAL:
		return false
	if _free:
		return super.take_hit(damage, from_x, poise_damage, knockback)
	if state == State.SPECIAL and _mode == "hidden" and _player_alive():
		_wake()
	if part:
		damage *= body_bonus
	elif not Game.magic_hit:
		Game.sfx("clang", -6.0)
		damage *= 1.0 - skull_guard * (0.5 if poise_damage >= 2.5 else 1.0)
		poise_damage = 0.0
	var r := super.take_hit(damage, from_x, poise_damage if _mode != "loose" else 0.0, 0.0)
	if state != State.DEAD and hp <= max_hp * free_ratio:
		visuals.position.x = 0.0
		_set_mode("crack")
		Game.sfx("clang", 0.0)
		EnemyVoice.play(self, "hurt", true)
	return r


func _on_stagger(dir: float, knockback: float) -> void:
	super._on_stagger(dir, knockback if _free else 0.0)
	if _free:
		sprite.play("freehurt")
