class_name SpellFx
extends WeaponFx
## 魔法の光。絵の素材は使わず、_draw で描いている（描く道具は weapon_fx.gd と同じ）。【装備・錬成担当のファイル】
## 魔法の動きと威力は spells.gd。ここは、絵と「当たったか」を調べる所だけ。
## SpellFx.cast(親, 場所, 種類, 設定) で出す。原点は「弾のまん中」か「地面」、右向きで描く。

## 魔法ごとの色 [こい色, 明るい色, 白に近い色]
const COLORS := {
	"light_blade": [Color8(225, 165, 50), Color8(255, 225, 120), Color8(255, 252, 225)],
	"fire_ball": [Color8(200, 45, 15), Color8(255, 135, 30), Color8(255, 238, 140)],
	"ice_spear": [Color8(50, 110, 215), Color8(120, 210, 255), Color8(235, 252, 255)],
	"thunder": [Color8(105, 70, 230), Color8(190, 170, 255), Color8(255, 252, 215)],
	"heal": [Color8(45, 150, 75), Color8(125, 235, 135), Color8(240, 255, 215)],
	"barrier": [Color8(45, 95, 200), Color8(110, 185, 255), Color8(230, 245, 255)],
	"wind_blade": [Color8(40, 145, 125), Color8(130, 235, 195), Color8(235, 255, 245)],
}

var spell := "light_blade"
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


static func cast(parent: Node, pos: Vector2, kind_: String, opts := {}) -> SpellFx:
	var f := SpellFx.new()
	f.kind = kind_
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 6
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	f.material = m
	f.visible = f.delay <= 0.0
	parent.add_child(f)
	f.global_position = pos.round()
	f.scale.x = f.dir
	return f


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
		var ok: bool = body.take_hit(damage, global_position.x - float(dir) * 8.0, poise, knock)
		Game.magic_hit = false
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


## ぎざぎざの いなずま（枝つき）
func _bolt(a: Vector2, b: Vector2, w: float, branch := true) -> void:
	var c: Array = COLORS["thunder"]
	var n := maxi(3, int(a.distance_to(b) / 13.0))
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	var step := floorf(_t * 24.0)
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * sin(i * 12.9 + step * 4.1 + seed) * 7.0)
	pts.append(b)
	draw_polyline(pts, _c(c[0], 0.55), w + 5.0)
	draw_polyline(pts, _c(c[1]), w + 1.0)
	draw_polyline(pts, _c(c[2]), maxf(1.0, w - 1.0))
	if branch:
		for i in range(2, n - 1, 2):
			var q := 1.0 if i % 4 == 0 else -1.0
			var e := pts[i] + Vector2(q * 13, 8)
			draw_polyline(PackedVector2Array([pts[i], e, e + Vector2(q * 3, 10)]), _c(c[1]), 1.0)


