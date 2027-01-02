class_name KeyGuide
extends Control
## キーと動きの対応を、スマホの「さわるボタン」（tools/web/touch_controls.html）と同じ コントローラーの形で出す。
## 左下に丸いボタン（キーボードの Q W／A S D と同じならび）、右下に十字と 調べる・走る、右上に 持ち物・停止。丸の中はアイコン、下の札がキーと動きの名前。押している間は光る。
## ユーザー（2027-01-01 22:43）「PCでもキーが画面に表示されるように。どのキーがどのアクションに対応しているか一発でわかるように画面下に。設定からオンオフ、デフォルトはオン」
## → （23:36）「もっとスマホの時みたいにわかりやすいコントローラーみたいな形にして欲しい」（はじめは 横1列の帯だった）→（23:37）「ボタンにはアイコンをつけて」→ 案1「鍛えた道具」→（23:50）「左右反転して」
## オンとオフは Game.key_guide（タイトルと、一時停止の K）。さわるボタンが出ている携帯では出さない。
## お金・知らせ・ボスのHPは、ボタンと重ならない所へ hud.gd が動かす。

const U := 26.0             ## 1ますの長さ。大きくすると ボタン全体が大きくなる

const RED := Color(0.80, 0.26, 0.20)
const BLUE := Color(0.34, 0.56, 0.88)
const GREEN := Color(0.28, 0.66, 0.38)
const PURPLE := Color(0.60, 0.42, 0.92)
const GOLD := Color(0.86, 0.62, 0.28)
const STEEL := Color(0.62, 0.66, 0.74)
const BRASS := Color(0.72, 0.60, 0.36)

## [絵, キー, 動き, 押しているかを見る名前, 札のふちの色, 直径, 寄せる側, はしからの位置, 下からの位置]（単位は U。スマホの DEFS と同じならび。T＝右上）
## 絵は assets/ui/buttons/（tools/art/button_art.py が作る）
const BUTTONS := [
	["jump", "↑", "ジャンプ", "jump", BRASS, 1.3, "L", 1.5, 0.28], ["attack", "A", "攻撃", "attack", RED, 1.3, "L", 0.12, 1.25], ["roll", "D", "回避", "roll", BLUE, 1.3, "L", 2.88, 1.25],
	["heavy", "S", "強攻撃", "heavy", RED, 1.3, "L", 1.5, 2.22], ["guard", "W", "防御", "guard", STEEL, 1.3, "L", 2.88, 2.78], ["heal", "Q", "回復", "heal", GREEN, 1.3, "L", 0.12, 2.78],
	["sub", "G", "サブ", "sub", GOLD, 1.1, "L", 3.08, 4.3], ["ring", "T", "切替", "ring_sub", GOLD, 0.86, "L", 2.16, 4.42],
	["skill", "F", "魔法", "skill", PURPLE, 1.1, "L", 1.0, 4.3], ["ring", "R", "切替", "ring_spell", PURPLE, 0.86, "L", 0.08, 4.42],
	["interact", "E", "調べる", "interact", BRASS, 1.3, "R", 0.2, 3.15], ["dash", "Shift", "走る", "dash", BLUE, 1.3, "R", 1.62, 3.15],
	["bag", "I", "持ち物", "inventory", BRASS, 0.96, "T", 4.9, 0.12], ["pause", "Esc", "停止", "pause", BRASS, 0.96, "T", 3.55, 0.12],
]
const KEY_FS := 8
const LABEL_FS := 7
const PAD := 2.76           ## 十字の直径
const PAD_AT := Vector2(0.2, 0.18)

var _touch := false         # さわるボタンが出ているか（ブラウザ版）
var wide_touch := false     # 横向きの携帯で、ボタンがゲームの画面に重なっているか
var _touch_t := 0.0
var _down := ""             # 前に描いたときの、押している動き
var _art := {}              # ボタンの絵
var _torch := false         # 松明を灯しているか


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for n in ["pad", "jump", "attack", "roll", "heavy", "guard", "heal", "sub", "ring", "skill", "interact", "dash", "bag", "pause", "fire"]:
		_art[n] = load("res://assets/ui/buttons/%s.png" % n)


func shown() -> bool:
	return Game.key_guide and not _touch


