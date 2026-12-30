class_name ThreeFireMage
extends SwiftFoe
## 三つ火の魔導師：帽子の下に 火・雷・氷の3つの光がある魔術師。杖の先の光の色で、つぎの魔法が分かる。
## 近づくと消えて、はなれた所に出る（消えた所には 雷がおちる）。追いつめられると 杖ではらう（slash。黄）
## ・三つ火の守り（_ward）：まわりを回る3つの火が、1つにつき1回 攻撃をふせぐ。守りがある間は ひるまない。
##   3つとも消すと 大きくよろける（ここが すき）。しばらくすると また灯る。守りがない間に ひるませれば、魔法は出ない
## ・魔法は つづけて唱える（_combo）。ひるんだあとは すぐ消えて、仕切り直す
## rank（ワールド）と ステージで、使う魔法が どんどん強くなる（下の _book）
##   1：火の玉2つと雷 → 氷の柱 → 火の玉3つ・雷2つ・三方の火　　2：氷の柱の列・追ってくる氷の矢・三方の火・雷の列 → 数がふえて、火の雨も
##   3：宙にうき、三つの魔法を同時に（三火）・火の雨・雷の列・左右の氷 → さらに ふえる
## 絵は tools/art/monsters/casters.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

const LIGHT := {"fire": Color(1.0, 0.58, 0.18), "thunder": Color(1.0, 0.93, 0.45), "ice": Color(0.55, 0.86, 1.0), "all": Color(0.9, 0.6, 1.0)}
## 魔法 → 光の色・名前・よけ方・防御できないか
const SPELLS := {
	"ball": ["fire", "火の玉", "盾で ふせぐか ころがる", false],
	"fan": ["fire", "三方の火", "玉の間を ぬける", false],
	"rain": ["fire", "火の雨", "光る玉の下から はなれる", false],
	"bolt": ["thunder", "落雷", "光る輪の外へ", true],
	"bolts": ["thunder", "雷の列", "輪が消える前に かけぬける", true],
	"spikes": ["ice", "氷の柱", "とびこえるか うしろへ", true],
	"cross": ["ice", "左右の氷柱", "とんで よける", true],
	"darts": ["ice", "追ってくる矢", "ひきつけて ころがる", false],
	"three": ["all", "三つ火の大魔法", "輪から出て 玉を よける", true],
}

@export_group("三つ火の魔導師")
@export var rank := 1
@export var spell_damage := 19.0
@export var staff_damage := 17.0
@export var cast_time := 0.62          ## 唱える長さ。2つめからは 0.7倍
@export var ward_back := 9.0           ## 守りの火が また灯るまでの時間

var _step := 0              # そのワールドの 何番目のステージか（0〜5）
var _spell := ""
var _last := ""
var _gone_wait := 0.5
var _spot := Vector2.ZERO
var _cues: Array = []       # これから出すもの：[時刻, 出す関数]
var _light: Node2D
var _combo := 0             # つづけて唱える 残りの数
var _long := 0.62           # いま唱えている魔法の 唱える長さ
var _ward := 3              # 残っている守りの火
var _ward_t := 0.0
var _fled := false          # ひるんだので、つぎは まず消える


func _ready() -> void:
	super._ready()
	var i := Enemy.WITS.keys().find(Game.level_path.get_file().get_basename())
	_step = i % 6 if i >= 0 and i < 18 else 0
	_light = Node2D.new()
	_light.z_index = 2
	visuals.add_child(_light)
	_light.draw.connect(_draw_light)


func _physics_process(delta: float) -> void:
	_gone_wait = maxf(0.0, _gone_wait - delta)
	if _ward < 3 and state != State.DEAD:
		_ward_t -= delta
		if _ward_t <= 0.0:
			_ward = 3
			Game.sfx("magic", -10.0)
	super._physics_process(delta)
	_light.queue_redraw()


