class_name Chest
extends Interactable
## 宝箱と魔法の本。E で開けると、サブ武器が手に入る／魔法を覚える。一度開けたら、開いたまま。
## content：「slot:accessory」（アクセサリーの装備数が1つ増える）か「sub:弓などの名前」（Game.SUBWEAPONS のキー）か「spell:魔法の名前」（Game.SPELLS のキー）
## か「loot:お金:素材:個数:素材:個数…」（わき道の先の宝箱。例 loot:300:bone:4）

@export var chest_id := ""           ## ゲーム全体で重ならない名前
@export var content := "sub:bow"
@export var guard_group := ""        ## このグループの敵が生きている間は開かない（番人の宝箱。空なら いつでも開く）

var _sprite: Sprite2D


func _ready() -> void:
	super._ready()
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0, -11)
	_sprite.scale = Vector2(0.5, 0.5)      # 絵は2倍の細かさ（48×48）
	_sprite.z_index = -1
	add_child(_sprite)
	prompt = "魔法の本を読む" if _is_book() else "宝箱を開ける"
	_show()


func _is_book() -> bool:
	return content.begins_with("spell:")


func _opened() -> bool:
	return Game.collected.has(chest_id)


func _show() -> void:
	if _is_book():
		_sprite.texture = load("res://assets/icons/book.png")
		_sprite.modulate = Color(0.45, 0.45, 0.5) if _opened() else Color.WHITE
	else:
		# 立体から作った絵（tools/art3d/more4.py の chest3）。底が 地面や枝の線に ぴったり つく
		_sprite.texture = Art.tex("props/chest_open" if _opened() else "props/chest")
		_sprite.scale = Vector2.ONE
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		_sprite.position = Vector2(0, 4.5 - _sprite.texture.get_height() / 2.0)


func can_interact() -> bool:
	return not _opened()


func _guarded() -> bool:
	if guard_group == "":
		return false
	for e in get_tree().get_nodes_in_group(guard_group):
		if e is Enemy and (e as Enemy).hp > 0.0:
			return true
	return false


func get_prompt() -> String:
	return "番人を たおすと 開く" if _guarded() else prompt


func interact(_player: Player) -> void:
	if _guarded():
		Game.sfx("clang", -8.0)
		return
	Game.collected.append(chest_id)
	var id := content.get_slice(":", 1)
	if content.begins_with("slot:"):
		Game.add_accessory_slot(true)
	elif content.begins_with("loot:"):
		var part := content.split(":")
		var goods := {"gold": int(part[1])}
		for i in range(2, part.size() - 1, 2):
			goods[part[i]] = int(part[i + 1])
		Game.sfx("loot_wood", 0.0)
		_show()
		release()
		_spill(goods)
		return          # セーブは 拾ったとき（拾う前に ゲームを閉じても、次に もう一度開けられる）
	elif _is_book():
		Game.learn_spell(id, true)
	else:
		Game.give_sub(id, true)
	Game.save_game()
	_show()
	release()


## お金と素材が 箱から飛び出して、まわりに落ちる。拾うのは loot_drop.gd
## ユーザー（2027-01-01 22:06）「宝箱を開けて素材とかを手に入れる時、ちゃんとアイテムをドロップして欲しい」
func _spill(goods: Dictionary) -> void:
	for kind: String in goods:
		var n: int = goods[kind]
		if n > 0 and not LootDrop.spawn(get_parent(), global_position, kind, n, true):
			Game.give_loot({} if kind == "gold" else {kind: n}, n if kind == "gold" else 0)
