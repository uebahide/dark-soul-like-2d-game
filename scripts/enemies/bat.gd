class_name SkinBat
extends Enemy
## 皮ばりコウモリ（城のコウモリ）：目がほとんど見えず、音で相手をさがす。つばさは、ぬい合わせた人の皮。
## ・天じょうに まゆのように ぶら下がっている（hang）。下を通ると落ちて飛び立つ。強く斬ると、寝ているまま落とせる
## ・音の輪を出して さがす（echo）。輪が光った瞬間に、動いていると見つかって とびこんでくる（dive）。止まっていれば見つからない
## ・当たると すいついて、少しずつ血をすう（latch）。すった分だけ自分が回復する。転がるか剣をふると ふりはらえて、しばらく気絶する（daze）
## 絵は tools/art/monsters3d/bat.py（前の絵は tools/art/monsters/skin_bat.py）、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("皮ばりコウモリ")
@export var bite_damage := 7.0          ## とびこみのダメージ
@export var drain := 3.0                ## 1回にすう血の量（0.45秒ごと）
@export var dive_speed := 300.0
@export var echo_time := 0.75           ## 音の輪を出してから、さがし終わるまで（合図）
@export var hear_range := 170.0         ## 音の輪が届く距離
@export var daze_time := 1.3            ## ふりはらわれて気絶している秒数

const TOP := 15.0                       # ぶら下がるとき、体の中心から天じょうまで
static var _turn := -1000               # 最後にだれかがさがしたコマ（いちどに来ないように）

var _mode := ""             # hang / wake / echo / dive / latch / daze / up
var _set_up := false
var _dir := Vector2.DOWN
var _side := 1.0
var _sips := 0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	queue_redraw()
	if not _set_up:
		_set_up = true
		_side = 1.0 if randf() < 0.5 else -1.0
		_try_hang()


## 上に天じょうがあれば、ぶら下がる
func _try_hang() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position - Vector2(0, 260), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or state not in [State.IDLE, State.CHASE]:
		return
	global_position.y = hit.position.y + TOP
	velocity = Vector2.ZERO
	_set_mode("hang", "hang")
	sprite.frame = randi() % 4


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	eye_at = Vector2(-4, 12) if m == "hang" else Vector2.ZERO      # さかさまの頭
	_enter(State.SPECIAL)
	sprite.play(anim)
	if m != "dive":
		visuals.rotation = 0.0


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)
	sprite.play("idle")


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.rotation = 0.0
	super._ai(delta)


