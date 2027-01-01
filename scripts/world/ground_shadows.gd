class_name GroundShadows
extends Node2D
## 足もとの影。主人公と敵の足の下の地面に、やわらかい影を落とす（地面を ふみしめて見えるように）。
## ステージに1つ（level.gd が作る）。地面と飾りの後・敵と主人公の前に入り、毎コマ 全員ぶんを描く。
##
## ・影は「体の下の地面」に出る。ジャンプすると 地面に残って、高いほど 小さく うすくなる
## ・坂では 坂の向きに かたむく。足場のはしでは、足場のある所だけに出る
## ・森の光は 奥の右から来るので、影は 足もとから 手前の左へ 少しのびる（tools/art3d/b3.py の setup の d）
##
## 数字を変えたいとき：DARK＝こさ、CORE_H＝足のすぐ下の こい影の高さ、CAST＝手前へ のびる影

const MASK := 9                 ## 地面（層1）と 下から ぬけられる床（層4）
const MAX_DROP := 96.0          ## これより高く はなれると、影は出ない
const DARK := 0.8              ## 影の こさ（0〜1）
const CORE_H := 4.2             ## 足のすぐ下の こい影の高さ（ゲームのドット）
const CAST := Vector2(-3.5, 2.4)   ## 手前へ のびる うすい影の ずれ（光が 奥の右から来る）
const CAST_H := 8.5
const COLOR := Color(0.035, 0.02, 0.05)
const SAMPLES := 5
const NEAR := 420.0             ## カメラから これより遠い相手は 描かない

static var enabled := true      ## テストで 影なしの写真と くらべるため

var _tex: GradientTexture2D


## ステージ（level）に 影の層を入れる。Enemies の前（地面・飾りの後）に置く
static func add_to(level: Node) -> GroundShadows:
	var s := GroundShadows.new()
	s.name = "GroundShadows"
	level.add_child(s)
	var before: Node = level.get_node_or_null("Enemies")
	if before == null:
		before = level.get_node_or_null("Player")
	if before != null:
		level.move_child(s, before.get_index())
	return s


func _ready() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.8, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
	_tex = GradientTexture2D.new()
	_tex.gradient = g
	_tex.fill = GradientTexture2D.FILL_RADIAL
	_tex.fill_from = Vector2(0.5, 0.5)
	_tex.fill_to = Vector2(1.0, 0.5)
	_tex.width = 64
	_tex.height = 64
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x if cam != null else 0.0
	var space := get_world_2d().direct_space_state
	for b in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemies"):
		var body := b as CharacterBody2D
		if body == null or not body.is_visible_in_tree() or body.modulate.a < 0.05:
			continue
		if cam != null and absf(body.global_position.x - cx) > NEAR:
			continue
		if body.get("ghost") == true:
			continue                     # 亡霊は 影を落とさない
		var vis := body.get_node_or_null("Visuals") as CanvasItem
		if vis != null and (not vis.visible or vis.modulate.a < 0.05):
			continue                     # かくれている敵（地面にもぐる・消える）は 影も出さない
		_shadow_of(body, space)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 体の当たりの形（四角）から、足の下の線と はばを出す
static func foot_box(body: CharacterBody2D) -> Rect2:
	var cs: CollisionShape2D = null
	for c in body.get_children():
		if c is CollisionShape2D:
			cs = c                      # 体の当たり（体の すぐ下の子。攻撃の当たりは もっと下の階にある）
			break
	if cs == null or cs.shape == null:
		return Rect2(body.global_position - Vector2(6, 0), Vector2(12, 0))
	var r := cs.shape.get_rect()
	var sc := cs.global_scale.abs()
	return Rect2(cs.global_position.x + r.position.x * sc.x, cs.global_position.y + r.end.y * sc.y, r.size.x * sc.x, 0.0)


func _shadow_of(body: CharacterBody2D, space: PhysicsDirectSpaceState2D) -> void:
	var box := foot_box(body)
	var foot_y := box.position.y
	var wide := clampf(box.size.x * 1.2 + 7.0, 14.0, 120.0)      # 足は 当たりの四角より少し広く ひらいている
	var mid := box.position.x + box.size.x * 0.5
	# 体の下を 5か所 調べて、いちばん高い地面と、その地面が続く はばを出す
	var xs: Array[float] = []
	var ys: Array[float] = []
	var normal := Vector2.UP
	var top := INF
	for i in SAMPLES:
		var x := mid + wide * (float(i) / (SAMPLES - 1) - 0.5)
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, foot_y - 7.0), Vector2(x, foot_y + MAX_DROP), MASK)
		q.hit_from_inside = true
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector2).is_zero_approx():
			continue                     # 地面が無い／かべの中
		xs.append(x)
		ys.append(hit.position.y)
		if hit.position.y < top - 0.01 or (i == SAMPLES / 2 and absf(hit.position.y - top) < 4.0):
			normal = hit.normal
		top = minf(top, hit.position.y)
	if xs.is_empty():
		return
	var angle := clampf(normal.angle() + PI * 0.5, -0.8, 0.8)
	var slope := tan(angle)
	var left := INF
	var right := -INF
	for i in xs.size():
		# 坂なら 横にずれるぶん 高さが変わるので、それを引いてから くらべる
		if ys[i] - (xs[i] - mid) * slope <= top + 5.0 + absf(slope) * wide * 0.5:
			left = minf(left, xs[i])
			right = maxf(right, xs[i])
	var step := wide / (SAMPLES - 1)
	left = maxf(left - step * 0.5, mid - wide * 0.5)
	right = minf(right + step * 0.5, mid + wide * 0.5)
	var w := right - left
	if w < 3.0:
		return
	var x0 := (left + right) * 0.5
	# 影の まん中の地面の高さ
	var q2 := PhysicsRayQueryParameters2D.create(Vector2(x0, foot_y - 7.0), Vector2(x0, foot_y + MAX_DROP), MASK)
	var h2 := space.intersect_ray(q2)
	var y0: float = h2.position.y if not h2.is_empty() else top
	var drop := maxf(0.0, y0 - foot_y)
	if drop > MAX_DROP:
		return
	var near := 1.0 - drop / MAX_DROP
	var a := DARK * body.modulate.a * near * near
	var grow := 1.0 + (1.0 - near) * 0.35          # 高いほど 少し広がって うすくなる
	if body.get("flying") == true:
		a *= 0.75
	var at := to_local(Vector2(x0, y0))
	# 手前へ のびる うすい影
	_blob(at + CAST.rotated(angle) * near, angle, w * 1.25 * grow, CAST_H * grow, a * 0.5)
	# 足のすぐ下の こい影
	_blob(at + Vector2(0, 0.6).rotated(angle), angle, w * grow, CORE_H * grow, a)


func _blob(at: Vector2, angle: float, w: float, h: float, a: float) -> void:
	draw_set_transform(at, angle, Vector2(w / 64.0, h / 64.0))
	draw_texture(_tex, Vector2(-32, -32), Color(COLOR.r, COLOR.g, COLOR.b, a))
