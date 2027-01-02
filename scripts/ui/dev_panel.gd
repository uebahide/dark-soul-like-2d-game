extends CanvasLayer
## 開発パネル（ためすための道具）。F2 か 数字の2 で開く／閉じる。Game.DEV_MODE が true のときだけ使える。【開発室担当のファイル】
##   1（F1）＝開発室へ行く　2（F2）＝このパネル　3（F3）＝マップワープ
##   9＝時間を止める・1コマ進める　0＝（止まっている時）動かす／（ふつうの時）前に出した敵を もう一度出す
## 操作：左右でページ、上下で物をえらぶ、決定（Enter・E・A）で使う。数字や「する／しない」は 左右で変える。さわっても押せる。
## ページの中身は dev_items.gd（敵や装備は、ゲームの表から自動でならぶ）。「新しい物」の一覧は scripts/core/dev_news.gd。

const ENEMY_DIR := "res://scenes/enemies/"
const SPEEDS := [1.0, 0.5, 0.25, 0.1]
const TOP := 32.0              ## 一覧の上のはし
const BOTTOM := 211.0          ## 一覧の下のはし
const ROW := 17.0
const DEV_MARK := "dev_session"        ## Game.collected に入れるしるし：開発の道具を使ったあとの記録

# ---- パネルで変える状態 ----
var count := 1                 # 一度に出す敵の数
var pick_place := false        # 敵を出す場所を マップでえらぶか
var elite := false             # 強敵にして出すか
var endless := false           # スタミナとMPを へらさない
var boxes := false             # 当たる所を見せる
var numbers := false           # 数字を見せる
var clean := false             # 画面の案内を消す
var still := false             # 敵を動かさない
var undying := false           # 敵を倒れなくする
var frozen := false            # 時間を止めているか

var _view: Control             # パネルの絵
var _over: Control             # 遊んでいる時に出す物（数字・しるし・止めた時のボタン）
var _open := false
var _page := 0
var _items: Array = []
var _rows: Array = []          # 画面の行：[見出し] か [物の番号, 物の番号]
var _sel := -1                 # えらんでいる物（-1 は ページの行）
var _scroll := 0
var _kept_sel := {}            # ページごとの、前にえらんでいた物
var _spots: Array = []         # さわれる所 [Rect2, すること]
var _pics := {}
var _sure := ""                # 2回押しの、1回目を押した物
var _last: Array = []          # 前に出した敵 [[シーンの道], 場所]
var _mine: Array = []          # パネルで出した敵
var _then: Callable            # ステージを読み直したあとに すること
var _box_node: HitBoxes
var _seen_scene: Node
var _stepping := false
var _step_n := 0
# ---- マップで場所を選ぶ ----
var _picking := false
var _pick_action: Callable
var _pick_ui: Control
var _pick_label: Label
var _cam: Camera2D


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_over = _canvas(_draw_over)
	_view = _canvas(_draw_view)
	_view.visible = false
	_build_pick()


