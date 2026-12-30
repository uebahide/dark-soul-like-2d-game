class_name LeafHunter
extends SwiftFoe
## 木の葉の狩人：森に入った人を狩る、落ち葉の体の射手。近づくと 葉になって消え、べつの所から射る。
## ・矢（shoot。黄）：1本、または 間をずらして3本
## ・とびあがって 空中から3本の矢（air。黄）。着地したあとが攻めどき
## ・近くでは 弓の両はしの刃で2回斬る（slash。黄）
## ・葉になって消え（gone）、うしろか 反対がわに出る
## ・分身（split）：左右に2人あらわれて 同時に弓をひく。にせものは 目が光らず、斬ると葉になって ちる
## 絵は tools/art/monsters/leaf_hunter.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const LEAF := Color(0.85, 0.42, 0.14)

@export_group("木の葉の狩人")
@export var arrow_damage := 9.0
@export var blade_damage := 11.0
@export var split_every := 9.0
@export var is_copy := false        ## にせもの（分身）なら true

var _volleys := 0
var _gone_wait := 1.0
var _split_wait := 4.0
var _shots: Array = []
var _spot := Vector2.ZERO
var _after := ""            # 出てきたあとに使う技
static var _hinted := false


func _physics_process(delta: float) -> void:
	_gone_wait = maxf(0.0, _gone_wait - delta)
	_split_wait = maxf(0.0, _split_wait - delta)
	super._physics_process(delta)
	if is_copy and _t_all > 3.2 and state != State.DEAD:
		_burst()


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var dist := _gap()
	if dist < 50.0 and _gone_wait == 0.0 and _cooldown > 0.1 and is_on_floor():
		_vanish("")
		return
	if _cooldown == 0.0 and is_on_floor() and absf(player.global_position.y - global_position.y) < sight_height:
		_choose()
		return
	_dance(delta, 88.0, 165.0, move_speed)


func _choose() -> void:
	var dist := _gap()
	var r := randf()
	_face()
	if _split_wait == 0.0 and not is_copy and dist < 230.0:
		_split_wait = split_every * randf_range(0.8, 1.2)
		_vanish("split")
	elif dist < 58.0 and r < 0.75:
		_blades()
	elif dist < 240.0:
		if r < 0.3:
			_leap()
		elif r < 0.45 and _gone_wait == 0.0:
			_vanish("blades")
		elif _volleys >= 2:         # 矢ばかりに ならないように、2回うったら 動きを変える
			_volleys = 0
			if _gone_wait == 0.0: _vanish("blades")
			else: _leap()
		else:
			_volleys += 1
			_aim_at(1 if randf() > _tricky() else 3)
	else:
		_cooldown = 0.2
		_side = signf(player.global_position.x - global_position.x)


func _aim_at(n: int) -> void:
	_face()
	_set_mode("shoot")
	_shots = [0.62]
	if n > 1:
		_shots = [0.52, 0.72, 1.18]        # 3本目だけ おくれてくる
	for at: float in _shots:
		_hits.append([at, 1.0, 0.0, 0.0, 0.0, false])


func _blades() -> void:
	_set_mode("slash")
	_hits = [[0.26, -6.0, 46.0, 44.0, blade_damage, false], [0.44 if randf() > 0.4 else 0.72, -6.0, 50.0, 46.0, blade_damage, false]]
	EnemyVoice.play(self, "attack")


func _leap() -> void:
	_set_mode("air")
	EnemyVoice.play(self, "attack")


func _vanish(after: String) -> void:
	_after = after
	_gone_wait = randf_range(2.6, 4.2)
	_set_mode("gone")


func _loose(at: Vector2, spread := 0.0, speed := 330.0) -> void:
	Game.sfx("swing", -5.0)
	var from := global_position + at * _size
	var aim := (player.global_position + Vector2(0, -16) - from).angle() if _player_alive() else (0.0 if facing > 0 else PI)
	FlyingBlade.make(get_parent(), from, Vector2.from_angle(aim + spread) * speed, 0.0 if is_copy else arrow_damage * power * (1.4 if elite else 1.0), "arrow")


