class_name WeaponFx
extends Node2D
## 武器の光と、武器から飛ぶ物・地面から出る物。絵の素材は使わず、_draw で描いている。【装備・錬成担当のファイル】
## WeaponFx.make(親, 場所, 種類, 設定) で出す。damage が 0 なら見た目だけ。
## 絵を変えるときは _draw の中の、その種類の所を直す。原点は「敵のまん中」（地面の物は「地面」）、右向きで描く。

const W := Color.WHITE

var kind := ""
var life := 0.35          ## 出ている秒数
var delay := 0.0          ## 出るまでの秒数
var dir := 1              ## 向き（1＝右）
var damage := 0.0
var vel := Vector2.ZERO   ## 飛ぶ速さ
var fall := 0.0           ## 落ちる速さ（重さ）
var area := Vector2(8, 8) ## 当たる大きさ（中心からの幅と高さ）
var pierce := 99          ## 何体まで当たるか
var poise := 0.3          ## ひるませる強さ
var knock := 40.0
var seed := 0
var weapon_hit := false   ## 斬った瞬間の光かどうか

var _t := 0.0
var _hit: Array = []


static func make(parent: Node, pos: Vector2, kind_: String, opts := {}) -> WeaponFx:
	var f := WeaponFx.new()
	f.kind = kind_
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 6
	var m := CanvasItemMaterial.new()      # まわりの明かりで色が変わらないようにする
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
		queue_free()
		return
	if vel != Vector2.ZERO:
		vel.y += fall * delta
		var next := global_position + vel * delta
		var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6 if kind == "wave" else 0), next + Vector2(0, -6 if kind == "wave" else 0), 1)
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			queue_free()       # かべに当たった
			return
		global_position = next
	if damage > 0.0 and _t < life * 0.8:
		_check()
	queue_redraw()


func _check() -> void:
	var c := global_position - Vector2(0, area.y if kind in ["crack", "root", "wave"] else 0.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e is Enemy or e in _hit or e.state == Enemy.State.DEAD:
			continue
		var to: Vector2 = WeaponTraits.center(e) - c
		if absf(to.x) > area.x + 9.0 or absf(to.y) > area.y + 13.0:
			continue
		_hit.append(e)
		Elements.now = Elements.FX.get(kind, "")      # 属性（竜の炎＝火、波・あわ・水の槍＝水。scripts/core/elements.gd）
		var ok: bool = e.take_hit(damage, global_position.x - signf(vel.x if vel.x != 0.0 else float(dir)) * 8.0, poise, knock)
		Elements.now = ""
		if ok:
			if kind != "petals":
				Game.sfx("hit", -9.0)
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return


# ---------- 描く道具 ----------
var _a := 1.0       # いまの濃さ


func _c(c: Color, a := 1.0) -> Color:
	return Color(c.r, c.g, c.b, c.a * a * _a)


func _dot(x: float, y: float, r: float, c: Color, a := 1.0) -> void:
	if r < 2.0:
		draw_rect(Rect2(roundf(x - r), roundf(y - r), r * 2.0 + 1.0, r * 2.0 + 1.0), _c(c, a))
	else:
		draw_circle(Vector2(x, y), r, _c(c, a))


func _line(x1: float, y1: float, x2: float, y2: float, c: Color, w := 1.0) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), _c(c), w)


func _poly(p: Array, c: Color, a := 1.0) -> void:
	draw_colored_polygon(PackedVector2Array(p), _c(c, a))


func _star(x: float, y: float, r: float, c: Color) -> void:
	if r < 1.5:
		return
	for i in 2:
		var u := Vector2.from_angle(0.3 + i * PI / 2.0)
		var v := u.orthogonal() * r * 0.22
		var o := Vector2(x, y)
		_poly([o + u * r, o + v, o - u * r, o - v], c)
	_dot(x, y, 1, W)


func _shard(x: float, y: float, angle: float, length: float, width: float, c: Color, hi: Color) -> void:
	var u := Vector2.from_angle(angle)
	var v := u.orthogonal() * width
	var o := Vector2(x, y)
	_poly([o - u * length * 0.5, o + v, o + u * length * 0.5, o - v], c)
	draw_line(o - u * length * 0.3, o + u * length * 0.3, _c(hi))


