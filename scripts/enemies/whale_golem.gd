class_name WhaleGolem
extends Enemy
## くじら骨のゴーレム：頭がなく、右うでの先が くじらの頭の骨。骨を食べる赤い虫が、中から動かしている。
## ・近く：頭の骨をふりあげて たたきつける（slam。黄）
## ・中くらい：頭の骨を せぼねごと のばして かみつく（cast。赤）。転がってよける
##   外すと 頭が床にささって ぬけない（stuck）＝攻めどき。あばらの中の虫に よく効く
## ・はなれている：床に手をついて、あばら骨を 順番につき出す（ribs。赤）。とびこえるか、転がる
## 骨はかたく、ふだんは 少し効きにくい。
## 絵は tools/art/monsters/whale_golem.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("くじら骨のゴーレム")
@export var cast_damage := 21.0
@export var rib_damage := 14.0
@export var special_every := 3.6
@export var stuck_time := 1.7
@export var stuck_bonus := 1.6
@export var bone_guard := 0.75

const CAST := 0.45
const RIBS := 0.5

var _mode := ""             # cast / stuck / ribs
var _flag := false
var _hit := false
var _special := 1.5
var _part: EnemyPart        # 頭の骨（ここも斬れる）
var _hit_frame := -1


func _ready() -> void:
	super._ready()
	_part = EnemyPart.make(self, Vector2(64, 34))


func _physics_process(delta: float) -> void:
	_special = maxf(0.0, _special - delta)
	super._physics_process(delta)
	_part.on = state != State.DEAD and _mode != "cast"
	_part.position = Vector2(facing * (152.0 if _mode == "stuck" else 90.0), -18.0) * _size


func _set_mode(m: String) -> void:
	_mode = m
	_flag = false
	_hit = false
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
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	var dir := 1 if to.x >= 0.0 else -1
	_set_facing(dir)
	if _cooldown == 0.0 and is_on_floor() and absf(to.y) < sight_height:
		if dist < attacks[0].use_range:
			_start_attack(attacks[0])
			return
		if _special == 0.0 and dist < 240.0 * _size:
			_special = special_every * randf_range(0.85, 1.2)
			_set_mode("cast" if dist < 195.0 * _size and randf() < 0.65 else "ribs")
			EnemyVoice.play(self, "attack")
			return
	if dist > 80.0 * _size and _can_walk(float(dir)):
		velocity.x = move_toward(velocity.x, dir * move_speed, 400.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play("idle")


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"cast":
			if not _flag and _t >= CAST:
				_flag = true
				Game.sfx("swing_heavy", 0.0)
			if _t >= CAST and _t < CAST + 0.17 and not _hit and _player_alive():
				var to := player.global_position - global_position
				var reach := lerpf(150.0, 212.0, (_t - CAST) / 0.17) * _size
				if to.x * facing > 0.0 and to.x * facing < reach and to.y > -46.0 * _size and to.y < 20.0 * _size:
					_hit = player.take_hit(cast_damage * power * (1.4 if elite else 1.0), global_position.x, 200.0, true)
			if _t >= CAST + 0.3:
				if _hit:
					_calm(0.8)
				else:
					_set_mode("stuck")
					Game.sfx("slam", -3.0)
		"stuck":
			if _t >= stuck_time:
				_calm(0.4)
		"ribs":
			if not _flag and _t >= RIBS:
				_flag = true
				Game.sfx("slam", -2.0)
				if _player_alive():
					player.shake(4.0)
				var from := global_position + Vector2(facing * 58.0, 0) * _size
				for i in 6:
					var at := from + Vector2(facing * i * 34.0, 0)
					# 段差や穴の先には 出さない
					var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0, -20), at + Vector2(0, 14), 1)
					if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
						break
					var s := FrostSpikes.make(get_parent(), at, rib_damage * power * (1.4 if elite else 1.0), {"width": 13.0, "height": 34.0, "warn": 0.36, "delay": i * 0.12})
					s.modulate = Color(1.0, 0.8, 0.62)
			if _t >= RIBS + 0.9:
				_calm(0.6)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	# 頭の骨と体に 同時に当たっても、1回ぶん
	if _hit_frame == Engine.get_physics_frames():
		return false
	_hit_frame = Engine.get_physics_frames()
	if _mode == "stuck":
		return super.take_hit(damage * stuck_bonus, from_x, 0.0, 0.0)
	if state != State.HURT and not Game.magic_hit:
		damage *= bone_guard
	return super.take_hit(damage, from_x, 0.0 if _mode != "" else poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := -1.0
		match _mode:
			"cast": left = CAST - _t
			"ribs": left = RIBS - _t
		return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return true if state == State.SPECIAL else super._tell_red()
