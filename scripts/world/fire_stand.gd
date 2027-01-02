class_name FireStand
extends StaticBody2D
## 火台（ひだい）。【ステージ担当】灯した松明を手に持って、そばで E を押すと、火が移って ずっと燃えつづける（lamp_spot.gd）。松明が無いと灯せない。
## 燃えている火台のそばでは、松明のMPが へらない（player_tools.gd の _near_fire）。

@export var stand_id := ""           ## ゲーム全体で重ならない名前
@export var start_lit := false       ## はじめから燃えているか

@export var look := ""               ## "wall"＝壁の照明（洞窟の岩や城の壁に かかった ランプ）

const WALL := preload("res://assets/props/wall_lamp.tres")
const TEX := preload("res://assets/props/fire_stand.tres")
const REACH := 26.0

var lit := false
var power := 0.0                     ## 火がついた直後に、ぱっと広がる
var _sprite := Sprite2D.new()
var _light := PointLight2D.new()
var _t := randf() * 5.0


func _ready() -> void:
	add_to_group("fire_stands")
	collision_layer = 16             # 主人公や敵は通りぬける。飛び道具だけが当たる（的と同じ）
	collision_mask = 0
	z_index = -3
	_sprite.texture = WALL if look == "wall" else TEX
	_sprite.hframes = 9
	_sprite.offset = Vector2(0, -52 if look == "wall" else -24)
	add_child(_sprite)
	_light.texture = SpellFx.LIGHT_TEX
	_light.color = Color(1.0, 0.68, 0.38)
	_light.texture_scale = 1.9
	_light.position = Vector2(0, -54 if look == "wall" else -32)
	if look == "wall":
		z_index = -9
	add_child(_light)
	lit = start_lit or Game.collected.has(stand_id)
	power = 1.0 if lit else 0.0
	if not lit:
		var spot := LampSpot.new()
		spot.stand = self
		add_child(spot)
	_show()


func _show() -> void:
	_sprite.frame = 1 + int(_t * 11.0) % 8 if lit else 0
	_light.enabled = lit
	_light.energy = power * (0.95 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0))


func _process(delta: float) -> void:
	_t += delta
	if lit:
		power = move_toward(power, 1.0, delta * 1.8)
	_show()


func light_up() -> void:
	if lit:
		return
	lit = true
	power = 0.15
	if stand_id != "":
		Game.collected.append(stand_id)
		Game.save_game()
	Game.sfx("sub_torch_hit", -2.0, 0.05)


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	return false
