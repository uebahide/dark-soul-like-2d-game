class_name FrostSpikes
extends Node2D
## 床から つき出す氷のとげ（氷串の兵・氷の竜・最初の王）。床が白くひび割れて知らせてから、つき出す。防御できない。背の低いものは とびこえられる

var damage := 14.0
var width := 14.0           ## 中心から左右への広さ
var height := 26.0
var warn := 0.4
var life := 0.45
var delay := 0.0
var dark := Color(0.05, 0.12, 0.25)      ## ふちの色。3つの色を変えると、さんご・根・骨の とげにもなる
var mid := Color(0.45, 0.7, 0.9)
var lit := Color(0.85, 0.97, 1.0)
var _t := 0.0
var _hit := false
var _seed := 0


static func make(parent: Node, pos: Vector2, damage_: float, opts := {}) -> FrostSpikes:
	var f := FrostSpikes.new()
	f.damage = damage_
	for k in opts:
		f.set(k, opts[k])
	f.z_index = 3
	f._seed = int(pos.x)
	parent.add_child(f)
	f.global_position = pos
	f.add_to_group("frost_spikes")
	return f


## 1列にならべて、順番につき出す
static func row(parent: Node, from: Vector2, dir: float, count: int, damage_: float, opts := {}, step := 28.0, gap := 0.09) -> void:
	for i in count:
		var o := opts.duplicate()
		o["delay"] = i * gap
		FrostSpikes.make(parent, from + Vector2(dir * i * step, 0), damage_, o)


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	_t += delta
	queue_redraw()
	if _t >= warn and _t - delta < warn:
		Game.sfx("clang", -15.0)
	if _t > warn + life + 0.25:
		queue_free()
		return
	if _hit or _t < warn or _t > warn + life - 0.1:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var to := p.global_position - global_position
		if absf(to.x) < width + 3.0 and to.y > -height and to.y < 12.0:
			_hit = p.take_hit(damage, global_position.x, 110.0, true)


func _draw() -> void:
	if delay > 0.0:
		return
	var k := clampf(_t / warn, 0.0, 1.0)
	for i in 5:
		var a := (i - 2) * width * 0.45
		draw_line(Vector2(a, 0), Vector2(a + (5.0 if i % 2 else -5.0), 2.0), Color(lit, k), 1.5)
	if _t < warn:
		draw_rect(Rect2(-width, -4.0 * k, width * 2.0, 4.0 * k), Color(mid.lightened(0.3), 0.35 * k))
		return
	var u := _t - warn
	var up := minf(1.0, u / 0.06)
	var fade := clampf(1.0 - (u - life) / 0.25, 0.0, 1.0)
	var n := maxi(3, int(width / 4.0))
	for i in n:
		var x := lerpf(-width, width, (i + 0.5) / n)
		var tall := height * up * (0.72 + 0.28 * absf(sin(_seed + i * 2.3))) * (1.0 - 0.35 * absf(x) / width)
		var tip := Vector2(x + x * 0.35 + sin(_seed * 0.7 + i) * 3.0, -tall)
		var w := 4.4
		draw_colored_polygon(PackedVector2Array([Vector2(x - w - 1.2, 1), tip + Vector2(0, -2), Vector2(x + w + 1.2, 1)]), Color(dark, fade))
		draw_colored_polygon(PackedVector2Array([Vector2(x - w, 1), tip, Vector2(x + w, 1)]), Color(mid, fade))
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.7, 1), tip, Vector2(x, 1)]), Color(lit, fade))