## いまのステージで使える魔法
func _book() -> Array:
	match rank:
		1: return ["ball", "bolt"] + (["spikes"] if _step >= 2 else []) + (["fan"] if _step >= 4 else [])
		2: return ["spikes", "darts", "fan", "bolts"] + (["rain"] if _step >= 3 else [])
	return ["three", "rain", "bolts", "darts", "cross"]


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	if _fled and is_on_floor():
		_fled = false
		_vanish()
		return
	var d := _gap()
	var level_ok := absf(player.global_position.y - global_position.y) < sight_height
	if d < 52.0 and level_ok and is_on_floor():
		if _gone_wait == 0.0:
			_vanish()
			return
		if _cooldown < 0.4:
			_swing()
			return
	if _cooldown == 0.0 and is_on_floor() and level_ok and d < 250.0:
		_start()
		return
	_dance(delta, 105.0, 190.0, move_speed)


## つづけて唱える数を決めて、1つめを唱える
func _start() -> void:
	_combo = [1 if _step < 3 else 2, 2, 2 if _step < 3 else 3][rank - 1]
	_cast(_pick())


func _pick() -> String:
	return _book().filter(func(s: String) -> bool: return s != _last).pick_random()


## 守りの火がある間は、火が1つ消えるだけで ほとんど効かない。3つめが消えると よろける
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _ward <= 0 or state in [State.DEAD, State.HURT]:
		return super.take_hit(damage, from_x, poise_damage, knockback)
	var ok := super.take_hit(damage * 0.25, from_x, 0.0, 0.0)
	if not ok or state == State.DEAD:
		return ok
	_ward -= 1
	_ward_t = ward_back
	Game.sfx("clang", -5.0)
	_scatter(LIGHT[["ice", "thunder", "fire"][_ward]], 10)
	if _ward > 0:
		call_out("三つ火の守り", "火を3つとも消すと よろける", LIGHT["all"])
		return ok
	_poise = 0.0
	_steady = 0.0
	EnemyVoice.play(self, "hurt")
	_on_stagger(1.0 if global_position.x >= from_x else -1.0, 90.0)
	_t = -0.8
	return ok


func _on_stagger(dir: float, knockback: float) -> void:
	_fled = true
	_combo = 0
	super._on_stagger(dir, knockback)


func _cast(spell: String, quick := false) -> void:
	_face()
	_long = cast_time * (0.7 if quick else 1.0)
	_spell = spell
	_last = spell
	_set_mode("raise")
	_cues = []
	var s: Array = SPELLS[spell]
	call_out(s[1], s[2], LIGHT[s[0]])
	Game.sfx("magic", -9.0)
	_hits = [[_long, 1.0, 0.0, 0.0, 0.0, s[3]]]
	EnemyVoice.play(self, "attack")


func _swing() -> void:
	_face()
	_set_mode("slash")
	_hits = [[0.46, -10.0, 62.0, 46.0, staff_damage, false]]


func _vanish() -> void:
	_gone_wait = randf_range(3.0, 4.4) - rank * 0.4
	_set_mode("gone")
	ThunderFall.make(get_parent(), global_position, _dmg(), {"warn": 0.75, "width": 16.0})


# ---------- 魔法 ----------
func _dmg(k := 1.0) -> float:
	return spell_damage * k * power * (1.4 if elite else 1.0)


func _top() -> Vector2:
	return global_position + Vector2(facing * 25.0, -80.0 if rank == 3 else -72.0) * _size


func _aim(from: Vector2) -> Vector2:
	return (player.global_position + Vector2(0, -15) - from).normalized() if _player_alive() else Vector2(facing, 0)


func _ball(spread := 0.0, speed := 225.0, r := 5.0) -> void:
	var from := global_position + Vector2(facing * 23.0, -30.0) * _size
	MagicOrb.make(get_parent(), from, _aim(from).rotated(spread) * speed, _dmg(), "fire", {"radius": r})


func _dart(i: int, n: int) -> void:
	MagicOrb.make(get_parent(), _top(), Vector2.from_angle(-PI / 2.0 + facing * (i - (n - 1) * 0.3) * 0.5) * 165.0, _dmg(0.6), "ice", {"turn": 3.4, "chase": 1.15, "radius": 4.0, "life": 2.6})


