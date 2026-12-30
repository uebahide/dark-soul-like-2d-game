class_name SignBoard
extends Interactable
## 立て看板。近くで E を押すと、大きな板が出て説明を読める。もう一度 E を押すか、はなれると閉じる。
## 文は「Text」、見た目は「Look」（wood＝木、stone＝石碑、iron＝鉄板）。絵は assets/props/sign_◯◯.png と board_◯◯.png

@export_multiline var text := ""
@export_enum("wood", "stone", "iron") var look := "wood"

var _board: CanvasLayer = null
var _reader: Player = null


func _ready() -> void:
	super._ready()
	process_mode = Node.PROCESS_MODE_ALWAYS      # メニューを開いている間は、板をかくす
	add_to_group("signs")


func _on_enter(body: Node) -> void:
	# かがり火や扉など、ほかに調べる物があるときは ゆずる
	if body is Player and is_instance_valid(body.interact_target) and body.interact_target != self:
		return
	super._on_enter(body)


func _on_exit(body: Node) -> void:
	super._on_exit(body)
	if body is Player:
		close()


func get_prompt() -> String:
	if _board != null:
		return "閉じる"
	return "石碑を読む" if look == "stone" else "看板を読む"


func is_open() -> bool:
	return _board != null


func interact(player: Player) -> void:
	if _board != null:
		close()
		return
	_reader = player
	Game.sfx("ui", -6.0)
	_board = CanvasLayer.new()
	_board.layer = 11                 # ステージの名前の文字より手前
	add_child(_board)
	var back := TextureRect.new()
	back.texture = load("res://assets/props/board_%s.png" % look)
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = Vector2(140, 8)
	_board.add_child(back)
	var l := Label.new()
	l.text = text
	l.size = back.texture.get_size() - Vector2(56, 12)
	l.position = Vector2(28, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.add_theme_font_size_override("font_size", UiSkin.FS + 1)
	l.add_theme_constant_override("line_spacing", -1)
	l.add_theme_color_override("font_color", Color(0.98, 0.92, 0.76))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04))
	l.add_theme_constant_override("outline_size", 4)
	back.add_child(l)
	back.modulate.a = 0.0
	var tw := back.create_tween()
	tw.tween_property(back, "modulate:a", 1.0, 0.15)


func close() -> void:
	if _board != null:
		_board.queue_free()
		_board = null


func _process(_delta: float) -> void:
	if _board != null and (not is_instance_valid(_reader) or _reader.state == Player.State.DEAD):
		close()
	if _board != null:
		_board.visible = not get_tree().paused
