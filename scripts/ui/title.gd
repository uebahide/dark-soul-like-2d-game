extends Control
## タイトル画面。ゲームの名前は下の GAME_TITLE を書きかえる。

const GAME_TITLE := "暗い城"
const SUBTITLE := "（仮題）"

var _items: Array[Dictionary] = []
var _rows: Control
const ROW_Y := 146.0          # メニューのいちばん上の行の高さ
const ROW_H := 21.0
var _setting := false         # 「設定」の中を出しているか
var _index := 0
var _help: Panel
var _foot: Label
# セーブデータを選ぶ画面
var _slots: Panel
var _slot_rows: Array[Label] = []
var _slot_foot: Label
var _cursor: TextureRect
var _band: TextureRect
var _slot := 1                       # 選んでいるセーブデータ（1〜）
var _asking := false                 # 「けす？」と聞いているところ


func _ready() -> void:
	Game.play_music("music_castle")
	_build()
	_set_items()


## 最初のメニューの中身。セーブデータがあるかどうかで変わる
func _set_items() -> void:
	var last := Game.last_slot()
	if last > 0:
		_items = [
			{"id": "continue", "label": "つづきから（セーブ%d）" % last},
			{"id": "slots", "label": "セーブデータをえらぶ"},
		]
		_slot = last
	else:
		_items = [{"id": "new", "label": "はじめから"}]
		_slot = 1
	if not _setting:
		_items.append({"id": "setting", "label": "設定"})
		_items.append({"id": "help", "label": "操作方法"})
		_index = clampi(_index, 0, _items.size() - 1)
		_refresh()
		return
	_items.clear()
	_items.append({"id": "level", "label": "難しさ：%s" % Game.difficulty_name()})
	_items.append({"id": "voice", "label": "主人公の声：%s" % Game.voice_name()})
	_items.append({"id": "air", "label": "光の演出：%s" % ("あり" if Air.enabled else "なし")})
	_items.append({"id": "keys", "label": "キーの案内：%s" % ("あり" if Game.key_guide else "なし")})
	_items.append({"id": "back", "label": "もどる"})
	_index = clampi(_index, 0, _items.size() - 1)
	_refresh()


func _text(parent: Node, y: float, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(0, y)
	l.size = Vector2(480, 20)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
	return l


func _build() -> void:
	_text(self, 52, GAME_TITLE, 48, Color(0.92, 0.9, 0.84))
	_text(self, 108, SUBTITLE, UiSkin.FS, Color(0.93, 0.76, 0.42))
	_rows = Control.new()              # 行の字。ユーザー「もっとシンプルに」→ 枠もアイコンも無し（2027-01-02）
	_rows.draw.connect(_draw_rows)
	add_child(_rows)
	_foot = _text(self, 250, "", UiSkin.FS_S, Color(0.66, 0.63, 0.66))

	_help = Panel.new()
	_help.position = Vector2(60, 12)
	_help.size = Vector2(360, 250)
	var sb := UiSkin.panel_box()
	_help.add_theme_stylebox_override("panel", sb)
	_help.visible = false
	add_child(_help)
	var l := Label.new()
	l.position = Vector2(18, 146)
	l.text = "守った直後の一撃は 強い\n主人公の声の録音：SkyRae\n（CC BY 3.0、OpenGameArt）。加工あり
ボタンの形：Lorc・Delapouite・DarkZaitzev
（CC BY 3.0、game-icons.net）。加工あり"
	l.add_theme_constant_override("line_spacing", -4)
	_help.add_child(l)
	var keys := Control.new()          # 操作の一覧（アイコンつきのボタン）
	keys.position = Vector2(18, 14)
	keys.draw.connect(func():
		UiSkin.key_table(keys, Vector2.ZERO, 158.0, 21.0)
		UiSkin.button(keys, Vector2(0, 105), "I", "持ち物", false, UiSkin.FS_S, "", 158.0)
		UiSkin.button(keys, Vector2(162, 105), "Esc", "一時停止", false, UiSkin.FS_S, "", 158.0))
	_help.add_child(keys)

	# セーブデータを選ぶ画面（1つのデータに2行：名前と場所／レベル・時間・倒れた回数）
	_slots = Panel.new()
	_slots.position = Vector2(70, 30)
	_slots.size = Vector2(340, 214)
	_slots.add_theme_stylebox_override("panel", sb)
	_slots.visible = false
	add_child(_slots)
	var head := Label.new()
	head.position = Vector2(0, 6)
	head.size = Vector2(340, 20)
	head.text = "セーブデータ"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Color(0.93, 0.76, 0.42))
	_slots.add_child(head)
	UiSkin.divider(_slots, Vector2(50, 25), 240)
	_band = UiSkin.stretch(_slots, "band", Vector2.ZERO, Vector2(312, 38))
	for i in Game.SAVE_SLOTS:
		var row := Label.new()
		row.position = Vector2(14, 32 + i * 46)
		row.size = Vector2(312, 40)
		row.add_theme_constant_override("line_spacing", -2)
		_slots.add_child(row)
		_slot_rows.append(row)
	_slot_foot = Label.new()
	_slot_foot.position = Vector2(0, 184)
	_slot_foot.size = Vector2(340, 20)
	_slot_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_foot.add_theme_color_override("font_color", Color(0.6, 0.6, 0.66))
	_slots.add_child(_slot_foot)
	KeyLine.on(_slot_foot)