func _canvas(f: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(f)
	return c


func is_open() -> bool:
	return _open


func _level() -> Level:
	return get_tree().current_scene as Level


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _process(delta: float) -> void:
	# ステージに入った直後に、場所選びを始める
	if Game.dev_pick_on_load and _level() != null and _player() != null:
		Game.dev_pick_on_load = false
		_start_pick(_warp, "入る場所をえらぶ")
	if _picking:
		_move_pick(delta)
	var scene := get_tree().current_scene
	if scene != _seen_scene and _level() != null and _player() != null:
		_seen_scene = scene
		_mine = []
		Engine.time_scale = Game.base_speed
		if _then.is_valid():
			_arrived()
	_keep_up()
	if _open:
		_view.queue_redraw()
	_over.visible = not _open and not _picking and _level() != null
	_over.queue_redraw()


## ステージに着いた：地面の当たりが できるのを少し待って、頼まれていたことをする
func _arrived() -> void:
	var f := _then
	_then = Callable()
	for i in 3:
		await get_tree().physics_frame
	if _level() != null and _player() != null:
		f.call()


## 「する」にしてある物を、毎コマ 保つ
func _keep_up() -> void:
	var p := _player()
	if p != null:
		if Game.dev_invincible:
			p._invincible = maxf(p._invincible, 0.5)
		if endless and p.state != Player.State.DEAD:
			p.stamina = Game.max_stamina()
			Game.mp = Game.max_mp()
	if still or undying:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy and e.state != Enemy.State.DEAD:
				if undying:
					e.hp = maxf(e.hp, e.max_hp)
				if still and e.is_physics_processing() and e._home_set:
					e.set_physics_process(false)
					e.set_meta("dev_still", true)
	var lv := _level()
	if lv == null:
		return
	if clean and lv.hud.visible:
		lv.hud.visible = false
		lv.set_meta("dev_clean", true)
	elif not clean and lv.has_meta("dev_clean"):
		lv.remove_meta("dev_clean")
		lv.hud.visible = true
	if boxes and not is_instance_valid(_box_node):
		_box_node = HitBoxes.new()
		lv.add_child(_box_node)
	elif not boxes and is_instance_valid(_box_node):
		_box_node.queue_free()
		_box_node = null


func _move_pick(delta: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		_picking = false
		_pick_ui.visible = false
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var speed := 900.0 if Input.is_key_pressed(KEY_SHIFT) else 420.0
	var b := _level()._bounds
	var pos := _cam.global_position + dir * speed * delta
	_cam.global_position = Vector2(clampf(pos.x, b.position.x, b.end.x), clampf(pos.y, b.position.y, b.end.y))


# ---------------------------------------------------------------- キーと さわる操作
func _input(event: InputEvent) -> void:
	if _picking:
		_pick_input(event)
		return
	if event is InputEventMouseButton and event.pressed and (_open or frozen):
		if event.button_index == MOUSE_BUTTON_LEFT:
			_touch(_view.get_local_mouse_position())
		elif _open and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_step(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if _open:
		_panel_input(event)
		return
	if not (event is InputEventKey and event.pressed) or _level() == null:
		return
	var free: bool = frozen or not get_tree().paused
	var k: int = event.physical_keycode
	if k == KEY_9 and free:                       # 押しっぱなしで、続けて進む
		get_viewport().set_input_as_handled()
		if frozen:
			step_frame()
		elif not event.echo:
			freeze()
		return
	if event.echo or not free:
		if frozen:
			get_viewport().set_input_as_handled()
		return
	if k in [KEY_F3, KEY_3]:
		get_viewport().set_input_as_handled()
		_start_pick(_warp, "マップワープ：行く場所をえらぶ")
	elif k in [KEY_F2, KEY_2]:
		get_viewport().set_input_as_handled()
		open()
	elif frozen:                                  # 止まっている間は、一時停止などに キーを渡さない
		get_viewport().set_input_as_handled()
		if k in [KEY_0, KEY_ESCAPE]:
			thaw()
	elif k == KEY_0 and not _last.is_empty():
		get_viewport().set_input_as_handled()
		again()


## 開いている間は、ほかの画面（一時停止など）にキーを渡さない
func _unhandled_key_input(_event: InputEvent) -> void:
	if _open or _picking:
		get_viewport().set_input_as_handled()


func _panel_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction):
		return
	var key: int = event.physical_keycode if event is InputEventKey else 0
	if event.is_pressed():
		if key in [KEY_F2, KEY_2, KEY_ESCAPE] and not event.is_echo():
			close()
		elif key in [KEY_F3, KEY_3] and not event.is_echo():
			_start_pick(_warp, "マップワープ：行く場所をえらぶ")
		elif key == KEY_Q:
			turn_page(-1)
		elif key == KEY_W:
			turn_page(1)
		elif event.is_action_pressed("ui_up", true):
			_step(-1)
		elif event.is_action_pressed("ui_down", true):
			_step(1)
		elif event.is_action_pressed("ui_left", true):
			_side(-1)
		elif event.is_action_pressed("ui_right", true):
			_side(1)
		elif not event.is_echo() and (key in [KEY_E, KEY_A] or event.is_action_pressed("ui_accept")):
			_use()
	get_viewport().set_input_as_handled()


func _touch(at: Vector2) -> void:
	for i in range(_spots.size() - 1, -1, -1):
		if (_spots[i][0] as Rect2).has_point(at):
			_spots[i][1].call()
			return


func open() -> void:
	if _level() == null:
		return
	_open = true
	_view.visible = true
	get_tree().paused = true
	_load_page()
	Game.sfx("ui", -6.0)


func close() -> void:
	if not _open:
		return
	_kept_sel[_page] = _sel
	_open = false
	_view.visible = false
	if not _picking:
		get_tree().paused = frozen


func turn_page(by: int) -> void:
	show_page(posmod(_page + by, DevItems.PAGES.size()))


func show_page(i: int) -> void:
	_kept_sel[_page] = _sel
	_page = i
	_load_page()
	Game.sfx("ui", -8.0)


func _load_page() -> void:
	_items = DevItems.build(DevItems.PAGES[_page][2], self)
	_rows = []
	var cols := 1
	for i in _items.size():
		if _items[i].has("h"):
			cols = _items[i]["cols"]
			_rows.append([i])
		elif cols == 2 and not _rows.is_empty() and _rows[-1].size() == 1 and not _items[_rows[-1][0]].has("h") and _items[_rows[-1][0]].get("two", false):
			_rows[-1].append(i)
			_items[i]["two"] = true
		else:
			_items[i]["two"] = cols == 2
			_rows.append([i])
	_sel = _kept_sel.get(_page, -1)
	_scroll = 0
	_sure = ""
	_follow()


func _row_of(i: int) -> int:
	for r in _rows.size():
		if _rows[r].has(i):
			return r
	return -1


func _shown() -> int:
	return int((BOTTOM - TOP) / ROW)


func _follow() -> void:
	var r := _row_of(_sel)
	if r < 0:
		_scroll = 0
		return
	_scroll = clampi(_scroll, r - _shown() + 1, r)
	if r - 1 == _scroll - 1 and r > 0 and _items[_rows[r - 1][0]].has("h"):      # すぐ上の見出しも見せる
		_scroll = r - 1
	_scroll = clampi(_scroll, 0, maxi(0, _rows.size() - _shown()))


func _step(by: int) -> void:
	var r := _row_of(_sel)
	var c: int = _rows[r].find(_sel) if r >= 0 else 0
	r += by
	while r >= 0 and r < _rows.size() and _items[_rows[r][0]].has("h"):
		r += by
	if r >= _rows.size():
		return
	_sel = -1 if r < 0 else _rows[r][mini(c, _rows[r].size() - 1)]
	_sure = ""
	_follow()
	Game.sfx("ui", -12.0)


func _side(by: int) -> void:
	if _sel < 0:
		turn_page(by)
		return
	var it: Dictionary = _items[_sel]
	if it.has("s"):
		_act(it, it["s"].bind(by))
		return
	var row: Array = _rows[_row_of(_sel)]
	var c := row.find(_sel) + by
	if c >= 0 and c < row.size():
		_sel = row[c]
		_sure = ""
		Game.sfx("ui", -12.0)


func _use() -> void:
	if _sel < 0:
		_step(1)
		return
	var it: Dictionary = _items[_sel]
	if it.has("a"):
		_act(it, it["a"])
	else:
		_act(it, it["s"].bind(1))


## 物を使う。「調べる」のページのほかは、使う前に いまの冒険を とっておく
func _act(_it: Dictionary, f: Callable) -> void:
	if DevItems.PAGES[_page][2] != "watch":
		keep_save()
	Game.sfx("ui", -6.0)
	f.call()


func _tap(i: int) -> void:
	_sel = i
	_follow()
	_use()


func _tap_side(i: int, by: int) -> void:
	_sel = i
	_side(by)


# ---------------------------------------------------------------- パネルの絵
func _pic(path: String) -> Texture2D:
	if not _pics.has(path):
		_pics[path] = load(path) if ResourceLoader.exists(path) else null
		if _pics[path] == null and path.begins_with("res://assets/ui/foes/"):      # 顔の絵がない敵（ボス）は、立ち姿から作る
			var scene := ENEMY_DIR + path.get_file().get_basename() + ".tscn"
			var e: Node = load(scene).instantiate()
			_pics[path] = _icon_of(e)
			e.free()
	return _pics[path]


func _draw_view() -> void:
	_spots = []
	var c := _view
	c.draw_rect(Rect2(0, 0, 480, 270), Color(0.035, 0.03, 0.045, 0.95))
	var tabs := []
	var total := -5.0
	for pg in DevItems.PAGES:
		tabs.append([pg[0], pg[1]])
		total += UiSkin.button_width("", pg[0], UiSkin.FS_S) + 5.0
	UiSkin.tabs(c, 0.0, 480.0, 6.0, tabs, _page, "<", ">", 1.0 if _sel < 0 else 0.0)
	var x := roundf((480.0 - total) * 0.5)
	for i in tabs.size():
		var w := UiSkin.button_width("", tabs[i][0], UiSkin.FS_S)
		_spots.append([Rect2(x, 2, w, 24), show_page.bind(i)])
		x += w + 5.0
	var y := TOP
	for r in range(_scroll, mini(_rows.size(), _scroll + _shown())):
		_draw_row(_rows[r], y)
		y += ROW
	if _rows.size() > _shown():        # 右のはしの、いまの場所のしるし
		var h := BOTTOM - TOP
		c.draw_rect(Rect2(473, TOP, 2, h), Color(1, 1, 1, 0.08))
		c.draw_rect(Rect2(473, TOP + h * _scroll / _rows.size(), 2, h * _shown() / _rows.size()), UiSkin.C_LINE)
	UiSkin.rule(c, Vector2(8, 215), 464)
	var d := "左右でページをえらぶ。下を押すと、中の物をえらべる。"
	if _sel >= 0:
		d = _items[_sel]["d"]
	var ty := 219.0
	for line in _wrap(d, 452.0):
		UiSkin.text(c, Vector2(14, ty), line, UiSkin.C_TEXT, UiSkin.FS_S)
		ty += 14.0
	# 下のボタン（さわっても押せる）
	var bx := 12.0
	var keys := [["2", "とじる", close, "back"], ["3", "マップワープ", _start_pick.bind(_warp, "マップワープ：行く場所をえらぶ"), "walk"]]
	if _sel >= 0 and _items[_sel].has("s"):
		keys.push_front(["左右", "変える", _side.bind(1), "lr"])
	if _sel < 0 or _items[_sel].has("a"):
		keys.push_front(["E", "決定", _use, "ok"])
	for k in keys:
		var nx := UiSkin.button(c, Vector2(bx, 251), k[0], k[1], k[1] == "決定", UiSkin.FS_S, k[3])
		_spots.append([Rect2(bx, 249, nx - bx - 4, 20), k[2]])
		bx = nx + 3


func _wrap(s: String, w: float) -> Array:
	var out := [""]
	for ch in s:
		if UiSkin.width(out[-1] + ch, UiSkin.FS_S) > w and not ch in "。、）」":
			out.append("")
		out[-1] += ch
	return out.slice(0, 2)


func _draw_row(row: Array, y: float) -> void:
	var c := _view
	if _items[row[0]].has("h"):
		UiSkin.section(c, Vector2(10, y + 1), 458, _items[row[0]]["h"])
		return
	for k in row.size():
		var i: int = row[k]
		var it: Dictionary = _items[i]
		var two: bool = it["two"]
		var r := Rect2(10 + k * 231, y, 227 if two else 458, ROW - 1)
		var on := i == _sel
		if on:
			c.draw_rect(r, Color(0.34, 0.23, 0.10, 0.9))
			c.draw_rect(r, UiSkin.C_GOLD, false, 1.0)
		_spots.append([r, _tap.bind(i)])
		var x := r.position.x + 5
		if it.has("i"):
			var t := _pic(it["i"])
			if t != null:
				var s := t.get_size() * minf(15.0 / t.get_width(), 15.0 / t.get_height())
				c.draw_texture_rect(t, Rect2(Vector2(x + 8, y + 8) - s * 0.5, s), false)
			x += 20
		var mark: bool = it.has("on") and it["on"].call()
		var w := UiSkin.text(c, Vector2(x, y + 1), it["t"], UiSkin.C_GOLD if mark else UiSkin.C_TEXT, UiSkin.FS_S)
		if mark:
			UiSkin.gem(c, Vector2(x + w + 9, y + 8))
		if it.has("s"):
			for a in [[330.0, -1], [456.0, 1]]:
				var m := Vector2(a[0], y + 8)
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(4.5 * a[1], 0), m + Vector2(-2.5 * a[1], -4.5), m + Vector2(-2.5 * a[1], 4.5)]), UiSkin.C_GOLD if on else UiSkin.C_LINE)
				_spots.append([Rect2(a[0] - 14, y, 28, ROW), _tap_side.bind(i, a[1])])
			UiSkin.text_center(c, Vector2(393, y + 1), it["v"].call(), UiSkin.C_KEY, UiSkin.FS_S)
		elif it.has("v"):
			UiSkin.text_right(c, Vector2(r.end.x - 8, y + 1), it["v"].call() if _sure != it["t"] else "もう一度押す", UiSkin.C_DIM if _sure != it["t"] else UiSkin.C_KEY, UiSkin.FS_S)


