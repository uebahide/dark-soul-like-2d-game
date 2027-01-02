class_name GetShow
extends CanvasLayer
## 何かを手に入れた／覚えたときの演出。
##   ・敵やまわりの時間を止める（ゲーム全体を一時停止して、この演出と主人公の絵だけ動かす）
##   ・主人公が 手を高くかかげる（絵は "get"。tools/art/chars.py の pl['get']）
##   ・手の上に、手に入れた物の絵が光りながら浮かぶ（光のすじ・輪・光のつぶ）
##   ・画面に、金の線にはさまれた札が出る（小さな見出し・大きな名前・使い方）
## 1秒たつと E・A・スペースで閉じられる。何も押さなくても 4秒で閉じる。
## 出し方：Game.show_get(…)（game.gd）→ hud.gd が GetShow.play() を呼ぶ。
## 札の描き方 paint_plate() は、ふつうの知らせ（hud.gd の show_banner）も使う。

const HOLD_MIN := 1.0          ## これより前は 閉じられない（秒）
const HOLD_MAX := 4.0          ## 何も押さなくても ここで閉じる
const FADE := 0.25
const HAND := Vector2(4, -44)  ## かかげた手の位置（足もとが 0。右向きのとき）
const C_GOLD := Color(1.0, 0.86, 0.5)
const C_WHITE := Color(1.0, 0.97, 0.85)

static var active := false
static var _waiting: Array = []      # 演出の途中で 次の物を手に入れたとき、順番に出す

var info := {}                       # {"kind": 見出し, "name": 名前, "how": 使い方, "icon": 絵の場所, "color": 色}
var player: Player

var _t := 0.0                        # 始まってからの時間（秒）
var _closing := -1.0
var _done := false
var _dim: ColorRect
var _rays: Control
var _top: Control
var _icon: Texture2D
var _posed := false
var _seeds: Array = []


## 演出を始める。もう別の画面でゲームが止まっているときは、ふつうの知らせにする
static func play(hud: Hud, p: Player, what: Dictionary) -> void:
	if active:
		_waiting.append(what)
		return
	if p == null or p.state == Player.State.DEAD or hud.get_tree().paused:
		hud.show_banner(str(what.get("name", "")), str(what.get("kind", "")), what.get("color", C_GOLD))
		return
	var show := GetShow.new()
	show.info = what
	show.player = p
	hud.add_child(show)


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = true
	var path := str(info.get("icon", ""))
	if path != "" and ResourceLoader.exists(path):
		_icon = load(path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 18:
		_seeds.append([rng.randf(), rng.randf(), rng.randf()])
	# まわりを暗くする（主人公のまわりだけ 明るく残す）
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/get_dim.gdshader")
	_dim.material = sm
	add_child(_dim)
	_rays = Control.new()
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD      # 光は 色を足して描く
	_rays.material = add
	_rays.draw.connect(_paint_rays)
	add_child(_rays)
	_top = Control.new()
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_paint_top)
	add_child(_top)
	# 時間を止めて、主人公の絵だけ動かす
	get_tree().paused = true
	player.velocity.x = 0.0
	if player.is_on_floor() and player.sprite.sprite_frames.has_animation("get"):
		_posed = true
		player.sprite.process_mode = Node.PROCESS_MODE_ALWAYS
		player.sprite.speed_scale = 1.0
		player.sprite.play("get")


func _time() -> float:
	return _t


## 足もとの、画面の上での位置
func _feet() -> Vector2:
	return player.get_global_transform_with_canvas().origin if is_instance_valid(player) else Vector2(240, 170)


