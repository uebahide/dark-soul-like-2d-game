class_name IceSpearman
extends Enemy
## 氷串の兵：王といっしょに埋められた兵。体を氷の槍に つらぬかれたまま凍っている。
## ・はじめは 凍って立っている（frozen）。近づくか斬ると、氷をわって動きだす（thaw）
## ・長い槍で、遠い間合いから つく（thrust）・3回つく（flurry。最後の1回は少し遅れる）。近よられると うしろへ とびのく
## ・はなれると、槍を投げる（throw）。そのあと 自分の胸から つぎの槍を引きぬく（pull）＝攻めどき
## ・槍を床につきさすと（plant。赤）、氷のとげが 床を走ってくる。とびこえる（frost_spikes.gd）
## 絵は tools/art/monsters/ice_spearman.py（_1＝槍なし）、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("氷串の兵")
@export var starts_frozen := true
@export var wake_range := 105.0
@export var throw_damage := 18.0
@export var spike_damage := 18.0
@export var plant_every := 7.0
@export var pull_time := 1.05
@export var open_bonus := 1.4

const THROW_AT := 0.5
const PLANT_AT := 0.46

var _mode := ""             # frozen / thaw / throw / pull / plant / back
var _set_up := false
var _armed := true
var _done := false
var _plant_wait := 3.0
var _back_wait := 1.0


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_plant_wait = maxf(0.0, _plant_wait - delta)
	_back_wait = maxf(0.0, _back_wait - delta)
	super._physics_process(delta)
	if not _set_up:
		_set_up = true
		if starts_frozen and state != State.DEAD:
			_set_mode("frozen")
	_sync_look()


func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_look() -> void:
	var want := _base() + ("" if _armed else "_1")
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


func _set_mode(m: String) -> void:
	_mode = m
	_done = false
	_enter(State.SPECIAL)
	sprite.play(m if m != "back" else "idle")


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
	if not _player_alive() or not is_on_floor():
		super._state_chase(delta)
		return
	if not _armed:
		_set_mode("pull")
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	if absf(to.y) < sight_height:
		if dist < 40.0 and _back_wait == 0.0 and _can_walk(-signf(to.x)):
			# 近すぎる：うしろへ とびのいて、槍の間合いにする
			_set_facing(1 if to.x >= 0.0 else -1)
			_back_wait = randf_range(2.4, 3.6)
			_set_mode("back")
			velocity = Vector2(-facing * 175.0, -120.0)
			return
		if _cooldown == 0.0 and dist > 70.0 and dist < 190.0 and _plant_wait == 0.0:
			_set_facing(1 if to.x >= 0.0 else -1)
			_plant_wait = plant_every
			_set_mode("plant")
			EnemyVoice.play(self, "attack")
			return
		if _cooldown == 0.0 and dist > 112.0 and dist < 230.0 and randf() < 1.2 * delta:
			_set_facing(1 if to.x >= 0.0 else -1)
			_set_mode("throw")
			EnemyVoice.play(self, "attack")
			return
	super._state_chase(delta)


func _do_mode(delta: float) -> void:
	if _mode != "back":
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	match _mode:
		"frozen":
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < wake_range and absf(to.y) < 48.0:
					_thaw()
		"thaw":
			visuals.position.x = sin(_t * 70.0) * 1.2 if _t < 0.4 else 0.0
			if _t >= 0.7:
				visuals.position.x = 0.0
				_calm(0.15)
		"back":
			if _t > 0.15 and is_on_floor():
				_calm(0.1)
		"throw":
			if not _done and _t >= THROW_AT:
				_done = true
				_armed = false
				var from := global_position + Vector2(facing * 26.0, -46.0) * _size
				var aim := Vector2(facing, 0.1)
				if _player_alive():
					aim = (player.global_position + Vector2(0, -20) - from).normalized()
				aim.y = clampf(aim.y, -0.4, 0.45)
				IceLance.make(get_parent(), from, aim.normalized() * 330.0, throw_damage * power * (1.4 if elite else 1.0))
				Game.sfx("foe_thrust", -8.0)
			if _t >= 0.8:
				_set_mode("pull")
		"pull":
			if not _done and _t >= pull_time * 0.55:
				_done = true
				_armed = true
				Game.sfx("clang", -8.0)
			if _t >= pull_time:
				_calm(0.2)
		"plant":
			if not _done and _t >= PLANT_AT:
				_done = true
				Game.sfx("slam", -8.0)
				FrostSpikes.row(get_parent(), global_position + Vector2(facing * 40.0, 0), facing, 7 if elite else 6, spike_damage * power * (1.4 if elite else 1.0))
			if _t >= 1.0:
				_calm(0.5)


func _state_attack(delta: float) -> void:
	# 3回つき：つく瞬間だけ当たる。最後の1回は少し遅れる
	if _attack.anim == "flurry":
		for at: float in [0.33, 0.58]:
			if _t >= at and _t - delta < at:
				_hit_done = false
				Game.sfx("foe_thrust", -8.0)
		for at: float in [0.25, 0.42]:
			if _t >= at and _t - delta < at:
				_hit_done = true
	super._state_attack(delta)


func _thaw() -> void:
	_set_facing(1 if player.global_position.x >= global_position.x else -1)
	_set_mode("thaw")
	Game.sfx("clang", -4.0)
	EnemyVoice.play(self, "alert", true)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode in ["frozen", "thaw"]:
		# 氷が守っている
		damage *= 0.5
		if _mode == "frozen" and _player_alive():
			_thaw()
		return super.take_hit(damage, from_x, 0.0, 0.0)
	if state == State.SPECIAL and _mode == "pull":
		damage *= open_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _on_stagger(dir: float, knockback: float) -> void:
	visuals.position.x = 0.0
	super._on_stagger(dir, knockback)


func _tell() -> float:
	if state == State.SPECIAL:
		var at: float = {"throw": THROW_AT, "plant": PLANT_AT}.get(_mode, -1.0)
		var left := at - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left > 0.0 and left < 0.3 else 0.0
	return super._tell()


func _tell_red() -> bool:
	return _mode == "plant" if state == State.SPECIAL else super._tell_red()