# ---------------------------------------------------------------- 遊んでいる時に出す物
func _draw_over() -> void:
	if _open:
		return
	_spots = []
	if clean and not frozen:
		return
	var on := []
	if Game.dev_invincible: on.append("無敵")
	if endless: on.append("スタミナとMP へらない")
	if still: on.append("敵は動かない")
	if undying: on.append("敵は倒れない")
	if Game.dev_power != "": on.append("敵の強さ：" + DevItems.power_name(Game.dev_power))
	if not is_equal_approx(Game.base_speed, 1.0): on.append("速さ %.2f倍" % Game.base_speed)
	if not on.is_empty():
		UiSkin.text(_over, Vector2(108, 3), "　".join(on), UiSkin.C_KEY, UiSkin.FS_S)
	if frozen:
		var x := 112.0 + UiSkin.text(_over, Vector2(108, 17), "止めている（%dコマ）" % _step_n, UiSkin.C_KEY, UiSkin.FS_S)
		for b in [["9", "1コマ進める", step_frame, "ring"], ["0", "動かす", thaw, "start"]]:
			var nx := UiSkin.button(_over, Vector2(x, 15), b[0], b[1], b[0] == "9", UiSkin.FS_S, b[3])
			_spots.append([Rect2(x - 2, 11, nx - x + 2, 26), b[2]])
			x = nx + 4
	if numbers:
		_draw_numbers()


