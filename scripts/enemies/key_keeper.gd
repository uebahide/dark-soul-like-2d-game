class_name KeyKeeper
extends Node2D
## 鍵を持つ敵（ユーザーの希望 2026-12-31「一度は必ず倒さないと先に進めないように、鍵がそのモンスターから出る」）。
## 使い方：敵の key_id に名前（key_stage1_forest など）を書くだけ。enemy.gd の _ready が attach() を呼ぶ。
## ・生きている間：腰に 光る鍵がくさりでゆれる。HPバーの名前の左にも 小さな鍵が出る
## ・倒すと：鍵がはねて落ち、主人公へ飛んでくる → 「鍵を手に入れた」の演出（Game.show_get）
## ・鍵の名前は 倒した瞬間に Game.collected に入る（主人公がすぐ倒れても、鍵をなくさない）。もう取ったあとは、ふつうの敵にもどる
## ・穴に落ちた・遠くへ行ったときは、持ち場へ帰る（鍵が取れなくなるのを防ぐ）
## 扉の側（scripts/world/）が使うもの：KeyKeeper.has(key_id)、KeyKeeper.key_name(key_id)、KeyKeeper.holder_name(key_id)

const NAMES := {
	"key_stage1_forest": "墓地の鍵", "key_stage2_castle": "城の奥の鍵", "key_stage3_dungeon": "獄卒の鍵", "key_stage4_cathedral": "聖堂の鍵", "key_stage5_forge": "炉の鍵", "key_stage6_tomb": "王墓の鍵",
	"key_w2_1_beach": "船長室の鍵", "key_w2_2_coral": "サンゴの鍵", "key_w2_3_town": "沈んだ町の鍵", "key_w2_4_temple": "神殿の鍵", "key_w2_5_abyss": "深海の鍵", "key_w2_6_seathrone": "海の玉座の鍵",
	"key_w3_1_swamp": "沼の鍵", "key_w3_2_roots": "根の鍵", "key_w3_3_canopy": "樹の上の鍵", "key_w3_4_hollow": "うろの鍵", "key_w3_5_mush": "きのこの鍵", "key_w3_6_crown": "王冠の鍵",
}
const LINKS := 4
const GLOW := [Color(1.0, 0.8, 0.35), Color(0.45, 1.0, 0.9), Color(0.85, 1.0, 0.4)]

var foe: Enemy
var icon: Texture2D
var world := 0
var _t := 0.0
var _swing := 0.0
var _spin := 0.0
var _old := Vector2.ZERO
var _loose := -1.0          # 倒されて、鍵が落ちてからの秒数
var _v := Vector2.ZERO
var _floor := 0.0
var _player: Player
var _from := Vector2.ZERO
var _light := Node2D.new()


static func has(key: String) -> bool:
	return Game.collected.has(key)


static func key_name(key: String) -> String:
	return NAMES.get(key, "古びた鍵")


## いま鍵を持っている敵の名前（見つからなければ ""）
static func holder_name(key: String) -> String:
	for e in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("enemies"):
		if e is Enemy and e.key_id == key and e.state != Enemy.State.DEAD:
			return e.display_name
	return ""


static func attach(e: Enemy) -> void:
	if e.key_id == "" or has(e.key_id):
		return
	var k := KeyKeeper.new()
	k.foe = e
	k.world = 1 if e.key_id.begins_with("key_w2") else (2 if e.key_id.begins_with("key_w3") else 0)
	k.icon = load("res://assets/icons/foekey_%d.png" % (k.world + 1))
	k.z_index = 3
	e.add_child(k)
	e.died.connect(k._drop)


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.show_behind_parent = true
	_light.draw.connect(_paint_light)
	add_child(_light)
	foe._bar.draw.connect(_paint_bar)
	_old = global_position


func _physics_process(delta: float) -> void:
	_t += delta
	if _loose >= 0.0:
		_fly(delta)
	else:
		# 体の動きにおくれて、鍵がゆれる
		var move := global_position - _old
		_old = global_position
		if move.length() < 40.0:
			_spin += (-_swing * 60.0 - _spin * 5.0 - move.x * 9.0) * delta
			_swing = clampf(_swing + _spin * delta, -1.1, 1.1)
		if foe._home_set and not foe.flying and foe.global_position.y - foe.home.y > 700.0:      # 穴に落ちた
			foe.global_position = foe.home
			foe.velocity = Vector2.ZERO
	queue_redraw()
	_light.queue_redraw()


## くさりの上のはし（敵の腰。体の少し前）
func _hook() -> Vector2:
	return Vector2(foe.facing * 5.0, -maxf(14.0, foe._bar_height() * 0.42)) * foe._size


