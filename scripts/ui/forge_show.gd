class_name ForgeShow
extends ForgeHammer
## 武器を鍛えたときの演出。鍛冶屋が3回打ち、さいごの一打で光って、名前に「＋2」がつく。必ず成功する。【装備・錬成担当のファイル】
## ＋3 と ＋5 では金色に大きく光り、強くなった個性も出す。E か D でとじる（打っている間に押すと、さいごの一打へ とぶ）

const BEATS: Array[float] = [0.35, 0.75, 1.3]     # 打つ時刻（秒）
var level := 1                    # 鍛えたあとの段
var weapon_name := ""
var attack := [0, 0]              # 攻撃の前と後
var grow := ""                    # 強くなった個性（「骨のかけら 5個 » 7個」）。無ければ ""
var _now := 0.0
var _beat := 0
var _after := -1.0                # さいごの一打からの秒


func _make_path() -> void:
	pass


func _process(delta: float) -> void:
	_now += minf(delta, 0.05)
	_swing = minf(1.0, _swing + delta * 3.6)
	_shake = maxf(0.0, _shake - delta * 16.0)
	if _after >= 0.0:
		_after += delta
	for s in _sparks:
		s[0] += s[1] * delta
		s[1].y += 220.0 * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	if _beat < BEATS.size() and _now >= BEATS[_beat]:
		_hit()
	queue_redraw()


func _hit() -> void:
	_beat += 1
	var last := _beat >= BEATS.size()
	_swing = 0.0
	_shake = 7.0 if last else 2.5 + _beat
	Game.sfx("clang", 0.0 if last else -5.0, 0.03)
	for i in (80 if last else 18 * _beat):
		var a := randf_range(-PI, 0.0)
		_sparks.append([AT + Vector2(randf_range(-20, 20), 4), Vector2(cos(a), sin(a)) * randf_range(60, 300 if last else 190), randf_range(0.3, 1.0 if last else 0.6), [C_HOT, Color(1.0, 0.8, 0.35), Color(1.0, 0.95, 0.75)].pick_random()])
	if last:
		_after = 0.0
		Game.sfx("sub_hammer_hit", -6.0, 0.05)
		Game.sfx("skill", -2.0, 0.0)


func press(event: InputEvent) -> void:
	for a in ["interact", "attack", "ui_accept", "roll", "pause"]:
		if event.is_action_pressed(a):
			if _after > 0.5:
				set_process(false)
				canceled.emit()
			elif _after < 0.0:
				_now = maxf(_now, BEATS[-1] - 0.12)
				_beat = BEATS.size() - 1
			return


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.03, 0.02, 0.03, 0.94))
	var big := grow != ""
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	var done_ := _after >= 0.0
	var k := clampf(_after / 0.5, 0.0, 1.0)
	for i in 7:
		draw_circle(AT, 124.0 - i * 15.0, Color(1.0, 0.8, 0.4, 0.05 if big else 0.035) if done_ else Color(1.0, 0.36, 0.08, 0.03 + 0.02 * _beat))
	if done_:                                       # 光のすじと、広がる輪
		for i in (20 if big else 12):
			var a := i * TAU / (20.0 if big else 12.0) + _after * 0.35
			var far := (150.0 if big and i % 2 == 0 else 96.0) * ease(k, 0.3)
			var side := Vector2.from_angle(a + PI * 0.5) * (5.0 if big else 3.0)
			var tip := AT + Vector2.from_angle(a) * (30.0 + far)
			draw_polygon(PackedVector2Array([AT + side, tip, AT - side]), PackedColorArray([Color(C_GOLD, 0.5), Color(C_GOLD, 0.0), Color(C_GOLD, 0.5)]))
		for w in (2 if big else 1):
			var t := clampf(_after / 0.7 - w * 0.25, 0.0, 1.0)
			if t > 0.0 and t < 1.0:
				draw_arc(AT, 20.0 + 150.0 * ease(t, 0.4), 0, TAU, 64, Color(1.0, 0.9, 0.6, 1.0 - t), 4.0 * (1.0 - t) + 1.0)
	var y := AT.y + 34.0                            # かなとこ
	draw_colored_polygon(PackedVector2Array([Vector2(178, y), Vector2(302, y), Vector2(290, y + 12), Vector2(262, y + 16), Vector2(268, y + 40), Vector2(212, y + 40), Vector2(218, y + 16), Vector2(196, y + 12)]), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(178, y, 124, 3), Color(0.85, 0.5, 0.3))
	draw_rect(Rect2(212, y + 38, 56, 4), Color(0.12, 0.12, 0.15))
	if icon != null:
		var up := 10.0 * ease(k, 0.4)
		var pop := 72.0 * (1.0 + (0.35 * (1.0 - k) if done_ else 0.0))
		var hot := Color(1.2 + 0.4 * _beat, 0.9, 0.5).lerp(Color.WHITE, k) if done_ else Color.WHITE.lerp(Color(2.2, 1.0, 0.45), _beat / 2.0)
		draw_texture_rect(icon, Rect2((AT - Vector2(pop, pop) * 0.5 - Vector2(0, up) + jolt).round(), Vector2(pop, pop)), false, hot)
	for s in _sparks:
		draw_line(s[0], s[0] - s[1].normalized() * 5.0, s[3], 1.0)
	if not done_ or _after < 0.15:                  # ハンマー
		var lift := smoothstep(0.0, 1.0, _swing)
		draw_set_transform(AT + Vector2(66, -6 - 26.0 * lift), deg_to_rad(-100.0 + 62.0 * lift))
		draw_texture_rect(_hammer, Rect2(-20, -68, 72, 72), false)
		draw_set_transform(Vector2.ZERO)
	if done_ and _after < 0.16:                     # さいごの一打の白い光
		draw_rect(Rect2(0, 0, 480, 270), Color(1.0, 0.95, 0.8, 0.75 * (1.0 - _after / 0.16)))
	if not done_:
		_text(24, weapon_name + "を 鍛える", C_GOLD)
		return
	_text(26, "%s＋%d" % [weapon_name, level], C_GOLD, UiSkin.FS_XL)
	_text(214, "攻撃　%d » %d" % attack, C_OK)
	if big:
		_text(232, "個性が強くなった！　" + grow, C_GOLD)
	for i in Game.FORGE_MAX:                        # 段のしるし
		var c := Vector2(240.0 + (i - 2) * 15.0, 44)
		var r := 5.0 if i in [2, 4] else 3.5
		var d := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(d, C_GOLD if i < level else Color(0.25, 0.23, 0.27))
		if i == level - 1:
			draw_arc(c, r + 3.0 + 4.0 * (1.0 - k), 0, TAU, 24, Color(1.0, 0.95, 0.75, 0.9), 1.0)
	if _after > 0.5:
		UiSkin.button(self, Vector2(240.0 - UiSkin.button_width("E", "とじる", UiSkin.FS) * 0.5, 246), "E", "とじる", true, UiSkin.FS)