func _draw_numbers() -> void:
	var p := _player()
	if p == null:
		return
	var a: Dictionary = Player.ATTACKS.get(p._attack, {})
	var lines := ["場所 %.1f列 %.1f行" % [p.global_position.x / 16.0, p.global_position.y / 16.0], "速さ 横%d 縦%d" % [roundi(p.velocity.x), roundi(p.velocity.y)],
		"動き %s %.2f秒" % [{"FREE": "ふつう", "ROLL": "回避", "ATTACK": "攻撃", "GUARD": "防御", "HEAL": "回復", "HURT": "ひるみ", "DEAD": "倒れた", "REST": "休む", "LEDGE": "しがみつき"}.get(Player.State.keys()[p.state], "?"), p._t]]
	if p.state == Player.State.ATTACK and not a.is_empty():
		lines.append("%s　全部で%.2f秒" % [p._attack, a["time"]])
	var best: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.state != Enemy.State.DEAD and (best == null or absf(e.global_position.x - p.global_position.x) < absf(best.global_position.x - p.global_position.x)):
			best = e
	if best != null and absf(best.global_position.x - p.global_position.x) < 400.0:
		lines.append("")
		lines.append(best.display_name)
		lines.append("体力 %d／%d　間 %d" % [roundi(best.hp), roundi(best.max_hp), roundi(absf(best.global_position.x - p.global_position.x))])
		lines.append("動き %s %.2f秒" % [{"IDLE": "待ち", "CHASE": "近づく", "ATTACK": "攻撃", "RECOVER": "すき", "HURT": "ひるみ", "SPECIAL": "特別"}.get(Enemy.State.keys()[best.state], "?"), best._t])
		if best.state == Enemy.State.ATTACK and best._attack != null:
			lines.append("技 %s　威力 %d" % [best._attack.anim, roundi(best._attack.damage)])
	_over.draw_rect(Rect2(4, 76, 132, 6 + lines.size() * 13), Color(0.03, 0.03, 0.05, 0.72))
	for i in lines.size():
		UiSkin.text(_over, Vector2(9, 78 + i * 13), lines[i], UiSkin.C_TEXT, UiSkin.FS_S, 0)


# ---------------------------------------------------------------- マップで場所を選ぶ
## ゲームを止めたまま、カメラを引いてマップを見わたす。決定した場所を action に渡す
func _start_pick(action: Callable, text: String) -> void:
	var level := _level()
	var p := _player()
	if level == null or p == null:
		return
	close()
	_picking = true
	_pick_action = action
	get_tree().paused = true
	_cam = Camera2D.new()
	_cam.process_mode = Node.PROCESS_MODE_ALWAYS
	_cam.zoom = Vector2(0.5, 0.5)
	level.add_child(_cam)
	_cam.global_position = p.global_position
	_cam.make_current()
	_pick_label.text = "%s\n矢印：動かす　Enter／クリック：決定　Esc：やめる" % text
	_pick_ui.visible = true