func _do_mode(delta: float) -> void:
	match _mode:
		"shoot":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			sprite.pause()
			var until := 9.0
			for at: float in _shots:
				if _t < at:
					until = minf(until, at - _t)
				elif _t - delta < at:
					_loose(Vector2(facing * 22.0, -34.0))
			sprite.frame = 7 if until > 5.0 and _t > float(_shots[-1]) + 0.2 else 6 if until > 5.0 else 3 if until < 0.2 else 1 if until < 0.34 else 0
			if until < 0.3 and until > 0.1:
				_face()
			if _t > float(_shots[-1]) + 0.35:
				_calm(attack_cooldown * randf_range(0.6, 1.2))
		"slash":
			var hot := false
			for h in _hits:
				hot = hot or absf(_t - float(h[0])) < 0.07
			velocity.x = move_toward(velocity.x, facing * 160.0 if hot and _ground_ahead(facing, 16.0) else 0.0, 1600.0 * delta)
			var b := float(_hits[1][0])
			sprite.pause()
			sprite.frame = 0 if _t < 0.22 else 2 if _t < 0.32 else 3 if _t < b - 0.03 else 4 if _t < b + 0.07 else 5
			if _t > b + 0.4:
				_calm(attack_cooldown * 0.8)
		"air":
			sprite.pause()
			if _t < 0.26:
				velocity.x = 0.0
				sprite.frame = 0
			elif not _done and _n == 0:
				_n = 1
				velocity = Vector2(-facing * 60.0 if _ground_ahead(-facing, 50.0) else 0.0, -300.0)
				_hits = [[0.6, 1.0, 0.0, 0.0, 0.0, false]]
				Game.sfx("roll", -4.0)
			elif not _done:
				if _t > 0.42 and _t < 0.8:          # 宙で 止まって ねらう
					velocity = Vector2(0, -8)
					_face()
				sprite.frame = 1 if _t < 0.44 else 3 if _t < 0.6 else 4
				if _t >= 0.6 and _t - delta < 0.6:
					for k in 3:
						_loose(Vector2(facing * 18.0, -26.0), (k - 1) * 0.2, 300.0)
				if is_on_floor() and _t > 0.8:
					_done = true
					_t = 2.0
			else:
				velocity.x = 0.0
				sprite.frame = 5
				_bonus = 1.4
				if _t > 2.55:
					_calm(attack_cooldown)
		"gone":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if visuals.visible and _t >= 0.28:
				_scatter(LEAF, 26)
				_show_self(false)
				Game.sfx("roll", -5.0)
			if not _done and _t >= 0.5:
				_done = true
				var s := signf(player.global_position.x - global_position.x) if _player_alive() else 1.0
				_spot = _spot_beside([s * 40.0, -s * 40.0] if _after == "blades" else [s * 120.0, -s * 130.0, s * 90.0, -s * 90.0, s * 60.0])
				_scatter(LEAF, 12, _spot)
			if _t >= 0.8:
				global_position = _spot
				velocity = Vector2.ZERO
				_show_self(true)
				_scatter(LEAF, 14)
				_face()
				match _after:
					"blades": _blades()
					"split": _split()
					_: _aim_at(1)


## 分身：主人公をはさんで もう1人出し、いっしょに弓をひく
func _split() -> void:
	_aim_at(3)
	if not _player_alive():
		return
	var s := signf(player.global_position.x - global_position.x)
	for dx: float in [s * 115.0, s * 60.0]:
		var at := _spot_beside([dx])
		if at == global_position:
			continue
		var c: LeafHunter = (load(scene_file_path) as PackedScene).instantiate()
		c.is_copy = true
		c.souls = 0
		c.max_hp = 1.0
		c.position = get_parent().to_local(at) if get_parent() is Node2D else at
		get_parent().add_child(c)
		c.hp = 1.0
		c.home = at
		c._home_set = true
		c.player = player
		c.modulate = Color(0.75, 0.68, 0.62, 0.9)
		c._scatter(LEAF, 14)
		c._aim_at(3)
		break
	if not _hinted:
		_hinted = true
		Game.banner.emit("木の葉の分身", "色のうすいほうは にせもの。矢も 当たらない", Color(1.0, 0.75, 0.45))


func _burst() -> void:
	_scatter(LEAF, 26)
	queue_free()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if is_copy:
		Game.sfx("roll", -4.0)
		_burst()
		return true
	return super.take_hit(damage, from_x, poise_damage, knockback)
