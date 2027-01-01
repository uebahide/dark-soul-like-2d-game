class_name Camp
extends Node2D
## かがり火のそばの野営：旅の鍛冶屋（錬成）と魔導士（魔法を育てる）。火がともると現れる。
## かがり火（scenes/props/bonfire.tscn）の子。別の部屋（錬成所）へは行かず、話しかけると その場で画面が開く。
##
## 絵：道具は tools/art3d/camp3.py（assets/props/camp_◯◯）、人は tools/art3d/npc.py（assets/sprites/camp_smith・camp_mage）
## 置く場所を変えたいとき：下の SMITH_X などの数字（かがり火から右へ何ドットか。マイナスは左）

const SMITH_X := 37.0           ## 鍛冶屋（左を向いて、火にあたっている）
const SEAT_X := 45.0            ## 鍛冶屋が すわる丸太
const ANVIL_X := 67.0           ## 切り株の金床
const PACK_X := 90.0            ## 荷物
const TENT_X := 112.0           ## 三角の雨よけ
const MAGE_X := 108.0           ## 魔導士（雨よけの前に立って、火を見ている）
const SMITH_FRAME := Vector2i(88, 74)      ## 鍛冶屋の絵の1コマ（npc.py pack の出す camp_smith.json と同じ）
const SMITH_FOOT := 65.5                   ## コマの中の、地面の高さ
const FADE := 1.2               ## 火をともしてから 現れるまでの秒

static var _smith_frames: SpriteFrames
static var _blob: GradientTexture2D

var _bonfire: Node
var _shown := false
var _areas: Array[Area2D] = []


func _ready() -> void:
	_bonfire = get_parent()
	_deco("Tent", "camp_tent", TENT_X, 3)
	_deco("Pack", "camp_pack", PACK_X, 2)
	_deco("Seat", "camp_seat", SEAT_X, 2)
	_add_smith()
	_deco("Anvil", "camp_anvil", ANVIL_X, 2)
	_add_mage()
	_shown = _lit()
	visible = _shown
	_listen(_shown)
	_settle()


func _process(_delta: float) -> void:
	var on := _lit()
	if on == _shown:
		return
	_shown = on
	_listen(on)
	if on:                       # 火がともった：ゆっくり現れる
		visible = true
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	else:
		visible = false


func _lit() -> bool:
	return _bonfire != null and _bonfire.visible and _bonfire.get("lit") == true


## 見えていない間は、話しかけられない
func _listen(on: bool) -> void:
	for a in _areas:
		a.set_deferred("monitoring", on)
		if not on:
			a.release()


## 飾りを1つ置く。g＝絵の下から地面までのドット
func _deco(node_name: String, art: String, x: float, g: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = node_name
	s.texture = Art.tex("props/" + art)
	s.offset = Vector2(0, -(s.texture.get_height() / 2.0 - g))
	s.position = Vector2(x, 0)
	add_child(s)
	return s


func _area(node_name: String, script: String, x: float, width: float) -> Area2D:
	var a := Area2D.new()
	a.name = node_name
	a.collision_layer = 0
	a.collision_mask = 2
	a.position = Vector2(x, 0)
	a.set_script(load(script))
	var c := CollisionShape2D.new()
	c.name = "Shape"
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 40)
	c.shape = r
	c.position = Vector2(0, -20)
	a.add_child(c)
	_shade(a, 22.0)
	_areas.append(a)
	return a


func _add_smith() -> void:
	var a := _area("Smith", "res://scripts/world/blacksmith.gd", SMITH_X, 26.0)
	(a.get_node("Shape") as Node2D).position.x = 5.0
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = smith_frames()
	s.offset = Vector2(0, SMITH_FRAME.y / 2.0 - SMITH_FOOT)
	s.flip_h = true
	s.modulate = Color(0.78, 0.76, 0.76)       # 火の明かりで 白くとばないように
	a.add_child(s)
	s.play("idle")
	add_child(a)


func _add_mage() -> void:
	var a := _area("Mage", "res://scripts/world/mage.gd", MAGE_X, 28.0)
	add_child(a)


static func smith_frames() -> SpriteFrames:
	if _smith_frames != null:
		return _smith_frames
	_smith_frames = SpriteFrames.new()
	_smith_frames.remove_animation("default")
	_smith_frames.add_animation("idle")
	_smith_frames.set_animation_speed("idle", 4.8)
	_smith_frames.set_animation_loop("idle", true)
	var tex: Texture2D = load("res://assets/sprites/camp_smith.tres")      # 道を全部書く（ブラウザ版を作る道具が、使う絵を この字で見つける）
	for i in 8:
		var t := AtlasTexture.new()
		t.atlas = tex
		t.region = Rect2(i * SMITH_FRAME.x, 0, SMITH_FRAME.x, SMITH_FRAME.y)
		_smith_frames.add_frame("idle", t)
	return _smith_frames


## 足もとの やわらかい影（人は動かないので、置くだけ）
func _shade(parent: Node2D, width: float) -> void:
	if _blob == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
		_blob = GradientTexture2D.new()
		_blob.gradient = g
		_blob.fill = GradientTexture2D.FILL_RADIAL
		_blob.fill_from = Vector2(0.5, 0.5)
		_blob.fill_to = Vector2(1.0, 0.5)
		_blob.width = 32
		_blob.height = 32
	var s := Sprite2D.new()
	s.name = "Shade"
	s.texture = _blob
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.modulate = Color(0.035, 0.02, 0.05, 0.6)
	s.scale = Vector2(width / 32.0, 6.0 / 32.0)
	s.position = Vector2(-1.5, 0.5)
	s.show_behind_parent = true
	parent.add_child(s)


## 地面が少し かたむいていても、1つずつ 地面の上に立たせる
func _settle() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var space := get_world_2d().direct_space_state
	for n in get_children():
		var item := n as Node2D
		if item == null:
			continue
		var from := Vector2(item.global_position.x, global_position.y - 20.0)
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 44.0), 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			item.global_position.y = hit["position"].y
