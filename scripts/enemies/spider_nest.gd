class_name SpiderNest
extends Node2D
## 墓蜘蛛の待ち場所（くもが自分で出す。ステージには くもだけ置けばよい）
## ・web＝外：古い木と枝の間の巣の まん中で待つ　・trunk＝外：古い木の幹に はりついて待つ
## ・roof＝天井がある所：天井の巣から 糸でぶら下がる　・floor＝どれも無理な時：地面にいる
## くもを倒したあと（読み直して くもがいない時）も、木と やぶれた巣は残る。
## 絵は tools/art/monsters3d/spider_nest.py。下の数字は その絵の半分（ゲームのドット）

const TREE := "res://assets/props/spider_tree.tres"
const WEB := "res://assets/props/spider_web.tres"
const WEB_TORN := "res://assets/props/spider_web_torn.tres"
const ROOF := "res://assets/props/spider_web_roof.tres"
const SHEET := Vector2(240, 260)        # 木と巣の絵の大きさ。まん中の列が幹、下から14が地面
const WEB_AT := Vector2(56, -106)       # 幹の根もとから見た、巣のまん中
const TRUNK_AT := Vector2(1, -96)       # 幹に はりつく場所
const BACK := 8.0                       # 木は 道の奥がわに立つ（そのぶん上に写る）
const BODY := 25.0                      # はりついた くもの、足もとの点から体のまん中まで
const LOW := 84.0                       # 天井がこれより低いと、ぶら下がらない
const HIGH := 210.0                     # 天井がこれより高ければ、外とみなす

var spider: GraveSpider
var kind := ""
var ceiling := 0.0                      # roof のときの天井の高さ
var _web: Sprite2D
var _base := Vector2.ZERO
var _t := 0.0
var _shake := 0.0
var _torn := false


func _ready() -> void:
	z_index = -3
	add_to_group("spider_nests")


func _physics_process(delta: float) -> void:
	if kind == "":
		_choose()
		return
	_t += delta
	_shake = maxf(_shake - delta * 2.0, 0.0)
	if _web != null:
		_web.position = _base + Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 1.4 * _shake
		_web.skew = sin(_t * 1.1) * (0.03 if _torn else 0.006)


func _ray(from: Vector2, to: Vector2, mask := 1) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, mask))


func _choose() -> void:
	var alive := is_instance_valid(spider) and spider.is_inside_tree() and spider.state != Enemy.State.DEAD
	var want: String = spider.perch if is_instance_valid(spider) else ""
	var ground := _ray(global_position + Vector2(0, -20), global_position + Vector2(0, 60), 9)
	if not ground.is_empty():
		global_position.y = ground.position.y
	var at := global_position
	var roof := _ray(at + Vector2(0, -20), at + Vector2(0, -HIGH), 9)          # 9＝木の橋の下の面（すりぬける床）も 天井とみなす
	if want == "floor" or (not roof.is_empty() and at.y - roof.position.y < LOW):
		kind = "floor"
		return
	if not roof.is_empty():
		kind = "roof"
		ceiling = roof.position.y
		_web = _sprite(ROOF, Vector2(-50, 0))
		_base = Vector2(0, ceiling - at.y)
		if alive:
			spider.settle(self, Vector2(at.x, ceiling))
		else:
			_web.modulate.a = 0.6
		return
	# 外：巣と幹を かわるがわる。巣は 右と左も かわるがわる
	var n := 0
	for o in get_tree().get_nodes_in_group("spider_nests"):
		if o != self and (o as SpiderNest).kind in ["web", "trunk"]:
			n += 1
	kind = want if want in ["web", "trunk"] else ("web" if n % 2 == 0 else "trunk")
	var side := 1.0 if n % 4 < 2 else -1.0
	var root := at
	if kind == "web":
		# くもの真上が巣のまん中になるように、幹を横へずらす。そこに地面がなければ反対へ
		var ok := false
		for s: float in [side, -side]:
			var x := at.x - WEB_AT.x * s
			var g := _ray(Vector2(x, at.y - 50), Vector2(x, at.y + 50), 9)
			var wall := _ray(at + Vector2(0, -60), Vector2(x, at.y - 60))
			if not g.is_empty() and absf(g.position.y - at.y) < 22.0 and wall.is_empty():
				root = g.position
				side = s
				ok = true
				break
		if not ok:
			kind = "trunk"
	root.y -= BACK
	_base = root - at
	var tree := _sprite(TREE, Vector2(-SHEET.x / 2.0, 14.0 - SHEET.y))
	tree.position = _base
	tree.scale.x *= side
	if kind == "web":
		_web = _sprite(WEB, Vector2(-SHEET.x / 2.0, 14.0 - SHEET.y))
		_web.scale.x *= side
		_web.position = _base
	if alive:
		var spot := WEB_AT if kind == "web" else TRUNK_AT
		spider.settle(self, root + Vector2(spot.x * side, spot.y + BODY))
	else:
		tear()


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
