class_name BrideMermaid
extends Enemy
## 裂け顔の花嫁人魚：結婚式の日に、町ごと沈んだ花嫁。
## ・歌う（call → sing）：歌がきこえる所にいると、体がひとりでに引きよせられる。歌っている間に斬ると むせる（choke）＝攻めどき
##   遠ければ、反対へ走りつづけるか、かべのかげへ。なげナイフや魔法でも止まる
## ・近くまで来た人には、顔をたてに裂いて かみつく（bite。赤）
## ・近くでは、尾で足もとを はらう（slap。黄。とびこえる）
## 絵は tools/art/monsters/bride_mermaid.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("裂け顔の花嫁人魚")
@export var song_range := 200.0
@export var song_pull := 74.0           ## 引きよせる速さ（主人公の走りより おそい）
@export var song_time := 2.6
@export var song_every := 5.5
@export var choke_time := 1.8
@export var choke_bonus := 1.5

const CALL := 0.55

var _mode := ""             # call / sing / choke
var _song_wait := 1.5
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_song_wait = maxf(0.0, _song_wait - delta)
	super._physics_process(delta)
	queue_redraw()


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
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor() and _cooldown == 0.0 and _song_wait == 0.0:
		var to := player.global_position - global_position
		if absf(to.x) > 60.0 * _size and absf(to.x) < song_range - 20.0 and absf(to.y) < sight_height:
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("call")
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"call":
			if _t >= CALL:
				_set_mode("sing")
				EnemyVoice.play(self, "alert", true)
				if not _hinted:
					_hinted = true
					Game.banner.emit("人魚の歌", "歌っている間に斬れば 止まる", Color(0.7, 1.0, 0.95))
		"sing":
			_song_wait = song_every * randf_range(0.85, 1.2)
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < song_range and absf(to.y) < 70.0 * _size and _hears():
					if absf(to.x) < 58.0 * _size:
						# 目の前まで来た：顔を裂いて かみつく
						_set_facing(1 if to.x >= 0.0 else -1)
						_mode = ""
						_start_attack(attacks[0])
						return
					player.move_and_collide(Vector2(-signf(to.x) * song_pull * delta, 0.0))
			if _t >= song_time:
				_calm(0.7)
		"choke":
			if _t >= choke_time:
				_calm(0.4)


## 間に かべがなければ、歌がきこえる
func _hears() -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -40), player.global_position + Vector2(0, -24), 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	if _mode in ["call", "sing"]:
		var r := super.take_hit(damage * 1.2, from_x, 0.0, 0.0)
		if state != State.DEAD:
			_set_mode("choke")
			EnemyVoice.play(self, "hurt", true)
		return r
	if _mode == "choke":
		return super.take_hit(damage * choke_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	return 0.0 if state == State.SPECIAL else super._tell()


## 歌の波
func _draw() -> void:
	if _mode != "sing" or state != State.SPECIAL:
		return
	var from := Vector2(facing * 10.0, -70.0) * _size
	for i in 4:
		var u := fmod(_t * 0.7 + i * 0.25, 1.0)
		var r := song_range * (1.0 - u)          # 外から 口もとへ ちぢむ＝引きよせる
		var a := 0.5 * sin(u * PI)
		var mid := 0.0 if facing > 0 else PI
		draw_arc(from, r, mid - 0.5, mid + 0.62, 26, Color(0.65, 1.0, 0.95, a), 2.0)
	for i in 5:
		var u := fmod(_t * 0.45 + i * 0.2, 1.0)
		var at := from + Vector2(facing * song_range * (1.0 - u), sin(_t * 5.0 + i * 2.0) * 9.0 + 26.0 * (1.0 - u))
		var c := Color(0.85, 1.0, 0.95, 0.9 * sin(u * PI))
		draw_circle(at, 2.4, c)
		draw_line(at + Vector2(2, 0), at + Vector2(2, -9), c, 1.0)
