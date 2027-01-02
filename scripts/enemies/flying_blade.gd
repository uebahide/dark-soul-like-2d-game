class_name FlyingBlade
extends Node2D
## まっすぐ飛ぶ刃（すばやい敵の飛び道具）。盾で ふせげる。かべに当たると消える
## kind：feather＝黒い羽のナイフ／arrow＝木の葉の矢／needle＝赤い糸のついた針／wave＝床を走る三日月の斬撃（とびこえる）

var kind := "feather"
var velocity := Vector2.ZERO
var damage := 8.0
var life := 1.6
var wait := 0.0             ## 出てから飛ぶまでの時間（そのあいだ ふるえて 知らせる）
var _t := 0.0
var _hit := false


static func make(parent: Node, pos: Vector2, vel: Vector2, damage_: float, kind_ := "feather", wait_ := 0.0) -> FlyingBlade:
	var b := FlyingBlade.new()
	b.kind = kind_
	b.velocity = vel
	b.damage = damage_
	b.wait = wait_
	b.z_index = 5
	b.rotation = vel.angle()
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("flying_blades")
	return b


## 剣で壊せるか（shot_cut.gd）。床を走る斬撃は 壊せない
func cut_kind() -> String:
	return {"feather": "feather", "arrow": "arrow", "needle": "metal"}.get(kind, "") if _t >= wait and not _hit else ""


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t < wait:
		return
	if _t - delta < wait and wait > 0.0:
		Game.sfx("swing", -9.0)
	var from := global_position
	global_position += velocity * delta
	if _t > wait + life:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not _hit and damage > 0.0:
		var to := p.global_position + Vector2(0, -15) - global_position
		var high := 24.0 if kind == "wave" else 17.0
		if absf(to.x) < (12.0 if kind == "wave" else 9.0) and absf(to.y + (9.0 if kind == "wave" else 0.0)) < high:
			_hit = p.take_hit(damage, global_position.x - signf(velocity.x) * 8.0, 110.0)
			if _hit and kind != "wave":
				queue_free()
				return
	if not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, global_position, 1)).is_empty():
		queue_free()


func _draw() -> void:
	var shake := Vector2(0, sin(_t * 70.0) * 1.2) if _t < wait else Vector2.ZERO
	var fade := clampf((wait + life - _t) / 0.2, 0.0, 1.0)
	match kind:
		"feather":
			draw_line(Vector2(-16, 0), Vector2(-5, 0), Color(0.6, 0.55, 1.0, 0.35 * fade), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 0) + shake, Vector2(-1, -2.6) + shake, Vector2(8, 0) + shake, Vector2(-1, 2.6) + shake]), Color(0.12, 0.1, 0.2, fade))
			draw_line(Vector2(-6, 0) + shake, Vector2(7, 0) + shake, Color(0.78, 0.8, 1.0, fade), 1.0)
		"arrow":
			draw_line(Vector2(-22, 0), Vector2(-8, 0), Color(0.75, 1.0, 0.45, 0.35 * fade), 2.0)
			draw_line(Vector2(-9, 0) + shake, Vector2(7, 0) + shake, Color(0.45, 0.32, 0.2, fade), 1.6)
			draw_colored_polygon(PackedVector2Array([Vector2(11, 0) + shake, Vector2(5, -2.6) + shake, Vector2(5, 2.6) + shake]), Color(0.9, 0.95, 0.8, fade))
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -3) + shake, Vector2(-5, 0) + shake, Vector2(-11, 3) + shake]), Color(0.75, 0.5, 0.15, fade))
		"needle":
			for i in 7:
				draw_line(Vector2(-10 - i * 5, sin(_t * 30.0 + i) * (0.4 + i * 0.35)), Vector2(-15 - i * 5, sin(_t * 30.0 + i + 1) * (0.75 + i * 0.35)), Color(1.0, 0.15, 0.25, (0.9 - i * 0.12) * fade), 1.0)
			draw_line(Vector2(-10, 0) + shake, Vector2(5, 0) + shake, Color(0.8, 0.84, 0.95, fade), 2.0)
			draw_line(Vector2(5, 0) + shake, Vector2(12, 0) + shake, Color(1, 1, 1, fade), 1.0)
		"wave":
			# 床を走る水の三日月（絵の下が床）
			var s := signf(velocity.x)
			draw_set_transform(Vector2.ZERO, -rotation, Vector2(s, 1.0))
			for i in 3:
				var r := 26.0 - i * 5.0
				draw_arc(Vector2(-14.0 - i * 3.0, -12.0), r, -1.15, 1.0, 16, [Color(0.35, 0.75, 1.0, 0.45 * fade), Color(0.65, 0.93, 1.0, 0.8 * fade), Color(1, 1, 1, 0.95 * fade)][i], 5.0 - i * 1.4)
