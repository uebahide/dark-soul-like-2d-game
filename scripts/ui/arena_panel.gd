class_name ArenaPanel
extends CanvasLayer
## 格闘場の画面：右のボタン5つ、下の「いまの攻撃」の記録、7で開く「攻撃の数字」の画面

var arena: CombatArena
var open := false
var _view: Control
var _tab := 0
var _row := -1                 # -1 は タブ
var _spots: Array = []         # 押せる所 [Rect2, すること]

## 変えられる数字：[名前, 画面の言葉, 1回で変わる量, いちばん小さい, いちばん大きい, 書き方, 説明]
const ROWS := [
	["hit_from", "ふりかぶりの長さ", 0.01, 0.0, 1.5, "%.2f 秒", "ボタンを押してから、剣が当たり始めるまでの時間。短いほど すばやい。"],
	["hit_to", "当たり終わる時刻", 0.01, 0.02, 1.8, "%.2f 秒", "この時刻まで、剣に触れた敵に当たる。"],
	["time", "攻撃ぜんぶの長さ", 0.02, 0.1, 2.0, "%.2f 秒", "ふり終わって 動けるようになるまでの時間。剣をふる絵の速さも変わる。"],
	["power", "威力", 0.05, 0.0, 10.0, "%.2f 倍", "弱攻撃の1回目を 1.00 とした、ダメージの大きさ。"],
	["poise", "ひるませる力", 0.1, 0.0, 10.0, "%.1f", "大きいほど、敵がよろける。2.5 以上なら、かたい敵も よろける。"],
	["push", "踏みこみ", 10.0, -300.0, 600.0, "%.0f", "剣が当たる間に、前へ進む速さ。マイナスなら うしろへ下がる。"],
	["stamina", "使うスタミナ", 1.0, 0.0, 100.0, "%.0f", "1回ふるたびに へるスタミナの量。"],
	["reach", "横に届く長さ", 0.05, 0.3, 4.0, "%.2f 倍", "剣が当たる所の、横の広さ。"],
	["high", "上に届く高さ", 0.05, 0.3, 4.0, "%.2f 倍", "剣が当たる所の、足もとから上の高さ。"],
]
const TIMES := ["hit_from", "hit_to", "time"]
const C_WIND := Color(0.86, 0.70, 0.32)
const C_HIT := Color(0.92, 0.33, 0.24)
const C_BACK := Color(0.40, 0.50, 0.66)


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.draw.connect(_draw_view)


func _process(_delta: float) -> void:
	visible = open or (arena.inside and not get_tree().paused)
	if visible:
		_view.queue_redraw()


func open_numbers() -> void:
	open = true
	_row = -1
	for i in CombatArena.MOVES.size():
		if CombatArena.MOVES[i][0] == arena.last.get("id", ""):
			_tab = i
	layer = 45
	get_tree().paused = true


func close() -> void:
	open = false
	layer = 12
	get_tree().paused = false
	Game.sfx("ui", -6.0)


func _rows() -> Array:
	return ROWS.filter(func(r: Array) -> bool: return not (_move() == "plunge" and r[0] in TIMES + ["push"]))


func _move() -> String:
	return CombatArena.MOVES[_tab][0]


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for s in _spots:
			if (s[0] as Rect2).has_point(_view.get_local_mouse_position()):
				get_viewport().set_input_as_handled()
				s[1].call()
				return
	if not open:
		return
	if event.is_action_pressed("ui_left", true):
		_side(-1)
	elif event.is_action_pressed("ui_right", true):
		_side(1)
	elif event.is_action_pressed("ui_down", true):
		_pick(mini(_row + 1, _rows().size() - 1))
	elif event.is_action_pressed("ui_up", true):
		_pick(maxi(_row - 1, -1))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_7, KEY_ESCAPE, KEY_ENTER]:
			close()
		elif event.physical_keycode == KEY_0:
			_reset()
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()      # 開いている間は、ほかの画面のキーを効かせない


func _pick(r: int) -> void:
	_row = r
	Game.sfx("ui", -10.0)


func _side(by: int) -> void:
	if _row < 0:
		_tab = posmod(_tab + by, CombatArena.MOVES.size())
		Game.sfx("ui", -8.0)
	else:
		_change(_row, by)


func _change(i: int, by: int) -> void:
	_row = i
	var r: Array = _rows()[i]
	var id := _move()
	var low: float = r[3]
	var high: float = r[4]
	# 時刻の順番（当たり始め → 当たり終わり → ぜんぶ）が 入れかわらないように
	match r[0]:
		"hit_from": high = CombatArena.number(id, "hit_to") - 0.02
		"hit_to":
			low = CombatArena.number(id, "hit_from") + 0.02
			high = CombatArena.number(id, "time")
		"time": low = CombatArena.number(id, "hit_to")
	CombatArena.set_number(id, r[0], snappedf(clampf(CombatArena.number(id, r[0]) + by * float(r[2]), low, high), 0.01))
	Game.sfx("ui", -10.0)


