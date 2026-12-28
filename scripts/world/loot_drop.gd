class_name LootDrop
extends Interactable
## 敵が落とした お金や素材。地面に落ちていて、近づいて E で拾う。
## 近くに落ちている物は、1回でまとめて拾う。ステージを出る・休む・死ぬと消える。

const COLORS := {
	"gold": Color(1.0, 0.82, 0.3), "bone": Color(0.92, 0.9, 0.82), "fang": Color(1.0, 0.96, 0.85),
	"iron": Color(0.6, 0.64, 0.72), "magic": Color(0.72, 0.45, 1.0), "scale": Color(0.3, 0.85, 0.65),
	"hide": Color(0.7, 0.5, 0.3), "silk": Color(0.85, 0.82, 0.95), "steel": Color(0.5, 0.65, 0.9), "spirit": Color(0.5, 0.95, 0.85), "ember": Color(1.0, 0.55, 0.2),
}
const NEAR := 30.0     ## この距離までの落とし物は まとめて拾う

var kind := "gold"     ## "gold" か、素材の名前（Game.MATERIALS のキー）
var amount := 1
var _t := 0.0
var _vel := Vector2.ZERO
var _floor_y := 0.0
var _landed := false
var _icon: Sprite2D


## 敵のいた場所から、まっすぐ下の地面に落ちる（横には動かない）。地面が無い場所（穴の上）では false を返す
static func spawn(parent: Node, pos: Vector2, kind_: String, amount_: int) -> bool:
	var space := (parent as Node2D).get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(pos + Vector2(0, -6), pos + Vector2(0, 400), 1 | 8)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	var d := LootDrop.new()
	d.kind = kind_
	d.amount = amount_
	d.collision_layer = 0
	d.collision_mask = 2
	d.z_index = 3
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 26)
	shape.shape = r
	shape.position = Vector2(0, -12)
	d.add_child(shape)
	d._floor_y = hit["position"].y
	parent.add_child(d)
	d.global_position = Vector2(pos.x, minf(pos.y - 8.0, d._floor_y))
	return true


func _ready() -> void:
	super._ready()
	add_to_group("loot")
	# 絵は持ち物メニューと同じアイコン（assets/icons/、24×24 を 16×16 に縮めて出す）
	_icon = Sprite2D.new()
	var path := "res://assets/icons/%s.png" % kind
	_icon.texture = load(path) if ResourceLoader.exists(path) else load("res://assets/icons/gold.png")
	_icon.scale = Vector2(2.0 / 3.0, 2.0 / 3.0)
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.position.y = _icon_y()
	add_child(_icon)


func label() -> String:
	if kind == "gold":
		return "お金 %d" % amount
	return "%s×%d" % [Game.MATERIALS.get(kind, kind), amount]


func get_prompt() -> String:
	var money := 0
	var parts := []
	for d in _pile():
		if d.kind == "gold":
			money += d.amount
		else:
			parts.append(d.label())
	if money > 0:
		parts.push_front("お金 %d" % money)
	if parts.size() > 3:
		return "拾う（%d個）" % parts.size()
	return "拾う：" + "　".join(parts)


func can_interact() -> bool:
	return _landed


## 自分と、すぐ近くの落とし物
func _pile() -> Array:
	var out := []
	for d in get_tree().get_nodes_in_group("loot"):
		if d._landed and d.global_position.distance_to(global_position) <= NEAR:
			out.append(d)
	return out


func interact(_player: Player) -> void:
	var money := 0
	var mats := {}
	for d in _pile():
		if d.kind == "gold":
			money += d.amount
		else:
			mats[d.kind] = int(mats.get(d.kind, 0)) + d.amount
		d._landed = false          # もう拾えない物として止める（消えるまでの間に、また相手にならないように）
		d.set_physics_process(false)
		d.release()
		d.remove_from_group("loot")
		d.queue_free()
	Game.give_loot(mats, money)
	Game.sfx("soul", -4.0, 0.1)
	Game.save_game()


func _process(delta: float) -> void:
	_t += delta
	if not _landed:
		_vel.y += 500.0 * delta
		position.y += _vel.y * delta
		if position.y >= _floor_y:
			position.y = _floor_y
			_landed = true
			# 落ちたとき、もう上に立っているプレイヤーにも気づく
			for b in get_overlapping_bodies():
				_on_enter(b)
	_icon.position.y = _icon_y()
	queue_redraw()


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
	# うしろの ぼんやりした光だけをここで描く。絵そのものは _icon（Sprite2D）
	var c: Color = COLORS.get(kind, Color(0.8, 0.8, 0.9))
	draw_circle(Vector2(0, _icon_y()), 8.0 + sin(_t * 5.0), Color(c.r, c.g, c.b, 0.16))


## 絵の高さ。素材は お金の少し上に浮かべて、重なっても両方見えるようにする
func _icon_y() -> float:
	var y := -7.0 + (sin(_t * 4.0) * 1.5 if _landed else 0.0)
	return y if kind == "gold" else y - 11.0
