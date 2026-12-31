class_name SpellFx
extends WeaponFx
## 魔法の光。絵はコマ送りの1枚絵（assets/sprites/spells/。作るのは tools/art/spell_fx_art.py）。【装備・錬成担当のファイル】
## 魔法の動きと威力は spells.gd。ここは、絵と「当たったか」を調べる所だけ。
## SpellFx.cast(親, 場所, 種類, 設定) で出す。原点は「弾のまん中」か「地面」、右向きで描く。

## 魔法ごとの色 [こい色, 明るい色, 白に近い色]
const COLORS := {
	"light_blade": [Color8(225, 165, 50), Color8(255, 225, 120), Color8(255, 252, 225)],
	"fire_ball": [Color8(200, 45, 15), Color8(255, 135, 30), Color8(255, 238, 140)],
	"flame_sword": [Color8(190, 30, 10), Color8(255, 110, 25), Color8(255, 226, 120)],
	"ice_spear": [Color8(50, 110, 215), Color8(120, 210, 255), Color8(235, 252, 255)],
	"thunder": [Color8(105, 70, 230), Color8(190, 170, 255), Color8(255, 252, 215)],
	"heal": [Color8(45, 150, 75), Color8(125, 235, 135), Color8(240, 255, 215)],
	"barrier": [Color8(45, 95, 200), Color8(110, 185, 255), Color8(230, 245, 255)],
	"wind_blade": [Color8(40, 145, 125), Color8(130, 235, 195), Color8(235, 255, 245)],
}

## コマ送りの絵：[1コマの幅, 高さ, コマ数, 原点x, 原点y, 1秒のコマ数（0＝出ている間に ちょうど1回）]。名前＝絵のファイル名
## 絵を足したら、.import の process/fix_alpha_border を false にする（true だと光のまわりが四角く にじむ）
const SHEETS := {
	"circle": [72, 60, 12, 36, 50, 0],
	"light_blade": [80, 64, 12, 48, 32, 20],
	"light_blade_hit": [112, 112, 12, 56, 56, 0],
	"light_mark": [32, 32, 12, 16, 16, 12],
	"fire_ball": [76, 44, 12, 56, 22, 20],
	"fire_ball_hit": [136, 120, 20, 68, 111, 0],
	"fire_pop": [88, 88, 14, 44, 48, 0],
	"fire_ground": [96, 48, 16, 48, 43, 16],
	"flame_sword": [184, 152, 14, 82, 84, 0],
	"flame_sword_hold": [88, 72, 12, 26, 50, 18],
	"flame_sword_run": [72, 96, 14, 30, 88, 0],
	"ice_spear": [60, 24, 8, 34, 12, 16],
	"ice_spear_hit": [112, 84, 14, 56, 77, 0],
	"ice_block": [48, 64, 2, 24, 41, -1],
	"ice_break": [96, 80, 10, 48, 50, 0],
	"thunder": [128, 200, 14, 64, 167, -1],
	"heal": [80, 100, 16, 40, 90, 12],
	"barrier": [72, 84, 16, 36, 42, 12],
	"barrier_hit": [144, 144, 11, 72, 72, 0],
	"wind_blade": [84, 92, 16, 42, 86, 24],
}
static var _sheets := {}    # 読みこんだ絵（名前 → 絵）

## まわりを照らす明かり：[色, 明るさ, 広さ, 高さのずれ, ちらつき]
const LIGHTS := {
	"circle": [Color(1, 1, 1), 0.7, 0.8, -8, 0.0],
	"light_blade": [Color(1.0, 0.82, 0.45), 1.1, 1.1, 0, 0.0],
	"light_blade_hit": [Color(1.0, 0.85, 0.5), 1.8, 1.5, 0, 0.0],
	"fire_ball": [Color(1.0, 0.5, 0.18), 1.4, 1.2, 0, 0.25],
	"fire_ball_hit": [Color(1.0, 0.52, 0.2), 2.4, 2.2, -24, 0.2],
	"fire_pop": [Color(1.0, 0.52, 0.2), 1.6, 1.2, 0, 0.2],
	"fire_ground": [Color(1.0, 0.45, 0.15), 0.9, 1.2, -12, 0.3],
	"flame_sword": [Color(1.0, 0.5, 0.18), 2.6, 2.6, -10, 0.25],
	"flame_sword_hold": [Color(1.0, 0.5, 0.18), 1.5, 1.6, 0, 0.3],
	"flame_sword_run": [Color(1.0, 0.48, 0.16), 1.5, 1.3, -30, 0.3],
	"ice_spear_hit": [Color(0.5, 0.8, 1.0), 1.2, 1.2, -24, 0.0],
	"thunder": [Color(0.75, 0.7, 1.0), 2.8, 3.2, -30, 0.5],
	"heal": [Color(0.55, 1.0, 0.45), 0.7, 1.0, -24, 0.0],
	"barrier": [Color(0.35, 0.65, 1.0), 0.45, 0.9, 0, 0.0],
	"barrier_hit": [Color(0.5, 0.8, 1.0), 1.8, 1.6, 0, 0.0],
}
const LIGHT_TEX := preload("res://assets/props/light.png")

