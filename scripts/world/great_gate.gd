class_name GreatGate
extends SideWay
## 第2ステージの 巨大な城門（上から下ろす 鉄の格子門）。内側の巻き上げ機（gate_winch.gd）でしか 上がらない。
## 上がると、調べて 外（橋）と 内（巻き上げの部屋）を 行き来できる近道になる。上がったことは Game.collected の LINK に残る。
## 絵：格子は tools/art3d/more4.py の great_portcullis。まわりの門と城壁は 背景の絵（tools/art3d/castle3.py）で、門の所が あいている

const LINK := "castle_gate_open"
const UP := 118.0                 ## 上がる高さ（ドット）
const TIME := 4.2

@export var outside := true

var _bars := Sprite2D.new()
var _open := false


func _ready() -> void:
	super()
	add_to_group("great_gates")
	collision_layer = 0
	collision_mask = 2
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(120, 44)
	c.shape = r
	c.position = Vector2(0, -22)
	add_child(c)
	if outside:                   # 門のおくの 暗い通路
		var hall := Sprite2D.new()
		hall.texture = load("res://assets/props/gate_passage.tres")
		hall.position = Vector2(0, 4 - hall.texture.get_height() / 2.0)
		hall.z_index = -18
		add_child(hall)
	_bars.texture = load("res://assets/props/great_portcullis.tres")
	_bars.z_index = -17
	add_child(_bars)
	_open = Game.collected.has(LINK)
	_lift(1.0 if _open else 0.0)


func is_open() -> bool:
	return _open


func _lift(k: float) -> void:
	_bars.position = Vector2(sin(k * 60.0) * 0.6 * float(k < 1.0), 2.0 - _bars.texture.get_height() / 2.0 - UP * k)


func raise() -> void:
	if _open:
		return
	_open = true
	var t := create_tween()
	t.tween_method(_lift, 0.0, 1.0, TIME).set_trans(Tween.TRANS_SINE)


func get_prompt() -> String:
	if _open:
		return "城門をくぐる"
	return "城門を調べる" if outside else "城門（閉じている）"


func interact(p: Player) -> void:
	if _open:
		super(p)
		return
	Game.sfx("clang", -10.0)
	Game.loot.emit("びくともしない。内側からしか 上げられないようだ" if outside else "巻き上げ機を 回せば 上がりそうだ")
