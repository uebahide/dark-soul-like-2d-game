class_name WeepingMoth
extends Enemy
## 泣き顔の蛾：羽のもように 泣いている人の顔がうかぶ 大きな蛾。
## ・頭の上を横ぎりながら、しびれる りんぷんを まく（shed）。落ちてくる前に ぬける
## ・羽をいっぱいに広げて、顔の目が赤く光る（stare。赤）。目が光ったとき、蛾のほうを向いていると やられる。背を向ければ平気
## ・どちらのあとも つかれて、手のとどく高さまで おりてくる（rest）＝攻めどき
## 絵は tools/art/monsters/weeping_moth.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("泣き顔の蛾")
@export var dust_damage := 5.0
@export var stare_damage := 15.0
@export var hover := 104.0
@export var rest_time := 2.0
@export var rest_bonus := 1.3

const STARE := 1.0
const DUST := Color(0.95, 0.78, 0.42)

var _mode := ""             # shed / stare / rest
var _did := false
var _drops := 0
var _dir := 1.0
var _last := ""
var _ring := 0.0
static var _hinted := false


func _physics_process(delta: float) -> void:
	if _ring > 0.0:
		_ring = maxf(0.0, _ring - delta * 2.5)
		queue_redraw()
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_did = false
	_drops = 0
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


func _chase_flying(delta: float, to: Vector2) -> void:
	# ひらひらと 上下しながら、頭のななめ上へ
	var side := -signf(to.x) if to.x != 0.0 else 1.0
	var target := player.global_position + Vector2(side * 74.0, -hover + sin(_t * 3.3) * 14.0)
	velocity = velocity.move_toward((target - global_position).limit_length(1.0) * move_speed * (0.7 + 0.6 * absf(sin(_t * 5.0))), 220.0 * delta)
	_play("walk")
	if _cooldown > 0.0 or to.y < 40.0 * _size or to.y > 170.0 * _size or absf(to.x) > 150.0 * _size:
		return
	_last = "stare" if _last == "shed" else "shed"
	_dir = signf(to.x)
	_set_mode(_last)
	EnemyVoice.play(self, "attack", true)
	if _last == "stare" and not _hinted:
		_hinted = true
		Game.banner.emit(display_name, "目が光る前に、背を向ける", Color(1.0, 0.7, 0.6))


func _do_mode(delta: float) -> void:
	var mul := power * (1.4 if elite else 1.0)
	match _mode:
		"shed":
			velocity = velocity.move_toward(Vector2(_dir * 150.0, sin(_t * 9.0) * 26.0), 500.0 * delta)
			if _t > 0.25 + _drops * 0.22 and _drops < 5:
				_drops += 1
				BossHazard.make(get_parent(), global_position + Vector2(0, 22) * _size, "cloud", dust_damage * power, DUST, {"radius": 17.0, "warn": 0.35, "life": 2.0, "drift": Vector2(0, 36.0)})
			if _t >= 1.45 or is_on_wall():
				_set_mode("rest")
		"stare":
			velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
			if _t >= STARE and not _did:
				_did = true
				_ring = 1.0
				Game.sfx("bell", -6.0)
				if _player_alive():
					var to := player.global_position + Vector2(0, -16) - global_position
					var looking := to.x * player.facing < 0.0 or absf(to.x) < 6.0 * _size
					var wall := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, player.global_position + Vector2(0, -16), 1))
					if looking and to.length() < 230.0 * _size and wall.is_empty():
						player.take_hit(stare_damage * mul, global_position.x, 150.0, true)
			if _t >= STARE + 0.35:
				_set_mode("rest")
		"rest":
			var low := _floor_gap() < 40.0 * _size
			velocity = velocity.move_toward(Vector2(0, 0.0 if low else 95.0) if _t < rest_time * 0.8 else Vector2(0, -60), 320.0 * delta)
			if _t >= rest_time:
				_calm(attack_cooldown * randf_range(0.8, 1.3))


func _floor_gap() -> float:
	var a := global_position
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, a + Vector2(0, 90), 1))
	return hit.position.y - a.y if not hit.is_empty() else 999.0


## 目の光
func _draw() -> void:
	if _ring <= 0.0:
		return
	var r := 230.0 * _size * (1.0 - _ring) + 20.0
	draw_arc(Vector2(0, -20), r, 0.0, TAU, 48, Color(1.0, 0.45, 0.3, 0.8 * _ring), 3.0)
	draw_circle(Vector2(0, -20), r, Color(1.0, 0.4, 0.3, 0.12 * _ring))


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "rest":
		return super.take_hit(damage * rest_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var left := STARE - _t if _mode == "stare" else -1.0
		return 0.35 + 0.4 * (1.0 - left / 0.55) if left > 0.0 and left < 0.55 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return true if state == State.SPECIAL else super._tell_red()
