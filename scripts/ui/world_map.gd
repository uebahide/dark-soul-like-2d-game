extends CanvasLayer
## ワールドを選ぶ画面。かがり火のメニュー「ワールドを選ぶ」か、ワールドの最後の扉で開く。
## 夜空に小さな世界がならび、線で結ばれている。←→：選ぶ　E：行く　D：もどる
## ワールドの一覧は scripts/core/game.gd の WORLDS。絵は assets/ui/world_◯.png（tools/art/worlds_art.py）。

const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(1.0, 0.84, 0.43)
const C_DIM := Color(0.4, 0.38, 0.48)
const Y := 52.0            # 世界の絵の上の位置

var _index := 0
var _orbs: Array[TextureRect] = []
var _names: Array[Label] = []
var _clear: Array[Label] = []
var _stars: Array = []       # ワールドごとの星（Polygon2D）のならび
var _lines: Array = []       # ワールドの間の点線（ColorRect のならび）
var _cursor: Node2D
var _title: Label
var _info: Array[Label] = []
var _t := 0.0


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("world_map")
	var n := Game.WORLDS.size()
	# 夜空
	for i in 10:
		var band := ColorRect.new()
		band.position = Vector2(0, i * 19)
		band.size = Vector2(480, 20)
		band.color = Color(0.047, 0.043, 0.086).lerp(Color(0.1, 0.085, 0.2), i / 9.0)
		add_child(band)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 80:
		var s := ColorRect.new()
		s.position = Vector2(rng.randi() % 480, rng.randi() % 186)
		s.size = Vector2(1, 1)
		s.color = [Color(0.35, 0.35, 0.47), Color(0.67, 0.67, 0.78), Color.WHITE][rng.randi() % 3]
		add_child(s)
	_label(Vector2(0, 6), Vector2(480, 20), "行き先を選ぶ", C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	for i in n:
		var cx := _x(i)
		if i > 0:      # 前のワールドからの点線
			var dots := []
			for k in range(1, 12):
				var u := k / 12.0
				var d := ColorRect.new()
				d.size = Vector2(3, 3)
				d.position = Vector2(lerpf(_x(i - 1) + 42.0, cx - 42.0, u), Y + 52.0 - sin(u * PI) * 8.0)
				add_child(d)
				dots.append(d)
			_lines.append(dots)
		var orb := TextureRect.new()
		orb.position = Vector2(cx - 48, Y)
		orb.size = Vector2(96, 96)
		orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(orb)
		_orbs.append(orb)
		_names.append(_label(Vector2(cx - 80, Y + 96), Vector2(160, 20), "", C_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		_clear.append(_label(Vector2(cx - 80, Y + 126), Vector2(160, 20), "", Color(0.47, 0.78, 0.55), HORIZONTAL_ALIGNMENT_CENTER))
		var row := []
		for k in 5:      # 難易度の星（文字ではなく絵で描く）
			var star := Polygon2D.new()
			var pts := PackedVector2Array()
			for j in 10:
				var r := 5.5 if j % 2 == 0 else 2.4
				pts.append(Vector2(sin(j * PI / 5.0), -cos(j * PI / 5.0)) * r)
			star.polygon = pts
			star.position = Vector2(cx - 24 + k * 12, Y + 122)
			add_child(star)
			row.append(star)
		_stars.append(row)
	_cursor = Node2D.new()
	_cursor.draw.connect(_draw_cursor)
	add_child(_cursor)
	# 下の説明
	var panel := ColorRect.new()
	panel.position = Vector2(0, 196)
	panel.size = Vector2(480, 74)
	panel.color = Color(0.04, 0.035, 0.063)
	add_child(panel)
	var line := ColorRect.new()
	line.position = Vector2(0, 196)
	line.size = Vector2(480, 1)
	line.color = Color(0.47, 0.39, 0.24)
	add_child(line)
	_title = _label(Vector2(14, 199), Vector2(460, 20), "", C_GOLD)
	for i in 2:
		_info.append(_label(Vector2(14, 217 + i * 17), Vector2(460, 20), "", C_TEXT))
	_label(Vector2(0, 251), Vector2(470, 20), "左右キー：選ぶ　E：行く　D：もどる", Color(0.55, 0.54, 0.62), HORIZONTAL_ALIGNMENT_RIGHT)
	_index = Game.world_of(Game.level_path)
	_refresh()
	get_tree().paused = true


func _x(i: int) -> float:
	var n := Game.WORLDS.size()
	return 240.0 + (i - (n - 1) / 2.0) * 150.0


func _label(pos: Vector2, size: Vector2, text: String, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.text = text
	l.clip_text = true
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	_cursor.position = Vector2(_x(_index), Y + 50.0)
	_cursor.queue_redraw()


func _draw_cursor() -> void:
	var bob := sin(_t * 5.0) * 2.0
	_cursor.draw_colored_polygon([Vector2(-6, -58 + bob), Vector2(6, -58 + bob), Vector2(0, -50 + bob)], C_GOLD)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var c := Vector2(sx * 46.0, sy * 44.0)
			_cursor.draw_line(c, c - Vector2(sx * 9.0, 0), C_GOLD, 2.0)
			_cursor.draw_line(c, c - Vector2(0, sy * 9.0), C_GOLD, 2.0)


func _refresh() -> void:
	for i in Game.WORLDS.size():
		var w: Dictionary = Game.WORLDS[i]
		var open := Game.world_unlocked(i)
		_orbs[i].texture = load("res://assets/ui/world_%d.png" % (i + 1) if open else "res://assets/ui/world_unknown.png")
		_names[i].text = w["name"] if open else "？？？"
		_names[i].add_theme_color_override("font_color", C_GOLD if i == _index else (C_TEXT if open else C_DIM))
		_clear[i].text = "クリア" if Game.defeated_bosses.has(w["bosses"][-1]) else ""
		for k in 5:
			_stars[i][k].visible = open
			_stars[i][k].color = C_GOLD if k < int(w["stars"]) else Color(0.25, 0.23, 0.32)
		if i > 0:
			for d in _lines[i - 1]:
				d.color = C_GOLD if open else Color(0.27, 0.26, 0.35)
	var sel: Dictionary = Game.WORLDS[_index]
	if not Game.world_unlocked(_index):
		_title.text = "第%dワールド　？？？" % (_index + 1)
		_info[0].text = "まだ行けない。前のワールドの最後のボスを倒すと 道が開く"
		_info[1].text = ""
		return
	_title.text = "第%dワールド　%s" % [_index + 1, sel["name"]]
	_info[0].text = sel["desc"]
	var beaten := 0
	for b in sel["bosses"]:
		if Game.defeated_bosses.has(b):
			beaten += 1
	var here := "　いまここにいる" if _index == Game.world_of(Game.level_path) else ""
	_info[1].text = "倒したボス %d／%d%s" % [beaten, sel["bosses"].size(), here]


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
		_index = mini(_index + 1, Game.WORLDS.size() - 1)
		Game.sfx("ui", -8.0)
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
		_index = maxi(_index - 1, 0)
		Game.sfx("ui", -8.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if Game.world_unlocked(_index) and _index != Game.world_of(Game.level_path):
			Game.sfx("skill", -4.0)
			_go(_index)
			return
		Game.sfx("ui", -4.0, 0.0)
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		get_tree().paused = false
		queue_free()
		return
	_refresh()


## ワールドへ移る。決定の その押しで、主人公が足もとの かがり火を調べてしまわないように、少し待ってから動かす
func _go(world: int) -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	queue_free()
	Game.travel_world(world)
