class_name LampSpot
extends Interactable
## 火台・壁の照明の「E：火を灯す」（ユーザー 2027-01-02「壁の松明に火を灯す時は E で調べて灯す。松明を持っている時でないと灯せない」）。
## fire_stand.gd が子として付ける。灯した松明を 手に持っている間だけ、調べられる。

var stand: FireStand


func _init() -> void:
	prompt = "火を灯す"
	collision_layer = 0
	collision_mask = 2
	var r := RectangleShape2D.new()
	r.size = Vector2(FireStand.REACH * 2.0, 60)
	var c := CollisionShape2D.new()
	c.shape = r
	c.position = Vector2(0, -20)
	add_child(c)


func can_interact() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	return not stand.lit and p != null and p.tools.torch_lit


func _physics_process(delta: float) -> void:
	if _player_inside != null and not can_interact():      # 松明が消えた
		release()
	super(delta)


func interact(p: Player) -> void:
	if can_interact():
		release()
		if absf(stand.global_position.x - p.global_position.x) > 6.0:
			p._set_facing(1 if stand.global_position.x > p.global_position.x else -1)
		stand.light_up()
