class_name SubFx
extends SpellFx
## サブ武器の絵。絵の素材は使わず、_draw で描いている（当たりの調べ方は spell_fx.gd と同じ）。【装備・錬成担当のファイル】
## サブ武器の動きと数字は subs.gd。ここで直すのは絵だけ。原点は「道具のまん中」か「地面」、右向きで描く。

const WOOD := Color8(122, 76, 42)
const WOOD_HI := Color8(186, 128, 74)
const IRON := Color8(104, 112, 134)
const IRON_HI := Color8(206, 216, 234)
const DARK := Color8(28, 26, 38)
const GOLD := Color8(236, 184, 72)
const FIRE := [Color8(210, 50, 16), Color8(255, 140, 30), Color8(255, 235, 130)]

var lv := 1
var to := Vector2.ZERO      ## くさり・むちの先（この場所から見た位置）
var fire := false           ## 火の矢か
var arrow := "arrow_iron"   ## 矢の種類（色を変える。items.gd の ARROWS の名前）
var ang := 0.0              ## 矢の向き（ラジアン。下が＋）
var power := 0.0            ## 弓の ためぐあい 0〜1
var points := PackedVector2Array()      ## 弓の道すじ（ステージの中の場所）
var hit := 0                ## 道すじの先：0＝空、1＝かべや地面、2＝敵や的
var show_len := 0.0         ## つがえた矢の、手より前に見えている長さ
var hit_k := 0.41           ## 道具を出す瞬間（life の何割のところか）


static func put(parent: Node, pos: Vector2, kind_: String, opts := {}) -> SubFx:
	var f := SubFx.new()
	f.kind = kind_
	f.magic = false
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 6
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	f.material = m
	f.visible = f.delay <= 0.0
	parent.add_child(f)
	f.position = pos.round()
	f.scale.x = f.dir
	return f


## 矢の絵（tools/art3d/arrows.py。弓を構える主人公の矢と同じ形・同じ光で写した物）。横＝角度、縦＝矢の種類、下の3段＝刺さった矢（矢じりなし）
const ARROW_SHEET := preload("res://assets/sprites/arrows.png")
const ARROW_KINDS := ["arrow_bone", "arrow_iron", "arrow_silk"]
const ARROW_TIP := 9.6       ## 矢の まん中から先まで（ドット）

## at＝矢の まん中。angle＝向き（ラジアン、下が＋）。cut＝先から この長さだけ描く（0 なら全部）
func _arrow(at: Vector2, angle: float, stuck := false, cut := 0.0) -> void:
	var rest := minf(0.0, angle + deg_to_rad(15.0))      # 絵は 15度より上向きが無いので、残りは 回して描く
	if rest < 0.0:
		angle -= rest
		draw_set_transform(at, rest)
		at = Vector2.ZERO
	var col := clampi(roundi((rad_to_deg(angle) + 15.0) / 5.0), 0, 21)
	var row := maxi(0, ARROW_KINDS.find(arrow)) + (3 if stuck else 0)
	var skip := clampf(16.0 + ARROW_TIP * cos(angle) - cut * cos(angle), 0.0, 31.0) if cut > 0.0 else 0.0
	draw_texture_rect_region(ARROW_SHEET, Rect2(at + Vector2(-16.0 + skip, -16), Vector2(32.0 - skip, 32)), Rect2(col * 64 + skip * 2.0, row * 64, 64.0 - skip * 2.0, 64), Color(1, 1, 1, _a))
	if rest < 0.0:
		draw_set_transform(Vector2.ZERO)