func _reset() -> void:
	CombatArena.tuned.erase(_move())
	CombatArena.use_numbers(true)
	CombatArena.store()
	Game.sfx("ui", -4.0)


# ---------- 絵 ----------
func _draw_view() -> void:
	_spots = []
	if open:
		_draw_numbers()
	else:
		_draw_buttons()
		if arena._player == null or not is_instance_valid(arena._player.interact_target):      # 「E：◯◯」の言葉と 重ならないように
			_draw_record()


func _draw_buttons() -> void:
	var a := arena
	var speed: String = ["ふつう", "半分", "4分の1", "10分の1"][a.slow]
	var list := [[4, "相手", CombatArena.FOES[a.foe][0]], [5, "当たる所", "見せる" if a.boxes else "かくす"], [6, "速さ", speed], [7, "攻撃の数字", "変える"], [8, "体力", "へらない" if a.easy else "へる"]]
	var y := 46.0
	for b in list:
		var r := Rect2(362, y, 114, 19)
		_view.draw_rect(r, Color(0.05, 0.045, 0.06, 0.72))
		_view.draw_rect(r, UiSkin.C_LINE, false, 1.0)
		UiSkin.text(_view, r.position + Vector2(5, 2), str(b[0]), UiSkin.C_KEY, UiSkin.FS_S)
		UiSkin.text(_view, r.position + Vector2(16, 2), b[1], UiSkin.C_TEXT, UiSkin.FS_S)
		UiSkin.text_right(_view, r.position + Vector2(109, 2), b[2], UiSkin.C_GOLD, UiSkin.FS_S)
		_spots.append([r, a.press.bind(b[0])])
		y += 21.0


func _name_of(id: String) -> String:
	for m in CombatArena.MOVES:
		if m[0] == id:
			return m[1]
	return ""


## 攻撃の時間の帯：黄＝ふりかぶり、赤＝当たる、青＝もどり
func _band(r: Rect2, id: String, t := -1.0) -> void:
	var from := float(Player.ATTACKS[id]["hit_from"])
	var to := float(Player.ATTACKS[id]["hit_to"])
	var all := float(Player.ATTACKS[id]["time"])
	var x := r.position.x
	for part in [[from, C_WIND], [to - from, C_HIT], [all - to, C_BACK]]:
		var w: float = r.size.x * part[0] / all
		_view.draw_rect(Rect2(x, r.position.y, w, r.size.y), part[1])
		x += w
	_view.draw_rect(r, Color(0.05, 0.04, 0.05), false, 1.0)
	if t >= 0.0:
		_view.draw_rect(Rect2(r.position.x + r.size.x * minf(t / all, 1.0) - 1.0, r.position.y - 3, 2, r.size.y + 6), Color.WHITE)


func _draw_record() -> void:
	var box := Rect2(112, 202, 268, 64)
	_view.draw_rect(box, Color(0.05, 0.045, 0.06, 0.78))
	_view.draw_rect(box, UiSkin.C_LINE, false, 1.0)
	var at := box.position
	if arena.last.is_empty():
		UiSkin.text_center(_view, at + Vector2(134, 14), "剣をふると、ここに記録が出る", UiSkin.C_TEXT)
		UiSkin.text_center(_view, at + Vector2(134, 34), "7 を押すと、攻撃の数字を変えられる", UiSkin.C_DIM, UiSkin.FS_S)
		return
	var l := arena.last
	var id: String = l["id"]
	UiSkin.text(_view, at + Vector2(7, 2), _name_of(id), UiSkin.C_GOLD)
	var hit := "まだ当たっていない" if l["hits"] == 0 else "ダメージ %d" % roundi(l["damage"])
	UiSkin.text_right(_view, at + Vector2(261, 2), hit, UiSkin.C_TEXT if l["hits"] > 0 else UiSkin.C_DIM)
	if id != "plunge":
		var a: Dictionary = Player.ATTACKS[id]
		_band(Rect2(at + Vector2(7, 21), Vector2(254, 6)), id, l["t"])
		var x := at.x + 7
		for p in [["ふりかぶり %.2f秒" % a["hit_from"], C_WIND], ["当たる %.2f秒" % (a["hit_to"] - a["hit_from"]), C_HIT.lightened(0.25)], ["もどり %.2f秒" % (a["time"] - a["hit_to"]), C_BACK.lightened(0.3)]]:
			x += UiSkin.text(_view, Vector2(x, at.y + 30), p[0], p[1], UiSkin.FS_S) + 10
	var c := arena.chain
	if c["hits"] > 0:
		var span: float = maxf(c["to"] - c["from"], 0.0)
		var s := "続けて %d回　合計ダメージ %d" % [c["hits"], roundi(c["damage"])]
		if c["hits"] > 1 and span > 0.05:
			s += "　1秒あたり %d" % roundi(c["damage"] / span)
		UiSkin.text(_view, at + Vector2(7, 46), s, UiSkin.C_TEXT, UiSkin.FS_S)


