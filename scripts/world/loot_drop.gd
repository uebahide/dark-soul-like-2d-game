class_name LootDrop
extends Interactable
## 敵が落とした お金や素材。敵の体から飛び散り、はねて転がって地面に止まる。近づいて E で拾う。
## 宝箱の お金と素材も同じ（chest.gd）。
## 1つの LootDrop が、お金か素材1種類ぶん。絵は1個ずつ別々に動く（_pieces）。拾う数は amount。
## 近くに落ちている物は、1回でまとめて拾う。ステージを出る・休む・死ぬと消える。
## 絵は assets/sprites/loot.png（tools/art/loot_art.py）、音は loot_◯◯.wav（tools/art/loot_sounds.py）。

const NEAR := 30.0         ## この距離までの落とし物は まとめて拾う
const SPREAD := 24         ## 真ん中から左右に散らばる広さ
const STEP := 4            ## 地面の高さを調べる細かさ
const GRAVITY := 620.0
const READY_TIME := 0.4    ## 出てから拾えるようになるまで
const FLY_TIME := 0.24     ## 拾ったとき、主人公に吸いこまれる時間

## 落ちたときの感じ：[はねる強さ, 転がりやすさ, 音]
const FEEL := {
	"coin": [0.48, 0.9, "coin"], "metal": [0.24, 0.35, "metal"], "bone": [0.36, 0.6, "bone"], "gem": [0.42, 0.8, "gem"],
	"soft": [0.08, 0.15, "soft"], "wet": [0.16, 0.2, "wet"], "wood": [0.32, 0.5, "wood"], "air": [0.0, 0.0, "air"],
}
const STUFF := {
	"gold": "coin", "doubloon": "coin", "iron": "metal", "steel": "metal", "abyssiron": "metal", "bone": "bone", "fang": "bone", "venom": "bone", "shell": "bone", "coral": "bone", "crabshell": "bone", "beetle": "bone",
	"magic": "gem", "amber": "gem", "pearl": "gem", "seaking": "gem", "scale": "gem", "mermaid": "gem", "ember": "gem", "glowstone": "gem",
	"hide": "soft", "silk": "soft", "petal": "soft", "leaf": "soft", "spore": "soft", "toadskin": "wet", "seaweed": "wet", "jelly": "wet", "deeplight": "wet",
	"arrow_bone": "wood", "arrow_iron": "wood", "arrow_silk": "wood", "thorn": "wood", "heartwood": "wood", "spirit": "air", "mist": "air", "souls": "air",
}
## 自分で光る物
const GLOW := {
	"spirit": Color(0.45, 1.0, 0.88), "mist": Color(0.75, 0.75, 1.0), "ember": Color(1.0, 0.45, 0.12), "deeplight": Color(1.0, 0.85, 0.4),
	"magic": Color(0.7, 0.4, 1.0), "heartwood": Color(1.0, 0.35, 0.2), "seaking": Color(0.35, 0.65, 1.0), "leaf": Color(0.7, 1.0, 0.4), "glowstone": Color(0.35, 1.0, 0.75),
	"souls": Color(0.45, 0.70, 1.0),
}

static var _last_sound := 0     # 音が重なりすぎないようにする

var kind := "gold"     ## "gold"（お金）か "souls"（経験値。青白い玉）か、素材の名前（Game.MATERIALS のキー）
var amount := 1
var from_chest := false
var _t := 0.0
var _vel := Vector2.ZERO
var _floor_y := 0.0
var _landed := false
var _sheet: Texture2D = load("res://assets/sprites/loot.png")
var _pieces: Array[Dictionary] = []
var _ground := PackedFloat32Array()   # 左はしから STEP ごとの、地面の高さ（_floor_y との差）
var _left := 0.0
var _right := 0.0
var _carry := 0.0          # ブーメランに運ばれている間は 0 より大きい
var _taker: Player = null  # 拾った人（絵が飛んでいく先）
var _sounds := 0