var spell := "light_blade"
var size := 1.0             ## 絵の大きさ（当たる広さ area は変わらない）
var layers := 1              ## バリアの残り枚数（多いほど こく光る）
var links: Array = []        ## いなずまが とびうつる先（この場所から見た位置）
var tags: Array = []         ## 仕かけに知らせる印（例：つたのかべの fire_hit）
var center := Vector2.ZERO   ## 当たる四角の中心（この場所から見た位置）
var magic := true           ## 魔法の当たりか（サブ武器は false。魔法しか効かない敵が見る）
var solid := false           ## かべに当たると終わるか
var again := 0.0             ## 0より大きいと、この秒数ごとに同じ敵へ何度も当たる
var times := 5               ## again のとき、1体に当たる最大の回数
var on_hit := Callable()     ## 敵に当たるたびに呼ぶ（敵を渡す）
var on_end := Callable()     ## 終わるときに呼ぶ（場所を渡す）
var each := Callable()       ## 毎コマ呼ぶ（自分と経過時間を渡す）

var _seen := {}              # 当たった相手 → [回数, 次に当たる時刻]
var _over := false
var _light: PointLight2D


static func cast(parent: Node, pos: Vector2, kind_: String, opts := {}) -> SpellFx:
	var f := SpellFx.new()
	f.kind = kind_
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 6
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA     # 「光を足す」と「かくす」を1枚の絵でする
	f.material = m
	if LIGHTS.has(kind_):
		f._add_light(LIGHTS[kind_])
	f.visible = f.delay <= 0.0
	parent.add_child(f)
	f.global_position = pos.round()
	f.scale = Vector2(f.dir * f.size, f.size)
	return f


## まわりの かべや人を照らす明かりを付ける
func _add_light(d: Array) -> void:
	_light = PointLight2D.new()
	_light.texture = LIGHT_TEX
	_light.color = COLORS[spell][1] if kind == "circle" else d[0]
	_light.texture_scale = d[2]
	_light.position.y = d[3]
	_light.energy = 0.0
	add_child(_light)


## 明るさ：ぱっと光って消える物と、ずっと光る物（コマの数え方で分ける）
func _shine() -> void:
	var d: Array = LIGHTS[kind]
	var k := clampf(_t / life, 0.0, 1.0)
	var e := minf(1.0, (life - _t) * 3.0) if SHEETS[kind][5] > 0 else pow(1.0 - k, 1.8)
	if kind == "thunder":
		e = [1.0, 0.7, 0.2, 0.9, 0.4, 0.15, 0.05][mini(6, int(k * 7))]
	_light.energy = d[1] * e * (1.0 - d[4] * 0.5 * (1.0 + sin(_t * 31.0) * sin(_t * 47.0 + 1.0)))


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = delay <= 0.0
		return
	_t += delta
	if _t >= life:
		_finish()
		return
	global_position += vel * delta
	if each.is_valid():
		each.call(self, delta)
	if damage > 0.0 and not _over:
		_touch()
	if _light != null:
		_shine()
	queue_redraw()


## 終わる（1回だけ）
func _finish() -> void:
	if _over:
		return
	_over = true
	if on_end.is_valid():
		on_end.call(global_position)
	queue_free()


func _query(shape: Shape2D, at: Vector2, mask: int) -> Array:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, at)
	q.collision_mask = mask
	return get_world_2d().direct_space_state.intersect_shape(q, 24)


