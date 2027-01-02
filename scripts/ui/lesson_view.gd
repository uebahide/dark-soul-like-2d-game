class_name LessonView
extends CanvasLayer
## 操作の説明を見せる。時間は止まる。
## 　LessonView.pop(親, "attack")  … 初めての時に出る窓（動画・ボタン・みじかい文）
## 　LessonView.book(親)           … 一覧（左）と動画（右）。一時停止とタイトルの「操作方法」から

signal closed

const C_BG := Color(0.035, 0.03, 0.055)
const ROW := 15.0
const SHOW := 13               ## 一覧に一度に見える行の数
const CREDIT := ["credit", "作者の名前", "help", [], ""]
const CREDIT_TEXT := "主人公の声の録音：SkyRae\n（CC BY 3.0、OpenGameArt）。加工あり\n\nボタンの形：Lorc・Delapouite・DarkZaitzev\n（CC BY 3.0、game-icons.net）。加工あり"

static var now: LessonView = null      ## いま出ている窓（hud.gd はこの間 キーを受けない）

var _list := false
var _items: Array = []
var _i := 0
var _top := 0.0
var _t := 0.0                          # 出してからの時間
var _a := 0.0
var _leaving := false
var _was_paused := false
var _c: Control
var _v: VideoStreamPlayer


static func pop(parent: Node, id: String) -> LessonView:
	var w := LessonView.new()
	w._items = [Lessons.LIST[Lessons.index_of(id)]]
	parent.add_child(w)
	return w


static func book(parent: Node, id := "") -> LessonView:
	var w := LessonView.new()
	w._list = true
	w._items = Lessons.LIST.filter(func(l): return Lessons.clip(l[0]) != null)
	w._items.append(CREDIT)
	for i in w._items.size():
		if w._items[i][0] == id:
			w._i = i
	parent.add_child(w)
	return w


func _ready() -> void:
	now = self
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_c = Control.new()
	_c.size = Vector2(480, 270)
	_c.draw.connect(_paint)
	add_child(_c)
	_v = VideoStreamPlayer.new()
	_v.expand = true
	_v.loop = true
	_v.volume_db = -80.0
	_v.position = _screen().position
	_v.size = _screen().size
	add_child(_v)
	_turn()
	Game.sfx("ui", -4.0)


func _exit_tree() -> void:
	if now == self:
		now = null


## 動画の場所
func _screen() -> Rect2:
	return Rect2(184, 40, 264, 148.5) if _list else Rect2(116, 34, 248, 139.5)


func _turn() -> void:
	_v.stream = Lessons.clip(_items[_i][0]) if _items[_i][0] != "credit" else null
	_v.visible = _v.stream != null
	if _v.stream != null:
		_v.play()


func _process(delta: float) -> void:
	_t += delta
	_a = move_toward(_a, 0.0 if _leaving else 1.0, delta * 7.0)
	_v.modulate.a = _a
	_top = lerpf(_top, clampf(_i - SHOW / 2, 0, maxi(0, _items.size() - SHOW)), 1.0 - exp(-14.0 * delta))
	if _leaving and _a <= 0.0:
		get_tree().paused = _was_paused
		closed.emit()
		queue_free()
		return
	_c.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	if not event.is_pressed():
		return            # キーを はなした知らせは 通す（押しっぱなしに ならないように）
	get_viewport().set_input_as_handled()
	if _leaving or _t < (0.25 if _list else 0.7):      # 戦いの最中の連打で、読む前に消えないように
		return
	var ok: bool = ["interact", "ui_accept", "attack"].any(func(k): return event.is_action_pressed(k))
	if _list:
		if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
			_move(1)
		elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
			_move(-1)
		elif event.is_action_pressed("roll") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_close()
		elif ok and not event.is_echo():
			_move(1)
	elif (ok and not event.is_echo()) or event.is_action_pressed("pause"):
		_close()


func _move(step: int) -> void:
	_i = posmod(_i + step, _items.size())
	_turn()
	Game.sfx("ui", -10.0)


