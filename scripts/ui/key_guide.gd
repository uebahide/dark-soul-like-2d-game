class_name KeyGuide
extends Control
## 画面のいちばん下に、キーと動きの対応を ならべて出す（上にキーの札、下に動きの名前）。押している間は金色に光る。
## ユーザー（2027-01-01 22:43）「PCでもキーが画面に表示されるように。どのキーがどのアクションに対応しているか一発でわかるように画面下に。設定からオンオフ、デフォルトはオン」
## オンとオフは Game.key_guide（タイトルと、一時停止の K）。さわるボタンが出ている携帯では出さない。

const TALL := 30.0          ## 帯の高さ。hud.gd が、下にある物（お金・知らせ・ボスのHP）を このぶん上へずらす
const TOP := 270.0 - TALL

## [キーの札, 動きの名前, 押しているかを見る動きの名前]
const BASE := [["←→", "移動", "move_left,move_right"], ["↑", "ジャンプ", "jump"], ["Shift", "走る", "dash"], ["A", "攻撃", "attack"], ["S", "強攻撃", "heavy"],
	["D", "回避", "roll"], ["W", "防御", "guard"], ["Q", "回復", "heal"], ["E", "調べる", "interact"]]
const LAST := [["I", "持ち物", "inventory"], ["Esc", "停止", "pause"]]

var _touch := false         # さわるボタンが出ているか（ブラウザ版）
var _touch_t := 0.0
var _down := ""             # 前に描いたときの、押している動き


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func shown() -> bool:
	return Game.key_guide and not _touch


func items() -> Array:
	var out := BASE.duplicate()
	if Game.sub_equipped != "":      # まだ持っていない物のキーは出さない
		out.append(["G", "サブ", "sub"])
		if Game.subs.size() > 1:
			out.append(["T", "持ちかえ", "ring_sub"])
	if Game.current_spell() != "":
		out.append(["F", "魔法", "skill"])
		if Game.known_spells().size() > 1:
			out.append(["R", "魔法かえ", "ring_spell"])
	return out + LAST


func _process(delta: float) -> void:
	_touch_t -= delta
	if _touch_t <= 0.0 and OS.has_feature("web"):
		_touch_t = 1.0
		_touch = bool(JavaScriptBridge.eval("!!document.querySelector('#tc.on')", true))
	visible = shown() and not get_tree().paused      # 一時停止やメニューの間は じゃまなので出さない
	if not visible:
		return
	var now := str(items().size())
	for it in items():
		now += "1" if _held(it[2]) else "0"
	if now != _down:
		_down = now
		queue_redraw()


func _held(actions: String) -> bool:
	for a in actions.split(","):
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			return true
	return false


func _draw() -> void:
	for i in 10:          # 下ほど濃い帯。景色の上でも字が読める
		draw_rect(Rect2(0, TOP - 6.0 + i * 3.6, 480, 3.6), Color(0.03, 0.02, 0.05, minf(0.75, i * 0.11)))
	var list := items()
	var fs := UiSkin.FS_S
	var wide := []
	var sum := 0.0
	while true:           # 多いときは 字を1つ小さくして おさめる
		wide.clear()
		sum = 0.0
		for it in list:
			var w := maxf(UiSkin.width(it[0], UiSkin.FS_S) + 8.0, UiSkin.width(it[1], fs))
			wide.append(w)
			sum += w
		if sum + list.size() * 4.0 <= 472.0 or fs <= 9:
			break
		fs -= 1
	var gap := minf(16.0, (472.0 - sum) / list.size())
	var x := 240.0 - (sum + gap * (list.size() - 1)) * 0.5
	for i in list.size():
		var mid: float = x + wide[i] * 0.5
		var on := _held(list[i][2])
		_cap(mid, str(list[i][0]), on)
		UiSkin.text_center(self, Vector2(mid, TOP + 14.0), list[i][1], UiSkin.C_GOLD if on else UiSkin.C_TEXT, fs)
		x += wide[i] + gap


func _cap(mid: float, key: String, on: bool) -> void:
	var w := roundf(UiSkin.width(key, UiSkin.FS_S) + 8.0)
	var at := Vector2(roundf(mid - w * 0.5), TOP + (1.0 if on else 0.0))
	draw_rect(Rect2(at, Vector2(w, 13)), UiSkin.C_GOLD if on else Color(0.86, 0.84, 0.78))
	if not on:
		draw_rect(Rect2(at + Vector2(0, 13), Vector2(w, 1)), Color(0.5, 0.48, 0.44))
	UiSkin.text(self, at + Vector2(4, -1), key, UiSkin.INK, UiSkin.FS_S, 0)