func _pick_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode in [KEY_ESCAPE, KEY_F2, KEY_2, KEY_3]:
			_end_pick()
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			_confirm_pick(_cam.global_position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_confirm_pick(_cam.get_global_mouse_position())


func _confirm_pick(pos: Vector2) -> void:
	var action := _pick_action
	_end_pick()
	action.call(pos)


func _end_pick() -> void:
	_picking = false
	_pick_ui.visible = false
	var p := _player()
	if p != null:
		p.camera.make_current()
		p.camera.reset_smoothing()
	if _cam != null and is_instance_valid(_cam):
		_cam.queue_free()
	_cam = null
	get_tree().paused = frozen


## 選んだ場所を、壁の中ならその上へ、空中ならその下の床へ動かす（on_floor=false なら空中のまま）
func _snap(pos: Vector2, on_floor: bool) -> Vector2:
	var ground := _level().ground
	var cell := ground.local_to_map(ground.to_local(pos))
	var k := 0
	while ground.get_cell_source_id(cell) != -1 and k < 60:
		cell.y -= 1
		k += 1
	if on_floor:
		k = 0
		while ground.get_cell_source_id(cell + Vector2i(0, 1)) == -1 and k < 80:
			cell.y += 1
			k += 1
	var ts := ground.tile_set.tile_size
	return ground.to_global(Vector2(cell.x * ts.x + ts.x / 2.0, (cell.y + 1) * ts.y - (1.0 if on_floor else 8.0)))


func _warp(pos: Vector2) -> void:
	var p := _player()
	if p == null:
		return
	p.global_position = _snap(pos, true)
	p.velocity = Vector2.ZERO
	p.last_safe_pos = p.global_position
	p.camera.reset_smoothing()


func _stage_file(i: int) -> String:
	return "res://scenes/levels/stage%d_%s.tscn" % [i + 1, ["forest", "castle", "dungeon", "cathedral", "forge", "tomb"][i]]


func _go_stage(i: int) -> void:
	close()
	get_tree().paused = false
	Game.level_path = _stage_file(i)
	Game.checkpoint_id = ""
	Game.arrive_door = ""
	Game.dev_pick_on_load = true
	Game.reload_level()


func _build_pick() -> void:
	# 場所選びのときの表示（画面のまん中に十字）
	_pick_ui = Control.new()
	_pick_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pick_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick_ui.visible = false
	add_child(_pick_ui)
	for r in [Rect2(232, 134, 16, 2), Rect2(239, 127, 2, 16)]:
		var c := ColorRect.new()
		c.position = r.position
		c.size = r.size
		c.color = Color(1.0, 0.9, 0.3)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pick_ui.add_child(c)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.7)
	strip.size = Vector2(480, 38)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick_ui.add_child(strip)
	_pick_label = Label.new()
	_pick_label.position = Vector2(4, 0)
	_pick_label.add_theme_constant_override("line_spacing", -2)
	_pick_label.add_theme_font_size_override("font_size", 16)
	_pick_ui.add_child(_pick_label)


## 敵の絵（立ち姿の1コマ目）を、まわりの余白を切って 28×24 の小さなアイコンにする
func _icon_of(enemy: Node) -> Texture2D:
	var sprite := enemy.get_node_or_null("Visuals/Sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("idle"):
		return null
	var img := sprite.sprite_frames.get_frame_texture("idle", 0).get_image()
	if img == null:
		return null
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return null
	img = img.get_region(used)
	img.convert(Image.FORMAT_RGBA8)
	var k := minf(28.0 / used.size.x, 24.0 / used.size.y)
	var w := maxi(1, int(used.size.x * k))
	var h := maxi(1, int(used.size.y * k))
	img.resize(w, h, Image.INTERPOLATE_NEAREST if k >= 1.0 else Image.INTERPOLATE_BILINEAR)
	var canvas := Image.create(28, 24, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((28 - w) / 2, 24 - h))
	return ImageTexture.create_from_image(canvas)


## 敵のシーンの一覧（書き出したあとは「.remap」がつくので、それも見る）
func _enemy_paths() -> Array:
	var list := []
	for f in DirAccess.get_files_at(ENEMY_DIR):
		var name := f.trim_suffix(".remap")
		if name.ends_with(".tscn") and not list.has(ENEMY_DIR + name):
			list.append(ENEMY_DIR + name)
	list.sort()
	return list


# ---------------------------------------------------------------- 時間
func turn_speed(by: int) -> void:
	var i := 0
	for k in SPEEDS.size():
		if is_equal_approx(SPEEDS[k], Game.base_speed):
			i = k
	_speed(posmod(i + by, SPEEDS.size()))


func _speed(i: int) -> void:
	Game.base_speed = SPEEDS[i]
	Engine.time_scale = SPEEDS[i]
	for a in get_tree().current_scene.find_children("CombatArena", "", true, false):      # 格闘場の「速さ」と そろえる
		a.slow = i


func freeze() -> void:
	close()
	frozen = true
	_step_n = 0
	get_tree().paused = true


func thaw() -> void:
	frozen = false
	get_tree().paused = false


## 止まったまま、1コマ（60分の1秒）だけ進める
func step_frame() -> void:
	if _stepping or not frozen:
		return
	_stepping = true
	await get_tree().physics_frame
	get_tree().paused = false
	await get_tree().physics_frame
	get_tree().paused = frozen
	_step_n += 1
	_stepping = false


# ---------------------------------------------------------------- 敵
func turn_power(by: int) -> void:
	var all := [""]
	for lv in Game.travel_levels():
		var st: String = lv["path"].get_file().get_basename()
		if Game.power()["stages"].has(st):
			all.append(st)
	Game.dev_power = all[posmod(all.find(Game.dev_power) + by, all.size())]


## 敵を出す。paths＝シーンの道のならび（それぞれ count 体）
func summon(paths: Array) -> void:
	var p := _player()
	if _level() == null or p == null:
		return
	close()
	if pick_place:
		_start_pick(func(pos: Vector2) -> void: _summon_at(pos, paths), "敵を出す場所をえらぶ")
	else:
		_summon_at(p.global_position + Vector2(p.facing * 76.0, -24.0), paths)


func _summon_at(pos: Vector2, paths: Array) -> void:
	_last = [paths, pos]
	var n := 0
	for path in paths:
		for i in count:
			_mine.append(_spawn_at(_free_spot(pos, n), load(path)))
			n += 1


## 何体も出す時は、左右に少しずつ ずらす。かべの中になる時は ずらさない
func _free_spot(pos: Vector2, n: int) -> Vector2:
	var at := pos + Vector2(ceilf(n / 2.0) * 34.0 * (1.0 if n % 2 == 1 else -1.0), 0)
	var g := _level().ground
	return pos if g.get_cell_source_id(g.local_to_map(g.to_local(at))) != -1 else at


func _spawn_at(pos: Vector2, scene: PackedScene) -> Node2D:
	var e: Node2D = scene.instantiate()
	var flying: bool = e.get("flying") == true
	if elite and not e is Boss and "elite" in e:
		e.elite = true
	e.position = _level().get_node("Enemies").to_local(_snap(pos, not flying))
	_level().get_node("Enemies").add_child(e)
	if e is Boss:
		_start_boss(e)
	return e


## 出したボスと、すぐに戦えるようにする。戦う広さは、左右の かべまで
func _start_boss(b: Boss) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(b) or _level() == null:
		return
	var space := b.get_world_2d().direct_space_state
	var from := b.global_position + Vector2(0, -30)
	for s in [-1, 1]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(s * 420.0, 0), 1))
		var x: float = hit["position"].x - s * 24.0 if not hit.is_empty() else from.x + s * 420.0
		if s < 0: b.arena_left = x
		else: b.arena_right = x
	_level().hud.show_boss(b)
	Game.play_music(Level.BOSS_MUSIC.get(b.boss_id, _level().boss_music))
	b.died.connect(func(_e: Enemy) -> void:
		if _level() != null:
			_level().hud.hide_boss()
			Game.play_music(_level().music))
	b.start_fight()