## まだ持っていない物のキーは出さない
func _has(what: String) -> bool:
	match what:
		"sub": return Game.sub_equipped != ""
		"ring_sub": return Game.subs.size() > 1
		"skill": return Game.current_spell() != ""
		"ring_spell": return Game.known_spells().size() > 1
	return true


func _process(delta: float) -> void:
	_touch_t -= delta
	if _touch_t <= 0.0 and OS.has_feature("web"):
		_touch_t = 1.0
		_touch = bool(JavaScriptBridge.eval("!!document.querySelector('#tc.on')", true))
		wide_touch = bool(JavaScriptBridge.eval("!!document.querySelector('#tc.on.land')", true))
	visible = shown() and not get_tree().paused      # 一時停止やメニューの間は じゃまなので出さない
	if not visible:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	_torch = p != null and p.tools != null and p.tools.torch_lit
	var now := "t" if _torch else ""
	for b in BUTTONS:
		now += ("1" if _held(b[3]) else "0") if _has(b[3]) else "-"
	for a in ["move_left", "move_right", "drop"]:
		now += "1" if _held(a) else "0"
	if now != _down:
		_down = now
		queue_redraw()


func _held(action: String) -> bool:
	if action == "drop":
		return Input.is_physical_key_pressed(KEY_DOWN)
	return InputMap.has_action(action) and Input.is_action_pressed(action)


func _draw() -> void:
	_pad()
	var seen := BUTTONS.filter(func(b): return _has(b[3]))
	for b: Array in seen:
		if b[3] == "guard" and _torch:      # 松明を灯している間、W は防御ではなく 松明をふる
			b = b.duplicate()
			b[0] = "fire"
			b[2] = "松明をふる"
			b[4] = RED
		var r: float = b[5] * U * 0.5
		var x: float = b[7] * U + r
		var y: float = b[8] * U + r
		var on := _held(b[3])
		var at := Vector2(x if b[6] == "L" else 480.0 - x, y if b[6] == "T" else 270.0 - y)
		_image(b[0], at, r * (0.94 if on else 1.0), on)
		_tag(at + Vector2(0, r * 0.86), b[1], b[2], b[4], on)


func _image(n: String, at: Vector2, r: float, on: bool) -> void:
	draw_circle(at + Vector2(0, 1.5), r + 0.3, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_texture_rect(_art[n], Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.9, 1.75, 1.45) if on else Color(1, 1, 1, 0.95))


## ボタンの下の札：キー（金の字）と動きの名前
func _tag(at: Vector2, key: String, label: String, edge: Color, on: bool) -> void:
	var f := UiSkin._f()
	var a := f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS).x
	var b := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS).x
	var w := a + b + 7.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.36, 0.27, 0.12, 0.96) if on else Color(0.055, 0.045, 0.07, 0.92)
	sb.border_color = Color(1.0, 0.89, 0.60) if on else edge
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.anti_aliasing_size = 0.4
	var left := clampf(at.x - w * 0.5, 1.0, 479.0 - w)
	draw_style_box(sb, Rect2(left, at.y - 4.8, w, 9.6))
	draw_string(f, Vector2(left + 2.5, at.y + 3.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_FS, Color(1.0, 0.89, 0.60))
	draw_string(f, Vector2(left + 4.5 + a, at.y + 2.7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FS, Color(0.95, 0.92, 0.87))


## 十字：左右の矢印が移動、上がジャンプ、下が降りる。押した向きが光る
func _pad() -> void:
	var r := PAD * U * 0.5
	var at := Vector2(480.0 - PAD_AT.x * U - r, 270.0 - PAD_AT.y * U - r)
	_image("pad", at, r, false)
	for d in [[Vector2.LEFT, "move_left"], [Vector2.RIGHT, "move_right"], [Vector2.UP, "jump"], [Vector2.DOWN, "drop"]]:
		if _held(d[1]):
			var v: Vector2 = d[0]
			for k in 4:
				draw_circle(at + v * r * 0.57, r * (0.26 - k * 0.05), Color(1.0, 0.80, 0.40, 0.16), true, -1.0, true)
	_tag(at + Vector2(0, r * 0.90), "←→", "移動", BRASS, _held("move_left") or _held("move_right"))
