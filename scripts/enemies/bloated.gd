class_name WaterCorpse
extends Enemy
## 水ぶくれの屍：水路でおぼれて ふくれた死体。すけた腹の中で魚が泳いでいる。
## ・水をはく（vomit）：前へ水をふき出す。当たると遠くへ流される
## ・腹からたおれこむ（flop。赤い合図）：外すと、うつぶせのまま しばらく起きられない（flat）＝攻めどき
## ・体力がへると ふくらんで（swell）、走ってきて（rush）、はれつする。はれつは まわりの敵にも当たる。
##   はれつする前に倒せば、しぼむだけ
## 絵は tools/art/monsters/water_corpse.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("水ぶくれの屍")
@export var flat_time := 1.4            ## うつぶせの秒数
@export var open_bonus := 1.4           ## うつぶせの間に受けるダメージの倍率
@export var swell_at := 0.4             ## 体力がこの割合になると ふくらむ
@export var rush_speed := 118.0
@export var rush_time := 3.2            ## 走りつづける秒数。すぎると その場で はれつする
@export var burst_damage := 36.0
@export var burst_radius := 64.0

var _mode := ""             # flat / swell / rush
var _swollen := false
var _boom := -1.0
static var _hinted := false


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _boom >= 0.0:
		_boom += delta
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
	if not _swollen and hp <= max_hp * swell_at and state in [State.IDLE, State.CHASE, State.RECOVER]:
		_swollen = true
		_set_mode("swell")
		EnemyVoice.play(self, "alert", true)
		if not _hinted:
			_hinted = true
			Game.banner.emit("ふくらんでいる", "はなれるか、はれつする前に倒す", Color(0.8, 1.0, 0.7))
		return
	super._ai(delta)


func _state_attack(delta: float) -> void:
	var flop := _attack.anim == "flop"
	super._state_attack(delta)
	if flop and state == State.ATTACK and _t >= _attack.hit_from and _t - delta < _attack.hit_from:
		Game.sfx("slam", -5.0)
		if _player_alive() and absf(player.global_position.x - global_position.x) < 160.0:
			player.shake(3.5)
	if flop and state == State.RECOVER:
		_set_mode("flat")


func _do_mode(delta: float) -> void:
	match _mode:
		"flat":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t >= flat_time:
				_calm(0.4)
		"swell":
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t >= 0.75:
				_set_mode("rush")
		"rush":
			var near := false
			if _player_alive():
				var to := player.global_position - global_position
				_set_facing(1 if to.x >= 0.0 else -1)
				near = absf(to.x) < 24.0 and absf(to.y) < 40.0
			velocity.x = move_toward(velocity.x, facing * rush_speed if _can_walk(float(facing)) else 0.0, 500.0 * delta)
			if near or _t >= rush_time:
				# 近づいたあと、ほんの少し間があく。ここで回避できる
				if _t < rush_time:
					_t = rush_time
				velocity.x = 0.0
				if _t >= rush_time + 0.32:
					_burst()


func _burst() -> void:
	_boom = 0.0
	Game.sfx("slam", 0.0)
	var c := global_position + Vector2(0, -20)
	var hurt := burst_damage * power * (1.4 if elite else 1.0)
	if _player_alive():
		player.shake(6.0)
		if (player.global_position + Vector2(0, -16)).distance_to(c) < burst_radius * _size:
			player.take_hit(hurt, global_position.x, 260.0, true)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e != self and not e is Boss and e.global_position.distance_to(global_position) < burst_radius * _size:
			e.take_hit(hurt * 1.5, global_position.x, 3.0, 160.0)
	_mode = ""
	take_hit(99999.0, global_position.x - facing * 10.0, 0.0, 0.0)
	sprite.frame = 3          # しぼんだ皮だけが残る


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "flat":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode in ["swell", "rush"] else super._can_flinch(poise_damage)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "rush":
		return 0.45 if _t >= rush_time else 0.12 + 0.12 * sin(_t * 18.0)
	return super._tell()


func _tell_red() -> bool:
	return (state == State.SPECIAL and _mode == "rush") or super._tell_red()


func _draw() -> void:
	if state == State.SPECIAL and _mode == "rush":
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.2))
		draw_arc(Vector2.ZERO, burst_radius * _size, 0.0, TAU, 48, Color(1.0, 0.35, 0.25, 0.35 if _t < rush_time else 0.9), 3.0)
		draw_set_transform(Vector2.ZERO)
	if _boom < 0.0 or _boom > 0.7:
		return
	var k := _boom / 0.7
	var c := Vector2(0, -20) * _size
	draw_circle(c, burst_radius * _size * minf(1.0, k * 4.0), Color(0.55, 0.85, 0.75, 0.35 * (1.0 - k)))
	draw_arc(c, burst_radius * _size * minf(1.0, k * 4.0), 0.0, TAU, 48, Color(0.8, 1.0, 0.9, 0.9 * (1.0 - k)), 2.0)
	for i in 34:
		var a := i * 2.399
		var v := 70.0 + 90.0 * absf(sin(i * 5.1))
		var q := c + Vector2(cos(a) * v * _boom * 1.3, sin(a) * v * _boom * 1.3 - 40.0 * _boom + 230.0 * _boom * _boom)
		draw_rect(Rect2(q, Vector2(3, 3) if i % 3 else Vector2(4, 2)), [Color(0.45, 0.72, 0.66), Color(0.25, 0.45, 0.45), Color(0.7, 0.72, 0.36)][i % 3])