func _refresh() -> void:
	_rows.visible = not _slots.visible
	_rows.queue_redraw()
	_foot.visible = not _slots.visible
	# 「主人公の声」の行では、録音の作者名とライセンスを出す
	var on_voice: bool = _index < _items.size() and _items[_index]["id"] == "voice"
	_foot.text = Game.VOICE_CREDIT if on_voice else "↑↓ えらぶ　　E 決定" + ("　　D もどる" if _setting else "")
	if _index < _items.size() and _items[_index]["id"] == "level":
		_foot.text = {
			"easy": "優しい：受けるダメージと、攻撃で減るスタミナが半分くらい",
			"normal": "普通：受けるダメージと、攻撃で減るスタミナが3割少ない",
			"hard": "難しい：もとの難しさ。E で変える"}[Game.difficulty]
	if _slots.visible:
		_refresh_slots()


static func _time_text(seconds: float) -> String:
	var minutes := int(seconds) / 60
	return "%d時間%02d分" % [minutes / 60, minutes % 60] if minutes >= 60 else "%d分" % minutes


func _refresh_slots() -> void:
	for i in _slot_rows.size():
		var slot := i + 1
		var info := Game.save_info(slot)
		var on := slot == _slot
		var text := "　 セーブ%d　" % slot
		if info.is_empty():
			text += "からっぽ\n　　 ここで はじめから"
		else:
			text += "%s\n　　 レベル%d　%s　倒れた%d回" % [info["place"], info["level"], _time_text(info["play_time"]), info["deaths"]]
		_slot_rows[i].text = text
		var color := Color(0.8, 0.8, 0.84) if not info.is_empty() else Color(0.55, 0.55, 0.6)
		_slot_rows[i].add_theme_color_override("font_color", Color(0.93, 0.76, 0.42) if on else color)
	if _asking:
		_slot_foot.text = "セーブ%dを けす？ もどせない\nE：けす　　D：やめる" % _slot
		_slot_foot.position.y = 170
		_slot_foot.add_theme_constant_override("line_spacing", -4)
		_slot_foot.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42))
	else:
		_slot_foot.text = "E・A：決定　S：けす　D：もどる"
		_slot_foot.position.y = 184
		_slot_foot.add_theme_color_override("font_color", Color(0.6, 0.6, 0.66))


## セーブデータを選ぶ画面を開く・とじる
func _show_slots(on: bool) -> void:
	_slots.visible = on
	_asking = false
	if not on:
		_set_items()
	_refresh()


## そのセーブデータで遊びはじめる（データがあれば つづきから、からっぽなら はじめから）
func _start(slot: int) -> void:
	if not Game.load_game(slot):
		Game.new_game(slot)
	Game.move_stage(null, true)        # 画面が丸く閉じて、いまいるステージの札から始まる