func _flame(x: float, y: float, h: float) -> void:
	for i in 3:
		var z := h * (1.0 - 0.3 * i)
		if z < 3.0:
			return
		_poly([Vector2(x - z * .36, y), Vector2(x - z * .42, y - z * .35), Vector2(x - z * .1, y - z), Vector2(x + z * .08, y - z * .55), Vector2(x + z * .3, y - z * .8), Vector2(x + z * .42, y - z * .3), Vector2(x + z * .3, y)], [Color8(210, 50, 16), Color8(255, 140, 30), Color8(255, 235, 130)][i])


func _bubble(x: float, y: float, r: float) -> void:
	_dot(x, y, r, Color8(120, 210, 240), 0.35)
	draw_arc(Vector2(x, y), r, 0.0, TAU, 14, _c(Color8(200, 245, 255)))
	_dot(x - r * 0.4, y - r * 0.4, 0, W)


func _coin(x: float, y: float) -> void:
	_dot(x, y, 4, Color8(170, 110, 20))
	_dot(x, y, 3, Color8(250, 205, 80))
	_line(x, y - 1, x, y + 1, Color8(255, 250, 200))


# ---------- 種類ごとの絵 ----------
func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)      # 0 → 1
	var s := 1.0 - pow(1.0 - k, 3.0)          # はじめに ぱっと広がる
	_a = clampf((1.0 - k) * 2.2, 0.0, 1.0)    # おわりに うすくなる
	match kind:
		# ---- 斬った瞬間の光（武器の id）
		"bone_sword":
			_star(-6, 0, 10 * _a, Color8(250, 244, 220))
			for i in 5:
				var u := Vector2.from_angle(-2.2 + i * 0.9) * (6 + 13 * s)
				_shard(u.x, u.y + k * 6, i * 1.1 + k * 4, 7, 1.6, Color8(206, 198, 170), Color8(255, 250, 230))
		"fang_dagger":
			for i in 3:
				var x := -10.0 + i * 6
				var e := clampf(k * 5.0 - i * 0.6, 0.05, 1.0)
				_line(x, -13, x + 14 * e, -13 + 26 * e, Color8(230, 40, 50), 3)
				_line(x + 1, -11, x + 12 * e, -13 + 23 * e, Color8(255, 200, 190))
		"iron_sword":
			_star(-6, 0, 11 * _a, Color8(240, 240, 245))
			for i in 9:
				var u := Vector2.from_angle(-1.4 + i * 0.35)
				var r := 7 + 12 * s + i % 3 * 3
				_line(-6 + u.x * (r - 5), u.y * (r - 5), -6 + u.x * r, u.y * r, Color8(255, 210, 110))
		"steel_sword":
			var e := clampf(k * 5.0, 0.1, 1.0)
			_line(-20, -18, -20 + 40 * e, -18 + 36 * e, Color8(90, 150, 240), 5)
			_line(-20, -18, -20 + 40 * e, -18 + 36 * e, W, 2)
			_star(0, 0, 12 * _a, Color8(200, 225, 255))
		"silk_rapier":
			for r in [6.0, 11.0, 16.0]:
				var pts := PackedVector2Array()
				for i in 7:
					pts.append(Vector2.from_angle(i * PI / 3 + 0.2) * r * s)
				draw_polyline(pts, _c(Color8(250, 246, 255)))
			for i in 6:
				var u := Vector2.from_angle(i * PI / 3 + 0.2) * 18 * s
				_line(0, 0, u.x, u.y, Color8(225, 220, 245))
		"magic_sword":
			draw_arc(Vector2.ZERO, 4 + 11 * s, 0, TAU, 20, _c(Color8(190, 120, 255)), 2)
			draw_arc(Vector2.ZERO, 3 + 7 * s, 0, TAU, 16, _c(Color8(235, 205, 255)))
			for i in 6:
				var g := i * PI / 3 + k * 1.5
				var u := Vector2.from_angle(g) * (4 + 11 * s)
				_shard(u.x, u.y, g, 8, 2, Color8(150, 80, 240), Color8(245, 225, 255))
			for i in 3:
				_dot(-10 - 30 * k - i * 5, -4 - i * 3, 1, Color8(120, 170, 255))      # MP が手もとへ
		"spirit_blade":
			_star(0, 2, 8 * _a, Color8(200, 255, 240))
			for i in 3:
				var x := -6.0 - i * 9 - 24 * k      # 魂が手もとへ
				var y := -14.0 - sin(k * PI + i) * 8
				_dot(x, y, 5 - i, Color8(90, 220, 200), 0.7)
				_dot(x - 1, y, 1, Color8(230, 255, 250))
				_line(x + 3, y, x + 11, y + 1, Color8(90, 220, 200), 2)
		"knight_sword":
			_star(-4, 0, 15 * _a, Color8(255, 245, 215))
			draw_arc(Vector2.ZERO, 6 + 14 * s, 0, TAU, 20, _c(Color8(170, 190, 220)), 2)
		"ember_sword":
			for f in [[-6, 16, 20], [7, 17, 24], [0, -2, 14], [13, 9, 12]]:
				_flame(f[0], f[1] - k * 6, f[2] * (0.5 + 0.5 * s) * (1.0 - k * 0.4))
			for i in 8:
				_dot(sin(i * 2.4) * 16, -6 - i * 3 - k * 14, 0, Color8(255, 200, 80))
		"dragon_sword":
			for i in 3:
				var x := -12.0 + i * 8
				_poly([Vector2(x, -16), Vector2(x + 5, -14), Vector2(x + 12, 14 * s), Vector2(x + 5, 8 * s)], Color8(40, 200, 140))
				_line(x + 2, -13, x + 9, 10 * s, Color8(190, 255, 210))
			_star(0, 0, 10 * _a, Color8(170, 255, 200))
		"pirate_cutlass":
			_star(-4, 0, 9 * _a, Color8(255, 240, 160))
			for i in 5:
				var u := Vector2.from_angle(-2.4 + i * 0.6) * (8 + 14 * s)
				_coin(u.x, u.y + k * k * 22)
		"shell_dagger":
			for i in 3:
				var r := (6 + i * 5) * s
				if r > 1:
					draw_arc(Vector2(-4, 0), r, -1.2, 1.2, 12, _c(Color8(255, 215 - 20 * i, 235)), 2)
			for i in 5:
				var u := Vector2.from_angle(-0.9 + i * 0.45) * 18 * s
				_line(-6, 0, -6 + u.x, u.y, Color8(255, 245, 250))
		"coral_sword":
			for i in 7:
				var u := Vector2.from_angle(i * 2.3) * (5 + 13 * s)
				_bubble(u.x, u.y - k * 10, 3 + i % 3 * 2)
		"pearl_rapier":
			for i in 3:
				_line(-18 + 6 * absf(i - 1.0), -8 + i * 3, 30 * s, -8 + i * 3, [Color8(215, 205, 240), W, Color8(215, 205, 240)][i], 1)
			_star(20 * s, -5, 9 * _a, W)
			for i in 4:
				var u := Vector2.from_angle(-2.6 + i * 1.4) * (6 + 10 * s)
				_dot(u.x, u.y, 2, Color8(200, 190, 215))
				_dot(u.x, u.y, 0, W)
		"anchor_blade":
			_star(-2, 0, 17 * _a, Color8(170, 210, 255))
			for i in 9:
				var u := Vector2.from_angle(-PI + i * PI / 8) * (8 + 18 * s)
				_dot(u.x, u.y + k * 12, 1, Color8(200, 240, 255))
		"abyss_blade":
			var r := 15.0 * (1.0 - k * 0.7)
			_dot(0, 0, r, Color8(8, 8, 40), 0.6)
			for i in 3:
				var g := i * TAU / 3 - k * 7
				draw_arc(Vector2.ZERO, r + 3 + i * 2, g, g + 2.0, 12, _c(Color8(110, 220, 255)))
				draw_arc(Vector2.ZERO, r + 1, g + 0.5, g + 1.9, 10, _c(Color8(70, 80, 220)), 2)
		"sea_trident":
			for i in 3:
				_line(-16, -9 + i * 9, 18 * s, -9 + i * 9, Color8(40, 140, 220), 4)
				_line(-14, -9 + i * 9, 20 * s, -9 + i * 9, Color8(215, 250, 255))
		"venom_dagger":
			for i in 4:
				var u := Vector2.from_angle(i * 1.7) * (3 + 8 * s)
				_dot(u.x, u.y - 4 - k * 8, 4 + i % 3, Color8(80, 130, 20), 0.65)
				_dot(u.x - 1, u.y - 5 - k * 8, 2, Color8(160, 220, 50), 0.85)
			for i in 3:
				_dot(-8 + i * 8, 6 + k * 14 + i % 2 * 3, 1, Color8(170, 230, 60))
		"mist_dagger":
			for i in 4:
				var x := -10.0 + i * 7
				_line(x - 8 * s, 8 - i * 6, x + 10 * s, 3 - i * 6, Color8(215, 215, 250), 2)
			_star(0, 0, 8 * _a, Color8(240, 242, 255))
		"thorn_rapier":
			for q in [-1, 1]:
				var pts := PackedVector2Array()
				for i in 11:
					pts.append(Vector2(-20 + i * 4, q * sin(i * 0.75) * 9 * s))
				draw_polyline(pts, _c(Color8(60, 140, 70)), 2)
				for i in range(1, 10, 2):
					_line(pts[i].x, pts[i].y, pts[i].x + 1, pts[i].y - 5 * q, Color8(170, 230, 140), 2)
		"petal_rapier":
			_star(0, 0, 9 * _a, Color8(255, 205, 235))
			for i in 5:
				var u := Vector2.from_angle(i * TAU / 5 + k * 2) * (4 + 14 * s)
				_shard(u.x, u.y, i * 1.3 + k * 5, 8, 2.4, Color8(240, 110, 185), Color8(255, 220, 240))
		"amber_sword":
			_star(-2, 0, 11 * _a, Color8(255, 235, 140))
			for i in 6:
				var g := i * TAU / 6 + 0.3
				var u := Vector2.from_angle(g) * (5 + 12 * s)
				_shard(u.x, u.y, g, 8, 2.2, Color8(240, 160, 40), Color8(255, 240, 180))
		"beetle_greatsword":
			var open := 18.0 * (1.0 - clampf(k * 4.0, 0.0, 0.75))      # はさみが とじる
			for q in [-1, 1]:
				_poly([Vector2(-22, q * 4), Vector2(-8, q * (open + 6)), Vector2(8, q * (open + 5)), Vector2(18, q * 3), Vector2(7, q * (open - 1)), Vector2(-7, q * open)], Color8(40, 150, 95), 0.9)
				draw_polyline(PackedVector2Array([Vector2(-22, q * 4), Vector2(-8, q * (open + 6)), Vector2(8, q * (open + 5)), Vector2(18, q * 3)]), _c(Color8(190, 255, 205)))
			_star(12, 0, 8 * _a, Color8(210, 255, 220))
		"heartwood_sword":
			_star(-2, 0, 15 * _a, Color8(225, 255, 170))
			for i in 6:
				var u := Vector2.from_angle(i * 1.05) * (6 + 14 * s)
				_shard(u.x, u.y + k * 6, i + k * 4, 7, 2.4, Color8(100, 200, 90), Color8(210, 255, 170))
		# ---- 飛ぶ物・地面から出る物
		"bone":
			_shard(0, 0, _t * 18, 9, 2, Color8(206, 198, 170), Color8(255, 250, 230))
		"crack":
			var h := 14.0 * sin(minf(k * 2.5, 1.0) * PI * 0.5)
			for i in 3:
				var x := -7.0 + i * 7
				var hh := h * (0.7 + 0.3 * (i % 2)) + 1
				_poly([Vector2(x - 4, 1), Vector2(x, -hh), Vector2(x + 4, 1)], Color8(130, 115, 95))
				_line(x - 3, 0, x, -hh, Color8(220, 205, 175))
			_line(-12, 0, 12, 0, Color8(255, 245, 215))
		"dragon":
			_a = clampf((1.0 - k) * 4.0, 0.0, 1.0)
			var w := sin(_t * 40.0) * 1.5
			for i in 3:
				var r := [13.0, 10.0, 6.0][i] as float
				_poly([Vector2(r + 6, 0), Vector2(r * .3, -r), Vector2(-r * 2.6, -r * .3 + w), Vector2(-r * 1.2, 0), Vector2(-r * 2.6, r * .5 - w), Vector2(r * .3, r)], [Color8(10, 110, 80), Color8(40, 200, 140), Color8(190, 255, 210)][i])
			_poly([Vector2(3, -8), Vector2(-7, -17), Vector2(-4, -7)], Color8(120, 255, 200))
			_dot(8, -3, 1, Color8(255, 240, 120))
			_line(9, 4, 19, 4, Color8(10, 60, 50))
		"bubble":
			_a = clampf((1.0 - k) * 6.0, 0.0, 1.0)
			_bubble(0, sin(_t * 9.0 + seed) * 2.0, 5 + seed)
		"wave":
			var h := 30.0 * sin(k * PI * 0.9 + 0.25) + 2
			var pts := [Vector2(-28, 1), Vector2(-14, -h * .3), Vector2(-3, -h * .75), Vector2(4, -h), Vector2(14, -h * .93), Vector2(19, -h * .65), Vector2(11, -h * .72), Vector2(7, -h * .42), Vector2(14, 1)]
			_poly(pts, Color8(40, 110, 210), 0.88)
			draw_polyline(PackedVector2Array(pts.slice(0, 6)), _c(Color8(225, 245, 255)), 2)
			for i in 4:
				_dot(6 + i * 4, -h - 3 - (i * 7) % 5, 0, Color8(200, 240, 255))
		"spear":
			_a = clampf((1.0 - k) * 4.0, 0.0, 1.0)
			for i in 3:
				var y := -9.0 + i * 9
				var x := 8.0 if i == 1 else 0.0
				_poly([Vector2(x + 20, y), Vector2(x + 6, y - 4), Vector2(-24, y - 1), Vector2(-24, y + 1), Vector2(x + 6, y + 4)], Color8(40, 140, 220))
				_line(-22, y, x + 16, y, Color8(215, 250, 255))
		"mist":
			for m in [[-18, -6, 12], [-6, -4, 15], [9, -8, 12], [0, -20, 10], [-10, -26, 7], [14, -22, 7]]:
				draw_set_transform(Vector2(m[0] * (0.6 + 0.8 * s), m[1]), 0.0, Vector2(1, 0.5))
				draw_circle(Vector2.ZERO, m[2] * (0.6 + 0.5 * s), _c(Color8(215, 215, 250), 0.5))
			draw_set_transform(Vector2.ZERO)
		"petals":
			for i in 11:
				var g := i * TAU / 11 + k * 3.5
				_shard(cos(g) * (24 + i % 3 * 5) * (0.5 + 0.5 * s), sin(g) * (15 + i % 2 * 5) * (0.5 + 0.5 * s), g + 1.5, 7, 2.2, Color8(240, 110, 185) if i % 2 == 0 else Color8(255, 160, 210), Color8(255, 220, 240))
		"root":
			var h := (24.0 + seed * 6 % 14) * sin(minf(k * 3.0, 1.0) * PI * 0.5) + 2
			var b := [-3.0, 4.0, -4.0, 5.0][seed % 4] as float
			_poly([Vector2(-4, 1), Vector2(-3 + b, -h * .5), Vector2(b * .2, -h), Vector2(3 + b, -h * .5), Vector2(4, 1)], Color8(120, 72, 40))
			_line(-3, 0, -2 + b, -h * .5, Color8(220, 160, 100))
			_line(-2 + b, -h * .5, b * .2, -h, Color8(220, 160, 100))
			_dot(b, -h * .62, 2, Color8(110, 210, 90))
		# ---- 敵に残る効果
		"burst":
			_star(0, 0, 20 * _a, Color8(255, 90, 90))
			for i in 10:
				var g := i * TAU / 10
				var u := Vector2.from_angle(g) * (6 + 20 * s)
				_shard(u.x, u.y, g, 10, 2.2, Color8(50, 130, 60), Color8(180, 240, 160))
		"burning":
			_flame(-5 + seed % 5, 14, 13 * _a)
			_flame(6 - seed % 4, 15, 16 * _a)
			_dot(seed % 9 - 4, -8 - k * 12, 0, Color8(255, 220, 110))
		"poisoned":
			for i in 3:
				_dot(-6 + i * 6 + seed % 3, 2 - i % 2 * 6 - k * 14, 2, Color8(150, 215, 50), 0.8)
		"amber_block":
			_a = clampf((1.0 - k) * 8.0, 0.0, 1.0)
			var shape := [Vector2(-11, 17), Vector2(-15, 1), Vector2(-9, -17), Vector2(1, -23), Vector2(12, -16), Vector2(17, 3), Vector2(12, 17)]
			_poly(shape, Color8(240, 160, 40), 0.5)
			draw_polyline(PackedVector2Array(shape + [shape[0]]), _c(Color8(255, 225, 130)))
			_line(-7, -13, -10, 1, W, 2)
			_line(1, -23, 5, -6, Color8(255, 225, 130))
			_line(5, -6, 17, 3, Color8(255, 225, 130))