## 敵のいた場所から、すぐ下の地面に散らばる。地面が無い場所（穴の上）では false を返す
## chest＝宝箱から：箱の口から1つずつ高く飛び出す。拾わずに離れても なくならない（_exit_tree）
static func spawn(parent: Node, pos: Vector2, kind_: String, amount_: int, chest := false) -> bool:
	var space := (parent as Node2D).get_world_2d().direct_space_state
	var hit := _down(space, pos + Vector2(0, -6), 406.0)
	if hit.is_empty():
		return false
	var d := LootDrop.new()
	d.kind = kind_
	d.amount = amount_
	d.from_chest = chest
	d.collision_layer = 0
	d.collision_mask = 2
	d.z_index = 3
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(32, 26)
	shape.shape = r
	shape.position = Vector2(0, -12)
	d.add_child(shape)
	d._floor_y = hit["position"].y
	parent.add_child(d)
	d.global_position = Vector2(pos.x, minf(pos.y - 8.0, d._floor_y))
	d._look_ground(space)
	d._scatter(1.3 if chest else 1.0)
	return true


static func _down(space: PhysicsDirectSpaceState2D, from: Vector2, far: float) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, far), 1 | 8))


func _ready() -> void:
	super._ready()
	add_to_group("loot")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## まわりの地面を調べる。壁・がけ・大きな段差の手前までが、散らばってよい広さ
func _look_ground(space: PhysicsDirectSpaceState2D) -> void:
	var x0 := global_position.x
	var side := {-1: [], 1: []}
	for s: int in side:
		var before := 0.0
		for i in range(1, SPREAD / STEP + 1):
			var from := Vector2(x0 + s * (i - 1) * STEP, _floor_y + before - 7.0)
			if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(s * (STEP + 4), 0), 1)).is_empty():
				break
			var hit := _down(space, from + Vector2(s * STEP, 0), 13.0)
			if hit.is_empty():
				break
			before = hit["position"].y - _floor_y
			side[s].append(before)
	side[-1].reverse()
	_left = -side[-1].size() * STEP
	_right = side[1].size() * STEP
	_ground = PackedFloat32Array(side[-1] + [0.0] + side[1])


## x（真ん中からのずれ）の所の地面の高さ
func _ground_at(x: float) -> float:
	var f := clampf((x - _left) / STEP, 0.0, _ground.size() - 1.0)
	var i := int(f)
	return lerpf(_ground[i], _ground[mini(i + 1, _ground.size() - 1)], f - i)


## 1個ずつの絵を作って、飛び散らせる。power が大きいほど高く飛ぶ
func _scatter(power: float) -> void:
	var first := _pieces.is_empty()
	var air := _is_air()
	if first:
		var n := clampi(2 + int(sqrt(amount) * 0.5), 3, 14) if kind == "gold" else (clampi(2 + int(sqrt(amount) * 0.25), 3, 8) if kind == "souls" else clampi(amount, 1, 8))
		for i in n:
			_pieces.append({"row": _coin() if kind == "gold" else kind, "at": Vector2(randf_range(-5, 5), -4.0) if from_chest else Vector2(randf_range(-6, 6), randf_range(-20, -4)), "f": randf() * 8.0, "shine": randf_range(0.3, 2.5)})
	var high := maxf(_floor_y - global_position.y, 0.0)
	for i in _pieces.size():
		var p := _pieces[i]
		# 行き先を、せまくならないように順番に分ける
		var share := (i + randf_range(0.15, 0.85)) / _pieces.size()
		var goal := lerpf(maxf(_left, -SPREAD) + 2.0, minf(_right, SPREAD) - 2.0, share) if _right - _left > 6.0 else (_left + _right) * 0.5
		if _pieces.size() == 1:
			goal *= 0.6
		var up := randf_range(130, 215) * power
		var long := (up + sqrt(up * up + 2.0 * GRAVITY * maxf(high - p.at.y, 1.0))) / GRAVITY
		p.vel = Vector2((goal - p.at.x) / long * (1.7 if kind == "souls" else 0.8), -up * (0.5 if air else 1.0))      # 経験値の玉は くっつかないように 広く
		p.spin = randf_range(9, 20) * (1.0 if p.vel.x >= 0.0 else -1.0) * (0.5 if FEEL[_stuff()][0] < 0.2 else 1.0)
		p.still = false
		p.hits = 0
		p.deep = randf_range(0.0, 2.5)      # 手前と奥
		p.wait = randf_range(0.0, 0.4 if from_chest else 0.06) if first else 0.0
	_pieces.sort_custom(func(a, b): return a.deep < b.deep)


