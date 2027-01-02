extends Control
class_name ToolRing
## えらぶ輪：魔法（R）とサブ武器（T）を、メニューを開かずに切りかえる。
## ・短く押す → 次の物に切りかえる
## ・長押し → 時間がゆっくりになり、主人公のまわりに 持っている物が輪になって出る。
##   左右キーで選び、キーをはなすと決定。
##   弓を選んでいるときは、上下キーで矢の種類もえらべる。
## 切りかえると、主人公の頭の上に しばらく名前が出る。
## キーは scripts/core/game.gd の _ready（ring_spell・ring_sub）で決めている。

const HOLD := 0.18        ## これより長く押すと輪が出る（秒）
const SLOW := 0.12        ## 輪が出ている間の時間の速さ（1＝ふつう）
const C_GOLD := Color(0.98, 0.82, 0.35)

var player: Player
var kind := ""            # 輪が開いているとき "spell" か "sub"。閉じているとき ""
var _press := ""          # いま押しているキーの種類
var _press_t := 0.0        # 押している時間（秒）
var _ids: Array = []
var _sel := 0
var _turn := 0.0          # 輪の回り（選んだ物が上に来るよう、なめらかに回す）
var _open_t := 0.0        # 開くときの ひろがり（0〜1）
var _pop_id := ""         # 頭の上に出す知らせ（"spell_thunder" など。"none_spell" は「まだ無い」）
var _pop_t := 0.0
var _pop_rect := Rect2()
var _vs := Vector2(480, 270)   # 画面の大きさ
var _icons: Array[TextureRect] = []
var _name: Label
var _desc: Label
var _help: Label
var _pop_icon: TextureRect
var _pop_label: Label
var _arrow_icon: TextureRect      # 弓を選んでいるとき：矢の絵


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		_icons.append(_icon())
	_name = _label(18, C_GOLD)
	_desc = _label(12, Color(0.9, 0.9, 0.96))
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_help = KeyLine.on(_label(12, Color(0.72, 0.72, 0.8)))
	_pop_icon = _icon()
	_pop_label = _label(16, Color(1.0, 0.94, 0.65))
	_pop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_arrow_icon = _icon()
	_arrow_icon.size = Vector2(20, 20)
	_hide_all()


func _icon() -> TextureRect:
	var ic := TextureRect.new()
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_SCALE
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ic)
	return ic


func _label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## 持っている物のならび
func _list(k: String) -> Array:
	if k == "spell":
		return Game.known_spells()
	var out := []
	for id in Game.SUBWEAPONS:
		if Game.sub_level(id) > 0:
			out.append(id)
	return out


func _current(k: String) -> String:
	return Game.current_spell() if k == "spell" else Game.sub_equipped


func _info(k: String, id: String) -> Dictionary:
	return Game.SPELLS[id] if k == "spell" else Game.SUBWEAPONS[id]


func _usable() -> bool:
	return player != null and is_instance_valid(player) and player.controllable and not get_tree().paused \
		and player.state != Player.State.DEAD and player.state != Player.State.REST


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	_vs = get_viewport_rect().size
	if not _usable():
		if kind != "":
			_close(false)
		_press = ""
	else:
		for k in ["spell", "sub"]:
			if _press == "" and Input.is_action_just_pressed("ring_" + k):
				_press = k
				_press_t = 0.0
		if _press != "":
			_press_t += real
			if not Input.is_action_pressed("ring_" + _press):
				if kind != "":
					_close(true)             # はなした：決定
				else:
					_next(_press)            # 短く押した：次へ
				_press = ""
			elif kind == "" and _press_t >= HOLD:
				_open(_press)
	if kind != "":
		_open_t = minf(1.0, _open_t + real * 9.0)
		var n := _ids.size()
		if n > 1:
			if Input.is_action_just_pressed("move_right"):
				_sel = (_sel + 1) % n
				Game.sfx("ui", -8.0)
			if Input.is_action_just_pressed("move_left"):
				_sel = (_sel - 1 + n) % n
				Game.sfx("ui", -8.0)
			# 近い向きへ回す
			var diff := fposmod(_sel - _turn + n * 0.5, float(n)) - n * 0.5
			_turn += diff * minf(1.0, real * 16.0)
		if _on_bow() and (Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("ui_up")):
			Game.next_arrow(1 if Input.is_action_just_pressed("ui_down") else -1)
			Game.sfx("ui", -8.0)
	_pop_t = maxf(0.0, _pop_t - real)
	_layout()
	queue_redraw()


## 輪で弓を選んでいるか（矢の種類もえらべる）
func _on_bow() -> bool:
	return kind == "sub" and not _ids.is_empty() and _ids[_sel] == "bow"


func _open(k: String) -> void:
	_ids = _list(k)
	if _ids.is_empty():
		_show_pop("none_" + k)
		_press = ""
		return
	kind = k
	_sel = maxi(0, _ids.find(_current(k)))
	_turn = _sel
	_open_t = 0.0
	_pop_t = 0.0
	Game.ring_open = true
	Engine.time_scale = SLOW
	Game.sfx("ui", -4.0)


func _close(confirm: bool) -> void:
	if confirm and not _ids.is_empty():
		_equip(kind, _ids[_sel])
	kind = ""
	Game.ring_open = false
	Engine.time_scale = Game.base_speed


func _next(k: String) -> void:
	var ids := _list(k)
	if ids.is_empty():
		_show_pop("none_" + k)
		return
	_equip(k, ids[(ids.find(_current(k)) + 1) % ids.size()])


func _equip(k: String, id: String) -> void:
	if k == "spell":
		Game.spell_equipped = id
	else:
		Game.sub_equipped = id
	Game.sfx("ui", -2.0)
	_show_pop(k + "_" + id)


