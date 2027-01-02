class_name BowSwitch
extends StaticBody2D
## 弓でうつ的（スイッチ）。矢が当たると まん中の玉が緑になり、同じ link の「下ろす木の橋」（drop_bridge.gd）が下りる。
## 剣や魔法では動かない。チュートリアルは グループ "bow_switches" と is_on() で見つける。
## 絵：tools/art3d/more4.py の bow_mark / bow_mark_on

@export var link := ""

var _on := false
var _t := 0.0
var _sprite: Sprite2D
var _light: PointLight2D


func _ready() -> void:
	add_to_group("bow_switches")
	collision_layer = 4          # 主人公の攻撃だけが当たる（体は すりぬける）
	collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 42)
	c.shape = r
	c.position = Vector2(0, -21)
	add_child(c)
	_sprite = Sprite2D.new()
	add_child(_sprite)
	_light = PointLight2D.new()
	_light.texture = load("res://assets/props/light.png")
	_light.texture_scale = 0.6
	_light.position = Vector2(0, -24)
	add_child(_light)
	_on = Game.collected.has(link)
	_look()


func is_on() -> bool:
	return _on


func arrow_hit() -> void:
	if _on:
		return
	_on = true
	_look()
	Game.sfx("clang", -3.0)
	Game.sfx("skill", -6.0)
	for b in get_tree().get_nodes_in_group("drop_bridges"):
		if b.link == link:
			b.lower()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	return false


func _look() -> void:
	# 道を全部書く（ブラウザ版を作る道具が、使う絵を この字で見つける）
	_sprite.texture = load("res://assets/props/bow_mark_on.tres") if _on else load("res://assets/props/bow_mark.tres")
	_sprite.position = Vector2(0, 5 - _sprite.texture.get_height() / 2.0)
	_light.color = Color(0.35, 1.0, 0.6) if _on else Color(1.0, 0.35, 0.2)


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 0.6 if _on else 0.8 + 0.5 * sin(_t * 4.0)
