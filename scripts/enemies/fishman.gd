class_name LureFishman
extends Enemy
## 誘い灯の魚人：頭からのびた灯りで人をさそう魚人。体の半分もある あごで かみつく。
## ・さそい（lure）：灯りを光らせると、主人公が ふらふらと引きよせられる。反対へ走る・回避・攻撃で ふりきれる
## ・大かみつき（chomp。赤い合図）：外すと歯が床にささって、灯りも消える（stuck）＝攻めどき
## ・腹すべり（slide）：低くすべってくる。ジャンプでこえる ・つめ（claw）：つづけて2回
## 絵は tools/art/monsters/lure_fishman.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("誘い灯の魚人")
@export var lure_range := 175.0
@export var lure_pull := 74.0           ## 引きよせる速さ
@export var lure_time := 2.2
@export var slide_speed := 235.0
@export var slide_damage := 16.0
@export var stuck_time := 1.3
@export var open_bonus := 1.5

const SLIDE_WAIT := 0.36

var _mode := ""             # lure / slide / stuck
var _lure_cool := 1.0
var _slide_cool := 2.5
var _free := 0.0            # さそいを ふりきったあとの時間
var _done := false
var _bit := false
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_lure_cool = maxf(0.0, _lure_cool - delta)
	_slide_cool = maxf(0.0, _slide_cool - delta)
	_free = maxf(0.0, _free - delta)
	super._physics_process(delta)
	queue_redraw()


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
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
	if _player_alive() and _cooldown == 0.0 and is_on_floor():
		var to := player.global_position - global_position
		if absf(to.y) < 40.0 and absf(to.x) > 62.0:
			if _lure_cool == 0.0 and absf(to.x) < lure_range * 0.9:
				_set_facing(1 if to.x >= 0.0 else -1)
				_lure_cool = 8.0
				_set_mode("lure")
				Game.sfx("magic", -10.0)
				return
			if _slide_cool == 0.0 and absf(to.x) > 80.0 and absf(to.x) < 190.0:
				_set_facing(1 if to.x >= 0.0 else -1)
				_slide_cool = 5.0
				_set_mode("slide")
				EnemyVoice.play(self, "attack", true)
				return
	super._state_chase(delta)


func _state_attack(delta: float) -> void:
	var anim := _attack.anim
	var hp0 := player.hp if _player_alive() else 0.0
	# つめ：2回目の一撃
	if anim == "claw" and _t < 0.56 and _t + delta >= 0.56:
		_hit_done = false
		Game.sfx("swing", -6.0)
	if anim == "chomp" and _t < delta * 1.5:
		_bit = false
	super._state_attack(delta)
	if anim == "chomp":
		if _player_alive() and player.hp < hp0:
			_bit = true
		if state == State.RECOVER and not _bit:
			_set_mode("stuck")
			Game.sfx("clang", -8.0)


func _do_mode(delta: float) -> void:
	match _mode:
		"lure":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if not _player_alive():
				_calm(1.0)
				return
			var to := player.global_position - global_position
			_set_facing(1 if to.x >= 0.0 else -1)
			if absf(to.x) < 58.0 * _size and absf(to.y) < 40.0:
				_mode = ""
				_start_attack(attacks[0])
				return
			for b in ["attack", "heavy", "roll"]:
				if Input.is_action_just_pressed(b):
					_free = 0.8
			if _t > 0.45 and _free == 0.0 and absf(to.x) < lure_range and absf(to.y) < 50.0 and player.state == Player.State.FREE and not is_instance_valid(holder):
				if not _hinted:
					_hinted = true
					Game.banner.emit("さそう灯り", "反対へ走るか、攻撃か回避で ふりきる", Color(0.95, 1.0, 0.7))
				player.move_and_collide(Vector2(-signf(to.x) * lure_pull * delta, 0.0))
			if _t >= lure_time:
				_calm(0.5)
		"slide":
			if _t < SLIDE_WAIT:
				velocity.x = 0.0
				sprite.frame = mini(sprite.frame, 2)
				return
			velocity.x = facing * slide_speed * (1.0 - 0.5 * clampf((_t - 0.8) / 0.3, 0.0, 1.0)) if _can_walk(float(facing)) else 0.0
			if not _done and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < 26.0 * _size and to.y > -20.0 and to.y < 20.0:
					_done = player.take_hit(slide_damage * power * (1.4 if elite else 1.0), global_position.x, 190.0)
			if _t >= 1.1:
				_calm(0.8)
		"stuck":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t >= stuck_time:
				_calm(0.4)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "stuck":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "slide":
		return 0.35 + _t if _t < SLIDE_WAIT and _t > 0.1 else 0.0
	return super._tell()


# ---------- さそう灯りの光 ----------
func _draw() -> void:
	if state != State.SPECIAL or _mode != "lure":
		return
	var c := Vector2(facing * 48.0, -46.0) * _size
	var k := minf(1.0, _t / 0.45)
	draw_circle(c, 15.0 * k + sin(_t * 9.0) * 1.5, Color(0.95, 1.0, 0.6, 0.16))
	draw_circle(c, 8.0 * k, Color(1.0, 1.0, 0.75, 0.25))
	for i in 3:
		var u := fmod(_t * 0.7 + i / 3.0, 1.0)
		draw_arc(c, lerpf(lure_range * 0.8, 8.0, u), 0.0, TAU, 48, Color(0.9, 1.0, 0.6, 0.45 * u * k), 1.5)
