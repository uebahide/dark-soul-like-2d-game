extends CanvasLayer
## かがり火へ移動する画面。かがり火のメニュー「かがり火へ移動」で開く。
## 一度ともした かがり火だけがならぶ。右に、そのステージで取れる素材（素材集めの行き先が分かるように）。
## ↑↓：えらぶ　左右：ワールド　E：移動　D：もどる（← → の字はブラウザ版のフォントに無いので使わない）
## 一覧のもとは resources/travel.json（tools/list_travel.py が作る）と、scripts/core/items.gd の DROPS。

const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(1.0, 0.84, 0.43)
const C_DIM := Color(0.55, 0.54, 0.62)
const ROWS := 9                # 一度に見える行の数

static var want := ""        # はじめに合わせる かがり火（錬成所の「さがしに行く」が入れる）

var _spots: Array = []         # ワールドごとの かがり火のならび（Game.travel_spots）
var _worlds: Array[int] = []   # 飛べるかがり火があるワールドの番号
var _w := 0                    # _worlds の中の位置
var _index := 0
var _top := 0                  # 一覧のいちばん上に出ている行
var _head: Label
var _rows: Array[Label] = []
var _stage: Label
var _mats_head: Label      # 「取れる素材」の見出し
var _mats: Array[Label] = []
var _band: TextureRect
var _cursor: TextureRect
var _row_at := 0
var _more: Array[Label] = []   # 上・下に まだ続きがある印


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("travel_menu")
	UiSkin.backdrop(self)
	_band = UiSkin.stretch(self, "band", Vector2.ZERO, Vector2(240, 18))
	_cursor = UiSkin.image(self, "cursor", Vector2.ZERO)
	_label(Vector2(0, 6), Vector2(480, 20), "かがり火へ移動", C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_head = _label(Vector2(0, 26), Vector2(480, 20), "", C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_line(Vector2(14, 48), Vector2(452, 1))
	_line(Vector2(258, 54), Vector2(1, 190))
	for i in ROWS:
		_rows.append(_label(Vector2(14, 54 + i * 20), Vector2(240, 20), "", C_TEXT))
	_more.append(_label(Vector2(236, 54), Vector2(20, 20), "↑", C_DIM))
	_more.append(_label(Vector2(236, 54 + (ROWS - 1) * 20), Vector2(20, 20), "↓", C_DIM))
	_stage = _label(Vector2(270, 54), Vector2(200, 20), "", C_GOLD)
	_mats_head = _label(Vector2(270, 76), Vector2(200, 20), "ここで取れる素材", C_DIM)
	for i in 8:
		_mats.append(_label(Vector2(270, 96 + i * 18), Vector2(200, 20), "", C_TEXT))
	_label(Vector2(0, 250), Vector2(480, 20), "↑↓：えらぶ　左右：ワールド　E：移動　D：もどる", C_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	_spots = Game.travel_spots()
	var now := Game.world_of(Game.level_path)
	for i in _spots.size():
		if not _spots[i].is_empty():
			_worlds.append(i)
			if i == now:
				_w = _worlds.size() - 1
	# 最初は、いま休んでいる かがり火に合わせる
	if not _worlds.is_empty():
		var list: Array = _spots[_worlds[_w]]
		for i in list.size():
			if list[i]["here"]:
				_index = i
	if want != "":
		for w in _worlds.size():
			for i in _spots[_worlds[w]].size():
				if _spots[_worlds[w]][i]["id"] == want:
					_w = w
					_index = i
		want = ""
	_refresh()
	get_tree().paused = true


func _label(pos: Vector2, size: Vector2, text: String, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.text = text
	l.horizontal_alignment = align
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _line(pos: Vector2, size: Vector2) -> void:
	var c := ColorRect.new()
	c.position = pos
	c.size = size
	c.color = Color(0.5, 0.42, 0.28, 0.7)
	add_child(c)


func _list() -> Array:
	return [] if _worlds.is_empty() else _spots[_worlds[_w]]


func _refresh() -> void:
	var list := _list()
	if list.is_empty():
		_head.text = ""
		_rows[0].text = "まだ ともした かがり火が ない"
		_stage.text = ""
		for l in _more:
			l.visible = false
		return
	var world: Dictionary = Game.WORLDS[_worlds[_w]]
	_head.text = ("＜ %s ＞" if _worlds.size() > 1 else "%s") % world["name"]
	_index = clampi(_index, 0, list.size() - 1)
	_top = clampi(_top, maxi(0, _index - ROWS + 1), _index)
	_top = clampi(_top, 0, maxi(0, list.size() - ROWS))
	for i in ROWS:
		var k := _top + i
		if k >= list.size():
			_rows[i].text = ""
			continue
		var s: Dictionary = list[k]
		# 同じステージが続くときは、名前を1回だけ出す（見やすさのため）。選んでいる行と いちばん上の行は いつも出す
		var same: bool = k > 0 and list[k - 1]["stage"] == s["stage"] and i > 0 and k != _index
		var stage_name: String = "　".repeat(str(s["stage"]).length()) if same else str(s["stage"])
		_rows[i].text = "　 %s　%s%s" % [stage_name, s["label"], "（今）" if s["here"] else ""]
		_rows[i].add_theme_color_override("font_color", C_GOLD if k == _index else C_TEXT)
	_row_at = _index - _top
	_more[0].visible = _top > 0
	_more[1].visible = _top + ROWS < list.size()

	# 右：そのステージで取れる素材と、いま持っている数
	var info: Dictionary = list[_index]["info"]
	_stage.text = str(info["name"])
	var lines := []
	for m in Game.stage_materials(info):
		lines.append("%s　×%d" % [Game.MATERIALS.get(m, m), Game.material_count(m)])
	var boss_mat := Game.stage_boss_material(info)
	if boss_mat != "":
		lines.append("ボス：%s　×%d" % [Game.MATERIALS.get(boss_mat, boss_mat), Game.material_count(boss_mat)])
	_mats_head.text = "取れる素材（前の場所も）" if _has_past(info) else "ここで取れる素材"
	for i in _mats.size():
		_mats[i].text = lines[i] if i < lines.size() else ""
		_mats[i].add_theme_color_override("font_color", C_DIM if i < lines.size() and str(lines[i]).begins_with("ボス") else C_TEXT)


## 前のステージや前のワールドの素材も出る場所か（items.gd の CARRY）
func _has_past(info: Dictionary) -> bool:
	for pool: Dictionary in Game.carry_pools(info).values():
		if not pool.is_empty():
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var list := _list()
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		if not list.is_empty():
			_index = (_index + 1) % list.size()
			Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		if not list.is_empty():
			_index = (_index - 1 + list.size()) % list.size()
			Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
		if _worlds.size() > 1:
			_w = (_w + 1) % _worlds.size()
			_index = 0
			_top = 0
			Game.sfx("ui", -8.0)
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
		if _worlds.size() > 1:
			_w = (_w - 1 + _worlds.size()) % _worlds.size()
			_index = 0
			_top = 0
			Game.sfx("ui", -8.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if not list.is_empty() and not list[_index]["here"]:
			Game.sfx("skill", -4.0)
			_go(list[_index]["id"])
			return
		Game.sfx("ui", -4.0, 0.0)
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	_refresh()


## とじる。D でとじた その押しで、主人公が回避してしまわないように、少し待ってからゲームを動かす
func _close() -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	get_tree().paused = false
	queue_free()


## 飛ぶ。決定の その押しで、主人公が足もとの かがり火を調べてしまわないように、少し待ってから動かす
## （待たないと「ここで休む」が先に走って、飛んだ先の かがり火が もとの名前にもどる）
func _go(bonfire_id: String) -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	queue_free()
	Game.travel_to(bonfire_id)


func _process(_delta: float) -> void:
	UiSkin.place_cursor(_cursor, _band, Vector2(12, 54 + _row_at * 20), 240)
