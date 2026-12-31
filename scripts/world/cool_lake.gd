class_name CoolLake
extends StaticBody2D
## 溶岩の湖。同じ link のレバー（水門）を動かすと、天井から水が落ちて、溶岩が 黒い岩に固まり、歩いて渡れるようになる。
## 位置は 湖の左上のかど（岩の表面）。lava は、消す溶岩（pool）

@export var link := ""
@export var size := Vector2(320, 48)
@export var fall := 200.0            ## 天井までの高さ（水の長さ）
@export var lava: NodePath

var _shape := CollisionShape2D.new()
var _rock := Sprite2D.new()


func _ready() -> void:
	add_to_group("switch_gates")
	collision_layer = 1
	collision_mask = 0
	_shape.shape = RectangleShape2D.new()
	_shape.shape.size = size
	_shape.position = size / 2.0
	_shape.disabled = true
	add_child(_shape)
	_rock.texture = Art.tex("props/basalt")
	_rock.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rock.region_enabled = true
	_rock.region_rect = Rect2(0, 0, size.x, size.y)
	_rock.centered = false
	_rock.position.y = -4.0
	_rock.z_index = 4
	_rock.visible = false
	add_child(_rock)
	if Game.collected.has(link):
		_solid()


func open() -> void:
	Game.sfx("splash", 0.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(5.0)
	var n := maxi(2, int(size.x / 110.0))
	var falls := []
	for i in n:
		var w := Sprite2D.new()
		w.texture = Art.tex("props/waterfall")
		w.position = Vector2(size.x * (i + 0.5) / n, -fall / 2.0)
		w.scale = Vector2(0.7, fall / 128.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/waterfall.gdshader")
		m.set_shader_parameter("tiles", w.scale)
		w.material = m
		w.z_index = 2
		w.modulate.a = 0.0
		add_child(w)
		falls.append(w)
		var st := CPUParticles2D.new()
		Hot.steam(st, 60, size.x / n / 2.0)
		st.one_shot = false
		st.explosiveness = 0.0
		st.position = Vector2(w.position.x, 0)
		add_child(st)
		falls.append(st)
	var t := create_tween()
	for f in falls:
		if f is Sprite2D:
			t.parallel().tween_property(f, "modulate:a", 1.0, 0.4)
	t.tween_callback(func() -> void: Game.sfx("spell_ice_spear_break", -4.0))
	_rock.visible = true
	_rock.modulate = Color(1.9, 0.9, 0.5, 0.0)
	t.tween_property(_rock, "modulate", Color(1.5, 0.8, 0.6, 1.0), 1.2)
	t.tween_callback(_solid)
	t.tween_property(_rock, "modulate", Color.WHITE, 1.6)
	for f in falls:
		if f is Sprite2D:
			t.parallel().tween_property(f, "modulate:a", 0.0, 1.4)
		else:
			t.parallel().tween_callback(func() -> void: f.emitting = false).set_delay(1.0)
	t.tween_interval(1.4)
	t.tween_callback(func() -> void:
		for f in falls:
			f.queue_free())


func _solid() -> void:
	_rock.visible = true
	_shape.set_deferred("disabled", false)
	for f in get_node("../../Props").get_children():      # 奥の溶岩の滝も止まる
		if f.name.begins_with("Waterfall") or f.name.begins_with("FallLight"):
			if Rect2(global_position + Vector2(0, -fall - 32.0), size + Vector2(0, fall)).has_point(f.global_position):
				f.queue_free()
	var l := get_node_or_null(lava)
	if l != null:
		l.queue_free()