## 主人公の足もとの床（dx ずらした所）。床がなければ INF
func _under(dx: float) -> Vector2:
	if not _player_alive():
		return Vector2.INF
	var o := player.global_position + Vector2(0, -12)
	var q := PhysicsRayQueryParameters2D.create(o, o + Vector2(dx, 0), 1)
	if dx != 0.0 and not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return Vector2.INF
	var f := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(o + Vector2(dx, 0), o + Vector2(dx, 110), 9))
	return Vector2.INF if f.is_empty() else f.position


func _fall(dx: float, warn := 0.0) -> void:
	if warn == 0.0:
		warn = [0.6, 0.54, 0.48][rank - 1]
	var at := _under(dx)
	if at != Vector2.INF:
		ThunderFall.make(get_parent(), at, _dmg(1.1), {"warn": warn})


## 氷の柱を、自分の足もとから前へ 坂にそって ならべる
func _ice_row(dir: float, count: int, tall: float) -> void:
	for i in count:
		var at := _path_end(dir, 30.0 + i * 25.0)
		if at == Vector2.INF:
			break
		FrostSpikes.make(get_parent(), at, _dmg(1.1), {"delay": i * 0.1, "height": tall, "width": 11.0})


func _meteor(dx: float) -> void:
	if not _player_alive():
		return
	var o := player.global_position + Vector2(dx, -20)
	var up := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(o, o + Vector2(0, -135), 1))
	var y := o.y - 135.0 if up.is_empty() else (up.position as Vector2).y + 10.0
	MagicOrb.make(get_parent(), Vector2(o.x - facing * 26.0, y), Vector2(facing * 45.0, 215.0), _dmg(0.8), "fire", {"radius": 6.0, "wait": 0.45})


## 魔法を _cues に ならべる（時刻は 唱えおわってから）
func _release() -> void:
	var more := _step >= 3
	match _spell:
		"ball":
			_cues = [[0.0, _ball], [0.3, _ball]]
			if more: _cues.append([0.72, _ball.bind(0.0, 260.0)])
		"fan":
			for k in 3: _cues.append([0.0, _ball.bind((k - 1) * 0.3)])
			if more: _cues.append([0.5, _ball.bind(0.0, 240.0)])
		"rain":
			var n := 8 if more else 5
			for k in n: _cues.append([k * 0.2, _meteor.bind(randf_range(-55.0, 55.0) if k % 2 else 0.0)])
		"bolt":
			_cues = [[0.0, _fall.bind(0.0)]]
			if more: _cues.append([0.4, _fall.bind(0.0)])
		"bolts":
			var n := (5 if more else 3) if rank == 3 else (4 if more else 3)
			for k in n: _cues.append([k * 0.26, _fall.bind(0.0)])
		"spikes":
			var c := 5 if rank == 1 else (7 if more else 5)
			_cues = [[0.0, func() -> void: _ice_row(facing, c, 24.0 + rank * 4.0)]]
		"cross":
			_cues = [[0.0, func() -> void: _ice_row(facing, 7, 34.0); _ice_row(-facing, 7, 34.0)]]
			if more: _cues.append([0.75, func() -> void: _ice_row(facing, 7, 34.0)])
		"darts":
			var n := (5 if more else 3) if rank == 2 else (7 if more else 5)
			for k in n: _cues.append([k * 0.13, _dart.bind(k, n)])
		"three":
			for dx: float in ([-44.0, 0.0, 44.0]): _cues.append([0.0, _fall.bind(dx, 0.7)])
			_cues.append([0.55, _ball.bind(0.0, 180.0, 7.0)])
			for k in (4 if more else 2): _cues.append([0.95 + k * 0.13, _dart.bind(k, 4)])


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	match _mode:
		"raise":
			if _t < _long - 0.2:
				_face()
			if _t >= _long:
				_set_mode("cast")
				_n = 0
				_release()
		"cast":
			var end := 0.0
			for c in _cues:
				end = maxf(end, float(c[0]))
			while _n < _cues.size() and _t >= float(_cues[_n][0]):
				_n += 1
				(_cues[_n - 1][1] as Callable).call()
			if _combo > 0 and _t > end + 0.25 and _player_alive():
				_combo -= 1
				_cast(_pick(), true)
			elif _t > end + 0.55:
				_calm(attack_cooldown * randf_range(0.8, 1.25))
		"slash":
			var hot := _t > 0.41 and _t < 0.58
			if hot and _ground_ahead(facing, 16.0):
				velocity.x = facing * 70.0
			sprite.pause()
			sprite.frame = 3 if hot else (0 if _t < 0.41 else 4)
			if _t > 0.95:
				_calm(attack_cooldown * 0.6)
		"gone":
			if visuals.visible and _t >= 0.26:
				_puff(global_position)
				_show_self(false)
				Game.sfx("magic", -8.0)
			if not _done and _t >= 0.45:
				_done = true
				var s := signf(player.global_position.x - global_position.x) if _player_alive() else 1.0
				_spot = _spot_beside([s * 125.0, -s * 130.0, s * 95.0, -s * 95.0, s * 65.0, -s * 65.0])
				_puff(_spot)
			if _t >= 0.8:
				global_position = _spot
				velocity = Vector2.ZERO
				_show_self(true)
				_puff(_spot)
				_face()
				_start()