## 当たりを調べる。大きい四角で敵と仕かけ、まん中の小さい丸で かべ
func _touch() -> void:
	var box := RectangleShape2D.new()
	box.size = area * 2.0
	var at := global_position + Vector2(center.x * dir, center.y)
	for hit in _query(box, at, 21):       # 1＝かべと仕かけ、4＝敵、16＝的（まと）
		var body: Object = hit["collider"]
		var seen: Array = _seen.get(body, [0, 0.0])
		if seen[0] >= (times if again > 0.0 else 1) or _t < seen[1]:
			continue
		_seen[body] = [seen[0] + 1, _t + again]
		var used := false
		for t in tags:
			if body.has_method(t + "_hit"):
				body.call(t + "_hit")
				used = true
		if used and solid:
			_finish()
			return
		if used or not body.has_method("take_hit"):
			continue
		Game.magic_hit = magic
		Elements.now = Elements.of_tags(tags)      # 属性（火・氷など。scripts/core/elements.gd）
		var ok: bool = body.take_hit(damage, global_position.x - float(dir) * 8.0, poise, knock)
		Game.magic_hit = false
		Elements.now = ""
		if ok:
			if on_hit.is_valid() and body is Enemy:
				on_hit.call(body)
			pierce -= 1
			if pierce <= 0:
				_finish()
				return
	if solid:
		var core := CircleShape2D.new()
		core.radius = 4.0
		for hit in _query(core, at, 1):
			if not hit["collider"] is CharacterBody2D:
				_finish()
				return


## 地面に ねかせた輪
func _ring(x: float, y: float, r: float, flat: float, c: Color, w := 1.0) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(Vector2(x + cos(i * TAU / 32) * r, y + sin(i * TAU / 32) * r * flat))
	draw_polyline(pts, _c(c), w)


static func _sheet(id: String) -> Texture2D:
	if not _sheets.has(id):
		_sheets[id] = load("res://assets/sprites/spells/%s.png" % id)
	return _sheets[id]


## コマを1つ描く。a＝こさ
func _frame(id: String, i: int, tint := Color.WHITE, a := 1.0) -> void:
	var d: Array = SHEETS[id]
	var hd := _sheet(id).get_width() / float(d[0] * mini(8, d[2]))      # 2倍の細かさの絵なら 2
	draw_texture_rect_region(_sheet(id), Rect2(-d[3], -d[4], d[0], d[1]), Rect2(i % 8 * d[0] * hd, floori(i / 8.0) * d[1] * hd, d[0] * hd, d[1] * hd), Color(tint.r * a, tint.g * a, tint.b * a, a))


func _draw() -> void:
	if not SHEETS.has(kind):
		return                    # "hit_box" など、当たりだけの物
	var d: Array = SHEETS[kind]
	var k := clampf(_t / life, 0.0, 0.999)
	var i := int(k * d[2]) if d[5] == 0 else int(_t * maxi(1, d[5])) % int(d[2])
	match kind:
		"circle":                 # 白黒の絵に、魔法ごとの色を付ける
			_frame(kind, i, COLORS[spell][1])
			_frame(kind, i, COLORS[spell][0], 0.7)
		"thunder":                # 前半7コマと後半7コマで、形のちがう雷
			_frame(kind, int(k * 7) + 7 * (absi(seed) % 2))
			var from := Vector2.ZERO
			for n in links.size():
				var to: Vector2 = links[n] / size
				var a: float = [1.0, 0.9, 0.35, 1.0, 0.6, 0.3, 0.1][int(k * 7)]
				draw_set_transform(from, (to - from).angle(), Vector2(from.distance_to(to) / 88.0, 1.0))
				draw_texture_rect_region(_sheet("thunder_link"), Rect2(-4, -20, 96, 40), Rect2((int(_t * 20) + n * 3) % 8 * 96, 0, 96, 40), Color(a, a, a, a))
				from = to
			draw_set_transform(Vector2.ZERO)
		"ice_block":
			_frame(kind, absi(seed) % 2)
		"barrier":
			if life - _t < 3.0 and fmod(_t, 0.3) < 0.12:
				return            # 切れる前は ちらつく
			_frame(kind, i, Color.WHITE, minf(1.0, _t * 5.0))
			for n in layers - 1:       # 重なった玉：少し大きく、うすく
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (1.14 + n * 0.14))
				_frame(kind, (i + 5 * (n + 1)) % int(d[2]), Color.WHITE, 0.6 * minf(1.0, _t * 5.0))
			draw_set_transform(Vector2.ZERO)
		"light_mark":
			draw_set_transform(Vector2(0, roundf(sin(_t * 4.0))))
			_frame(kind, i)
		"fire_ground", "heal":    # じわっと出て、じわっと消える
			_frame(kind, i, Color.WHITE, clampf(minf(_t * 5.0, (life - _t) * 2.5), 0.0, 1.0))
		_:
			_frame(kind, i)