func _show_pop(id: String) -> void:
	_pop_id = id
	_pop_t = 1.4


func _hide_all() -> void:
	for ic in _icons:
		ic.visible = false
	for l in [_name, _desc, _help, _pop_label]:
		l.visible = false
	_pop_icon.visible = false
	_arrow_icon.visible = false


## 主人公の画面上の位置（輪のまん中）
func _center() -> Vector2:
	var c := player.get_global_transform_with_canvas().origin + Vector2(0, -16)
	return Vector2(clampf(c.x, 90.0, _vs.x - 90.0), clampf(c.y, 118.0, _vs.y - 78.0))


func _slot_pos(i: int, c: Vector2) -> Vector2:
	var n := _ids.size()
	var radius := (42.0 if n <= 8 else 52.0) * (0.4 + 0.6 * _open_t)
	var ang := -PI / 2.0 + (i - _turn) * TAU / maxf(n, 1.0)
	return c + Vector2(cos(ang), sin(ang) * 0.9) * radius


func _layout() -> void:
	_hide_all()
	if player == null or not is_instance_valid(player):
		return
	if kind != "":
		var c := _center()
		for i in _ids.size():
			var s := 28.0 if i == _sel else 18.0
			var ic := _icons[i]
			ic.visible = true
			ic.texture = load("res://assets/icons/%s_%s_%d.png" % [kind, _ids[i], int(s)])      # 大きさごとの絵（18 と 28）
			ic.size = Vector2(s, s)
			ic.position = _slot_pos(i, c) - Vector2(s, s) / 2.0
			ic.modulate = Color.WHITE if i == _sel else Color(0.75, 0.75, 0.8)
		var id: String = _ids[_sel]
		var info := _info(kind, id)
		_name.visible = true
		_name.text = info["name"] + Elements.tag_of(kind, id)
		_name.size = Vector2(300, 22)
		_name.position = Vector2(c.x - 150, c.y - 106)
		_desc.visible = true
		_desc.text = "%s\n%s" % [info["desc"], ("MP %d" % int(info["mp"])) if kind == "spell" else ("Lv%d" % Game.sub_level(id))]
		if _on_bow():
			_desc.text = "%s\n%s %d本" % [info["desc"], Game.MATERIALS[Game.current_arrow()], Game.arrows()]
			_arrow_icon.visible = true
			_arrow_icon.texture = load("res://assets/icons/%s.png" % Game.current_arrow())
			_arrow_icon.position = Vector2(c.x - 62, c.y + 72)
		_desc.size = Vector2(170, 34)
		_desc.position = Vector2(c.x - 85, c.y + 58)
		_help.visible = true
		_help.text = "左右キー：選ぶ　キーをはなす：決定" if not _on_bow() else "左右キー：選ぶ　上下キー：矢の種類　キーをはなす：決定"
		_help.size = Vector2(_vs.x, 16)
		_help.position = Vector2(0, _vs.y - 20)
	elif _pop_t > 0.0:
		var c := player.get_global_transform_with_canvas().origin + Vector2(0, -52)
		var text := "まだ 持っていない"
		var has_icon := not _pop_id.begins_with("none_")
		if has_icon:
			var k := _pop_id.get_slice("_", 0)
			text = _info(k, _pop_id.substr(k.length() + 1))["name"]
			_pop_icon.texture = load("res://assets/icons/%s_18.png" % _pop_id)
		var w := text.length() * 16.0 + (22.0 if has_icon else 0.0)
		var x := clampf(c.x - w / 2.0, 6.0, _vs.x - w - 6.0)
		var y := maxf(c.y, 30.0)
		var a := clampf(_pop_t / 0.3, 0.0, 1.0)
		_pop_icon.visible = has_icon
		_pop_icon.size = Vector2(18, 18)
		_pop_icon.position = Vector2(x, y)
		_pop_icon.modulate.a = a
		_pop_label.visible = true
		_pop_label.text = text
		_pop_label.size = Vector2(text.length() * 16.0, 20)
		_pop_label.position = Vector2(x + (22.0 if has_icon else 0.0), y - 2)
		_pop_label.modulate.a = a
		_pop_rect = Rect2(x - 4, y - 3, w + 8, 24)


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	if kind != "":
		draw_rect(Rect2(Vector2.ZERO, _vs), Color(0.02, 0.02, 0.06, 0.62 * _open_t))
		var c := _center()
		# 名前と説明のうしろに 暗い板（うしろの文字と重ならないように）
		var plate := UiSkin.box("plate", 8, 6)
		plate.modulate_color = Color(1, 1, 1, _open_t)
		draw_style_box(plate, Rect2(c.x - 92, c.y - 108, 184, 26))
		draw_style_box(plate, Rect2(c.x - 92, c.y + 56, 184, 38))
		draw_rect(Rect2(0, _vs.y - 20, _vs.x, 20), Color(0.03, 0.03, 0.07, 0.9 * _open_t))
		draw_arc(c, 42.0 * _open_t, 0.0, TAU, 40, Color(1, 1, 1, 0.08), 1.0)
		for i in _ids.size():
			var s := 34.0 if i == _sel else 22.0
			var r := Rect2(_slot_pos(i, c) - Vector2(s, s) / 2.0, Vector2(s, s))
			draw_style_box(UiSkin.box("slot", 3, 3), r)
			if i == _sel:
				draw_style_box(UiSkin.box("slot_sel", 9, 9), r.grow(1))
	elif _pop_t > 0.0 and _pop_label.visible:
		var a := clampf(_pop_t / 0.3, 0.0, 1.0)
		var pop := UiSkin.box("plate", 8, 6)
		pop.modulate_color = Color(1, 1, 1, a)
		draw_style_box(pop, _pop_rect)


func _exit_tree() -> void:
	if kind != "":
		_close(false)
