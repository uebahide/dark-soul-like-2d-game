extends Interactable
## 城門の巻き上げ機。回すと great_gate.gd の格子門が上がり、橋の かがり火への近道が開く（一度だけ）。
## 絵：tools/art3d/more4.py の gate_winch

var _wheel := Sprite2D.new()
var _used := false


func _ready() -> void:
	super()
	prompt = "巻き上げ機を回す"
	collision_layer = 0
	collision_mask = 2
	z_index = -4
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(44, 44)
	c.shape = r
	c.position = Vector2(0, -22)
	add_child(c)
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/gate_winch.tres")
	s.position = Vector2(0, 4 - s.texture.get_height() / 2.0)
	add_child(s)
	_wheel.texture = load("res://assets/props/winch_wheel.tres")
	_wheel.position = Vector2(0, -30)
	add_child(_wheel)
	_used = Game.collected.has(GreatGate.LINK)


func can_interact() -> bool:
	return not _used


func interact(p: Player) -> void:
	if _used:
		return
	_used = true
	release()
	Game.collected.append(GreatGate.LINK)
	Game.save_game()
	get_tree().call_group("great_gates", "raise")
	for i in 7:
		get_tree().create_timer(i * 0.6).timeout.connect(Game.sfx.bind("clang", -12.0, 0.25))
	var t := create_tween()
	t.tween_property(_wheel, "rotation", TAU * 2.0, GreatGate.TIME).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		Game.sfx("land", 1.0)
		p.shake(4.0)
		Game.banner.emit("城門が上がった", "橋への近道が ひらいた", Color(0.9, 0.85, 0.7)))
