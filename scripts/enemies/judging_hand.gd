class_name JudgingHand
extends Node2D
## 上から落ちてくる光の手（百手の司祭が よぶ）、小さな鐘（鐘の司教が よぶ）、つらら（氷底の竜・最初の王）。床の光の輪で知らせてから落ちる。防御できない。輪から出れば よけられる

static var HAND: Texture2D = HdTex.of(preload("res://assets/sprites/judging_hand.png"))
static var ICICLE: Texture2D = HdTex.of(preload("res://assets/sprites/icicle.png"))
const WARN := 0.72          ## 輪が出てから、床に落ちるまでの秒数
const WIDTH := 20.0         ## 当たる幅（中心から左右へ）

var damage := 14.0
var delay := 0.0            ## この秒数だけ待ってから始まる
var texture: Texture2D = HAND
var _t := 0.0
var _landed := false
var _hand := Sprite2D.new()


static func make(parent: Node, pos: Vector2, damage_: float, look: Texture2D = HAND) -> JudgingHand:
	var h := JudgingHand.new()
	h.damage = damage_
	h.texture = look
	h.z_index = 4
	parent.add_child(h)
	h.global_position = pos
	h.add_to_group("judging_hands")
	return h


func _ready() -> void:
	_hand.texture = texture
	_hand.modulate = Color(1.0, 0.93, 0.75, 0.0) if texture == HAND else (Color(1, 1, 1, 0) if texture == ICICLE else Color(0.72, 0.62, 0.52, 0.0))
	add_child(_hand)


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	_t += delta
	queue_redraw()
	# 高い所に うっすら現れて、最後の0.14秒で いっきに落ちる
	var fall := clampf((_t - (WARN - 0.14)) / 0.14, 0.0, 1.0)
	_hand.position.y = lerpf(-150.0, 4.0 - texture.get_height() * 0.5, fall * fall)
	_hand.modulate.a = clampf(_t / 0.4, 0.0, 0.8) if not _landed else clampf(1.0 - (_t - WARN - 0.18) / 0.35, 0.0, 1.0)
	if _t >= WARN and not _landed:
		_landed = true
		Game.sfx("slam", -8.0)
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			var to := p.global_position - global_position
			if absf(to.x) < 140.0:
				p.shake(2.0)
			if absf(to.x) < WIDTH and to.y > -72.0 and to.y < 14.0:
				p.take_hit(damage, global_position.x, 90.0, true)
	if _t > WARN + 0.55:
		queue_free()


func _draw() -> void:
	if delay > 0.0:
		return
	var k := clampf(_t / WARN, 0.0, 1.0)
	if not _landed:
		draw_rect(Rect2(-WIDTH, -150, WIDTH * 2.0, 150), Color(1.0, 0.85, 0.5, 0.05 + 0.1 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, WIDTH + 3.0, Color(0.6, 0.1, 0.06, 0.25 + 0.4 * k))
		draw_arc(Vector2.ZERO, lerpf(WIDTH + 18.0, WIDTH + 3.0, k), 0.0, TAU, 26, Color(1.0, 0.8, 0.4, 0.9), 2.5)
	else:
		var w := clampf((_t - WARN) / 0.4, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
		draw_arc(Vector2.ZERO, lerpf(18.0, 54.0, w), 0.0, TAU, 26, Color(1.0, 0.85, 0.5, 0.8 * (1.0 - w)), 3.0)