func again() -> void:
	if _last.is_empty():
		Game.loot.emit("まだ 敵を出していない")
		return
	close()
	_clear_mine()
	_summon_at(_last[1], _last[0])


## パネルで出した敵だけを消す
func _clear_mine() -> void:
	var had_boss := false
	for e in _mine:
		if is_instance_valid(e):
			had_boss = had_boss or e is Boss
			e.queue_free()
	_mine = []
	if had_boss:
		_level().hud.hide_boss()
		Game.play_music(_level().music)


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	_mine = []
	var level := _level()
	if level != null:
		level.hud.hide_boss()
		Game.play_music(level.music)
	close()


func half_hp() -> void:
	undying = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e is TrainingDummy and e.hp > e.max_hp * 0.49:
			e.hp = e.max_hp * 0.49
			e.hp_changed.emit()
	close()


# ---------------------------------------------------------------- 装備・サブ武器・魔法
func wear(id: String) -> void:
	if not Game.owned.has(id):
		Game.owned.append(id)
	Game.toggle_equip(id)
	_hp_in_range()


func strip_gear() -> void:
	Game.equipped = {}
	Game.stats_changed.emit()
	Game.equipment_changed.emit()
	_hp_in_range()


func accessory_slots(by: int) -> void:
	Game.accessory_slots = clampi(Game.accessory_slots + by, 1, 3)
	for s in Game.ACCESSORY_SLOTS.slice(Game.accessory_slots):
		Game.equipped.erase(s)
	Game.stats_changed.emit()
	Game.equipment_changed.emit()


## いま持っている武器を鍛えた段（＋0〜＋5）。素材もお金も いらない
func forge_name() -> String:
	var id: String = Game.equipped.get("weapon", "")
	return "武器がない" if id == "" else "＋%d" % Game.forge_level(id)


func turn_forge(by: int) -> void:
	var id: String = Game.equipped.get("weapon", "")
	if id == "":
		Game.loot.emit("先に 武器を装備する")
		return
	var n := wrapi(Game.forge_level(id) + by, 0, Game.FORGE_MAX + 1)
	if n > 0:
		Game.forged[id] = n
	else:
		Game.forged.erase(id)
	Game.stats_changed.emit()
	Game.equipment_changed.emit()


func take_sub(id: String) -> void:
	if Game.sub_level(id) <= 0:
		Game.subs[id] = 1
	Game.sub_equipped = id
	if id == "bow" and Game.arrows() <= 0:
		take_arrow("arrow_bone")
	Game.stats_changed.emit()


func turn_sub(by: int, id: String) -> void:
	Game.subs[id] = clampi(Game.sub_level(id) + by, 0, 3)
	if Game.subs[id] == 0:
		Game.subs.erase(id)
		if Game.sub_equipped == id:
			Game.sub_equipped = ""
	elif Game.sub_equipped == "":
		Game.sub_equipped = id
	Game.stats_changed.emit()


func take_spell(id: String) -> void:
	if id == "light_blade":
		_set_skill(true, id)
	elif not Game.spells.has(id):
		Game.spells.append(id)
	Game.spell_equipped = id
	Game.stats_changed.emit()


func turn_spell(by: int, id: String) -> void:
	if not Game.known_spells().has(id):
		take_spell(id)
		return
	Game.spell_levels[id] = clampi(Game.spell_level(id) + by, 1, Game.SPELL_MAX_LEVEL)
	Game.stats_changed.emit()


func take_arrow(id: String) -> void:
	Game.materials[id] = Items.ARROW_MAX
	Game.arrow_equipped = id
	Game.stats_changed.emit()


func _all_tools() -> void:
	for id in Game.SUBWEAPONS:
		if Game.sub_level(id) <= 0:
			Game.subs[id] = 1
	for a in Items.ARROWS:
		Game.materials[a] = Items.ARROW_MAX
	if Game.sub_equipped == "":
		Game.sub_equipped = "bow"
	for id in Game.SPELLS:
		if id != "light_blade" and not Game.spells.has(id):
			Game.spells.append(id)
	Game.mp = Game.MAX_MP
	Game.loot.emit("サブ武器と魔法を ぜんぶ手に入れた")
	Game.save_game()