## お金の少ないうちは 銅貨や銀貨、多いと 金貨がまじる
func _coin() -> String:
	var r := randf()
	if amount < 25:
		return "coin_copper" if r < 0.55 else ("coin_silver" if r < 0.85 else "coin_gold")
	if amount < 120:
		return "coin_copper" if r < 0.2 else ("coin_silver" if r < 0.5 else "coin_gold")
	return "coin_copper" if r < 0.08 else ("coin_silver" if r < 0.28 else "coin_gold")


func _stuff() -> String:
	return STUFF.get(kind, "soft")


func _is_air() -> bool:
	return _stuff() == "air"


func label() -> String:
	if kind == "gold":
		return "お金 %d" % amount
	if kind == "souls":
		return "経験値 %d" % amount
	return "%s×%d" % [Game.MATERIALS.get(kind, kind), amount]


func get_prompt() -> String:
	return "拾う"


## 調べる案内に並べる物 [[アイコンの名前, 名前, 数]]。お金・経験値が先頭、同じ物は まとめる
func prompt_goods() -> Array:
	var sum := {}
	for d in _pile():
		sum[d.kind] = int(sum.get(d.kind, 0)) + d.amount
	var out := []
	for k in ["gold", "souls"]:
		if sum.has(k):
			out.append([k, "お金" if k == "gold" else "経験値", sum[k]])
			sum.erase(k)
	for k in sum:
		out.append([k, Game.MATERIALS[k], sum[k]])
	return out


func can_interact() -> bool:
	return _landed


## 自分と、すぐ近くの落とし物
func _pile() -> Array:
	var out := []
	for d in get_tree().get_nodes_in_group("loot"):
		if d._landed and d.global_position.distance_to(global_position) <= NEAR:
			out.append(d)
	return out


func interact(player: Player) -> void:
	var money := 0
	var mats := {}
	for d in _pile():
		if d.kind == "gold":
			money += d.amount
		else:
			mats[d.kind] = int(mats.get(d.kind, 0)) + d.amount
		d._take(player)
	Game.give_loot(mats, money)
	if money > 0:
		Game.sfx("loot_get_coin", -5.0, 0.05)
	if mats.has("souls"):
		Game.sfx("soul", -3.0)
	if mats.size() > int(mats.has("souls")):
		Game.sfx("loot_get", -4.0, 0.05)
	Game.save_game()


## 拾われた：もう相手にならない物にして、絵だけが主人公へ飛んでいって消える
func _take(player: Player) -> void:
	_landed = false
	set_physics_process(false)
	release()
	remove_from_group("loot")
	set_deferred("monitoring", false)
	_taker = player
	_t = 0.0
	for i in _pieces.size():
		_pieces[i].from = _pieces[i].at
		_pieces[i].wait = i * 0.08 / _pieces.size()


## ブーメランが毎コマ呼ぶ。呼ばれなくなると、その場で下に落ちる
func carry(to: Vector2) -> void:
	if _taker != null:
		return
	if _carry <= 0.0:
		_landed = false
		release()
		for p in _pieces:
			p.still = false
	_carry = 0.1
	global_position = to


func _drop_again() -> void:
	var space := get_world_2d().direct_space_state
	var hit := _down(space, global_position + Vector2(0, -6), 406.0)
	_floor_y = hit["position"].y if not hit.is_empty() else global_position.y
	_vel = Vector2.ZERO
	_t = 0.0
	_sounds = 0
	_look_ground(space)
	_scatter(0.4)


## 宝箱の中身は1回きりなので、拾わずに休んだり やられたりしたときは、そのまま持ち物に入れる
func _exit_tree() -> void:
	if from_chest and _taker == null and amount > 0:
		Game.give_loot({} if kind == "gold" else {kind: amount}, amount if kind == "gold" else 0)
		amount = 0
		Game.save_game()


func _process(delta: float) -> void:
	_t += delta
	if _taker != null:
		_fly()
	elif _carry > 0.0:
		_carry -= delta
		for i in _pieces.size():      # ひとかたまりで 回りながら運ばれる
			var p := _pieces[i]
			p.at = p.at.lerp(Vector2.from_angle(_t * 14.0 + i * TAU / _pieces.size()) * 5.0 + Vector2(0, -6), minf(1.0, delta * 14.0))
			p.f += delta * 16.0
		if _carry <= 0.0:
			_drop_again()
	elif _ground.size() > 0:
		_fall(delta)
		for p in _pieces:
			if not p.still:
				_move(p, delta)
	queue_redraw()