## 回した座標で多角形を描く
func _rot(pts: Array, at: Vector2, angle: float, c: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(at + p.rotated(angle))
	draw_colored_polygon(out, _c(c))


func _rline(a: Vector2, b: Vector2, at: Vector2, angle: float, c: Color, w := 1.0) -> void:
	draw_line(at + a.rotated(angle), at + b.rotated(angle), _c(c), w)


## 灰色のけむり
func _smoke(x: float, y: float, r: float, a := 0.5) -> void:
	_dot(x, y, r, Color8(120, 116, 128), a)
	_dot(x - r * 0.3, y - r * 0.3, r * 0.6, Color8(190, 186, 196), a)


func _knife_at(at: Vector2, angle: float) -> void:
	_rot([Vector2(-3, -2), Vector2(4, -2), Vector2(9, 0), Vector2(4, 2), Vector2(-3, 2)], at, angle, IRON)
	_rline(Vector2(-3, -1), Vector2(7, -1), at, angle, IRON_HI)
	_rline(Vector2(-8, 0), Vector2(-3, 0), at, angle, Color8(150, 50, 50), 2)
	_rline(Vector2(-3, -3), Vector2(-3, 3), at, angle, GOLD)


func _bomb_at(at: Vector2, r: float) -> void:
	_dot(at.x, at.y, r + 1, Color8(120, 124, 150))
	_dot(at.x, at.y, r, Color8(34, 34, 48))
	_dot(at.x - r * 0.35, at.y - r * 0.4, 1, Color8(190, 196, 220))
	_line(at.x + 2, at.y - r, at.x + 4, at.y - r - 4, WOOD_HI, 2)
	_star(at.x + 4, at.y - r - 5, 4 + 2 * sin(_t * 40), FIRE[2])


func _boomerang_at(at: Vector2, angle: float) -> void:
	_rot([Vector2(-9, 7), Vector2(-10, 3), Vector2(0, -8), Vector2(10, 3), Vector2(9, 7), Vector2(0, -2)], at, angle, WOOD)
	_rline(Vector2(-9, 4), Vector2(0, -6), at, angle, WOOD_HI, 2)
	_rline(Vector2(0, -6), Vector2(9, 4), at, angle, WOOD_HI, 2)
	_rline(Vector2(-7, 5), Vector2(-10, 5), at, angle, IRON_HI, 2)
	_rline(Vector2(7, 5), Vector2(10, 5), at, angle, IRON_HI, 2)


func _hammer_at(at: Vector2, angle: float) -> void:
	_rline(Vector2(0, 4), Vector2(0, -26), at, angle, WOOD, 3)
	_rline(Vector2(-1, 4), Vector2(-1, -26), at, angle, WOOD_HI)
	_rot([Vector2(-12, -36), Vector2(12, -36), Vector2(14, -33), Vector2(14, -25), Vector2(12, -22), Vector2(-12, -22), Vector2(-14, -25), Vector2(-14, -33)], at, angle, IRON)
	_rline(Vector2(-12, -34), Vector2(12, -34), at, angle, IRON_HI, 2)
	_rline(Vector2(-8, -36), Vector2(-8, -22), at, angle, GOLD, 2)
	_rline(Vector2(8, -36), Vector2(8, -22), at, angle, GOLD, 2)


## 扇のかたちの光（ふった跡）
func _fan(at: Vector2, r0: float, r1: float, from: float, till: float, c: Color, a := 1.0) -> void:
	if absf(till - from) < 0.05:
		return
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(at + Vector2.from_angle(lerpf(from, till, i / 12.0)) * r1)
	for i in 13:
		pts.append(at + Vector2.from_angle(lerpf(till, from, i / 12.0)) * lerpf(r1 - 1.0, r0, 1.0 - i / 12.0))
	draw_colored_polygon(pts, _c(c, a))


func _draw() -> void:
	var k := clampf(_t / life, 0.0, 1.0)
	var s := 1.0 - pow(1.0 - k, 3.0)
	_a = clampf((1.0 - k) * 3.0, 0.0, 1.0)
	match kind:
		# ================ 手に持った道具（主人公といっしょに動く。原点は手）
		"hold_bow":
			_a = clampf((1.0 - k) * 6.0, 0.0, 1.0)
			var pull := 9.0 * clampf(k / hit_k, 0.0, 1.0) if k < hit_k else sin((k - hit_k) * 60) * 2.0 * (1.0 - k)
			var bow := PackedVector2Array()
			for i in 11:
				var u := (i - 5) / 5.0
				bow.append(Vector2(6 - absf(u) * absf(u) * (8 + pull * 0.4), u * 17))
			draw_polyline(bow, _c(DARK), 5)
			draw_polyline(bow, _c(WOOD), 3)
			draw_polyline(bow, _c(WOOD_HI), 1)
			_dot(6, 0, 2, GOLD)
			draw_polyline(PackedVector2Array([bow[0], Vector2(-2 - pull, 0), bow[10]]), _c(Color8(235, 235, 245)))
			if k < hit_k:
				_line(-2 - pull, 0, 14 - pull, 0, WOOD_HI, 2)
				_dot(15 - pull, 0, 1, FIRE[1] if fire else IRON_HI)
		"hold_gun":
			_a = clampf((1.0 - k) * 6.0, 0.0, 1.0)
			var kick := -0.7 * clampf(1.0 - (k - hit_k) * 3.0, 0.0, 1.0) if k >= hit_k else 0.0
			var at := Vector2(-3 if k >= hit_k else 0, 0)
			_rot([Vector2(-7, -1), Vector2(-1, -2), Vector2(-3, 4), Vector2(-8, 8), Vector2(-11, 6)], at, kick, WOOD)
			_rot([Vector2(-6, -5), Vector2(19, -5), Vector2(19, 0), Vector2(-6, 1)], at, kick, DARK)
			_rline(Vector2(-5, -3), Vector2(18, -3), at, kick, IRON, 3)
			_rline(Vector2(-5, -4), Vector2(18, -4), at, kick, IRON_HI)
			_rline(Vector2(3, -6), Vector2(3, 1), at, kick, GOLD, 2)
			_rline(Vector2(17, -6), Vector2(17, 1), at, kick, GOLD, 2)
		"hold_hookshot":
			_a = clampf((1.0 - k) * 6.0, 0.0, 1.0)
			_rot([Vector2(-6, -5), Vector2(9, -5), Vector2(12, -2), Vector2(12, 3), Vector2(-6, 5)], Vector2.ZERO, to.angle(), DARK)
			_rot([Vector2(-5, -4), Vector2(8, -4), Vector2(11, -1), Vector2(11, 2), Vector2(-5, 4)], Vector2.ZERO, to.angle(), Color8(60, 110, 130))
			_rline(Vector2(-5, -3), Vector2(8, -3), Vector2.ZERO, to.angle(), Color8(150, 215, 225))
			_dot(0, 0, 3, GOLD)
			_dot(0, 0, 1, DARK)
		"hold_knife":
			if k < hit_k:
				_knife_at(Vector2(-1, -3), -0.5)
			else:
				_fan(Vector2(-6, 0), 8, 20, -1.0, 0.7, IRON_HI, 0.5 * (1.0 - k))
		"hold_bomb":
			if k < hit_k:
				_bomb_at(Vector2(0, -6), 5)
		"hold_boomerang":
			if k < hit_k:
				_boomerang_at(Vector2(-1, -5), -k * 4)
		"hold_whip":
			_a = 1.0
			_line(-3, 3, 3, -1, WOOD, 3)
			_dot(3, -1, 1, GOLD)
		"hold_hammer":
			_a = clampf((1.0 - k) * 6.0, 0.0, 1.0)
			var g := -0.9 - 0.7 * sin(minf(k / 0.25, 1.0) * PI / 2) if k < 0.25 else lerpf(-1.6, 2.15, pow(clampf((k - 0.25) / (hit_k - 0.25), 0.0, 1.0), 2.0))
			if k > 0.3 and k < hit_k + 0.2:
				_fan(Vector2(2, 2), 20, 40, -PI / 2 + lerpf(-1.6, 1.0, clampf((k - 0.36) / 0.2, 0.0, 1.0)), -PI / 2 + g, Color8(220, 225, 245), 0.55)
			_hammer_at(Vector2(2, 2), g)
		"hold_mirror":
			_a = clampf((1.0 - k) * 8.0, 0.0, 1.0)
			var w := 6.0 + 1.0 * sin(_t * 6.0)
			for i in 3:
				var pts := PackedVector2Array()
				for j in 17:
					pts.append(Vector2(8, 0) + Vector2(cos(j * TAU / 16) * [w + 3, w + 1, w - 1][i], sin(j * TAU / 16) * [20, 18, 15][i]))
				draw_colored_polygon(pts.slice(0, 16), _c([DARK, GOLD, Color8(150, 215, 245)][i]))
			_line(6, -9, 11, 3, W, 2)
			_line(5, -3, 8, 6, Color8(215, 245, 255))
			_dot(8, -19, 2, Color8(230, 80, 90))
			_dot(8, 19, 2, Color8(230, 80, 90))
			for i in 3:
				var g := fposmod(_t * 1.6 + i / 3.0, 1.0)
				draw_arc(Vector2(6, 0), 18 + g * 20, -0.8, 0.8, 10, _c(Color8(190, 235, 255), 1.0 - g), 2)
		# ================ 弓
		"arrow":
			_a = 1.0
			var back := -Vector2.from_angle(ang)
			var far := (10.0 + 34.0 * power) * minf(1.0, _t * 10.0)
			var side := back.orthogonal()
			for i in 3:          # 風の すじ。ためた矢ほど長い
				var from := back * 10.0 + side * (i - 1) * 1.6
				var len: float = far * [0.7, 1.0, 0.55][i]
				for n in 4:
					draw_line(from + back * len * n / 4.0, from + back * len * (n + 1) / 4.0, _c(Color8(225, 232, 250), (0.42 + 0.3 * power) * (1.0 - n / 4.0)), 1.0 if i == 1 else 0.5)
			if arrow == "arrow_silk":          # なびく白い糸
				var old := back * 2.0
				for n in 6:
					var q := back * (2.0 + n * 3.2) + side * sin(_t * 26.0 - n * 1.1) * (0.4 + n * 0.5)
					draw_line(old, q, _c(Color8(240, 236, 255), 0.9 - n * 0.12), 0.5)
					old = q
			_arrow(Vector2.ZERO, ang)
			if fire:
				for i in 4:
					_dot(-back.x * ARROW_TIP + back.x * i * 5, -back.y * ARROW_TIP + back.y * i * 5 + sin(_t * 40 + i) * 1.5, 3.4 - i * 0.8, FIRE[mini(i, 1)], 0.75)
				_dot(-back.x * ARROW_TIP, -back.y * ARROW_TIP, 1.6, FIRE[2])
		"arrow_stuck":
			_a = clampf((life - _t) * 2.0, 0.0, 1.0)          # 消える前に うすくなる
			draw_set_transform(Vector2.ZERO, sin(_t * 60) * 0.10 * maxf(0.0, 1.0 - _t * 2.5))     # 刺さった直後は ふるえる。矢じりは 中にかくれる
			_arrow(Vector2.from_angle(ang) * -7.0, ang, true)
			draw_set_transform(Vector2.ZERO)
		"hold_arrow":          # 弓につがえた矢（原点は矢の先）
			_a = 1.0
			_arrow(Vector2.from_angle(ang) * -ARROW_TIP, ang, false, show_len)
			if power > 0.0:          # ため：まわりの光が 矢じりに集まる。いっぱいで かがやく
				var full := power >= 1.0
				var glow := Color8(255, 214, 130)
				for i in 6:
					var g := fposmod(_t * 1.5 + i / 6.0, 1.0)
					var u := Vector2.from_angle(i * 2.4 + 0.4) * lerpf(17.0, 2.0, g)
					draw_line(u, u * 1.22, _c(glow, g * (0.35 + 0.55 * power)), 1.0)
				_dot(0, 0, 2.0 + 2.6 * power + (sin(_t * 24.0) * 0.6 if full else 0.0), glow, 0.25 + 0.2 * power)
				draw_arc(Vector2.ZERO, 7.0, -PI * 0.5, -PI * 0.5 + TAU * power, 28, _c(Color8(255, 236, 180), 0.9), 1.0, true)
				if full:
					_star(0, 0, 7.0 + sin(_t * 18.0) * 2.0, Color8(255, 246, 214))
		"bow_path":            # ねらいの 点線。先へ流れて、遠いほど うすい
			_a = 1.0
			var all := 0.0
			for i in range(1, points.size()):
				all += points[i].distance_to(points[i - 1])
			var gap := 9.0
			var next := 22.0 + fposmod(_t * 26.0, gap)
			var done := 0.0
			var tone := Color8(255, 214, 120) if hit == 2 else Color8(240, 244, 255)
			for i in range(1, points.size()):
				var len := points[i].distance_to(points[i - 1])
				while next <= done + len and next < all - 3.0:
					var q := points[i - 1].lerp(points[i], (next - done) / maxf(0.01, len))
					var fade := clampf(1.0 - next / 620.0, 0.25, 1.0) * clampf((next - 20.0) / 12.0, 0.0, 1.0)
					draw_circle(q, 2.3, Color(0.05, 0.05, 0.1, 0.45 * fade), true, -1.0, true)
					draw_circle(q, 1.45, Color(tone, 0.95 * fade), true, -1.0, true)
					next += gap
				done += len
			if hit > 0 and not points.is_empty():      # 着く所の しるし
				var e := points[points.size() - 1]
				var r := (6.5 if hit == 2 else 4.5) + sin(_t * 8.0) * 0.7
				draw_arc(e, r, 0.0, TAU, 24, Color(0.05, 0.05, 0.1, 0.5), 2.4, true)
				draw_arc(e, r, 0.0, TAU, 24, Color(tone, 0.95), 1.2, true)
				draw_circle(e, 1.3, Color(tone, 0.95), true, -1.0, true)
		"bow_burst":           # いっぱいに ためて放した時の 風の輪
			for i in 2:
				draw_set_transform(Vector2.from_angle(ang) * s * (10 + 12 * i), ang, Vector2(0.38, 1.0))
				draw_arc(Vector2.ZERO, 6.0 + s * (16.0 - 5.0 * i), 0.0, TAU, 30, _c(Color8(255, 236, 190), (1.0 - k) * 0.9), 1.5, true)
			draw_set_transform(Vector2.ZERO)
		"arrow_hit":
			_star(0, 0, 12, Color8(255, 240, 200))
			for i in 5:
				var u := Vector2.from_angle(2.2 + i * 0.45) * (6 + 14 * s)
				_line(u.x * .6, u.y * .6, u.x, u.y, Color8(255, 220, 140))
		# ================ ブーメラン
		"boomerang":
			_a = 1.0
			var g := _t * 26.0
			for i in 3:
				draw_arc(Vector2.ZERO, 12, g - 0.9 - i * 2.1, g + 0.2 - i * 2.1, 8, _c(Color8(235, 240, 255), 0.5), 2)
			_boomerang_at(Vector2.ZERO, g)
		"boomerang_hit":
			for i in 3:
				var g := i * TAU / 3 + k * 5
				draw_arc(Vector2.ZERO, 6 + 9 * s, g, g + 1.4, 8, _c(Color8(255, 236, 190)), 2)
			_star(0, 0, 8, W)
		# ================ むち（原点は手。先が to まで のびて もどる）
		"whip":
			_a = 1.0
			var out := sin(minf(k * 1.9, 1.0) * PI / 2) if k < 0.6 else 1.0 - (k - 0.6) * 2.2
			var pts := PackedVector2Array()
			for i in 17:
				var u := i / 16.0
				pts.append(Vector2(to.x * u * out, sin(u * PI * 2.2 - k * 12.0) * 13.0 * u * (1.0 - minf(k * 1.9, 1.0)) - sin(u * PI) * 5.0))
			draw_polyline(pts, _c(DARK), 5)
			draw_polyline(pts, _c(WOOD), 3)
			draw_polyline(pts, _c(WOOD_HI), 1)
			_dot(pts[16].x, pts[16].y, 1, IRON_HI)
		"whip_hit":
			var c: Color = Color8(150, 190, 255) if lv >= 3 else Color8(255, 226, 150)
			_star(0, 0, 18 * _a, c)
			draw_arc(Vector2.ZERO, 5 + 17 * s, 0, TAU, 18, _c(c), 2)
			for i in 6:
				var u := Vector2.from_angle(i * TAU / 6 + 0.4) * (10 + 14 * s)
				_line(u.x * .6, u.y * .6, u.x, u.y, W)
		# ================ 銃
		"bullet":
			_a = 1.0
			_line(-46, 0, -6, 0, Color8(255, 190, 90, 90), 4)
			_line(-34, 0, 0, 0, Color8(255, 230, 150), 2)
			_dot(2, 0, 2, W)
		"muzzle":
			for i in 5:
				var u := Vector2.from_angle((i - 2) * 0.42)
				var r := [15, 22, 32, 22, 15][i] * (1.0 - k * 0.6) as float
				_poly([u.orthogonal() * 4, u * r, -u.orthogonal() * 4], FIRE[1])
				_poly([u.orthogonal() * 2, u * r * 0.65, -u.orthogonal() * 2], FIRE[2])
			_dot(2, 0, 5 * _a, W)
		"smoke":
			_a = (1.0 - k)
			for i in 5:
				_smoke(4 + i * 5 + s * 12, -i * 2 - k * 16 + sin(i * 2.0) * 3, 3 + 4 * s - i * 0.4)
		"shell":
			_a = 1.0
			_shard(0, 0, _t * 24, 6, 1.6, GOLD, Color8(255, 245, 190))
		"bullet_hit":
			_star(0, 0, 17 * _a, FIRE[2])
			for i in 9:
				var u := Vector2.from_angle(-1.3 + i * 0.32) * (8 + 26 * s)
				_line(u.x * .7, u.y * .7, u.x, u.y, FIRE[1 + i % 2], 2)
		# ================ フックショット（原点は手。to がフックの先）
		"chain":
			_a = 1.0
			var tip := to * minf(1.0, k * 3.5)
			var u := tip.normalized()
			for i in int(tip.length() / 5.0):
				var p := u * (i * 5.0 + 2)
				if i % 2:
					_line(p.x - u.x * 2, p.y - u.y * 2, p.x + u.x * 2, p.y + u.y * 2, IRON_HI, 1)
				else:
					_dot(p.x, p.y, 1, IRON)
			for q in [-0.7, 0.0, 0.7]:
				_rline(Vector2.ZERO, Vector2(8, 0), tip, u.angle() + q, DARK, 4)
				_rline(Vector2.ZERO, Vector2(8, 0), tip, u.angle() + q, IRON_HI, 2)
			_dot(tip.x, tip.y, 2, GOLD)
		"hook_hit":
			_star(0, 0, 13, Color8(190, 240, 250))
			for i in 6:
				var u := Vector2.from_angle(i * 1.05) * (5 + 13 * s)
				_dot(u.x, u.y, 1, GOLD)
		# ================ ばくだん
		"bomb":
			_a = 1.0
			_bomb_at(Vector2.ZERO, 5 if lv < 9 else 3)
			if fmod(_t * (2.0 + _t * 6.0), 1.0) > 0.6:
				_dot(0, 0, 5 if lv < 9 else 3, Color8(255, 70, 40), 0.6)
		"boom":
			var r := area.x
			var b := 1.0 - pow(1.0 - minf(k * 1.6, 1.0), 3.0)
			_a = clampf((1.0 - k) * 2.0, 0.0, 1.0)
			for i in 9:
				var u := Vector2.from_angle(i * TAU / 9 + 0.3) * r * 0.75 * b
				_smoke(u.x, u.y - k * 14, r * 0.3 * (0.6 + 0.6 * k), 0.75)
			if k < 0.7:
				var f := 1.0 - k / 0.7
				for i in 3:
					var pts := []
					for j in 18:
						var q := (1.0 if j % 2 else 0.72) + 0.12 * sin(j * 5.1)
						pts.append(Vector2.from_angle(j * TAU / 18 + i * 0.2) * r * b * q * [1.0, 0.75, 0.45][i] * (0.55 + 0.45 * f))
					_poly(pts, [FIRE[0], FIRE[1], FIRE[2]][i], f + 0.2)
				_dot(0, 0, r * 0.25 * f, W)
			draw_arc(Vector2.ZERO, r * (0.5 + 0.8 * s), 0, TAU, 28, _c(Color8(255, 235, 190), 1.0 - k), 2)
			for i in 10:
				var u := Vector2.from_angle(i * 0.63 + 0.2) * r * (0.5 + 0.9 * s)
				_dot(u.x, u.y + k * k * 24, i % 2, FIRE[1 + i % 2])
		# ================ 投げナイフ
		"knife":
			_a = 1.0
			_line(-26, 0, -8, 0, Color8(210, 225, 255, 120))
			_knife_at(Vector2.ZERO, 0.0)
			if lv >= 3:
				_dot(3, 2, 1, Color8(150, 220, 50))
				_dot(-10 - fmod(_t * 60, 8), 2, 1, Color8(150, 220, 50))
		"knives_stuck":      # 敵に刺さっているナイフ（seed 本）
			_a = 1.0
			for i in seed:
				_knife_at(Vector2([-7, 5, -3, 7, 0][i], [-4, -9, 5, 1, -14][i]), [0.3, 2.7, -0.2, 3.4, 1.2][i])
		"knives_out":        # 剣で斬って、いっぺんに抜けた
			_star(0, 0, 14 * _a, Color8(255, 120, 120))
			for i in seed:
				var g := -2.4 + i * 0.5
				_knife_at(Vector2.from_angle(g) * (6 + 24 * s), g + k * 9)
		"knife_hit":
			_star(0, 0, 8, IRON_HI)
			_line(-7 * s, -5 * s, 7 * s, 5 * s, Color8(230, 60, 60), 2)
		# ================ ハンマー（原点は地面）
		"smash":
			var r := area.x
			_star(0, -6, 22 * _a, Color8(255, 245, 215))
			_ring(0, 0, r * (0.5 + 0.8 * s), 0.25, Color8(255, 236, 190), 3)
			for i in 7:
				var x := (i - 3) * r * 0.32
				_line(x * .4, 1, x, 2 + (i % 2) * 3, DARK, 2)      # ひび
			for i in 10:
				var u := Vector2.from_angle(-PI + (i + 0.5) * PI / 10) * (10 + r * 0.9 * s)
				_shard(u.x, u.y + k * k * 30, i + k * 8, 5 + i % 3 * 2, 2.4, Color8(112, 100, 92), Color8(196, 180, 160))
			for i in 6:
				_smoke((i - 2.5) * r * 0.4 * (0.6 + s), -3 - k * 6, 4 + 3 * s, 0.5)
		"shock":
			var h := 16.0 * sin(k * PI * 0.8 + 0.4)
			_poly([Vector2(-14, 1), Vector2(-4, -h * .6), Vector2(4, -h), Vector2(9, -h * .8), Vector2(6, 1)], Color8(255, 226, 160), 0.8)
			_line(-6, -h * .6, 6, -h, W, 2)
			for i in 3:
				_smoke(-12 - i * 7, -3, 4 - i, 0.5)
		"rock":
			_a = clampf((1.0 - k) * 4.0, 0.0, 1.0)
			var h := (30.0 + seed * 5) * sin(minf(k * 4.0, 1.0) * PI / 2)
			_poly([Vector2(-10, 2), Vector2(-7, -h * .5), Vector2(1, -h), Vector2(6, -h * .55), Vector2(10, 2)], Color8(92, 82, 80))
			_poly([Vector2(-7, 2), Vector2(-5, -h * .5), Vector2(1, -h), Vector2(0, 2)], Color8(150, 136, 124))
			_line(-5, -h * .5, 1, -h, Color8(225, 210, 185))
			for i in 4:
				_dot(-12 + i * 8, -k * 18 - i % 2 * 4, 1, Color8(170, 155, 140))
		# ================ 鏡の盾
		"flash":
			_a = 1.0 - k
			_poly([Vector2(0, -6), Vector2(66, -30), Vector2(66, 26), Vector2(0, 6)], Color8(200, 238, 255), 0.45)
			_poly([Vector2(0, -3), Vector2(66, -12), Vector2(66, 10), Vector2(0, 3)], W, 0.6)
			_star(2, 0, 24, W)
		"beam":
			_a = 1.0
			_line(-18, 0, 10, 0, Color8(110, 200, 255), 5)
			_line(-14, 0, 12, 0, W, 2)
			_star(10, 0, 7, W)
		"mirror_hit":
			draw_arc(Vector2.ZERO, 5 + 18 * s, 0, TAU, 20, _c(Color8(190, 235, 255)), 2)
			_star(0, 0, 16 * _a, W)
			for i in 6:
				var u := Vector2.from_angle(i * 1.05 + 0.3) * (8 + 14 * s)
				_shard(u.x, u.y, u.angle(), 7, 1.6, Color8(120, 200, 245), W)
