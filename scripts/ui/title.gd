extends Control
## タイトル画面。ゲームの名前は下の GAME_TITLE を書きかえる。

const GAME_TITLE := "暗い城"
const SUBTITLE := "（仮題）"

var _items: Array[Dictionary] = []
var _labels: Array[Label] = []
var _index := 0
var _help: Panel


func _ready() -> void:
	Game.play_music("music_castle")
	_items = [{"id": "new", "label": "はじめから"}]
	if Game.has_save():
		_items.insert(0, {"id": "continue", "label": "つづきから"})
	_items.append({"id": "help", "label": "操作方法"})
	_build()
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
	_text(self, 108, SUBTITLE, 16, Color(0.93, 0.76, 0.42))
	for i in _items.size():
		_labels.append(_text(self, 150 + i * 22, "", 16, Color.WHITE))
	_text(self, 244, "↑↓：えらぶ　　E・A：決定", 16, Color(0.6, 0.6, 0.66))

	_help = Panel.new()
	_help.position = Vector2(100, 40)
	_help.size = Vector2(280, 196)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.09, 0.96)
	sb.border_color = Color(0.5, 0.42, 0.28)
	sb.set_border_width_all(1)
	_help.add_theme_stylebox_override("panel", sb)
	_help.visible = false
	add_child(_help)
	var l := Label.new()
	l.position = Vector2(16, 10)
	l.text = "移動　　　左右キー
ジャンプ　↑／スペース
降りる　　↓ 長押し
攻撃 A　　強攻撃 S
回避 D　　走る シフト／C
防御　　　W（押している間）
回復 Q　　調べる E\n一時停止　Esc"
	l.add_theme_constant_override("line_spacing", -4)
	_help.add_child(l)


func _refresh() -> void:
	for i in _items.size():
		_labels[i].text = ("＞ " if i == _index else "") + _items[i]["label"]
		_labels[i].add_theme_color_override("font_color", Color(0.93, 0.76, 0.42) if i == _index else Color(0.8, 0.8, 0.84))


func _unhandled_input(event: InputEvent) -> void:
	if _help.visible:
		if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
			_help.visible = false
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
				Game.load_game()
				Game.reload_level()
			"new":
				Game.new_game()
				Game.reload_level()
			"help":
				_help.visible = true
		return
	_refresh()
