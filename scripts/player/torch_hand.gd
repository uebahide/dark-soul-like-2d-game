class_name TorchHand
extends Node2D
## 左手の松明の炎と、松明をふる攻撃（ユーザー 2027-01-02「松明を持つときは盾の代わりに左手に。ガードはできず、ふり回して攻撃できる。
## 単発だけで、攻撃力は低いが、確率で火傷を負わせる。火傷の続くダメージは そんなに強くない」）
## 松明の柄は 主人公の絵に入っている（Game.hero_texture の torch＝盾のかわりに hand_torch を重ねた絵）。ここは 先の炎と、ふった時の火の帯だけを描く。
## 炎の場所は assets/sprites/hero3d/torch.json（tools/art3d/anims.py の torch_points が書く。動きごと・コマごとの [x, y, 体より手前か]）

const BURN_CHANCE := 0.35      ## 当てた時に 火傷を負わせる確率
const BURN_POWER := 0.05       ## 火傷の1回ぶんのダメージ（弱攻撃の何倍か）。0.5秒ごとに、BURN_TIME 秒つづく
const BURN_TIME := 3.0
const TEX := preload("res://assets/props/hand_torch.tres")
const FLAME := Vector2(16, 17)           ## 炎のところの大きさ（hand_torch.tres の上のほう。下は古い柄なので使わない）

static var _points := {}

var player: Player
var t := 0.0


func _init() -> void:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m


func _ready() -> void:
	# 絵のコマが進んだら すぐ描き直す（描き直さないと、炎が 1コマ おくれて 松明の先から はなれる）
	player.sprite.frame_changed.connect(queue_redraw)
	player.sprite.animation_changed.connect(queue_redraw)


static func points(left: bool) -> Dictionary:
	if _points.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/hero3d/torch.json"))
		if d is Dictionary:
			_points = d
	return _points.get("l" if left else "r", {})


## いまの絵での 松明の先 [x, y, 手前か]（x は 向いているほうが +）
func tip() -> Array:
	var list: Array = points(player.facing < 0).get(String(player.sprite.animation), [])
	return list[mini(player.sprite.frame, list.size() - 1)] if not list.is_empty() else [11.0, -38.0, 1]


func step(delta: float, on: bool) -> void:
	visible = on and player.sprite.visible
	if not visible:
		return
	t += delta
	z_index = 1 if int(tip()[2]) == 1 else -1
	queue_redraw()


func _draw() -> void:
	var f := float(player.facing)
	var p := tip()
	var at := Vector2(p[0] * f, p[1])
	_trail(f)
	# 走ったり落ちたりすると、炎が うしろへ なびく
	var wind := player.velocity + (Vector2(f * 260.0, 0) if player.sprite.animation == "torch" and player.sprite.frame in [4, 5, 6] else Vector2.ZERO)
	var lean := clampf(-wind.x * 0.0035, -0.75, 0.75)
	var tall := clampf(1.0 + wind.y * 0.0012, 0.75, 1.3)
	draw_circle(at + Vector2(0, -5), 13.0 + sin(t * 17.0), Color(1.0, 0.55, 0.18, 0.10))
	draw_circle(at + Vector2(0, -5), 8.0 + sin(t * 23.0) * 0.6, Color(1.0, 0.65, 0.25, 0.12))
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-lean, tall), at))
	var k := TEX.get_width() / 128.0
	draw_texture_rect_region(TEX, Rect2(-8, -15, 16, 17), Rect2(Vector2(int(t * 11.0) % 8 * 16, 0) * k, FLAME * k))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## ふった時に 先が通った道へ、火の帯を残す
func _trail(f: float) -> void:
	var s := player.sprite
	if s.animation != "torch" or s.frame < 3 or s.frame > 9:
		return
	var list: Array = points(player.facing < 0).get("torch", [])
	var head := minf(s.frame + s.frame_progress * 0.6, 7.0)
	var tail := maxf(2.0, s.frame + s.frame_progress - 3.4)
	var n := 34
	for i in n:
		var u := float(i) / (n - 1)               # 0＝古いほう、1＝先
		var at := lerpf(tail, head, u)
		if tail >= head:
			return
		var a := int(at)
		var q := func(j: int) -> Vector2:
			var w: Array = list[clampi(j, 0, list.size() - 1)]
			return Vector2(w[0] * f, w[1] - 3.0)
		var c: Vector2 = q.call(a).cubic_interpolate(q.call(a + 1), q.call(a - 1), q.call(a + 2), at - a)
		var jig := Vector2(sin(i * 2.4 + t * 30.0), cos(i * 3.1 + t * 26.0)) * (1.0 - u) * 2.2 + Vector2(0, -(1.0 - u) * 4.0)
		draw_circle(c + jig, 1.5 + 5.5 * u, Color(0.95, 0.30 + 0.25 * u, 0.06, 0.20 + 0.22 * u))
		draw_circle(c + jig * 0.6, 0.6 + 3.2 * u, Color(1.0, 0.62 + 0.28 * u, 0.22 + 0.4 * u, 0.25 + 0.45 * u))


## 松明を 敵や物に当てる（player.gd の _check_hits から）。当たったら true
static func strike(p: Player, body: Node, damage: float, poise: float) -> bool:
	if body.has_method("fire_hit"):        # つたのかべは 燃える
		body.fire_hit()
		return true
	Elements.now = "fire"
	var hit: bool = body.take_hit(damage, p.global_position.x, poise, 70.0)
	Elements.now = ""
	if hit:
		Game.sfx("sub_torch_hit", -3.0, 0.06)
		var e := body as Enemy
		if e != null and e.state != Enemy.State.DEAD and randf() < BURN_CHANCE:
			WeaponStatus.on(e).burn(p.base_damage * Game.damage_mult() * BURN_POWER, false, BURN_TIME)
	return hit