## 拾う場所（この Area2D）が地面まで落ちる。絵は _move で別に動く
func _fall(delta: float) -> void:
	if _landed:
		return
	if position.y < _floor_y:
		_vel.y += GRAVITY * delta
		var y := minf(global_position.y + _vel.y * delta, _floor_y)
		for p in _pieces:             # 絵の位置は、この場所からのずれなので、動いたぶん戻す
			p.at.y -= y - global_position.y
		global_position.y = y
	if _t >= (1.0 if from_chest else READY_TIME) and global_position.y >= _floor_y:
		_landed = true
		# 落ちたとき、もう上に立っているプレイヤーにも気づく
		for b in get_overlapping_bodies():
			_on_enter(b)


func _move(p: Dictionary, delta: float) -> void:
	if p.wait > 0.0:
		p.wait -= delta
		return
	var feel: Array = FEEL[_stuff()]
	if _is_air():                     # 霊や霧：ゆっくり降りてきて、地面の少し上に浮かぶ
		var y: float = _floor_y - global_position.y + _ground_at(p.at.x) - 13.0 + sin(_t * 2.4 + p.shine * 5.0) * 2.0
		p.vel.x *= exp(-1.6 * delta)
		p.vel.y = lerpf(p.vel.y, clampf((y - p.at.y) * 5.0, -60.0, 70.0), 1.0 - exp(-5.0 * delta))
		p.at += p.vel * delta
		p.at.x = clampf(p.at.x, _left, _right)
		p.f = 0.0
		if p.hits == 0 and p.vel.y > 0.0:
			p.hits = 1
			_sound("air", -10.0)
		return
	p.vel.y += GRAVITY * delta
	p.at += p.vel * delta
	p.f += p.spin * delta
	if p.at.x < _left or p.at.x > _right:      # 壁やがけの手前で止まる
		p.at.x = clampf(p.at.x, _left, _right)
		p.vel.x *= -0.3
		p.spin *= -0.4
	var bottom: float = _floor_y - global_position.y + _ground_at(p.at.x) + p.deep - _foot(p)
	if p.at.y < bottom:
		return
	p.at.y = bottom
	var hard: float = p.vel.y
	if hard > 55.0 and p.hits < 5 and hard * feel[0] > 22.0:
		p.vel.y = -hard * feel[0] * randf_range(0.8, 1.1)
		p.vel.x = p.vel.x * 0.72 + randf_range(-9, 9)
		p.spin = p.vel.x * 0.35 + signf(p.spin) * 4.0
		_sound(feel[2], -7.0 - p.hits * 5.0 - maxf(0.0, 220.0 - hard) * 0.03)
	else:
		if p.hits == 0:
			_sound(feel[2], -8.0)
		p.vel.y = 0.0
		p.vel.x *= exp(-delta * lerpf(16.0, 3.0, feel[1]))
		p.spin = p.vel.x * 0.32
		if absf(p.vel.x) < 7.0:
			_lie_down(p)
	p.hits += 1 if hard > 30.0 else 0


## 止まる：いちばん近い「寝た向き」へ たおれる
func _lie_down(p: Dictionary) -> void:
	var now := posmod(int(p.f), 8)
	var best := 0
	var far := 99
	for r: int in LootTable.REST[p.row]:
		var d := absi(posmod(r - now + 4, 8) - 4)
		if d < far:
			far = d
			best = r
	p.f = float(best)
	p.vel = Vector2.ZERO
	p.still = true
	p.at.y = _floor_y - global_position.y + _ground_at(p.at.x) + p.deep - _foot(p)


func _frame(p: Dictionary) -> int:
	var i := posmod(int(p.f), 8)
	if not p.still and i > 5 and LootTable.REST[p.row] == [6, 7]:
		return 8 - i      # 6・7コマめが「寝た絵」の物（お金・皮など）は、飛んでいる間は使わない
	return i


func _foot(p: Dictionary) -> float:
	return LootTable.FOOT[p.row][_frame(p)]


func _sound(what: String, volume: float) -> void:
	var now := Time.get_ticks_msec()
	if _sounds >= 7 or now - _last_sound < 45:
		return
	_sounds += 1
	_last_sound = now
	Game.sfx("loot_" + (what + str(randi_range(1, 3)) if what == "coin" else what), volume, 0.1)