## 物の絵が浮かぶ位置（手の上）
func _spot() -> Vector2:
	var t := _time()
	var face := float(player.facing) if is_instance_valid(player) else 1.0
	var hand := HAND if _posed else Vector2(0, -52)
	var rise := clampf((t - 0.08) / 0.3, 0.0, 1.0)
	rise = 1.0 - pow(1.0 - rise, 3.0)
	var from := Vector2(0, -24)
	var to := Vector2(hand.x * face, hand.y - 18.0 + sin(t * 2.6) * 1.5)
	return (_feet() + from.lerp(to, rise)).round()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta / maxf(Engine.time_scale, 0.05)      # ヒットストップ（時間をおそくする演出）の間も、同じ速さで進める
	var t := _time()
	if _closing < 0.0 and t >= HOLD_MAX:
		_closing = t
	var a := clampf(t / 0.2, 0.0, 1.0)
	if _closing >= 0.0:
		a = 1.0 - clampf((t - _closing) / FADE, 0.0, 1.0)
		if a <= 0.0:
			_finish()
			return
	var feet := _feet()
	var sm := _dim.material as ShaderMaterial
	sm.set_shader_parameter("center", (feet + Vector2(0, -34)) / Vector2(480, 270))
	sm.set_shader_parameter("amount", a)
	_rays.modulate.a = a
	_top.modulate.a = a
	_rays.queue_redraw()
	_top.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()      # 演出の間は、ほかの画面にキーを渡さない
	if _closing >= 0.0 or _time() < HOLD_MIN or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		_closing = _time()
		Game.sfx("ui", -8.0)


## 終わり。閉じた その押しで主人公が動かないように、少し待ってからゲームを動かす
func _finish() -> void:
	_done = true
	visible = false
	for i in 2:
		await get_tree().physics_frame
	if is_instance_valid(player):
		player.sprite.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().paused = false
	active = false
	var hud := get_parent() as Hud
	queue_free()
	if not _waiting.is_empty() and hud != null:
		play(hud, player, _waiting.pop_front())


# ---------- 光（色を足して描く） ----------
func _paint_rays() -> void:
	var c := _rays
	var t := _time()
	var at := _spot()
	var col: Color = info.get("color", C_GOLD)
	var grow := clampf((t - 0.2) / 0.35, 0.0, 1.0)
	grow = 1.0 - pow(1.0 - grow, 3.0)
	if grow <= 0.0:
		return
	# かかげた瞬間の、ぱっと広がる光と輪
	var flash := clampf(1.0 - (t - 0.2) / 0.3, 0.0, 1.0)
	if flash > 0.0:
		c.draw_circle(at, 8.0 + 30.0 * (1.0 - flash), Color(C_WHITE, 0.35 * flash))
	for ring in 2:
		var rt := (t - 0.2 - ring * 0.18) / 0.7
		if rt > 0.0 and rt < 1.0:
			var ro := 1.0 - pow(1.0 - rt, 3.0)
			c.draw_arc(at, 8.0 + ro * 44.0, 0.0, TAU, 40, Color(col, 0.6 * (1.0 - rt)), lerpf(3.0, 1.0, rt))
	# ゆっくり回る 光のすじ（長いのと短いのが交互）
	for i in 12:
		var ang := TAU * i / 12.0 + t * 0.5
		var long := i % 2 == 0
		var len := (36.0 if long else 22.0) * grow * (0.9 + 0.1 * sin(t * 3.0 + i))
		var dir := Vector2(cos(ang), sin(ang))
		var side := Vector2(-dir.y, dir.x) * (2.6 if long else 1.8)
		var p0 := at + dir * 9.0
		var p1 := at + dir * (9.0 + len)
		c.draw_colored_polygon(PackedVector2Array([p0 - side, p0 + side, p1]), Color(col, 0.20 if long else 0.13))
	# 物のうしろの やわらかい光
	for k in 4:
		c.draw_circle(at, (20.0 - k * 4.0) * grow, Color(col, 0.07 + k * 0.03))
	# 立ちのぼる 光のつぶ
	for i in _seeds.size():
		var s: Array = _seeds[i]
		var life: float = 0.9 + s[1] * 0.6
		var m: float = fmod(t * (0.8 + s[2] * 0.4) + s[0] * life, life) / life
		var ang: float = TAU * s[2] + m * 2.5
		var rad: float = 12.0 + 16.0 * s[1]
		var p := at + Vector2(cos(ang) * rad, 14.0 - m * 46.0).round()
		var a: float = sin(m * PI) * grow
		var arm := 1 if i % 3 == 0 else 0
		if arm > 0:
			c.draw_rect(Rect2(p.x - 1, p.y, 3, 1), Color(col, a * 0.7))
			c.draw_rect(Rect2(p.x, p.y - 1, 1, 3), Color(col, a * 0.7))
		c.draw_rect(Rect2(p.x, p.y, 1, 1), Color(C_WHITE, a))