func _do_mode(delta: float) -> void:
	match _mode:
		"hang":
			velocity = Vector2.ZERO
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < 62.0 and to.y > 0.0 and to.y < 280.0 and _loud():
					wake()
		"wake":
			velocity.y = move_toward(velocity.y, 120.0, 500.0 * delta)
			if _t >= 0.4:
				_calm(randf_range(0.1, 0.6))
		"echo":
			velocity = velocity.move_toward(Vector2(0, sin(_t * 9.0) * 14.0), 500.0 * delta)
			if _player_alive() and _t < 0.5:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= echo_time:
				if _player_alive() and _loud() and player.global_position.distance_to(global_position) < hear_range:
					_dir = (player.global_position + Vector2(player.velocity.x * player.global_position.distance_to(global_position) / dive_speed, -16) - global_position).normalized()
					_set_mode("dive", "dive")
					_hit_done = false
					visuals.rotation = clampf((_dir.angle() if facing > 0 else PI - _dir.angle()) - 0.7, -0.8, 0.9) * facing
					Game.sfx("foe_light", -10.0, 0.2)
				else:
					_calm(attack_cooldown * randf_range(0.7, 1.2))      # 見つからなかった
		"dive":
			velocity = _dir * dive_speed
			if _player_alive():
				var to := player.global_position + Vector2(0, -15) - global_position
				if absf(to.x) < 15.0 * _size and absf(to.y) < 22.0 * _size:
					if player.take_hit(bite_damage * power * (1.4 if elite else 1.0), global_position.x, 30.0, false) and _player_alive():
						_sips = 0
						_set_mode("latch", "latch")
					else:
						_fly_away()
					return
			if _t > 0.7 or _t > 0.03 and get_slide_collision_count() > 0:
				_fly_away()
		"latch":
			velocity = Vector2.ZERO
			if not _player_alive():
				_fly_away()
				return
			global_position = player.global_position + Vector2(-player.facing * 5.0, -30.0)
			_set_facing(player.facing)
			# 転がる・剣をふる で、ふりはらう
			if _t > 0.25 and player.state in [Player.State.ROLL, Player.State.ATTACK]:
				velocity = Vector2(-player.facing * 90.0, -120.0)
				_set_mode("daze", "hurt")
				Game.sfx("hit", -10.0)
				return
			if _t >= 0.45 * (_sips + 1):
				_sips += 1
				_sip()
				if _sips >= 5:
					_fly_away()
		"daze":
			velocity.y = move_toward(velocity.y, 220.0, 600.0 * delta)
			velocity.x = move_toward(velocity.x, 0.0, 160.0 * delta)
			if is_on_floor():
				velocity = Vector2.ZERO
			if _t >= daze_time:
				_fly_away()
		"up":
			velocity = velocity.move_toward(Vector2(-facing * 30.0, -40.0), 260.0 * delta)
			if _t >= 0.5:
				_calm(attack_cooldown * randf_range(0.6, 1.2))


## 主人公が音を立てているか（止まっていれば聞こえない）
func _loud() -> bool:
	return player.velocity.length() > 25.0 or player.state in [Player.State.ROLL, Player.State.ATTACK]


## 血をすう。よろけさせずに体力だけへらす（最後の1は残す）
func _sip() -> void:
	var n := minf(drain * power, player.hp - 1.0)
	if n <= 0.0:
		return
	player.hp -= n
	player.hp_changed.emit()
	hp = minf(max_hp, hp + n)
	hp_changed.emit()
	Game.sfx("hit", -20.0, 0.2)


func wake() -> void:
	if state != State.SPECIAL or _mode != "hang":
		return
	home = global_position + Vector2(0, 50)
	velocity = Vector2(0, 170.0)
	_set_mode("wake", "wake")
	EnemyVoice.play(self, "alert")


func _fly_away() -> void:
	velocity = Vector2(-facing * 70.0, -170.0)
	_side = -_side
	_set_mode("up", "idle")


func _chase_flying(delta: float, to: Vector2) -> void:
	var target := player.global_position + Vector2(_side * (58.0 + sin(_t * 2.3) * 30.0), -72.0 + sin(_t * 5.0) * 14.0)
	velocity = velocity.move_toward((target - global_position).limit_length(30.0) / 30.0 * move_speed * 1.3, 460.0 * delta)
	_play("idle")
	if _cooldown > 0.0 or to.length() > hear_range or Engine.get_physics_frames() - _turn < 45:
		return
	_turn = Engine.get_physics_frames()
	_set_mode("echo", "echo")
	EnemyVoice.play(self, "attack", true)


# ---------- 音の輪 ----------
func _draw() -> void:
	if state != State.SPECIAL or _mode != "echo":
		return
	for i in 3:
		var k := _t / echo_time - i * 0.16
		if k > 0.0:
			draw_arc(Vector2(facing * 4.0, -6), 8.0 + k * 74.0, 0.0, TAU, 40, Color(1.0, 0.78, 0.5, (1.0 - k) * 0.55), 1.5)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode in ["hang", "daze"]:
		damage *= 1.6
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and state == State.SPECIAL and _mode == "hang":
		wake()
	return ok


func _finish_death(dir: float) -> void:
	visuals.rotation = 0.0
	super._finish_death(dir)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "echo":
		var left := echo_time - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left < 0.3 and left > 0.0 else 0.0
	return super._tell()
