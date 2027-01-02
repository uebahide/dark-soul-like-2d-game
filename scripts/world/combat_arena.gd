class_name CombatArena
extends Node2D
## 開発者の部屋の 格闘場。剣の攻撃を ためして作るための場所（ユーザー 2027-01-02）。
## この Node の場所が 床のまん中。half が広さの半分。中にいる間だけ、右のボタンと 下の記録（arena_panel.gd）が出る。
## 4＝相手をかえる　5＝当たる所を見せる　6＝ゆっくり動かす　7＝攻撃の数字を変える　8＝体力とスタミナを へらさない
## 攻撃の数字は Player.ATTACKS を その場で書きかえる。変えた数字が効くのは 格闘場の中だけで、user://arena_attacks.json に残る。

@export var half := 200.0

## 相手：[名前, シーン, 置く場所（まん中からの x）]
const FOES := [
	["人形1体", "props/training_dummy", [60.0]],
	["人形3体", "props/training_dummy", [50.0, 78.0, 106.0]],
	["つるした人形", "props/training_dummy_hang", [60.0]],
	["骸骨", "enemies/skeleton", [90.0]],
	["オーク", "enemies/orc", [100.0]],
	["狼", "enemies/wolf", [110.0]],
]
const SPEEDS := [1.0, 0.5, 0.25, 0.1]
const MOVES := [["attack1", "弱攻撃 1回目"], ["attack2", "弱攻撃 2回目"], ["attack3", "弱攻撃 3回目"], ["heavy", "強攻撃"], ["plunge", "落下斬り"]]
const SAVE := "user://arena_attacks.json"
const CHAIN := 1.6              ## この秒数 当てないと、連続の記録が 切れる

static var base := {}           # はじめの数字（MOVES の分だけ）
static var tuned := {}          # 変えた数字 {攻撃: {名前: 数字}}

var inside := false
var foe := 0
var boxes := false
var slow := 0
var easy := true
var last := {}                  # 最後にふった攻撃 {id, t, damage, poise, knock, hits}
var chain := {"hits": 0, "damage": 0.0, "from": 0.0, "to": 0.0}
var panel: ArenaPanel
var _list: Array = []           # いま出ている相手
var _again := 0.0
var _pops: Array = []           # 出ている数字 {at, s, t, big}
var _now := 0.0
var _seen_t := 0.0
var _player: Player


static func load_numbers() -> void:
	if base.is_empty():
		for m in MOVES:
			base[m[0]] = Player.ATTACKS[m[0]].duplicate()
	if tuned.is_empty() and FileAccess.file_exists(SAVE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			for id in d:
				if base.has(id) and d[id] is Dictionary:
					tuned[id] = d[id]


## on＝変えた数字を使う、false＝はじめの数字に もどす
static func use_numbers(on: bool) -> void:
	for id in base:
		var a: Dictionary = base[id].duplicate()
		if on:
			a.merge(tuned.get(id, {}), true)
			a["anim"] = float(base[id]["time"]) / float(a["time"])      # 絵の速さも 攻撃の長さに合わせる
		Player.ATTACKS[id] = a


static func set_number(id: String, key: String, v: float) -> void:
	if not tuned.has(id):
		tuned[id] = {}
	tuned[id][key] = v
	if is_equal_approx(v, first(id, key)):
		tuned[id].erase(key)
	use_numbers(true)
	store()


static func first(id: String, key: String) -> float:
	return float(base[id].get(key, 1.0))


static func number(id: String, key: String) -> float:
	return float(tuned.get(id, {}).get(key, first(id, key)))


static func store() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(tuned))


func _ready() -> void:
	z_index = 20
	load_numbers()
	panel = ArenaPanel.new()
	panel.arena = self
	add_child(panel)


func _exit_tree() -> void:
	if inside:
		_leave()


func _enter_arena() -> void:
	inside = true
	use_numbers(true)
	_apply_speed()
	if _list.is_empty():
		call_foe(foe)


func _leave() -> void:
	inside = false
	use_numbers(false)
	Game.base_speed = 1.0
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	_now += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	var at := to_local(_player.global_position)
	var here := absf(at.x) < half and at.y > -250.0 and at.y < 40.0
	if here != inside:
		if here:
			_enter_arena()
		else:
			_leave()
	for p in _pops:
		p["t"] += delta
	_pops = _pops.filter(func(p: Dictionary) -> bool: return p["t"] < 0.9)
	queue_redraw()
	if not inside:
		return
	if easy and _player.state != Player.State.DEAD:
		_player.hp = Game.max_hp()
		_player.stamina = Game.max_stamina()
	# いまの攻撃を 記録する
	if _player.state == Player.State.ATTACK and base.has(_player._attack):
		if last.get("id", "") != _player._attack or _player._t < _seen_t:
			last = {"id": _player._attack, "t": 0.0, "damage": 0.0, "poise": 0.0, "knock": 0.0, "hits": 0}
		last["t"] = _player._t
		_seen_t = _player._t
	else:
		_seen_t = INF
	# 倒した相手は、少しあとに また出す
	_list = _list.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and (e as Enemy).state != Enemy.State.DEAD)
	if _list.is_empty():
		_again += delta
		if _again > 1.5:
			call_foe(foe)
	else:
		_again = 0.0