## 覚えた魔法のレベルを、全部いっしょに1つ上げる（5の次は1にもどる）。ふつうは錬成所の魔導士が育てる
func _spell_levels() -> void:
	var lv := 1
	for id in Game.SPELLS:
		lv = maxi(lv, int(Game.spell_levels.get(id, 1)))
	lv = lv % Game.SPELL_MAX_LEVEL + 1
	for id in Game.SPELLS:
		Game.spell_levels[id] = lv
	Game.loot.emit("魔法のレベル：ぜんぶ Lv%d（F を長押しで ためる）" % lv)
	Game.save_game()


# ---------------------------------------------------------------- 強さ
func _set_skill(on: bool, id: String) -> void:
	if on and not Game.skills.has(id):
		Game.skills.append(id)
	elif not on:
		Game.skills.erase(id)


func _all_skills(on: bool) -> void:
	Game.skills = Game.SKILLS.keys() if on else []


func _hp_in_range() -> void:
	var p := _player()
	if p != null:
		p.hp = minf(p.hp, Game.max_hp())
		p.stamina = minf(p.stamina, Game.max_stamina())


func _apply_stats() -> void:
	var p := _player()
	if p != null:
		p.hp = Game.max_hp()
		p.stamina = Game.max_stamina()
	Game.stats_changed.emit()


func _stat(stat: String, by: int) -> void:
	Game.set(stat, clampi(int(Game.get(stat)) + by, 0, 200))
	_apply_stats()


func _flask(by: int) -> void:
	Game.flasks_max = clampi(Game.flasks_max + by, 0, 20)
	Game.flasks = Game.flasks_max
	_apply_stats()


func _toggle_invincible() -> void:
	Game.dev_invincible = not Game.dev_invincible


func _heal() -> void:
	Game.flasks = Game.flasks_max
	Game.mp = Game.max_mp()
	_apply_stats()


func _souls() -> void:
	Game.add_souls(1000)


func _rich() -> void:
	Game.gold += 3000
	for m in Game.MATERIALS:
		Game.materials[m] = Game.material_count(m) + 20
	for a in Items.ARROWS:
		Game.materials[a] = mini(Game.material_count(a), Items.ARROW_MAX)
	Game.loot.emit("お金＋3000　素材ぜんぶ＋20")


func _reset_stats() -> void:
	for s in Game.STATS:
		Game.set(s, 0)
	Game.flasks_max = 3
	Game.flasks = 3
	_apply_stats()


## ステージのボスの「目安の強さ」（resources/power.json の goal）に、ステータスを合わせる
func fit_power(stage: String) -> void:
	var goal: Dictionary = Game.power()["stages"][stage]["goal"]
	_reset_stats()
	while Game.max_hp() < float(goal["hp"]) and Game.vitality < 200:
		Game.vitality += 1
	while Game.attack_power() < int(goal["attack"]) and Game.strength < 200:
		Game.strength += 1
	while Game.damage_taken_mult() > 1.0 - float(goal["def"]) + 0.001 and Game.defense < 30:
		Game.defense += 1
	# 残りのレベルは、持久力に回す
	while Game.player_level() < int(goal["level"]):
		Game.endurance += 1
	Game.flasks_max = int(goal["flask"])
	Game.flasks = Game.flasks_max
	_apply_stats()


# ---------------------------------------------------------------- 場所
func _load_stage(path: String, fire := "", door := "") -> void:
	close()
	frozen = false
	get_tree().paused = false
	Game.level_path = path
	Game.checkpoint_id = fire
	Game.arrive_door = door
	Game.open_rest_menu = false
	Game.revive_foes()
	_seen_scene = null if get_tree().current_scene == null else get_tree().current_scene
	Game.reload_level()


## 場所へ行く（書き方は dev_news.gd の at）。then＝着いてから すること
func go(to: String, then := Callable(), fresh := false) -> void:
	close()
	var w := to.split(":")
	match w[0]:
		"spot":
			if Game.level_path == Game.DEV_ROOM and _level() != null and not fresh:
				_to_spot(w[1])
				if then.is_valid():
					then.call()
			else:
				_then = func() -> void:
					_to_spot(w[1])
					if then.is_valid():
						then.call()
				_load_stage(Game.DEV_ROOM)
		"fire":
			for lv in Game.travel_levels():
				for b in lv["bonfires"]:
					if b["id"] == w[1]:
						if not Game.lit_bonfires.has(w[1]):
							Game.lit_bonfires.append(w[1])
						if b["boss"] and not Game.defeated_bosses.has(lv["boss"]):      # ボスの先は、倒したあとの場所
							Game.defeated_bosses.append(lv["boss"])
						_then = then
						_load_stage(lv["path"], w[1])
						return
		"gate":
			Game.defeated_bosses.erase(w[2])
			_then = func() -> void:
				var gate := get_tree().get_first_node_in_group("boss_gates") as Node2D
				if gate != null:
					_put(gate.global_position + Vector2(-60, -8))
				if then.is_valid():
					then.call()
			_load_stage(_path_of(w[1]))
		"col":
			_then = func() -> void:
				_put(_floor_at(float(w[2]), float(w[3]) if w.size() > 3 else -40.0))
				if then.is_valid():
					then.call()
			_load_stage(_path_of(w[1]))
		"smith":
			if Game.level_path != Game.SMITH_ROOM:
				Game.smith_return_level = Game.DEV_ROOM
				Game.smith_return_bonfire = "dev_room"
			_then = then
			_load_stage(Game.SMITH_ROOM)


func _path_of(stage: String) -> String:
	return "res://scenes/levels/%s.tscn" % stage


