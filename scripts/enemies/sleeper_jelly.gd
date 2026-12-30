class_name SleeperJelly
extends Enemy
## ねむり首の海月：かさの中で おぼれた人の首がねむっている くらげ。
## ・頭の上をただよい、真下へ いなずまを落とす（charge → zap。赤。横へよける）
## ・電気をためて光っている間に剣で斬ると、斬ったほうが しびれる
## ・落としたあとは力がぬけて、手のとどく高さまで しずむ（spent）＝攻めどき
## ・近くに仲間がいると、2匹のあいだに いなずまを走らせる（link）
## 絵は tools/art/monsters/sleeper_jelly.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("ねむり首の海月")
@export var zap_damage := 15.0
@export var link_damage := 13.0
@export var sting_damage := 6.0         ## 光っている間に斬った人が受けるダメージ
@export var hover := 92.0               ## 主人公の足もとからの高さ
@export var charge_time := 0.8
@export var spent_time := 1.9
@export var spent_bonus := 1.3
@export var link_every := 6.0

var _mode := ""             # charge / zap / spent / link
var _link_wait := 3.0
var _side := 1.0
var _sting := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("sleeper_jellies")
	_side = -1.0 if randf() < 0.5 else 1.0


func _physics_process(delta: float) -> void:
	_link_wait = maxf(0.0, _link_wait - delta)
	_sting = maxf(0.0, _sting - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play("charge" if m == "link" else m)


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
	# 頭の上を、ゆっくり右へ左へ ただよう。かさを しぼるたびに 少し進む
	var gap := 0.0 if _cooldown < 0.6 else 46.0 * _side
	if absf(to.x + gap) < 8.0 * _size and gap != 0.0:
		_side = -_side
	var target := player.global_position + Vector2(gap, -hover + sin(_t * 2.0) * 5.0)
	var pulse := 0.6 + 0.8 * maxf(0.0, sin(_t * 6.2))
	velocity = velocity.move_toward((target - global_position).limit_length(1.0) * move_speed * pulse, 160.0 * delta)
	_play("walk")
	if _link_wait == 0.0 and to.length() < 190.0 * _size:
		var mate := _mate()
		if mate != null:
			_link_wait = link_every * randf_range(0.9, 1.3)
			mate._link_wait = _link_wait
			_set_mode("link")
			mate._set_mode("link")
			Zap.make(get_parent(), global_position, mate.global_position, link_damage * power, {"a_node": self, "b_node": mate, "warn": charge_time + 0.1, "life": 0.4, "width": 6.0})
			return
	if _cooldown == 0.0 and absf(to.x) < 14.0 * _size and to.y > 50.0 * _size and to.y < 170.0 * _size:
		_set_mode("charge")
		Game.sfx("magic", -16.0)
		Zap.make(get_parent(), global_position + Vector2(0, 14) * _size, _ground(), zap_damage * power * (1.4 if elite else 1.0), {"warn": charge_time, "width": 10.0 * _size})


func _ground() -> Vector2:
	var a := global_position
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, a + Vector2(0, 190), 1))
	return hit.position if not hit.is_empty() else a + Vector2(0, 190)


## いなずまを つなげる相手
func _mate() -> SleeperJelly:
	for n in get_tree().get_nodes_in_group("sleeper_jellies"):
		var j := n as SleeperJelly
		if j == self or j == null or j.state != State.CHASE or j._mode != "":
			continue
		var d := j.global_position.distance_to(global_position)
		if d > 46.0 and d < 200.0:
			return j
	return null


func _do_mode(delta: float) -> void:
	match _mode:
		"charge", "link":
			velocity = velocity.move_toward(Vector2.ZERO, 260.0 * delta)
			if _t >= charge_time:
				_set_mode("zap")
		"zap":
			velocity = Vector2.ZERO
			if _t >= 0.3:
				_set_mode("spent")
		"spent":
			# 力がぬけて しずむ。床の少し上で止まる
			var low := _ground().y - global_position.y < 64.0 * _size
			velocity = velocity.move_toward(Vector2(0, 0.0 if low or _t > spent_time * 0.8 else 62.0), 260.0 * delta)
			if _t >= spent_time:
				_calm(randf_range(1.6, 2.6))


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode in ["charge", "link", "zap"]:
		# 電気が 剣を伝わる
		if not Game.magic_hit and _sting == 0.0 and _player_alive() and player.state == Player.State.ATTACK and player.global_position.distance_to(global_position) < 90.0:
			_sting = 0.6
			player.take_hit(sting_damage * power, global_position.x, 90.0, true)
			Game.sfx("magic", -10.0)
		return super.take_hit(damage * 0.5, from_x, 0.0, 0.0)
	if state == State.SPECIAL and _mode == "spent":
		return super.take_hit(damage * spent_bonus, from_x, 0.0, 0.0)
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _tell() -> float:
	if state == State.SPECIAL and _mode in ["charge", "link"]:
		var left := charge_time - _t
		return 0.3 + 0.35 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return 0.0


func _tell_red() -> bool:
	return true