## 主人公の胸に吸いこまれる
func _fly() -> void:
	var left := false
	if is_instance_valid(_taker):
		var to := _taker.global_position + Vector2(0, -20) - global_position
		for p in _pieces:
			var k := clampf((_t - p.wait) / FLY_TIME, 0.0, 1.0)
			p.at = p.from.lerp(to, k * k) + Vector2(0, -14.0 * sin(k * PI))
			p.f += 0.5 if k > 0.0 else 0.0
			p.gone = k >= 1.0
			left = left or k < 1.0
	if not left:
		queue_free()


func _physics_process(_delta: float) -> void:
	# 落とし物は、かがり火や扉より先に拾えるようにする
	if not _landed:
		return
	for b in get_overlapping_bodies():
		if b is Player and not (b.interact_target is LootDrop):
			if b.interact_target is Interactable:
				b.interact_target._player_inside = null
			b.interact_target = null
			_on_enter(b)


func _draw() -> void:
	var glow: Color = GLOW.get(kind, Color.BLACK)
	for p in _pieces:
		if p.get("gone", false) or (p.wait > 0.0 and _taker == null):
			continue
		var at: Vector2 = p.at.round()
		if _taker == null and _carry <= 0.0 and _ground.size() > 0:      # 地面の影。高いほど うすい
			var floor_at: float = _floor_y - global_position.y + _ground_at(p.at.x) + p.deep
			var a := clampf(1.0 - (floor_at - p.at.y) / 40.0, 0.0, 1.0) * 0.4
			if a > 0.02:
				draw_rect(Rect2(at.x - 4, roundf(floor_at) - 1, 8, 1), Color(0, 0, 0, a))
		if glow != Color.BLACK and kind != "souls":
			var big := 1.0 + 0.12 * sin(_t * 3.0 + p.shine * 4.0)
			draw_circle(at, 11.0 * big, Color(glow, 0.07))
			draw_circle(at, 7.5 * big, Color(glow, 0.12))
		if kind == "souls":
			_draw_ember(at, p)
			continue
		draw_texture_rect_region(_sheet, Rect2(at - Vector2(10, 10), Vector2(20, 20)), Rect2(_frame(p) * 40, LootTable.ROWS.find(p.row) * 40, 40, 40))      # 絵は2倍の細かさ
	if kind == "souls":
		return
	# ときどき、どれかが きらっと光る（暗い場所でも見つけられるように）
	for p in _pieces:
		var s := fmod(_t + p.shine, 2.6)
		if s < 0.32 and p.still or _is_air() and s < 0.32:
			var at: Vector2 = (p.at + Vector2(-2, -2)).round()
			var r := roundf(sin(s / 0.32 * PI) * 2.0)
			draw_rect(Rect2(at.x - r, at.y, r * 2 + 1, 1), Color(1, 1, 0.92, 0.85))
			draw_rect(Rect2(at.x, at.y - r, 1, r * 2 + 1), Color(1, 1, 0.92, 0.85))


## 経験値：青白く光る 小さな玉（ユーザー 2027-01-02）
func _draw_ember(at: Vector2, p: Dictionary) -> void:
	var t: float = _t * 2.2 + p.shine * 5.0
	var beat := 1.0 + 0.10 * sin(t * 1.7)
	orb(self, at + Vector2(sin(t * 0.9), cos(t * 0.7)) * 0.8, 2.7 * beat, t)


## 経験値の玉の絵。拾い物（pickup.gd）・やられて落とした物（soul_drop.gd）も これを使う
static func orb(c: CanvasItem, at: Vector2, r: float, t: float) -> void:
	var blue := Color(0.42, 0.68, 1.0)
	var pale := Color(0.78, 0.90, 1.0)
	for i in 5:              # まわりの ぼんやりした光
		c.draw_circle(at, r * (2.6 - i * 0.34), Color(blue, 0.05 + 0.02 * i), true, -1.0, true)
	c.draw_circle(at, r, Color(pale, 0.95), true, -1.0, true)
	c.draw_circle(at, r * 0.62, Color(1, 1, 1), true, -1.0, true)
	for i in 2:              # まわりを ゆっくり回る 小さな粒
		var a := t * 1.1 + i * PI
		c.draw_circle(at + Vector2(cos(a) * r * 2.2, sin(a) * r * 0.9), r * 0.26, Color(pale, 0.85), true, -1.0, true)