func _puff(at: Vector2) -> void:
	for k: String in ["fire", "thunder", "ice"]:
		_scatter(LIGHT[k], 7, at)


func _draw_light() -> void:
	if state != State.DEAD:        # 守りの火が 体のまわりを回る
		for i in _ward:
			var a := Time.get_ticks_msec() * 0.0032 + i * TAU / 3.0
			var q := Vector2(cos(a) * 20.0, -26.0 + sin(a) * 6.0)
			var w: Color = LIGHT[["fire", "thunder", "ice"][i]]
			_light.draw_circle(q, 6.0, Color(w, 0.22))
			_light.draw_circle(q, 3.2, w)
			_light.draw_circle(q + Vector2(0, -2.5), 1.8, w)
			_light.draw_circle(q, 1.5, w.lightened(0.7))
	if state != State.SPECIAL or not (_mode in ["raise", "cast"]):
		return
	var top := Vector2(8, -79) if _mode == "raise" and _t > 0.12 else Vector2(12, -68) if _mode == "raise" else Vector2(25, -72)
	if rank == 3:
		top.y -= 8.0
	var kind: String = SPELLS[_spell][0]
	var c: Color = LIGHT[kind]
	var k := clampf(_t / _long, 0.0, 1.0) if _mode == "raise" else clampf(1.0 - _t * 1.5, 0.0, 1.0)
	_light.draw_circle(top, 16.0 * k, Color(c, 0.16))
	_light.draw_circle(top, 9.0 * k, Color(c, 0.35))
	_light.draw_circle(top, 4.5 * k, c)
	_light.draw_circle(top, 2.4 * k, c.lightened(0.7))
	if _mode == "raise":           # 光のつぶが 杖に集まる。強い魔導師ほど 大きな魔法の輪
		for i in 5 + rank * 2:
			var a := i * 2.4 + _t * 3.0
			var cc: Color = c if kind != "all" else LIGHT[["fire", "thunder", "ice"][i % 3]]
			_light.draw_circle(top + Vector2.from_angle(a) * (26.0 * (1.0 - fmod(_t * 1.7 + i * 0.21, 1.0))), 1.2, cc)
		if rank >= 2:
			var r := (15.0 if rank == 2 else 23.0) * k
			_light.draw_arc(top, r, 0.0, TAU, 32, Color(c, 0.85), 1.0)
			_light.draw_arc(top, r * 0.8, 0.0, TAU, 32, Color(c, 0.5), 1.0)
			for i in 6:
				_light.draw_line(top + Vector2.from_angle(_t * 1.6 + i * TAU / 6.0) * r * 0.8, top + Vector2.from_angle(_t * 1.6 + (i + 2) * TAU / 6.0) * r * 0.8, Color(c, 0.6), 1.0)
