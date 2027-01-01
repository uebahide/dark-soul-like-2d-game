class_name SpiderNest
extends Node2D
## 墓蜘蛛の待ち場所（くもが自分で出す。ステージには、木のそばか 天井の下に くもだけ置けばよい）
## くも専用の木は生やさない（ユーザーの決まり 2027-01-01）。もう森にある物だけを使う：
## ・web＝乗れる枝の木（BoughTree）の、幹と枝のすき間に張った巣
## ・trunk＝地面の絵に描きこまれた太い木の幹（場所は resources/trees.json。tools/art/monsters3d/trees.py が書く）
## ・roof＝天井（橋の下・洞くつ）の巣から 糸でぶら下がる
## ・thread＝近くに木も天井もない外：上の方の枝から 長い糸でぶら下がる　・floor＝どれも無理：地面にいる
## くもがいなくなっても、やぶれた巣は残る。巣の絵は tools/art/monsters3d/spider_nest.py

const WEB := "res://assets/props/spider_web.tres"
const WEB_TORN := "res://assets/props/spider_web_torn.tres"
const ROOF := "res://assets/props/spider_web_roof.tres"
const TREES := "res://resources/trees.json"
const WEB_ORIGIN := Vector2(5, 6)       # 巣の絵の中で、幹のまん中の線と 枝の上の面が交わる所
const WEB_AT := Vector2(56, 44)         # そこから見た、巣のまん中
const BODY := 25.0                      # はりついた くもの、足もとの点から体のまん中まで
const LOW := 84.0                       # 天井がこれより低いと、ぶら下がらない
const HIGH := 210.0                     # 天井がこれより高ければ、外とみなす
const TALL := 116.0                     # 幹では、地面からこの高さまで（これより上は画面からはみ出す）
const REACH := 90.0                     # 置いた場所から、どれだけ横の木まで使うか
## 乗れる枝の木の、巣を張れる枝（地面からの高さが 120 以上）：絵の番号 → [[幹の右なら1・左なら−1, 高さ], …]。build_project.gd の BOUGH_TREES と同じ形
const BOUGHS := {2: [[1, 128]], 3: [[-1, 128], [1, 160]], 4: [[-1, 128], [1, 144]], 5: [[-1, 144]]}

static var _trees := {}

var spider: GraveSpider
var kind := ""
var spot := Vector2.ZERO                # くもの体のまん中が来る所
var _web: Sprite2D
var _base := Vector2.ZERO
var _t := 0.0
var _shake := 0.0
var _torn := false


func _ready() -> void:
	z_index = -1
	add_to_group("spider_nests")


func _physics_process(delta: float) -> void:
	if kind == "":
		_choose()
		return
	if _web == null:
		return
	_t += delta
	_shake = maxf(_shake - delta * 2.0, 0.0)
	_web.position = _base + Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 1.4 * _shake
	_web.skew = sin(_t * 1.1) * (0.03 if _torn else 0.006)


func _ray(from: Vector2, to: Vector2, mask := 1) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


