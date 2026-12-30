class_name Chest
extends Interactable
## 宝箱と魔法の本。E で開けると、サブ武器が手に入る／魔法を覚える。一度開けたら、開いたまま。
## content：「slot:accessory」（アクセサリーの装備数が1つ増える）か「sub:弓などの名前」（Game.SUBWEAPONS のキー）か「spell:魔法の名前」（Game.SPELLS のキー）

@export var chest_id := ""           ## ゲーム全体で重ならない名前
@export var content := "sub:bow"

var _sprite: Sprite2D


func _ready() -> void:
	super._ready()
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0, -11)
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
		_sprite.texture = load("res://assets/icons/chest_open.png" if _opened() else "res://assets/icons/chest.png")


func can_interact() -> bool:
	return not _opened()


func interact(_player: Player) -> void:
	Game.collected.append(chest_id)
	var id := content.get_slice(":", 1)
	if content.begins_with("slot:"):
		Game.add_accessory_slot()
	elif _is_book():
		Game.learn_spell(id)
	else:
		Game.give_sub(id)
	Game.save_game()
	_show()
	release()