func _draw_numbers() -> void:
	_view.draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.028, 0.04, 0.94))
	UiSkin.text(_view, Vector2(14, 5), "攻撃の数字", UiSkin.C_GOLD, UiSkin.FS_L)
	UiSkin.text_right(_view, Vector2(466, 9), "変えた数字は、格闘場の中だけで使われる", UiSkin.C_DIM, UiSkin.FS_S)
	# タブ
	var w := 90.0
	for i in CombatArena.MOVES.size():
		var r := Rect2(14 + i * (w + 0.5), 28, w - 3, 18)
		var on := i == _tab
		_view.draw_rect(r, Color(0.30, 0.20, 0.10, 0.9) if on else Color(0.10, 0.09, 0.11))
		_view.draw_rect(r, UiSkin.C_GOLD if on and _row < 0 else UiSkin.C_LINE, false, 1.0)
		var mark := "＊" if not CombatArena.tuned.get(CombatArena.MOVES[i][0], {}).is_empty() else ""
		UiSkin.text_center(_view, r.position + Vector2(r.size.x / 2, 2), mark + CombatArena.MOVES[i][1], UiSkin.C_TEXT if on else UiSkin.C_DIM, UiSkin.FS_S)
		_spots.append([r, func() -> void:
			_tab = i
			_pick(-1)])
	var id := _move()
	var y := 52.0
	if id != "plunge":
		_band(Rect2(14, y + 1, 450, 8), id)
		for p in [[14.0, "ふりかぶり", C_WIND], [84.0, "当たる", C_HIT.lightened(0.25)], [130.0, "もどり", C_BACK.lightened(0.3)]]:
			UiSkin.text(_view, Vector2(p[0], y + 10), p[1], p[2], UiSkin.FS_S)
	y = 77.0
	var rows := _rows()
	_row = mini(_row, rows.size() - 1)
	for i in rows.size():
		var r: Array = rows[i]
		var line := Rect2(14, y, 452, 17)
		if i == _row:
			_view.draw_rect(line, Color(0.30, 0.20, 0.10, 0.75))
		var v := CombatArena.number(id, r[0])
		var old := CombatArena.first(id, r[0])
		var same := is_equal_approx(v, old)
		UiSkin.text(_view, Vector2(22, y + 1), r[1], UiSkin.C_TEXT)
		UiSkin.text_center(_view, Vector2(238, y + 1), r[5] % v, UiSkin.C_TEXT if same else UiSkin.C_GOLD)
		for s in [[186.0, "◀", -1], [290.0, "▶", 1]]:
			var hit := Rect2(s[0] - 10, y, 20, 17)
			var p := Vector2(s[0], y + 8.5)
			var d := float(s[2])
			_view.draw_colored_polygon(PackedVector2Array([p + Vector2(4 * d, 0), p + Vector2(-3 * d, -4.5), p + Vector2(-3 * d, 4.5)]), UiSkin.C_GOLD if i == _row else UiSkin.C_LINE)
			_spots.append([hit, _change.bind(i, s[2])])
		if not same:
			UiSkin.text(_view, Vector2(318, y + 2), "はじめの数字 " + r[5] % old, UiSkin.C_DIM, UiSkin.FS_S)
		y += 17.5
	var tip: String = "左右の矢印で、見る攻撃を選ぶ。下の矢印で、数字へ移る。" if _row < 0 else rows[_row][6]
	UiSkin.text(_view, Vector2(22, 236), tip, UiSkin.C_TEXT, UiSkin.FS_S)
	for b in [[14.0, 150.0, "7　閉じて、剣をふる", close], [172.0, 190.0, "0　この攻撃を はじめの数字にもどす", _reset]]:
		var r := Rect2(b[0], 251, b[1], 17)
		_view.draw_rect(r, Color(0.10, 0.09, 0.11))
		_view.draw_rect(r, UiSkin.C_LINE, false, 1.0)
		UiSkin.text_center(_view, r.position + Vector2(r.size.x / 2, 1.5), b[2], UiSkin.C_KEY, UiSkin.FS_S)
		_spots.append([r, b[3]])
