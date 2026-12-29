extends Node
## 組み立て用スクリプトの共通の道具。build_enemies.gd と build_project.gd がこれを受けつぐ。
## ここを変えると全部の組み立てに関わるので、変えるときは本体のスレッドで。

# ---------------------------------------------------------------- 共通
func own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		if c.scene_file_path == "":
			own(c, root)


func save_scene(root: Node, path: String) -> void:
	own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed: " + path)
	err = ResourceSaver.save(ps, path)
	if err != OK:
		push_error("save failed: " + path)
	root.free()


func inst(path: String) -> Node:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


func rect_shape(size: Vector2, local := false) -> RectangleShape2D:
	var s := RectangleShape2D.new()
	s.size = size
	s.resource_local_to_scene = local
	return s


func col(parent: Node, shape: Shape2D, pos := Vector2.ZERO, node_name := "Shape") -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.name = node_name
	c.shape = shape
	c.position = pos
	parent.add_child(c)
	return c


func flash_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/flash.gdshader")
	m.resource_local_to_scene = true
	return m


func light(parent: Node, pos: Vector2, color: Color, energy: float, tex_scale: float, flicker := true) -> PointLight2D:
	var l := PointLight2D.new()
	l.name = "Light"
	l.texture = load("res://assets/props/light.png")
	l.texture_scale = tex_scale
	l.color = color
	l.energy = energy
	l.position = pos
	if flicker:
		l.set_script(load("res://scripts/world/flicker_light.gd"))
		l.set("base_energy", energy)
	parent.add_child(l)
	return l


func anim_sprite(frames: String, anim: String, node_name := "Sprite") -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.name = node_name
	s.sprite_frames = load("res://resources/%s_frames.tres" % frames)
	s.animation = anim
	s.autoplay = anim
	return s
