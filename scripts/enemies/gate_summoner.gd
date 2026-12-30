class_name GateSummoner
extends SwiftFoe
## 門を背おう召喚士：鈴を鳴らすと 背中の門が開き、そのステージの敵の 緑の影が出てくる（同時に2体、第2ワールドからは3体まで）。
## ・呼ぶ（ring）：鈴を鳴らしている間に斬ると 門がしまって、しばらく呼べない（そのとき よく効く）
## ・影がいる間は 緑の守りにつつまれ、剣も魔法も ほとんど効かない。先に影を倒すか、鈴を鳴らすときをねらう
## ・第2ワールドからは、倒した影が 魂になって飛んでくる
## ・本人を倒すと、呼ばれた影も消える。影からは 何も落ちない
## ・影がいる間は うしろに下がり、門から 緑の魂を飛ばす（souls_。黄）。近くでは 鈴でなぐる（bash。黄）
## 絵は tools/art/monsters/casters.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const GREEN := Color(0.5, 1.0, 0.82)
## ステージ → 呼ぶ敵（歩く敵か 飛ぶ敵だけ。待ちぶせする敵は入れない）
const POOL := {
	"stage1_forest": ["wolf", "skeleton"], "stage2_castle": ["soldier", "archer"], "stage3_dungeon": ["soldier", "jailer"],
	"stage4_cathedral": ["skeleton", "soldier"], "stage5_forge": ["smith", "ember_bat"], "stage6_tomb": ["spearman", "ghost"],
	"w2_1_beach": ["w2_pirate", "w2_shark"], "w2_2_coral": ["w2_fishman", "w2_crab"], "w2_3_town": ["w2_pirate", "w2_fishman"],
	"w2_4_temple": ["w2_knight", "w2_deepfish"], "w2_5_abyss": ["w2_shark", "w2_wisp"], "w2_6_seathrone": ["w2_knight", "w2_wisp"],
	"w3_1_swamp": ["w3_shroom", "w3_wasp"], "w3_2_roots": ["w3_shroom", "w3_moth"], "w3_3_canopy": ["w3_witch", "w3_wasp"],
	"w3_4_hollow": ["w3_guard", "w3_mist"], "w3_5_mush": ["w3_shroom", "w3_moth"], "w3_6_crown": ["w3_guard", "w3_wasp"],
}

@export_group("門を背おう召喚士")
@export var rank := 1
@export var bash_damage := 18.0
@export var soul_damage := 14.0
@export var ring_time := 1.15          ## 鈴を鳴らしてから 門が開くまで
@export var call_every := 5.0
@export var most := 2                  ## 同時に出せる影の数

var _call_wait := 0.6
var _shades: Array = []
var _scenes: Array = []
var _light: Node2D


func _ready() -> void:
	super._ready()
	var names: Array = POOL.get(Game.level_path.get_file().get_basename(), ["soldier", "wolf"])
	for n: String in names:
		_scenes.append(load("res://scenes/enemies/%s.tscn" % n))
	_light = Node2D.new()
	_light.z_index = 2
	visuals.add_child(_light)
	_light.draw.connect(_draw_light)
	died.connect(func(_e: Enemy) -> void: _dismiss())
	tree_exiting.connect(_dismiss)


func _physics_process(delta: float) -> void:
	_call_wait = maxf(0.0, _call_wait - delta)
	if rank >= 2 and state != State.DEAD:
		for s in _shades:
			if is_instance_valid(s) and s.state == State.DEAD and s.is_inside_tree():
				_soul(s.global_position + Vector2(0, -20), -PI / 2.0, 0.35)
	_shades = _shades.filter(func(s) -> bool: return is_instance_valid(s) and s.state != State.DEAD)
	super._physics_process(delta)
	_light.queue_redraw()


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var d := _gap()
	var level_ok := absf(player.global_position.y - global_position.y) < sight_height
	if is_on_floor() and level_ok:
		if _call_wait == 0.0 and _shades.size() < _most() and d > 30.0:
			_ring()
			return
		if _cooldown == 0.0 and d < 46.0:
			_bash()
			return
		if _cooldown == 0.0 and d < 230.0:
			_set_mode("souls_", "ring")
			_hits = [[0.6, 1.0, 0.0, 0.0, 0.0, false]]
			return
	_dance(delta, 95.0, 170.0, move_speed)


func _most() -> int:
	return most if rank == 1 else most + 1


func _soul(from: Vector2, angle: float, wait: float) -> void:
	MagicOrb.make(get_parent(), from, Vector2.from_angle(angle) * (115.0 + rank * 10.0), soul_damage * power * (1.4 if elite else 1.0), "soul", {"turn": 2.8, "chase": 2.0, "wait": wait, "life": 3.6})


func _ring() -> void:
	_face()
	_set_mode("ring")
	_bonus = 1.5
	Game.sfx("clang", -6.0)
	call_out("門よ 開け", "鈴を鳴らしている間に斬ると しまる", GREEN)