func _key_at() -> Vector2:
	if _loose < 0.0 and _buried():
		return Vector2(4, -4)
	return _hook() + Vector2(0, LINKS * 2.0 + 10.0).rotated(_swing) if _loose < 0.0 else Vector2.ZERO


## 地面にかくれて待っている敵（骨の墓ほりの仲間）：鍵だけが 地面に落ちているように見える（わな）
func _buried() -> bool:
	return foe.get("_hidden") == true


func _drop(_e: Enemy) -> void:
	if has(foe.key_id):
		return
	Game.collected.append(foe.key_id)
	Game.save_game()
	_player = foe.player
	_loose = 0.0
	_v = Vector2(randf_range(-25.0, 25.0), -190.0)
	z_index = 46
	var at := foe.to_global(_key_at())
	_floor = maxf(foe.global_position.y - 6.0, at.y)
	reparent(foe.get_parent())
	rotation = 0.0
	scale = Vector2.ONE
	global_position = at
	Game.sfx("clang", -12.0, 0.1)


func _fly(delta: float) -> void:
	_loose += delta
	if _loose < 2.4:
		_v.y += 520.0 * delta
		global_position += _v * delta
		if global_position.y > _floor and _v.y > 0.0:      # 床ではねる
			global_position.y = _floor
			if _v.y > 45.0:
				Game.sfx("clang", -16.0, 0.2)
			_v = Vector2(_v.x * 0.5, -_v.y * 0.42 if _v.y > 45.0 else 0.0)
		_swing += _v.x * 0.06 * delta
		_from = global_position
		return
	if not is_instance_valid(_player):
		queue_free()
		return
	var k := clampf((_loose - 2.4) / 0.45, 0.0, 1.0)
	global_position = _from.lerp(_player.global_position + Vector2(0, -20), k * k) + Vector2(0, -26.0 * sin(k * PI))
	if k >= 1.0:
		var id: String = foe_key
		Game.show_get(true, "鍵を手に入れた", key_name(id), "この先の 鍵のかかった扉が 開けられる", icon.resource_path, GLOW[world])
		queue_free()


var foe_key := ""


func _enter_tree() -> void:
	if foe != null and is_instance_valid(foe):
		foe_key = foe.key_id


func _draw() -> void:
	if _loose < 0.0:
		if foe.state == Enemy.State.DEAD:
			return
		var hook := _hook()
		for i in (0 if _buried() else LINKS):
			var at := hook + Vector2(0, i * 2.0 + 1.0).rotated(_swing * (0.5 + 0.12 * i))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(0.08, 0.06, 0.07))
			draw_rect(Rect2(at - Vector2(0.5, 0.5), Vector2(1, 1)), Color(0.78, 0.74, 0.66))
	# アイコンの鍵は ななめ（38度）なので、まっすぐ下げる
	var size := 24.0
	draw_set_transform(_key_at(), (deg_to_rad(40.0) if _buried() else _swing - deg_to_rad(38.0)) if _loose < 0.0 else _swing)
	draw_texture_rect(icon, Rect2(-size * 0.5, -size * 0.5, size, size), false)
	draw_set_transform(Vector2.ZERO)


func _paint_light() -> void:
	if _loose < 0.0 and foe.state == Enemy.State.DEAD:
		return
	var c: Color = GLOW[world]
	var beat := 0.75 + 0.25 * sin(_t * 3.2)
	for i in 4:
		c.a = 0.17 * beat
		_light.draw_circle(_key_at(), 5.0 + i * 4.0, c)
	# 2秒に1回、きらっと光る
	var g := fmod(_t, 2.0) / 0.45
	if g < 1.0:
		var r := sin(g * PI) * 8.0
		c = Color(1, 1, 0.9, sin(g * PI))
		var at := _key_at() + Vector2(2, -3)
		for d in [Vector2(1, 0), Vector2(0, 1)]:
			_light.draw_line(at - d * r, at + d * r, c, 1.0)


## HPバーの名前の左に、小さな鍵
func _paint_bar() -> void:
	if _loose >= 0.0 or foe._bar_time <= 0.0 or foe.state == Enemy.State.DEAD or foe._down:
		return
	var y := roundf(-foe._bar_height() * foe._size) - 3.0
	foe._bar.draw_texture_rect(icon, Rect2(-roundf(foe._name_width() * 0.5) - 14.0, y - 11.0, 12, 12), false, Color(1, 1, 1, clampf(foe._bar_time / 0.4, 0.0, 1.0)))
