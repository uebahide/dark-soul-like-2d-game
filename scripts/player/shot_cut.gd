class_name ShotCut
extends Node2D
## 剣で 飛んでくる物を壊す（ユーザー 2027-01-02）。剣が振りぬかれている間に、刃の届く所へ来た物だけ。
## 壊せるのは 魔法でない物：頭蓋骨・矢・くもの糸・墓石・羽・刃。飛ぶ側は cut_kind() で種類を答える（"" は壊せない）
## 　cut()  … 壊された時に飛ぶ側がすること（無ければ 消えるだけ）
## この Node2D は、壊れて飛びちる かけらの絵

const EARLY := 0.05            ## 振りの当たりより これだけ早くから
const LATE := 0.04             ## これだけ後まで 受けつける
const LIFE := 0.55

## 種類 → [音（音楽担当）, まだ無い時の音, 大きさ, かけらの数, 粉の色]
const KINDS := {
	"bone": ["break_bone", "loot_bone", 0.0, 9, Color(0.93, 0.90, 0.80)],
	"arrow": ["break_arrow", "loot_wood", 0.0, 5, Color(0.80, 0.62, 0.40)],
	"web": ["break_web", "step", 0.0, 0, Color(0.90, 0.92, 0.98)],
	"stone": ["break_stone", "slam", 0.0, 9, Color(0.66, 0.65, 0.70)],
	"feather": ["break_feather", "loot_soft", 0.0, 5, Color(0.28, 0.25, 0.36)],
	"metal": ["parry_metal", "clang", 0.0, 3, Color(1.0, 0.85, 0.5)],
}

var _kind := "bone"
var _dir := 1.0
var _t := 0.0
var _tex: Texture2D
var _bits: Array = []          # かけら {at, v, rot, spin, src, size}


## 剣を振っている間、player.gd が毎コマ呼ぶ
static func check(p: Player, a: Dictionary, t: float) -> void:
	if t < a["hit_from"] - EARLY or t > a["hit_to"] + LATE or a["hit_to"] > 5.0 and p._attack != "plunge":
		return
	var shape := p.hitbox.get_node("Shape") as CollisionShape2D
	var box := shape.global_transform * (shape.shape as RectangleShape2D).get_rect()
	box = box.merge(Rect2(p.global_position + Vector2(p.facing * 6.0, -26.0), Vector2.ONE)).grow(7.0)
	for group in ["enemy_shots", "flying_blades"]:
		for s: Node2D in p.get_tree().get_nodes_in_group(group):
			if not s.has_method("cut_kind") or s.is_queued_for_deletion() or not box.has_point(s.global_position):
				continue
			var kind: String = s.cut_kind()
			if kind == "":
				continue
			burst(s, kind, p.facing)
			if s.has_method("cut"):
				s.cut()
			else:
				s.queue_free()
			Game.hitstop(0.05)
			p.shake(2.0)


## 音と、飛びちる かけら
static func burst(s: Node2D, kind: String, dir: float) -> void:
	var k: Array = KINDS[kind]
	Game.sfx(k[0] if ResourceLoader.exists("res://assets/audio/%s.wav" % k[0]) else k[1], k[2])
	var f := ShotCut.new()
	f._kind = kind
	f._dir = dir
	f.z_index = 6
	var spr: Sprite2D = null
	for c in s.get_children():
		if c is Sprite2D:
			spr = c
	var size := Vector2(14, 14)
	var turn := 0.0
	if spr != null and spr.texture != null:
		f._tex = spr.texture
		size = spr.texture.get_size() * spr.global_scale.abs()
		turn = spr.global_rotation
	s.get_parent().add_child(f)
	f.global_position = s.global_position
	f._scatter(size, turn)


func _scatter(size: Vector2, turn: float) -> void:
	var n: int = KINDS[_kind][3]
	var cols := 3 if n >= 9 else n
	var rows := 3 if n >= 9 else 1
	if n == 0:
		cols = 0
	for i in cols * rows:
		var c := Vector2(i % cols, i / cols)
		var part := Vector2(1.0 / cols, 1.0 / rows)
		var off := ((c + Vector2(0.5, 0.5)) * part - Vector2(0.5, 0.5)) * size
		_bits.append({"at": off.rotated(turn), "rot": turn, "spin": randf_range(-16, 16), "src": Rect2(c * part, part), "size": part * size,
			"v": Vector2(_dir * randf_range(20, 130), randf_range(-150, -20)) + off.rotated(turn).normalized() * 50.0})


func _process(delta: float) -> void:
	_t += delta
	for b in _bits:
		b.v.y += (160.0 if _kind == "feather" else 520.0) * delta
		if _kind == "feather":
			b.v *= exp(-4.0 * delta)
		b.at += b.v * delta
		b.rot += b.spin * delta
	if _t > LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var col: Color = KINDS[_kind][4]
	# ぶつかった瞬間の 白い十字と、広がる粉
	if _t < 0.12:
		var s := 1.0 - _t / 0.12
		for d in [Vector2(1, 0.35), Vector2(-0.35, 1)]:
			var v: Vector2 = d.normalized() * 17.0 * (0.5 + 0.5 * s)
			var w := Vector2(-v.y, v.x).normalized() * 2.2 * s
			draw_colored_polygon(PackedVector2Array([v, w, -v, -w]), Color(1, 1, 0.94, s))
	for i in 9:
		var dir := Vector2.from_angle(i * 0.7 + 0.3)
		var at := dir * (4.0 + 20.0 * (1.0 - pow(1.0 - k, 3.0))) + Vector2(_dir * 10.0 * k, 12.0 * k * k)
		draw_rect(Rect2(at, Vector2.ONE * (1.5 if i % 2 else 1.0)), Color(col, 1.0 - k))
	if _kind == "web":             # 切れた糸が ちぢれて落ちる
		for i in 8:
			var d := Vector2.from_angle(i * TAU / 8.0 + 0.2)
			var a := d * (3.0 + 10.0 * k) + Vector2(_dir * 14.0 * k, 26.0 * k * k)
			var b := a + d.rotated(sin(i * 2.0 + _t * 9.0) * 0.9) * 7.0 * (1.0 - 0.5 * k)
			draw_line(a, b, Color(col, 0.9 * (1.0 - k)), 1.0)
	if _tex != null:
		for b in _bits:
			draw_set_transform(b.at, b.rot)
			draw_texture_rect_region(_tex, Rect2(-b.size * 0.5, b.size), Rect2(b.src.position * _tex.get_size(), b.src.size * _tex.get_size()), Color(1, 1, 1, clampf((1.0 - k) * 2.5, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO)