func _close() -> void:
	_leaving = true
	Game.sfx("ui", -6.0)


func _paint() -> void:
	_c.modulate.a = _a
	_c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.01, 0.02, 0.97 if _list else 0.72))
	var it: Array = _items[_i]
	var s := _screen()
	if _list:
		UiSkin.text(_c, Vector2(20, 8), "操作方法", UiSkin.C_GOLD, UiSkin.FS_L)
		UiSkin.rule(_c, Vector2(16, 32), 448.0)
		_rows()
		_c.draw_rect(Rect2(170, 40, 1, 200), Color(UiSkin.C_LINE, 0.5))
	else:
		_c.draw_style_box(UiSkin.panel_box(), Rect2(58, 4, 364, 250))
		UiSkin.text_center(_c, Vector2(240, 9), it[1], UiSkin.C_GOLD, UiSkin.FS_L)
	if it[0] == "credit":
		var cy := s.position.y + 10.0
		for line in CREDIT_TEXT.split("\n"):
			UiSkin.text(_c, Vector2(s.position.x, cy), line, UiSkin.C_TEXT, UiSkin.FS_S)
			cy += 18.0
	else:
		# 動画の わく
		_c.draw_rect(s.grow(2.0), Color(0, 0, 0))
		_c.draw_rect(s.grow(2.0), Color(0.72, 0.58, 0.34), false, 1.0)
		# 押すボタン（まん中にならべる）
		var y := s.end.y + 7.0
		var w := 0.0
		for b in it[3]:
			w += UiSkin.button_width(b[0], b[1]) + 5.0
		var x := s.get_center().x - (w - 5.0) * 0.5
		for b in it[3]:
			x = UiSkin.button(_c, Vector2(x, y), b[0], b[1], true, UiSkin.FS_S, it[2] if it[3].size() == 1 else "")
		y += 21.0 if not it[3].is_empty() else 2.0
		for line in _wrap(it[4], s.size.x + (26.0 if _list else 100.0)):
			UiSkin.text_center(_c, Vector2(s.get_center().x, y + (5.0 if _list else 3.0)), line, Color(0.94, 0.91, 0.85), UiSkin.FS_S)
			y += 15.0
	if _list:
		var x := UiSkin.button(_c, Vector2(16, 250), "上下", "えらぶ")
		UiSkin.button(_c, Vector2(x, 250), "D", "もどる")
	else:
		var w := UiSkin.button_width("E", "とじる")
		UiSkin.button(_c, Vector2(240 - w * 0.5, 246), "E", "とじる", _t > 0.7)


## 左の一覧
func _rows() -> void:
	for i in _items.size():
		var k := i - _top
		if k < -0.6 or k > SHOW - 0.4:
			continue
		var y := 40.0 + k * ROW
		var hot := i == _i
		if hot:
			_c.draw_rect(Rect2(16, y, 148, ROW - 1.0), Color(0.30, 0.22, 0.10, 0.9))
			_c.draw_rect(Rect2(16, y, 1.5, ROW - 1.0), UiSkin.C_GOLD)
		_c.draw_texture_rect(UiSkin.button_art(_items[i][2]), Rect2(21, y, 14, 14), false, Color(1.3, 1.25, 1.1) if hot else Color(0.75, 0.75, 0.75))
		UiSkin.text(_c, Vector2(40, y - 1.0), _items[i][1], Color(1.0, 0.88, 0.6) if hot else Color(0.78, 0.75, 0.72), UiSkin.FS_S, 0)
	var n := _items.size()
	var h := SHOW * ROW
	_c.draw_rect(Rect2(166, 40, 1.5, h), Color(1, 1, 1, 0.08))
	_c.draw_rect(Rect2(166, 40 + h * _top / n, 1.5, h * SHOW / n), Color(UiSkin.C_GOLD, 0.7))


## 長い文を、はばに合わせて折り返す（空白の所で切る）
func _wrap(text: String, width: float) -> Array:
	var out := []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if line != "" and UiSkin.width(t, UiSkin.FS_S) > width:
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out