func call_foe(i: int) -> void:
	for e in _list:
		if is_instance_valid(e):
			e.queue_free()
	_list = []
	_again = 0.0
	foe = posmod(i, FOES.size())
	var scene: PackedScene = load("res://scenes/%s.tscn" % FOES[foe][1])
	for x in FOES[foe][2]:
		var e: Enemy = scene.instantiate()
		e.position = position + Vector2(x, 0.0)
		e.souls = 0
		get_parent().get_node("../Enemies").add_child(e)
		if e is TrainingDummy:
			e.struck.connect(_on_struck)
		else:
			var was := [e.hp]
			e.hp_changed.connect(func() -> void:
				if e.hp < was[0]:
					_on_struck(e.global_position + Vector2(0, -34), was[0] - e.hp, 0.0, 0.0)
				was[0] = e.hp)
		_list.append(e)


func _on_struck(at: Vector2, damage: float, poise: float, knock: float) -> void:
	if _now - chain["to"] > CHAIN:
		chain = {"hits": 0, "damage": 0.0, "from": _now, "to": _now}
	chain["hits"] += 1
	chain["damage"] += damage
	chain["to"] = _now
	if not last.is_empty() and _player.state == Player.State.ATTACK:
		last["damage"] += damage
		last["poise"] = maxf(last["poise"], poise)
		last["knock"] = maxf(last["knock"], knock)
		last["hits"] += 1
	_pops.append({"at": to_local(at) + Vector2(randf_range(-7, 7), -18), "s": str(roundi(damage)), "t": 0.0, "big": damage >= _player.base_damage * Game.damage_mult() * 1.3})


func press(key: int) -> void:
	match key:
		4: call_foe(foe + 1)
		5: boxes = not boxes
		6:
			slow = (slow + 1) % SPEEDS.size()
			_apply_speed()
		7: panel.open_numbers()
		8: easy = not easy
	Game.sfx("ui", -6.0)


func _apply_speed() -> void:
	Game.base_speed = SPEEDS[slow]
	Engine.time_scale = SPEEDS[slow]


func _unhandled_input(event: InputEvent) -> void:
	if not inside or get_tree().paused or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode - KEY_0
	if k >= 4 and k <= 8:
		get_viewport().set_input_as_handled()
		press(k)


# ---------- 当たる所と、ダメージの数字 ----------
func _draw() -> void:
	if inside and boxes:
		for g in ["player", "enemies"]:
			for b in get_tree().get_nodes_in_group(g):
				if b is CharacterBody2D and absf(to_local(b.global_position).x) < half + 60.0:
					_body_box(b)
					_hit_box(b)
	for p in _pops:
		var t: float = p["t"]
		var a := clampf((0.9 - t) / 0.3, 0.0, 1.0)
		UiSkin.text_center(self, p["at"] + Vector2(0, -20.0 * (1.0 - pow(1.0 - minf(t / 0.5, 1.0), 2.0))), p["s"], Color(Color(1.0, 0.72, 0.30) if p["big"] else Color(1.0, 0.96, 0.86), a), UiSkin.FS_L if p["big"] else UiSkin.FS)


func _box(shape: CollisionShape2D, col: Color, fill: float) -> void:
	if shape == null or not shape.shape is RectangleShape2D:
		return
	var r := global_transform.affine_inverse() * (shape.global_transform * (shape.shape as RectangleShape2D).get_rect())
	draw_rect(r, Color(col, fill))
	draw_rect(r, col, false, 1.0)


func _body_box(b: Node) -> void:
	for c in b.get_children():
		if c is CollisionShape2D:
			_box(c, Color(0.45, 0.75, 1.0, 0.8), 0.10)


## ふりかぶっている間は黄、当たる間は赤
func _hit_box(b: Node) -> void:
	var from := 0.0
	var to := 0.0
	var t := 0.0
	if b is Player:
		if b.state != Player.State.ATTACK:
			return
		var a: Dictionary = Player.ATTACKS[b._attack]
		from = a["hit_from"]
		to = a["hit_to"]
		t = b._t
	elif b is Enemy and b.state == Enemy.State.ATTACK and b._attack != null and not b._attack.ranged:
		from = b._attack.hit_from
		to = b._attack.hit_to
		t = b._t
	else:
		return
	if t > to or from > 5.0:
		return
	var on := t >= from
	_box(b.hitbox.get_node("Shape"), Color(1.0, 0.30, 0.22, 0.95) if on else Color(1.0, 0.85, 0.35, 0.55), 0.30 if on else 0.05)
