class_name HitBoxes
extends Node2D
## 当たる所の四角を見せる。青＝体、黄＝ふりかぶり中の攻撃、赤＝いま当たる攻撃。
## 開発パネルの「当たる所を見せる」で、どのステージでも出る（dev_panel.gd が置く）。格闘場（combat_arena.gd）も 同じ paint() を使う。


func _ready() -> void:
	z_index = 100


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null:
		paint(self, p.global_position.x, 420.0)


## x の左右 far ドットの中にいる、主人公と敵の四角を c に描く
static func paint(c: Node2D, x: float, far: float) -> void:
	for g in ["player", "enemies"]:
		for b in c.get_tree().get_nodes_in_group(g):
			if b is CharacterBody2D and absf(b.global_position.x - x) < far:
				for s in b.get_children():
					if s is CollisionShape2D:
						_box(c, s, Color(0.45, 0.75, 1.0, 0.8), 0.10)
				_hit(c, b)


static func _box(c: Node2D, shape: CollisionShape2D, col: Color, fill: float) -> void:
	if shape == null or not shape.shape is RectangleShape2D:
		return
	var r := c.global_transform.affine_inverse() * (shape.global_transform * (shape.shape as RectangleShape2D).get_rect())
	c.draw_rect(r, Color(col, fill))
	c.draw_rect(r, col, false, 1.0)


static func _hit(c: Node2D, b: Node) -> void:
	var from := 0.0
	var to := 0.0
	if b is Player:
		if b.state != Player.State.ATTACK:
			return
		var a: Dictionary = Player.ATTACKS[b._attack]
		from = a["hit_from"]
		to = a["hit_to"]
	elif b is Enemy and b.state == Enemy.State.ATTACK and b._attack != null and not b._attack.ranged:
		from = b._attack.hit_from
		to = b._attack.hit_to
	else:
		return
	if b._t > to or from > 5.0:
		return
	var on: bool = b._t >= from
	_box(c, b.hitbox.get_node("Shape"), Color(1.0, 0.30, 0.22, 0.95) if on else Color(1.0, 0.85, 0.35, 0.55), 0.30 if on else 0.05)
