class_name FeatherAssassin
extends SwiftFoe
## 黒羽の刺客：からすの頭の骨をかぶり、黒い羽を着た人。軽くて速いが、うたれ弱い。
## ・せわしなく走って 間合いをはかる
## ・かけぬけ斬り（dash。黄）：低くかがんで、主人公を通りこす。ときどき すぐ もどってくる。止まった所が攻めどき
## ・連続斬り（flurry。黄）：2回斬って、ひと呼吸おいてから3回目
## ・とびのいて 羽のナイフを3本（hop）。そのまま かけぬけてくることもある
## ・羽になって消え（vanish）、うしろに出て刺す（back。黄）。出る場所には 羽が まう
## 絵は tools/art/monsters/feather_assassin.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const DARK := Color(0.32, 0.28, 0.5)

@export_group("黒羽の刺客")
@export var dash_damage := 15.0
@export var stab_damage := 17.0
@export var feather_damage := 7.0
@export var dash_speed := 430.0

var _vanish_wait := 3.0
var _spot := Vector2.ZERO


func _physics_process(delta: float) -> void:
	_vanish_wait = maxf(0.0, _vanish_wait - delta)
	super._physics_process(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	if _cooldown == 0.0 and is_on_floor() and absf(player.global_position.y - global_position.y) < sight_height:
		_choose()
		return
	_dance(delta, 62.0, 118.0, move_speed)


func _choose() -> void:
	var dist := _gap()
	var r := randf()
	_face()
	if _vanish_wait == 0.0 and dist < 170.0 and r < 0.4:
		_vanish_wait = randf_range(4.0, 6.5)
		_set_mode("vanish")
	elif dist < 48.0:
		if r < 0.7:
			_slash()
		else:
			_hop()
	elif dist < 180.0:
		if r < 0.72:
			_n = 0
			_dash(0.42)
		else:
			_hop()
	else:
		_cooldown = 0.2
		_side = signf(player.global_position.x - global_position.x)


func _dash(wait: float) -> void:
	_face()
	_set_mode("dash")
	_side_t = wait               # かがむ時間（連続のときは短い）
	_hits = [[wait, 1.0, 0.0, 0.0, 0.0, false]]      # 合図の光だけ。当たりは走りながら見る
	EnemyVoice.play(self, "attack")


func _slash() -> void:
	_set_mode("flurry")
	_hits = [[0.22, -4.0, 40.0, 40.0, 9.0, false], [0.36, -4.0, 42.0, 40.0, 9.0, false], [0.84, -4.0, 50.0, 40.0, 14.0, false]]
	EnemyVoice.play(self, "attack")


func _hop() -> void:
	_set_mode("hop")
	velocity = Vector2(-facing * (210.0 if _ground_ahead(-facing, 60.0) else 20.0), -190.0)
	Game.sfx("roll", -6.0)


func _do_mode(delta: float) -> void:
	match _mode:
		"dash":
			var w := _side_t
			if _t < w:
				velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
				sprite.pause()
				sprite.frame = 0 if _t < w * 0.5 else 2
			elif _t < w + 0.4 and not _done:
				if _t - delta < w:
					Game.sfx("swing_heavy", -6.0)
					_n += 1
					_echo(DARK)
				sprite.frame = 3 if _t < w + 0.1 else 5
				velocity.x = facing * dash_speed
				_echo(Color(DARK, 0.7), 0.045, 0.22)
				if _next < 2 and _strike(-14.0, 34.0, 40.0, dash_damage):
					_next = 2
				var past := (global_position.x - player.global_position.x) * facing if _player_alive() else 0.0
				if past > 52.0 or not _ground_ahead(facing, 26.0):
					_done = true
					_t = w + 0.4
			else:
				velocity.x = move_toward(velocity.x, 0.0, 2200.0 * delta) if _ground_ahead(signf(velocity.x), 14.0) else 0.0      # すべって がけから落ちない
				sprite.frame = 6
				if _n == 1:
					_n = 5 if randf() < 0.45 else 9       # 5＝すぐ もどってくる
				if _n == 5 and _t > w + 0.56:
					_dash(0.3)
					return
				_bonus = 1.4
				if _t > w + 0.95:
					_calm(attack_cooldown * randf_range(0.6, 1.1))
		"flurry":
			var go := (_t > 0.16 and _t < 0.4) or (_t > 0.78 and _t < 0.92)
			velocity.x = move_toward(velocity.x, facing * 130.0 if go and _ground_ahead(facing, 16.0) else 0.0, 1400.0 * delta)
			if _t >= 1.15:
				_calm(attack_cooldown)
		"hop":
			sprite.pause()
			sprite.frame = 0 if _t < 0.12 else (1 if _t < 0.24 else 2)
			if not _done and _t >= 0.24:
				_done = true
				_face()
				Game.sfx("swing", -4.0)
				var from := global_position + Vector2(facing * 14.0, -26.0)
				var aim := (player.global_position + Vector2(0, -18) - from).angle() if _player_alive() else (0.0 if facing > 0 else PI)
				for i in 3:
					FlyingBlade.make(get_parent(), from, Vector2.from_angle(aim + (i - 1) * 0.2) * 270.0, feather_damage * power * (1.4 if elite else 1.0))
			if _t > 0.3 and is_on_floor():
				if randf() < 0.5 and _gap() < 200.0:
					_n = 1
					_dash(0.34)
				else:
					_calm(attack_cooldown * 0.7)
		"vanish":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if visuals.visible and _t >= 0.24:
				_scatter(Color(0.2, 0.17, 0.32), 22)
				_show_self(false)
				Game.sfx("roll", -4.0)
			if not _done and _t >= 0.5:
				_done = true
				var s := signf(player.global_position.x - global_position.x) if _player_alive() else 1.0
				_spot = _spot_beside([s * 34.0, -s * 34.0, s * 20.0])
				_scatter(Color(0.45, 0.38, 0.7), 10, _spot)
			if _t >= 0.76:
				global_position = _spot
				velocity = Vector2.ZERO
				_show_self(true)
				_face()
				_scatter(Color(0.2, 0.17, 0.32), 12)
				_set_mode("back")
				_hits = [[0.34, -8.0, 46.0, 42.0, stab_damage, false]]
				EnemyVoice.play(self, "attack")
		"back":
			velocity.x = move_toward(velocity.x, facing * 70.0 if _t > 0.28 and _t < 0.4 else 0.0, 900.0 * delta)
			if _t > 0.5:
				_bonus = 1.4
			if _t >= 0.95:
				_calm(attack_cooldown)