func _bash() -> void:
	_face()
	_set_mode("bash")
	_hits = [[0.48 if randf() > _tricky() * 0.5 else 0.8, -6.0, 48.0, 46.0, bash_damage, false]]
	EnemyVoice.play(self, "attack")


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var ringing := _mode == "ring" and state == State.SPECIAL and not _done
	if ringing:
		poise_damage = maxf(poise_damage, poise_max + 3.0)      # 鳴らしている間は かならず ひるむ
	elif not _shades.is_empty():
		damage *= 0.3
		poise_damage = 0.0
		Game.sfx("clang", -8.0)
		call_out("影の守り", "影を先に倒すか、鈴の時を ねらう", GREEN)
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and ringing and state == State.HURT:
		_call_wait = call_every * 0.7
		_t = -0.5
		Game.sfx("clang", -2.0)
	return ok


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	match _mode:
		"ring":
			for at: float in [0.45, 0.9]:
				if _t >= at and _t - delta < at:
					Game.sfx("clang", -7.0)
			if not _done and _t >= ring_time:
				_done = true
				_bonus = 1.0
				sprite.play("open")
				Game.sfx("magic", -4.0)
				_call()
			if _done and _t > ring_time + 0.7:
				_call_wait = call_every * randf_range(0.85, 1.2)
				_calm(attack_cooldown)
		"bash":
			var at := float(_hits[0][0])
			var hot := _t > at - 0.05 and _t < at + 0.12
			if hot and _ground_ahead(facing, 16.0):
				velocity.x = facing * 90.0
			sprite.pause()
			sprite.frame = 3 if hot else (0 if _t < at else 4)
			if _t > at + 0.55:
				_calm(attack_cooldown)
		"souls_":
			if not _done and _t >= 0.6:
				_done = true
				sprite.play("open")
				var from := global_position + Vector2(-facing * 11.0, -34.0) * _size
				for i in rank + 2:
					var a := -PI / 2.0 + facing * (0.3 + i * 0.4)
					_soul(from, a, i * 0.18)
			if _t > 1.35:
				_calm(attack_cooldown * randf_range(1.1, 1.6))


## 影を1体ずつ、前の床に出す。いちどに2体、第3ワールドでは3体
func _call() -> void:
	var n := mini(_most() - _shades.size(), 3 if rank == 3 else 2)
	for i in n:
		var at := Vector2.INF
		for far: float in ([38.0, -40.0, 20.0] if i == 0 else [74.0, -70.0, -20.0] if i == 1 else [-62.0, 105.0, 50.0]):
			var q := _path_end(signf(far * facing), absf(far))
			if q != Vector2.INF:
				at = q
				break
		if at == Vector2.INF:
			at = global_position
		var s: Enemy = (_scenes[(i + _n) % _scenes.size()] as PackedScene).instantiate()
		s.souls = 0
		s.revives = 0
		s.magic_only = false
		s.max_hp *= 0.65
		s.power *= 0.95
		s.leash = 420.0
		s.tint = Color(0.45, 1.3, 1.02, 0.82)
		s.facing = facing
		var pos := at + Vector2(0, -34.0 if s.flying else -1.0)
		s.position = get_parent().to_local(pos) if get_parent() is Node2D else pos
		get_parent().add_child(s)
		s.add_to_group("gate_shades")
		s.player = player
		s._cooldown = 0.9
		s._enter(State.CHASE)
		_shades.append(s)
		_scatter(GREEN, 16, at)
	_n += 1


## 影を ぜんぶ消す
func _dismiss() -> void:
	for s in _shades:
		if not is_instance_valid(s) or s.state == State.DEAD or not s.is_inside_tree():
			continue
		if Enemy.holder == s:
			Enemy.holder = null
		if is_inside_tree():
			_scatter(GREEN, 14, s.global_position)
		s._finish_death.call_deferred(1.0)
	_shades.clear()


func _draw_light() -> void:
	if state != State.DEAD and not _shades.is_empty() and _mode != "ring":      # 影の守り
		var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		_light.draw_set_transform(Vector2(0, -28), 0.0, Vector2(0.62, 1.0))
		_light.draw_circle(Vector2.ZERO, 36.0, Color(GREEN, 0.1 * beat))
		_light.draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 40, Color(GREEN, 0.6 * beat), 1.5)
		_light.draw_set_transform(Vector2.ZERO)
	if state != State.SPECIAL or not (_mode in ["ring", "souls_"]):
		return
	var door := Vector2(-11, -34)
	if _done:
		for i in 4:
			_light.draw_circle(door, 30.0 - i * 6.0, Color(0.35, 1.0, 0.78, 0.09))
		return
	var bell := Vector2(24, -56)
	for i in 3:                    # 鈴の音の波
		var k := fmod(_t * 1.6 + i / 3.0, 1.0)
		_light.draw_arc(bell, 5.0 + k * 20.0, -0.9, 0.9, 10, Color(1.0, 0.88, 0.5, 1.0 - k), 1.5)
	if _mode == "ring":            # 門のすき間から もれる光が 強くなる
		_light.draw_line(door + Vector2(1, -18), door + Vector2(1, 20), Color(0.6, 1.0, 0.85, clampf(_t / ring_time, 0.0, 1.0)), 1.0 + 2.0 * _t / ring_time)