# ---------- 物の絵と、札 ----------
func _paint_top() -> void:
	var c := _top
	var t := _time()
	var at := _spot()
	if _icon != null:
		var show := clampf((t - 0.06) / 0.15, 0.0, 1.0)
		var size := _icon.get_size() * (0.5 if _icon.resource_path.contains("/icons/") else 1.0)      # assets/icons の絵は2倍の細かさ
		c.draw_texture_rect(_icon, Rect2((at - size * 0.5).round(), size), false, Color(1, 1, 1, show))
	# 札：主人公が画面の下のほうにいれば上に、そうでなければ下に出す
	var feet := _feet()
	var top := 22.0 if feet.y >= 196.0 else clampf(feet.y + 12.0, 150.0, 184.0)
	var k := clampf((t - 0.3) / 0.4, 0.0, 1.0)
	paint_plate(c, top, str(info.get("kind", "")), str(info.get("name", "")), str(info.get("how", "")), info.get("color", C_GOLD), k)
	if t >= HOLD_MIN and _closing < 0.0:
		var blink := 0.55 + 0.45 * sin(t * 5.0)
		UiSkin.button(c, Vector2(396, top + 60.0), "E", "つづける", false, UiSkin.FS_S, "ok", 0.0, blink)


## 金の線にはさまれた札を描く。top＝上の線の高さ、small＝小さな見出し、big＝大きな名前、below＝下の説明、
## k＝0〜1 で あらわれぐあい（線がまん中から のびて、字が浮かぶ）
static func paint_plate(c: CanvasItem, top: float, small: String, big: String, below: String, color: Color, k: float) -> void:
	if k <= 0.0:
		return
	var ease := 1.0 - pow(1.0 - k, 3.0)
	var h := 56.0 if below == "" else 78.0
	# うしろの暗い帯（左右へ消える）
	var n := 24
	for i in n:
		var u := (i + 0.5) / n
		var edge := clampf(1.0 - absf(u - 0.5) * 2.0, 0.0, 1.0)
		c.draw_rect(Rect2(480.0 * i / n, top - 4.0, ceilf(480.0 / n), h), Color(0.02, 0.015, 0.04, 0.78 * ease * clampf(edge * 2.4, 0.0, 1.0)))
	# 上と下の金の線（まん中から のびる）
	var gold := Color(UiSkin.C_GOLD, ease)
	UiSkin.rule_center(c, Vector2(240, top), 300.0, ease, true, gold)
	UiSkin.rule_center(c, Vector2(240, top + 52.0), 300.0, ease, true, gold)
	# 字（少し下から浮かぶ）
	var slide := (1.0 - ease) * 4.0
	var a := clampf((k - 0.25) / 0.6, 0.0, 1.0)
	if small != "":
		UiSkin.text_center(c, Vector2(240, top + 4.0 + slide), small, Color(color, a), UiSkin.FS_S)
	var size := UiSkin.FS_XL
	while size > UiSkin.FS and UiSkin.width(big, size) > 440.0:      # 長い名前は 入る大きさまで小さく
		size -= 2
	var by := top + (17.0 if small != "" else 10.0) + (UiSkin.FS_XL - size) * 0.6 + slide
	UiSkin.text_center(c, Vector2(240, by), big, Color(1.0, 0.96, 0.84, a), size, 4)
	if below != "":
		UiSkin.text_center(c, Vector2(240, top + 57.0), below, Color(UiSkin.C_TEXT, a * 0.9), UiSkin.FS_S)