## 上にある本当の天井（カラスの止まり木のような、下からぬけられる足場は数えない）
func _roof(at: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(at + Vector2(0, -20), at + Vector2(0, -HIGH), 1)
	for i in 6:
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not hit.collider is StaticBody2D:
			return hit
		var body: StaticBody2D = hit.collider
		if not body.is_shape_owner_one_way_collision_enabled(body.shape_find_owner(hit.shape)):
			return hit
		q.exclude = q.exclude + [hit.rid]
	return {}


func _choose() -> void:
	var alive := is_instance_valid(spider) and spider.is_inside_tree() and spider.state != Enemy.State.DEAD
	var want: String = spider.perch if is_instance_valid(spider) else ""
	# 本当の地面（層1）。枝や板の上に置かれていても、その下の地面から数える
	var ground := _ray(global_position + Vector2(0, -20), global_position + Vector2(0, HIGH + 40.0))
	if want == "floor" or ground.is_empty():
		kind = "floor"
		return
	var at: Vector2 = ground.position
	var roof := _roof(at)
	if roof.is_empty():
		var tree := _find_tree(at, want)
		if not tree.is_empty():
			kind = tree.kind
			spot = tree.spot
			if kind == "web":
				_base = (tree.corner as Vector2) - global_position
				_web = _sprite(WEB, -WEB_ORIGIN)
				_web.scale.x *= tree.side
				_web.position = _base
			_settle(alive, spot + Vector2(0, BODY))
			return
		roof = _ray(at + Vector2(0, -20), at + Vector2(0, -HIGH), 9)      # 木の橋の床など
	if roof.is_empty():
		kind = "thread"
		_settle(alive, at + Vector2(0, -HIGH - 60.0))
		return
	if at.y - roof.position.y < LOW:
		kind = "floor"
		return
	kind = "roof"
	_web = _sprite(ROOF, Vector2(-50, 0))
	_base = roof.position - global_position
	_web.position = _base
	_settle(alive, roof.position)


func _settle(alive: bool, at: Vector2) -> void:
	if alive:
		spider.settle(self, at)
	else:
		tear()


## 近くの木を探す：{kind, spot, corner, side}。なければ空
func _find_tree(at: Vector2, want: String) -> Dictionary:
	var best := {}
	var near := REACH
	var taken: Array = get_tree().get_nodes_in_group("spider_nests").filter(func(o: SpiderNest) -> bool: return o != self and o.kind in ["web", "trunk"]).map(func(o: SpiderNest) -> Vector2: return o.spot)
	for c: Dictionary in _boughs() + _trunks():
		var d := absf(c.spot.x - at.x)
		if d >= near or (want in ["web", "trunk"] and c.kind != want) or taken.any(func(v: Vector2) -> bool: return v.distance_to(c.spot) < 30.0):
			continue
		# その真下に地面があって、遠すぎないか
		var g := _ray(c.spot, c.spot + Vector2(0, 240))
		if g.is_empty() or g.position.y - c.spot.y < 60.0 or absf(g.position.y - at.y) > 120.0:
			continue
		near = d
		best = c
		if c.kind == "trunk":      # 高い木では、幹を下へたどって 見える高さに
			var down := clampi(ceili((g.position.y - TALL - c.spot.y) / 8.0), 0, c.xs.size())
			if down > 0:
				best.spot = Vector2(c.xs[down - 1], c.spot.y + down * 8.0)
	return best


func _boughs() -> Array:
	var out := []
	var props := _level().get_node_or_null("Props")
	if props == null:
		return out
	for n in props.get_children():
		if not (n is Sprite2D and n.name.begins_with("BoughTree") and n.texture != null):
			continue
		var k := int(n.texture.resource_path.get_file().get_basename().trim_prefix("bough_tree"))
		var foot: Vector2 = n.global_position + Vector2(0, n.texture.get_height() / 2.0 - 4.0)
		for b in BOUGHS.get(k, []):
			var corner := foot - Vector2(0, b[1])
			out.append({"kind": "web", "side": float(b[0]), "corner": corner, "spot": corner + WEB_AT * Vector2(b[0], 1)})
	return out


func _trunks() -> Array:
	if _trees.is_empty() and FileAccess.file_exists(TREES):
		_trees = JSON.parse_string(FileAccess.get_file_as_string(TREES))
	return (_trees.get(_level().scene_file_path.get_file().get_basename(), []) as Array).map(func(t: Array) -> Dictionary: return {"kind": "trunk", "spot": Vector2(t[0], t[1]), "xs": t.slice(2)})


func _level() -> Node:
	return get_tree().current_scene


func _sprite(path: String, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.offset = offset
	add_child(s)
	return s


## くもが動いた：巣がふるえる
func shake(power := 1.0) -> void:
	_shake = power


## くもが落ちた：巣がやぶれる
func tear() -> void:
	if _torn:
		return
	_torn = true
	_shake = 1.0
	if kind == "web":
		_web.texture = load(WEB_TORN)
