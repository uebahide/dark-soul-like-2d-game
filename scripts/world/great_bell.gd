class_name GreatBell
extends StaticBody2D
## 塔の大きな鐘。たたくと鳴りひびき、同じ stage の鐘が全部鳴ると、祭壇（altar_lift.gd）が動きだす。位置は 鐘の下のはしの まん中。

@export var bell_id := ""
@export var total := 2
@export var group := ""          ## 鐘の名前の はじめ（全部この名前で始まる）

var _swing := 0.0
var _t := 0.0
var _pic := Sprite2D.new()


func _ready() -> void:
	collision_layer = 4          # 主人公の攻撃だけが当たる
	collision_mask = 0
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(54, 62)
	s.position.y = -18
	add_child(s)
	_pic.texture = Art.tex("props/great_bell")
	_pic.offset = Vector2(0, 34)
	_pic.position.y = -66
	add_child(_pic)
	if Game.collected.has(bell_id):
		_pic.modulate = Color(1.0, 0.95, 0.8)


static func count(prefix: String) -> int:
	return Game.collected.filter(func(c): return str(c).begins_with(prefix)).size()


func take_hit(_damage: float, from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _swing > 0.5 or not _in_sight():
		return false
	_swing = 1.0
	_t = 0.0 if from_x < global_position.x else PI
	Game.sfx("bell", 0.0, 0.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(4.0)
	if not Game.collected.has(bell_id):
		Game.collected.append(bell_id)
		Game.save_game()
		var n := count(group)
		if n >= total:
			Game.banner.emit("2つの鐘が 鳴りひびいた", "大広間の祭壇が 動きだす", Color(1.0, 0.9, 0.6))
			get_tree().call_group("altar_lift", "wake")
		else:
			Game.banner.emit("鐘が 鳴りひびいた", "あと %d つ" % (total - n), Color(1.0, 0.9, 0.6))
	return true


## 主人公との間に かべがあると鳴らない（外から矢や魔法で鳴らせないように）
func _in_sight() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return true
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(p.global_position + Vector2(0, -14), global_position + Vector2(0, -10), 1)).is_empty()


func arrow_hit() -> void:
	take_hit(0.0, 0.0)


func _process(delta: float) -> void:
	_swing = maxf(0.0, _swing - delta * 0.28)
	_t += delta
	_pic.rotation = -sin(_t * 4.2) * 0.42 * _swing
