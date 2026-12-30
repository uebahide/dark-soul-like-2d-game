class_name DrownedLamp
extends Enemy
## 水死火のランタン（海の鬼火）：沈んだ船の灯にとじこめられた魂。魔法でしか傷つかない。
## ・はなれて うかび、火のしずくを3つ吐く（spit。床でしばらく燃える）
## ・火だけになって、主人公を突きぬける（gather → dash。赤）。転がってよける。そのあと灯が消える（dim）
## ・剣で斬っても傷つかないが、火が吹き消えて しばらく何もできない（dim）。その間は 魔法がよく効く
## 絵は tools/art/monsters/drowned_lamp.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("水死火のランタン")
@export var drop_damage := 9.0
@export var dash_damage := 15.0
@export var dash_speed := 340.0
@export var gather_time := 0.6
@export var dim_time := 1.5
@export var dim_bonus := 1.6

const SPIT := 0.45
const FIRE := Color(0.3, 1.25, 4.0)

var _mode := ""             # spit / gather / dash / dim
var _side := 1.0
var _dir := Vector2.RIGHT
var _done := false
var _bold := 0.0            # 剣で吹き消されない残り時間
var _turn := 0


func _ready() -> void:
	super._ready()
	_side = -1.0 if randf() < 0.5 else 1.0


func _physics_process(delta: float) -> void:
	_bold = maxf(0.0, _bold - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	visuals.rotation = 0.0
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	visuals.rotation = 0.0
	_side = -_side if randf() < 0.5 else _side
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.rotation = 0.0
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	var target := player.global_position + Vector2(_side * 112.0, -62.0 + sin(_t * 1.9) * 12.0)
	var gap := target - global_position
	velocity = velocity.move_toward(gap.limit_length(1.0) * move_speed * (1.0 if gap.length() > 20.0 else 0.4), 180.0 * delta)
	_set_facing(1 if to.x >= 0.0 else -1)
	_play("walk")
	if _cooldown == 0.0 and absf(to.x) > 40.0 * _size and absf(to.x) < 170.0 * _size and absf(to.y) < 110.0 * _size:
		_turn += 1
		_set_mode("gather" if _turn % 2 == 0 else "spit")
		EnemyVoice.play(self, "attack")


func _do_mode(delta: float) -> void:
	match _mode:
		"spit":
			velocity = velocity.move_toward(Vector2.ZERO, 260.0 * delta)
			if not _done and _t >= SPIT:
				_done = true
				Game.sfx("magic", -6.0)
				var from := global_position + Vector2(facing * 8.0, 2.0) * _size
				var far := absf(player.global_position.x - from.x) if _player_alive() else 100.0
				for i in 3:
					var goal := maxf(24.0, far + (i - 1) * 44.0)
					FirePatch.make(get_parent(), from, drop_damage * power * (1.4 if elite else 1.0), {"width": 13.0, "life": 1.8, "vel": Vector2(facing * goal / 0.62, -50.0)}).modulate = FIRE
			if _t >= SPIT + 0.4:
				_calm(randf_range(1.4, 2.2))
		"gather":
			velocity = velocity.move_toward(Vector2(-facing * 20.0, 0.0), 260.0 * delta)
			if _player_alive() and _t < gather_time - 0.15:
				var to := player.global_position + Vector2(0, -20) - global_position
				_set_facing(1 if to.x >= 0.0 else -1)
				_dir = to.normalized()
			if _t >= gather_time:
				_set_mode("dash")
				Game.sfx("swing_heavy", -5.0)
				if absf(_dir.x) < 0.5 * _size:
					_dir = Vector2(facing * 0.5, signf(_dir.y) * 0.866)
				visuals.rotation = asin(clampf(_dir.y, -1.0, 1.0)) * facing
		"dash":
			velocity = _dir * dash_speed
			if is_on_floor() or is_on_wall():
				_dir.y = minf(_dir.y, 0.0)
				visuals.rotation = 0.0
			if not _done and _player_alive():
				var to := player.global_position + Vector2(0, -18) - global_position
				if absf(to.x) < 24.0 * _size and absf(to.y) < 32.0 * _size:
					_done = player.take_hit(dash_damage * power * (1.4 if elite else 1.0), global_position.x - _dir.x * 20.0, 160.0, true)
			if _t >= 0.55 or is_on_wall():
				_set_mode("dim")
		"dim":
			var low := not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 48.0 * _size), 1)).is_empty()
			velocity = velocity.move_toward(Vector2(0, -50.0 if low else sin(_t * 5.0) * 10.0), 700.0 * delta)
			if _t >= dim_time:
				_bold = 3.0
				Game.sfx("bonfire", -12.0)
				_calm(randf_range(0.8, 1.4))


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state != State.DEAD and not Game.magic_hit:
		var r := super.take_hit(damage, from_x, poise_damage, knockback)      # 「剣が すりぬける」の知らせ
		if _bold == 0.0 and _mode != "dim" and _mode != "dash":
			_set_mode("dim")
			velocity = Vector2((1.0 if global_position.x >= from_x else -1.0) * 130.0, -30.0)
			Game.sfx("land", -8.0)
		return r
	if _mode == "dim":
		return super.take_hit(damage * dim_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	var left := -1.0
	match _mode:
		"spit": left = SPIT - _t
		"gather": left = gather_time - _t
	return 0.35 + 0.4 * (1.0 - left / 0.35) if state == State.SPECIAL and left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _mode == "gather"


func _finish_death(dir: float) -> void:
	visuals.rotation = 0.0
	super._finish_death(dir)
