class_name SkullWasp
extends Enemy
## 首巣のはち：人の生首を巣にして かかえて飛ぶ、大きなはち。
## ・ななめ上でねらいをつけ（aim。黄）、針をつき出して まっすぐ落ちてくる（stab）
## ・よけられると 針が地面にささり、羽をばたつかせて もがく（stuck）＝攻めどき
## ・首のあなから 幼虫をはき出す（spit）。幼虫は地面をはってくる（swamp_brood.gd）
## 絵は tools/art/monsters/skull_wasp.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("首巣のはち")
@export var stab_damage := 14.0
@export var stab_speed := 350.0
@export var larva_damage := 7.0
@export var aim_time := 0.6
@export var stuck_time := 1.7
@export var stuck_bonus := 1.5
@export var spit_every := 7.0

const TIP := Vector2(0, 50)         # 体の中心から 針の先まで
const STUCK_H := 42.0               # ささったとき、体の中心から床までの高さ

static var _turn := -1000           # いちどに つっこむのは1ぴきだけ

var _mode := ""             # aim / stab / stuck / spit
var _hit := false
var _did := false
var _dir := Vector2.DOWN
var _side := 1.0
var _spit_wait := 3.5


func _ready() -> void:
	super._ready()
	_side = -1.0 if randf() < 0.5 else 1.0


func _physics_process(delta: float) -> void:
	_spit_wait = maxf(0.0, _spit_wait - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_hit = false
	_did = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	visuals.position.x = 0.0
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.position.x = 0.0
	super._ai(delta)


func _chase_flying(delta: float, to: Vector2) -> void:
	# ななめ上で、小きざみに ジグザグ飛ぶ
	if randf() < 0.5 * delta:
		_side = -_side
	var target := player.global_position + Vector2(78.0 * _side + sin(_t * 9.0) * 14.0, -98.0 + sin(_t * 6.0) * 9.0)
	velocity = velocity.move_toward((target - global_position).limit_length(1.0) * move_speed * (1.5 if _t < 0.6 else 1.0), 420.0 * delta)
	_play("walk")
	if _cooldown > 0.0 or to.y < 40.0 * _size or to.y > 150.0 * _size:
		return
	if _spit_wait == 0.0 and absf(to.x) < 130.0 * _size and get_tree().get_nodes_in_group("swamp_brood").size() < 4:
		_spit_wait = spit_every * randf_range(0.9, 1.3)
		_set_mode("spit")
	elif absf(to.x) < 120.0 * _size and Engine.get_physics_frames() - _turn > 50:
		_turn = Engine.get_physics_frames()
		_set_mode("aim")
		EnemyVoice.play(self, "attack", true)


func _floor_gap() -> float:
	var a := global_position
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, a + Vector2(0, 90), 1))
	return hit.position.y - a.y if not hit.is_empty() else 999.0


func _do_mode(delta: float) -> void:
	match _mode:
		"aim":
			velocity = velocity.move_toward(-_dir * 26.0, 420.0 * delta)
			if _player_alive() and _t < aim_time - 0.14:
				var to := player.global_position - global_position
				_set_facing(1 if to.x >= 0.0 else -1)
				_dir = (to + Vector2(0, -12) - TIP).normalized()
				_dir.y = maxf(_dir.y, 0.25)
				_dir = _dir.normalized()
			if _t >= aim_time:
				_set_mode("stab")
				Game.sfx("foe_thrust", -6.0)
		"stab":
			velocity = _dir * stab_speed
			if not _hit and _player_alive():
				var to := player.global_position + Vector2(0, -16) - global_position
				if absf(to.x) < 21.0 * _size and to.y > -24.0 * _size and to.y < 66.0 * _size:
					_hit = player.take_hit(stab_damage * power * (1.4 if elite else 1.0), global_position.x, 130.0, false)
			var gap := _floor_gap()
			if gap <= STUCK_H + 7.0:
				var was := _hit
				global_position.y += gap - STUCK_H
				_set_mode("stuck")
				_hit = was
				Game.sfx("clang", -10.0)
			elif _t > 0.7 or get_slide_collision_count() > 0:
				_calm(attack_cooldown)
		"stuck":
			velocity = Vector2.ZERO
			visuals.position.x = sin(_t * 46.0) * 1.0
			if _t >= (stuck_time * 0.55 if _hit else stuck_time):      # 当てたときは 早くぬける
				_calm(attack_cooldown)
				velocity.y = -130.0
		"spit":
			velocity = velocity.move_toward(Vector2.ZERO, 420.0 * delta)
			if _t >= 0.28 and not _did:
				_did = true
				Game.sfx("foe_light", -12.0)
				for i in 2:
					SwampBrood.make(get_parent(), global_position + Vector2(facing * 8.0, 34.0) * _size, Vector2(facing * (40.0 + i * 70.0), -60.0), "larva", larva_damage * power)
			if _t >= 0.6:
				_calm(attack_cooldown * 0.6)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "stuck":
		return super.take_hit(damage * stuck_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := aim_time - _t if _mode == "aim" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.4) if left > 0.0 and left < 0.4 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return false if state == State.SPECIAL else super._tell_red()