func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var s := 1.0 - pow(1.0 - k, 3.0)
	_a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
	var c: Array = COLORS[spell]
	match kind:
		# ---- となえた瞬間の、足もとの魔法陣（全部の魔法で共通。色がちがう）
		"circle":
			var r := 5.0 + 22.0 * s
			_ring(0, 0, r, 0.28, c[0], 3.0)
			_ring(0, 0, r, 0.28, c[1])
			_ring(0, 0, r * 0.68, 0.28, c[2])
			for i in 6:
				var g := i * TAU / 6 + _t * 3.0
				var x := cos(g) * r * 0.85
				var y := sin(g) * r * 0.24
				_line(x, y, x, y - 5 - 9 * s, c[1])
				_dot(x, y - 9 - 16 * k - i % 3 * 4, 0, c[2])
		# ---- 光の刃：羽を散らして飛ぶ、大きな三日月
		"light_blade":
			for i in 3:
				var x := -i * 9.0
				_poly([Vector2(x - 3, -19 + i * 4), Vector2(x + 8, -9), Vector2(x + 11, 0), Vector2(x + 8, 9), Vector2(x - 3, 19 - i * 4), Vector2(x + 2, 8), Vector2(x + 4, 0), Vector2(x + 2, -8)], c[2 if i == 0 else 2 - i], [1.0, 0.65, 0.35][i])
			_line(9, -7, 12, 0, W, 2)
			_line(12, 0, 9, 7, W, 2)
			for i in 6:
				var x := -14.0 - i * 6
				_shard(x, sin(i * 2.1 + _t * 9) * 12, 0.5 + i, 5, 1.4, c[1], c[2])
		"light_mark":       # 敵の頭の上に うかぶ「光のしるし」
			_a = 1.0
			var y := sin(_t * 5.0) * 1.5
			_poly([Vector2(0, y - 7), Vector2(4, y), Vector2(0, y + 7), Vector2(-4, y)], c[1])
			_line(0, y - 5, 0, y + 5, W)
			_line(-6, y, 6, y, c[2])
		"light_blade_hit":
			_star(0, 0, 13, c[1])
			_line(0, -30 * s, 0, 24 * s, c[1], 4)
			_line(-15 * s, -9, 15 * s, -9, c[1], 4)
			_line(0, -28 * s, 0, 22 * s, W, 2)
			_line(-13 * s, -9, 13 * s, -9, W, 2)
			for i in 8:
				var u := Vector2.from_angle(i * TAU / 8 + 0.2) * (10 + 14 * s)
				_shard(u.x, u.y - 6, u.angle(), 6, 1.4, c[1], c[2])
		# ---- 火の玉：尾をひく いん石 → 火柱と、もえる地面
		"fire_ball":
			var w := sin(_t * 40.0) * 2.0
			for i in 3:
				var r: float = [9.5, 7.0, 4.0][i]
				_poly([Vector2(r, 0), Vector2(r * .5, -r * .9), Vector2(-r * .8, -r * .95), Vector2(-r * 2.6, -r * .8 + w), Vector2(-r * 1.8, -r * .2), Vector2(-r * 3.6, w), Vector2(-r * 1.8, r * .35), Vector2(-r * 2.4, r * .85 - w), Vector2(-r * .7, r * .95), Vector2(r * .5, r * .9)], c[i])
			_dot(2, -1, 2, W)
			for i in 6:
				_dot(-22 - i * 6, sin(i * 2.7 + _t * 20) * 8, i % 2, c[1 + i % 2])
		"fire_ball_hit":
			_ring(0, 0, 10 + 24 * s, 0.25, c[1], 2)
			for i in 3:
				var h := [64.0, 50.0, 32.0][i] * minf(1.0, s * 1.3) as float
				var w := [15.0, 10.0, 5.0][i] as float
				_poly([Vector2(-w * 1.3, 1), Vector2(-w, -h * .4), Vector2(-w * 1.15, -h * .65), Vector2(-w * .3, -h * .8), Vector2(0, -h), Vector2(w * .4, -h * .72), Vector2(w * 1.1, -h * .8), Vector2(w * .9, -h * .35), Vector2(w * 1.3, 1)], c[i])
			for f in [[-28, 14], [-19, 20], [20, 21], [30, 13], [38, 9]]:
				_flame(f[0] * s, 1, f[1] * (0.85 + 0.15 * sin(_t * 30 + f[0])))
			for i in 9:
				_dot(sin(i * 2.4) * 26, -22 - i * 6 - k * 14, i % 2, c[1 + i % 2])
		"fire_ground":
			for i in 5:
				_flame(-26 + i * 13, 1, (9 + (i * 5) % 7) * (0.8 + 0.25 * sin(_t * 22 + i * 2)))
		# ---- 氷のやり：3本 → 氷の柱に とじこめる
		"ice_spear":
			for i in 1:
				var x := 0.0
				var y := 0.0
				_poly([Vector2(x - 18, y - 1), Vector2(x - 6, y - 4), Vector2(x + 7, y - 3), Vector2(x + 18, y), Vector2(x + 7, y + 3), Vector2(x - 6, y + 4), Vector2(x - 18, y + 1)], c[1])
				_poly([Vector2(x - 16, y), Vector2(x - 6, y), Vector2(x + 18, y), Vector2(x + 7, y + 3), Vector2(x - 6, y + 4)], c[0])
				_line(x - 12, y - 1, x + 14, y - 1, c[2])
				_line(x - 30, y, x - 20, y, c[1])
			for i in 3:
				_dot(-24 - i * 6, sin(i * 3.3 + seed) * 4, 0, c[2])
		"ice_spear_hit":
			for i in 5:
				var x := [-15.0, 15.0, -8.0, 9.0, 0.0][i] as float
				var h := [19.0, 23.0, 35.0, 31.0, 44.0][i] * minf(1.0, s * 1.5) as float
				var l := x * 0.45
				_poly([Vector2(x - 6, 1), Vector2(x + l - 5, -h * .75), Vector2(x + l + 1, -h), Vector2(x + l + 5, -h * .7), Vector2(x + 6, 1)], c[1], 0.62)
				_poly([Vector2(x + 1, 1), Vector2(x + l + 1, -h), Vector2(x + l + 5, -h * .7), Vector2(x + 6, 1)], c[0], 0.6)
				_line(x - 3, -2, x + l - 2, -h * .75, c[2])
			for i in 8:
				var u := Vector2.from_angle(-PI + i * PI / 7) * (22 + 12 * s)
				_shard(u.x, u.y - 14, u.angle(), 6, 1.5, c[1], c[2])
		"ice_block":
			_a = clampf((1.0 - k) * 8.0, 0.0, 1.0)
			var shape := [Vector2(-12, 17), Vector2(-16, 0), Vector2(-9, -19), Vector2(-3, -14), Vector2(3, -25), Vector2(13, -14), Vector2(17, 4), Vector2(12, 17)]
			_poly(shape, c[1], 0.5)
			draw_polyline(PackedVector2Array(shape + [shape[0]]), _c(c[2]))
			_line(-8, -12, -11, 3, W, 2)
			_line(3, -25, 6, -4, c[2])
			_line(6, -4, 17, 4, c[2])
		# ---- いなずま：空からの太い雷 → 近くの敵へ とびうつる
		"thunder":
			_bolt(Vector2(-6, -150), Vector2(0, 14), 4.0)
			_star(0, 8, 20, c[1])
			_ring(0, 15, 12 + 16 * s, 0.25, c[1], 2)
			var from := Vector2.ZERO
			for to: Vector2 in links:
				_bolt(from, to, 2.0, false)
				_star(to.x, to.y, 10, c[2])
				from = to
			for i in 7:
				var u := Vector2.from_angle(-PI + i * PI / 6) * (14 + 16 * s)
				_line(u.x * .7, 12 + u.y * .7, u.x, 12 + u.y, c[2])
		# ---- いやしの光：足もとの輪から、葉と光が のぼる
		"heal":
			_poly([Vector2(-26, 0), Vector2(-21, -62), Vector2(21, -62), Vector2(26, 0)], c[1], 0.16)
			_poly([Vector2(-14, 0), Vector2(-10, -74), Vector2(10, -74), Vector2(14, 0)], c[2], 0.16)
			_ring(0, 0, 27, 0.26, c[0], 3)
			_ring(0, 0, 27, 0.26, c[1])
			_ring(0, 0, 18, 0.26, c[2])
			for i in 9:
				var y := fposmod(i * 17.0 + _t * 30.0, 68.0)
				var x := sin(i * 2.4 + _t * 2) * 20
				if i % 3 == 0:
					_line(x - 2, -y, x + 2, -y, c[2])
					_line(x, -y - 2, x, -y + 2, c[2])
				else:
					_shard(x, -y, i + _t * 3, 7, 1.8, c[1], c[2])
		# ---- バリア：六角の水晶のから → われて かけらが飛ぶ
		"barrier":
			if life - _t < 3.0 and fmod(_t, 0.3) < 0.12:
				return                     # 切れる前は ちらつく
			_a = 1.0
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(Vector2.from_angle(i * PI / 3 + PI / 6) * Vector2(25, 31))
			draw_colored_polygon(pts.slice(0, 6), _c(c[1], 0.17))
			for i in 6:
				_line(pts[i].x, pts[i].y, pts[i].x * .5, pts[i].y * .5, c[0])
				_line(pts[i].x * .5, pts[i].y * .5, pts[i + 1].x * .5, pts[i + 1].y * .5, c[0])
			draw_polyline(pts, _c(c[0]), 4)
			draw_polyline(pts, _c(c[2]), 1)
			_poly([Vector2(-18, -12), Vector2(-3, -25), Vector2(3, -23), Vector2(-17, -6)], W, 0.4)
			for i in 6:
				_dot(pts[i].x, pts[i].y, 1, W)
		"barrier_hit":
			draw_arc(Vector2.ZERO, 14 + 30 * s, 0, TAU, 28, _c(c[1]), 2)
			for i in 14:
				var g := i * TAU / 14
				var u := Vector2.from_angle(g) * (12 + (24 + i % 3 * 8) * s)
				_shard(u.x, u.y, g, 13 - i % 3 * 3, 3, c[1] if i % 2 else c[0], c[2])
			_star(18, 0, 12, c[2])
		# ---- 風の刃：進む たつまき。敵を まきあげる
		"wind_blade":
			for i in 9:
				var y := -i * 6.0
				var r := 6.0 + i * 2.1
				var x := sin(_t * 9.0 + i * 0.7) * 3.0
				var g := _t * 14.0 + i * 1.3
				for q in 2:
					var pts := PackedVector2Array()
					for j in 9:
						var h := g + q * PI + j * 0.28
						pts.append(Vector2(x + cos(h) * r, y + sin(h) * r * 0.3))
					draw_polyline(pts, _c(c[0]), 4)
					draw_polyline(pts, _c(c[2] if i % 2 else c[1]), 2)
			for i in 6:
				var g := _t * 8.0 + i * 1.9
				_shard(cos(g) * (10 + i * 3), -i * 9.0, g, 6, 1.5, c[1], c[2])
			for i in 3:
				_line(-34 - i * 5, -8 - i * 15, -20 - i * 2, -8 - i * 15, c[1])
