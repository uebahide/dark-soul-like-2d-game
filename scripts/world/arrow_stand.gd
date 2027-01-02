extends Interactable
## 矢立て：調べると 骨の矢を FULL 本まで補充する（何度でも）。下ろす木の橋の前で、矢がなくて進めなくなるのを防ぐ。
## 絵：tools/art3d/more4.py の arrow_stand

const FULL := 10


func _ready() -> void:
	super()
	prompt = "矢をとる"
	collision_layer = 0
	collision_mask = 2
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 34)
	c.shape = r
	c.position = Vector2(0, -17)
	add_child(c)
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/arrow_stand.tres")      # 道を全部書く（ブラウザ版を作る道具が この字で見つける）
	s.position = Vector2(0, 4 - s.texture.get_height() / 2.0)
	add_child(s)


func interact(_player: Player) -> void:
	if Game.sub_level("bow") <= 0:
		Game.loot.emit("弓がいる。手前の宝箱をさがそう")
		Game.sfx("ui", -6.0)
		return
	var have := Game.material_count("arrow_bone")
	if have >= FULL:
		Game.loot.emit("骨の矢は もう十分ある")
		return
	Game.materials["arrow_bone"] = FULL
	Game.loot.emit("骨の矢 ＋%d" % (FULL - have))
	Game.sfx("loot_wood", -2.0)
	Game.save_game()
