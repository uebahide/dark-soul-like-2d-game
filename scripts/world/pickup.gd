extends Area2D
## 宝物。触れると手に入る。一度取ると、もう出てこない。
## kind："flask"＝回復びんが1本増える、"souls"＝残り火のかたまり

@export var pickup_id := ""          ## ゲーム全体で重ならない名前
@export_enum("flask", "souls") var kind := "souls"
@export var amount := 300            ## souls のときにもらえる量

var _t := 0.0


func _ready() -> void:
	if Game.collected.has(pickup_id):
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	$Sprite.position.y = -10.0 + sin(_t * 3.0) * 2.0


func _on_body_entered(body: Node) -> void:
	if not body is Player:
		return
	Game.collected.append(pickup_id)
	if kind == "flask":
		Game.flasks_max += 1
		Game.flasks += 1
		Game.show_get(true, "回復びんを手に入れた", "回復びんが %d本に増えた" % Game.flasks_max, "Q で飲む。かがり火で休むと 満たされる", Art.path("ui/flask"), Color(1.0, 0.8, 0.45))
	else:
		var n := roundi(amount * float(Game.stage_power().get("pickup", 1.0)))      # ステージごとの倍率（tools/power_table.py）
		Game.add_souls(n)
		Game.banner.emit("残り火のかたまり", "＋%d" % n, Color(0.6, 1.0, 0.9))
	Game.sfx("soul", 0.0)
	Game.save_game()
	queue_free()
