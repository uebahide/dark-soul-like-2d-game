extends CanvasLayer
## ワールドを選ぶ画面。かがり火のメニュー「ワールドを選ぶ」か、ワールドの最後の扉で開く。
## 夜空に小さな世界がならび、線で結ばれている。←→：選ぶ　E：行く　D：もどる
## 下に、ステージごとの 手に入る物（サブ武器・魔法・宝箱・びん）を出す。まだの物の名前は「？」でかくす（scripts/ui/finds.gd）。
## ワールドの一覧は scripts/core/game.gd の WORLDS。絵は assets/ui/world_◯.png（tools/art/worlds_art.py）。

const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(1.0, 0.84, 0.43)
const C_DIM := Color(0.4, 0.38, 0.48)
const Y := 26.0            # 世界の絵の上の位置

var host: LevelScreen = null   # かがり火の画面のタブの中に出ている時（キーは そこから来る）
var _index := 0
var _keys: Label
var _orbs: Array[TextureRect] = []
var _names: Array[Label] = []
var _clear: Array[Label] = []
var _stars: Array = []       # ワールドごとの星（Polygon2D）のならび
var _lines: Array = []       # ワールドの間の点線（ColorRect のならび）
var _cursor: Node2D
var _title: Label
var _info: Label
var _count: Label          # 倒したボスの数
var _finds: Control        # ステージごとの 手に入る物
var _t := 0.0


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("world_map")
	var n := Game.WORLDS.size()
	# 夜空
	for i in 10:
		var band := ColorRect.new()
		band.position = Vector2(0, i * 16)
		band.size = Vector2(480, 17)
		band.color = Color(0.047, 0.043, 0.086).lerp(Color(0.1, 0.085, 0.2), i / 9.0)
		add_child(band)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 80:
		var s := ColorRect.new()
		s.position = Vector2(rng.randi() % 480, rng.randi() % 146)
		s.size = Vector2(1, 1)
		s.color = [Color(0.35, 0.35, 0.47), Color(0.67, 0.67, 0.78), Color.WHITE][rng.randi() % 3]
		add_child(s)
	_label(Vector2(0, 0), Vector2(480, 20), "行き先を選ぶ", C_TEXT, HORIZONTAL_ALIGNMENT_CENTER, UiSkin.FS_L)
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
		_names.append(_label(Vector2(cx - 80, Y + 89), Vector2(160, 20), "", C_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		_clear.append(_label(Vector2(cx - 40, Y + 70), Vector2(80, 20), "", Color(0.55, 0.92, 0.51), HORIZONTAL_ALIGNMENT_CENTER))
		var row := []
		for k in 5:      # 難易度の星（文字ではなく絵で描く）
			var star := Polygon2D.new()
			var pts := PackedVector2Array()
			for j in 10:
				var r := 5.5 if j % 2 == 0 else 2.4
				pts.append(Vector2(sin(j * PI / 5.0), -cos(j * PI / 5.0)) * r)
			star.polygon = pts
			star.position = Vector2(cx - 24 + k * 12, Y + 117)
			add_child(star)
			row.append(star)
		_stars.append(row)
	_cursor = Node2D.new()
	_cursor.draw.connect(_draw_cursor)
	add_child(_cursor)
	# 下の説明
	var under := ColorRect.new()
	under.position = Vector2(0, 149)
	under.size = Vector2(480, 121)
	under.color = Color(0.04, 0.035, 0.063)
	add_child(under)
	UiSkin.panel(self, Vector2(2, 149), Vector2(476, 101))
	_title = _label(Vector2(14, 149), Vector2(330, 24), "", C_GOLD, HORIZONTAL_ALIGNMENT_LEFT, UiSkin.FS_L)
	_count = _label(Vector2(300, 152), Vector2(166, 20), "", C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_info = _label(Vector2(14, 168), Vector2(452, 20), "", C_TEXT)
	_finds = Control.new()
	_finds.size = Vector2(480, 270)
	_finds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finds.draw.connect(_draw_finds)
	add_child(_finds)
	_keys = _label(Vector2(0, 252), Vector2(470, 21), "左右キー：選ぶ　E：行く　D：もどる", Color(0.62, 0.61, 0.68), HORIZONTAL_ALIGNMENT_RIGHT, UiSkin.FS_S)
	KeyLine.on(_keys)
	_index = Game.world_of(Game.level_path)
	_refresh()
	if host == null:
		get_tree().paused = true


## 上を押したら タブへもどる所か（タブの中に出ている時）
func at_top() -> bool:
	return true


func _x(i: int) -> float:
	var n := Game.WORLDS.size()
	return 240.0 + (i - (n - 1) / 2.0) * 150.0


func _label(pos: Vector2, size: Vector2, text: String, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, fs := UiSkin.FS) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.text = text
	l.clip_text = true
	l.add_theme_font_size_override("font_size", fs)
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	if host != null:
		_keys.text = "左右キー：タブ　下：中へ　D：立ち上がる" if host.on_tabs else "左右キー：選ぶ　E：行く　上：タブへ　D：立ち上がる"
	_cursor.position = Vector2(_x(_index), Y + 50.0)
	_cursor.queue_redraw()


func _draw_cursor() -> void:
	var bob := sin(_t * 5.0) * 1.5
	_cursor.draw_colored_polygon([Vector2(-6, -53 + bob), Vector2(6, -53 + bob), Vector2(0, -45 + bob)], C_GOLD)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var c := Vector2(sx * 46.0, sy * 44.0)
			_cursor.draw_line(c, c - Vector2(sx * 9.0, 0), C_GOLD, 2.0)
			_cursor.draw_line(c, c - Vector2(0, sy * 9.0), C_GOLD, 2.0)


func _refresh() -> void:
	for i in Game.WORLDS.size():
		var w: Dictionary = Game.WORLDS[i]
		var open := Game.world_unlocked(i)
		_orbs[i].texture = Art.tex("ui/world_%d" % (i + 1) if open else "ui/world_unknown")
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
		_info.text = "前のワールドの 最後のボスを倒すと 道が開く" if Game.stage_open(sel["first"]) else "ただいま作り直し中"
		_count.text = ""
		_finds.queue_redraw()
		return
	_title.text = "第%dワールド　%s" % [_index + 1, sel["name"]]
	_info.text = sel["desc"]
	var beaten := 0
	for b in sel["bosses"]:
		if Game.defeated_bosses.has(b):
			beaten += 1
	_count.text = "倒したボス %d／%d" % [beaten, sel["bosses"].size()]
	_finds.queue_redraw()


## 下：ワールド全部の数（絵の意味も分かる）と、ステージごとの 手に入る物
func _draw_finds() -> void:
	if not Game.world_unlocked(_index):
		return
	var c := _finds
	var stages := Game.travel_levels().filter(func(lv): return Game.world_of(lv["path"]) == _index)
	var sum := {}
	var rows := []
	for lv in stages:
		var groups := Finds.group(Game.stage_finds(lv)).filter(func(g): return g["kind"] != "souls")     # 経験値のかたまりは多いので出さない
		rows.append(groups)
		for g in groups:
			var s: Dictionary = sum.get_or_add(g["kind"], {"all": 0, "got": 0, "boss": 0})
			s["all"] += g["all"]
			s["got"] += g["got"]
			s["boss"] += g["all"] if g["boss"] else 0
	# 全部の数
	var x := 14.0
	for kind in Finds.LABEL:
		if sum.has(kind):
			var s: Dictionary = sum[kind]
			var done: bool = s["got"] >= s["all"]
			x += _small(c, Vector2(x, 187), Finds.LABEL[kind], Color(0.72, 0.7, 0.66)) + 4.0
			x += _small(c, Vector2(x, 187), "%d/%d" % [s["got"], s["all"]], Color(0.55, 0.92, 0.51) if done else C_GOLD) + 14.0
			if s["boss"] > 0 and not done:
				x += _small(c, Vector2(x - 9.0, 187), "うち%dつはボス" % s["boss"], Color(1.0, 0.62, 0.3)) - 9.0 + 14.0
	c.draw_rect(Rect2(12, 202, 456, 1), Color(0.5, 0.42, 0.28, 0.6))
	# ステージごと。まだ行っていないステージの名前はかくす
	var w := 456.0 / maxi(1, stages.size())
	for i in stages.size():
		var lv: Dictionary = stages[i]
		var left := 12.0 + i * w
		var here: bool = lv["path"] == Game.level_path
		var seen: bool = here or lv["bonfires"].any(func(b): return Game.lit_bonfires.has(b["id"]))
		if i > 0:
			c.draw_rect(Rect2(left, 203, 1, 43), Color(0.5, 0.42, 0.28, 0.35))
		var name: String = lv["name"] if seen else "第%dステージ" % (i + 1)
		var nw := UiSkin.width(name, 10)
		_small(c, Vector2(left + (w - nw) * 0.5, 203), name, C_GOLD if here else (C_TEXT if seen else Color(0.55, 0.53, 0.62)))
		if here:          # いまいるステージは、名前の下に線
			c.draw_rect(Rect2(left + (w - nw) * 0.5, 216, nw, 1), C_GOLD)
		var step := minf(25.0, (w - 2.0) / maxi(1, rows[i].size()))
		var gx: float = left + (w - step * rows[i].size()) * 0.5
		for g in rows[i]:
			Finds.draw(c, Vector2(roundf(gx + (step - 24.0) * 0.5), 220), g)
			gx += step


## 小さな字。pos は字の左上。書いた幅を返す
func _small(c: Control, pos: Vector2, s: String, col: Color) -> float:
	return UiSkin.text(c, pos - Vector2(0, 2), s, col, 10)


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
	get_tree().paused = true
	if host != null:
		host.let_go()
	for i in 2:
		await get_tree().physics_frame
	queue_free()
	Game.travel_world(world)