func _to_spot(id: String) -> void:
	var m := get_tree().current_scene.find_child("Spot_" + id, true, false) as Node2D
	if m != null:
		_put(m.global_position)


## その列の、上から見て はじめの地面（top 行より下）
func _floor_at(column: float, top: float) -> Vector2:
	var lv := _level()
	var x := column * 16.0
	var hit := lv.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, maxf(top * 16.0, lv._bounds.position.y - 200.0)), Vector2(x, lv._bounds.end.y), 1))
	return hit["position"] + Vector2(0, -2) if not hit.is_empty() else _player().global_position


func _put(pos: Vector2) -> void:
	var p := _player()
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p.last_safe_pos = pos
	p.camera.reset_smoothing()


func go_pick(path: String) -> void:
	Game.dev_pick_on_load = true
	_load_stage(path)


func reset_place() -> void:
	_forget_dev()
	var at := _player().global_position
	_then = func() -> void: _put(at)
	_load_stage(Game.level_path)


## 開発室の仕かけの記録（dev_…）を消す
func _forget_dev() -> void:
	Game.collected = Game.collected.filter(func(c: String) -> bool: return not c.begins_with("dev_") or c == DEV_MARK)


func _worlds() -> void:
	Game.dev_all_worlds = true
	close()
	Game.open_world_map()


func _revive_bosses() -> void:
	Game.defeated_bosses = []
	Game.banner.emit("ボスが復活した", "ステージに入り直すと 出てくる", Color(1.0, 0.85, 0.5))
	close()


# ---------------------------------------------------------------- 新しい物
func run_news(n: Dictionary) -> void:
	for id in n.get("forget", []):
		Game.collected.erase(id)
	for g: String in n.get("give", []):
		var w := g.split(":")
		match w[0]:
			"sub": take_sub(w[1])
			"spell": take_spell(w[1])
			"skill": _set_skill(true, w[1])
			"arrows": take_arrow("arrow_bone")
			"rich": _rich()
			"equip":
				if not Game.is_equipped(w[1]):
					wear(w[1])
	var then := func() -> void:
		Game.banner.emit(n["name"], "", Color(1.0, 0.86, 0.55))
		_clear_mine()
		if n.has("foe"):
			_summon_at(_player().global_position + Vector2(_player().facing * 130.0, -24.0), n["foe"])
		if n.get("do", "") == "die":
			die()
	if n.has("at"):
		go(n["at"], then, n.has("forget"))
	else:
		close()
		then.call()


# ---------------------------------------------------------------- 説明と やり直し
func forget_tips() -> void:
	Game.collected = Game.collected.filter(func(c: String) -> bool: return not c.begins_with("tip_"))
	Game.loot.emit("説明の記録を消した")
	close()


func die() -> void:
	close()
	Game.dev_invincible = false
	_player().kill()


func set_still(on: bool) -> void:
	still = on
	if on:
		return        # 止めるのは _keep_up
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_meta("dev_still"):
			e.remove_meta("dev_still")
			e.set_physics_process(true)


func calm() -> void:
	set_still(false)
	boxes = false
	numbers = false
	clean = false
	undying = false
	endless = false
	Game.dev_invincible = false
	Game.dev_power = ""
	_speed(0)


# ---------------------------------------------------------------- 冒険の記録をまもる
func _keep_path() -> String:
	return "user://dev_before_%d.json" % Game.save_slot


## 開発の道具を はじめて使う時に、いまの冒険の記録を とっておく。使ったあとの記録には しるしがついて、上書きしない
func keep_save() -> void:
	if _level() == null or Game.collected.has(DEV_MARK):
		return
	if Game.level_path != Game.DEV_ROOM:
		Game.save_game()
		DirAccess.copy_absolute(Game.save_path(), _keep_path())
	Game.collected.append(DEV_MARK)


func kept_when() -> String:
	if not FileAccess.file_exists(_keep_path()):
		return "まだ記録がない"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_keep_path()))
	if not d is Dictionary:
		return "まだ記録がない"
	var bias: int = Time.get_time_zone_from_system()["bias"] * 60
	var t := Time.get_datetime_dict_from_unix_time(int(d.get("saved_at", 0)) + bias)
	return "%d/%d %d:%02d　%s" % [t["month"], t["day"], t["hour"], t["minute"], d.get("place", "")]


## 1回目は「もう一度押す」を出すだけ。2回目なら true
func _twice() -> bool:
	var t: String = _items[_sel]["t"]
	if _sure == t:
		_sure = ""
		return true
	_sure = t
	return false


func restore_save() -> void:
	if not FileAccess.file_exists(_keep_path()) or not _twice():
		return
	DirAccess.copy_absolute(_keep_path(), Game.save_path())
	Game.load_game(Game.save_slot)
	close()
	calm()
	frozen = false
	_seen_scene = get_tree().current_scene
	Game.reload_level()


func renew_save() -> void:
	if not _twice():
		return
	Game.collected.erase(DEV_MARK)
	if Game.level_path == Game.DEV_ROOM:      # もどった時に 開発室に出ないように
		var was := [Game.level_path, Game.checkpoint_id, Game.arrive_door]
		Game.level_path = Game.FIRST_LEVEL
		Game.checkpoint_id = Game.FIRST_FIRE
		Game.arrive_door = ""
		Game.save_game()
		DirAccess.copy_absolute(Game.save_path(), _keep_path())
		Game.level_path = was[0]
		Game.checkpoint_id = was[1]
		Game.arrive_door = was[2]
	else:
		Game.save_game()
		DirAccess.copy_absolute(Game.save_path(), _keep_path())
	Game.collected.append(DEV_MARK)
	Game.save_game()
