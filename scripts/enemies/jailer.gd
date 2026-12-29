class_name KeyholeJailer
extends Enemy
## 鍵穴の獄卒：顔が大きな鍵穴、腹が鉄ごうしの牢。中の囚人が手をのばしている。武器は大きな鍵。
## ・鍵を回す（call）：鍵を空へさして回すと、主人公の足もとに影が出て、おりが落ちてくる（jail_cage.gd）。影から出れば よけられる
## ・つかまると、笑いながら（laugh）近づいてきて、鍵をつきさす。それまでに中から攻撃して おりをこわす
## ・つき（thrust）：長くのびて、ささったまま鍵を回す ・たたきつけ（smash）：近い相手に。赤い合図
## ・体勢をくずすと、ひざをついて腹の牢が開く（kneel）＝大きなすき
## 絵は tools/art/monsters/keyhole_jailer.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("鍵穴の獄卒")
@export var call_every := 7.0           ## おりを よぶ間隔（秒）
@export var cage_damage := 12.0
@export var kneel_time := 2.2
@export var open_bonus := 1.5           ## 腹が開いている間に受けるダメージの倍率

var _mode := ""             # call / laugh / kneel
var _call_cool := 2.0
var _done := false
var _cage: JailCage = null


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_call_cool = maxf(0.0, _call_cool - delta)
	super._physics_process(delta)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _trapped() -> bool:
	return is_instance_valid(_cage) and _cage.caught


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and is_on_floor():
		var to := player.global_position - global_position
		if _trapped():
			# つかまえた：ゆっくり近づいて、鍵をつきさす
			_set_facing(1 if to.x >= 0.0 else -1)
			if absf(to.x) < 74.0 * _size:
				_start_attack(attacks[1])
				_t = -0.35        # おりの中の相手には、ゆっくり ねらいをつける
			else:
				velocity.x = facing * move_speed * 1.3 if _can_walk(float(facing)) else 0.0
				if sprite.animation != "walk":
					sprite.play("walk")
			return
		if _cooldown == 0.0 and _call_cool == 0.0 and absf(to.y) < 60.0 and absf(to.x) > 50.0 and absf(to.x) < 200.0 and not is_instance_valid(holder):
			_set_facing(1 if to.x >= 0.0 else -1)
			_call_cool = call_every
			_set_mode("call")
			EnemyVoice.play(self, "attack", true)
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"call":
			if _t >= 0.4 and not _done:
				_done = true
				Game.sfx("clang", -6.0)
				if _player_alive():
					_cage = JailCage.make(get_parent(), _floor_under(player.global_position), cage_damage * power * (1.4 if elite else 1.0), self)
			if _t >= 0.4 + JailCage.WARN + 0.1:
				if _trapped():
					_set_mode("laugh")
				else:
					_calm(0.5)
		"laugh":
			if _t >= 0.7:
				_calm(0.0)
		"kneel":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.3)


## 主人公の真下の床（とんでいても、床に影を出す）
func _floor_under(pos: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(pos + Vector2(0, -8), pos + Vector2(0, 120), 9)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else pos


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode == "kneel":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode == "kneel" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, _knockback: float) -> void:
	velocity.x = dir * 40.0
	_set_mode("kneel")
	Game.sfx("clang", -2.0)