func _slot_input(event: InputEvent) -> void:
	var accept := event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("attack")
	var back := event.is_action_pressed("roll") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")
	if _asking:
		# 「けす」は E だけ（A の連打で まちがって消さないように）
		if event.is_action_pressed("interact"):
			Game.delete_save(_slot)
			Game.sfx("ui", -4.0)
			_asking = false
		elif back or accept or event.is_action_pressed("heavy"):
			_asking = false
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("menu_down"):
		_slot = _slot % Game.SAVE_SLOTS + 1
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("menu_up"):
		_slot = (_slot - 2 + Game.SAVE_SLOTS) % Game.SAVE_SLOTS + 1
		Game.sfx("ui", -10.0)
	elif accept:
		_start(_slot)
		return
	elif event.is_action_pressed("heavy") and Game.has_save(_slot):
		_asking = true
		Game.sfx("ui", -10.0)
	elif back:
		_show_slots(false)
		return
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _help.visible:
		if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
			_help.visible = false
		return
	if _slots.visible:
		_slot_input(event)
		return
	if _setting and (event.is_action_pressed("roll") or event.is_action_pressed("ui_cancel")):
		_open_setting(false)
		return
	if event.is_action_pressed("ui_down") or event.is_action_pressed("menu_down"):
		_index = (_index + 1) % _items.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("menu_up"):
		_index = (_index - 1 + _items.size()) % _items.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("attack"):
		match _items[_index]["id"]:
			"continue":
				_start(Game.last_slot())
			"new":
				_start(1)
			"slots":
				_show_slots(true)
			"setting":
				_open_setting(true)
			"back":
				_open_setting(false)
			"help":
				_help.visible = true
			"voice":
				# 声を 男性 → 女性 → なし と変える（変えるたびに、ためしに1つ鳴る）
				Game.next_voice()
				_set_items()
			"level":
				Game.next_difficulty()
				_set_items()
			"keys":
				Game.toggle_key_guide()
				_set_items()
			"air":
				# 光と空気の演出を つける／消す（重いときは消す）
				Game.toggle_air()
				_set_items()
		return
	elif _items[_index]["id"] == "voice" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
		Game.next_voice(-1 if (event.is_action_pressed("ui_left") or event.is_action_pressed("move_left")) else 1)
		_set_items()
		return
	elif _items[_index]["id"] == "level" and ["ui_left", "ui_right", "move_left", "move_right"].any(func(a): return event.is_action_pressed(a)):
		Game.next_difficulty(-1 if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left") else 1)
		_set_items()
		return
	_refresh()


## えらんでいる行のしるし（矢じり）を、文字の左に置く
func _process(_delta: float) -> void:
	if _cursor == null:
		_cursor = UiSkin.image(self, "cursor", Vector2.ZERO)
	_cursor.visible = _slots.visible and not _help.visible
	var sway := roundf(sin(Time.get_ticks_msec() / 160.0) * 1.2)
	if _slots.visible:
		var row := Vector2(14, 32 + (_slot - 1) * 46)
		_band.position = row + Vector2(-2, 0)
		_cursor.position = _slots.position + row + Vector2(2 + sway, 6)
	elif _rows.visible:
		_rows.queue_redraw()


## 「設定」の中に入る／もどる
func _open_setting(on: bool) -> void:
	_setting = on
	_index = 0
	_set_items()
	if not on:
		_index = _items.find_custom(func(it): return it["id"] == "setting")
		_refresh()
	Game.sfx("ui", -8.0)


## メニューの行：字だけ。えらんでいる行は 金色になり、両わきに小さな ひし形と 細い線
func _draw_rows() -> void:
	for i in _items.size():
		var hot := i == _index
		var w := UiSkin.width(_items[i]["label"], UiSkin.FS)
		var y := ROW_Y + i * ROW_H
		UiSkin.text(_rows, Vector2(240 - w * 0.5, y), _items[i]["label"], Color(1.0, 0.86, 0.55) if hot else Color(0.80, 0.77, 0.76), UiSkin.FS)
		if hot:
			var k := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 260.0)
			for side in [-1.0, 1.0]:
				var x: float = 240.0 + side * (w * 0.5 + 12.0)
				UiSkin.gem(_rows, Vector2(x, y + 9.5))
				for n in 12:
					_rows.draw_rect(Rect2(x + side * (6.0 + n * 3.0) - (3.0 if side < 0 else 0.0), y + 9.0, 3, 1), Color(0.93, 0.76, 0.42, (1.0 - n / 12.0) * 0.7 * k))
