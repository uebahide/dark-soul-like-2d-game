class_name KeyDoor
extends Interactable
## 鍵のかかった扉。鍵は、手前にいる強い敵（Enemy の key_id）を たおすと手に入る。一度開けると、ずっと開いたまま。
## 口は 幅2マス・高さ4マス。上は 天井まで岩なので、とびこえられない。

@export var key_id := ""        ## 鍵の名前（key_＋ステージのファイル名。名前の表は key_keeper.gd の NAMES）
@export var holder := ""        ## 鍵を持っている敵（場面のファイル名。例："troll"）
@export var boss_id := ""       ## このステージのボス。もう倒したセーブでは、はじめから開いている
@export var from_side := -1     ## 主人公が来る側（-1＝左から、1＝右から）

@onready var wall: CollisionShape2D = $Wall/Shape
@onready var leaf: Sprite2D = $Leaf
@onready var lock: Sprite2D = $Leaf/Lock
@onready var chain: Sprite2D = $Leaf/Chain

var opened := false
var _say := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("key_doors")
	# とびらは、進む先のほうの柱に ちょうつがいがある
	leaf.position.x = -16.0 * from_side
	leaf.offset.x = 16.0 * from_side
	lock.position.x = 16.0 * from_side
	chain.position.x = 16.0 * from_side
	if Game.collected.has(open_id()) or Game.defeated_bosses.has(boss_id):
		_set_open()


func open_id() -> String:
	return "door_" + key_id


func has_key() -> bool:
	return KeyKeeper.has(key_id)


func holder_name() -> String:
	var now := KeyKeeper.holder_name(key_id)
	return now if now != "" else Game.foe_name(holder)


## 先のほうにいる（前のセーブで、もう通りぬけている）ときは、内側から かんぬきを外せる
func _inside() -> bool:
	return _player_inside != null and signf(_player_inside.global_position.x - global_position.x) == -float(from_side)


func can_interact() -> bool:
	return not opened


func get_prompt() -> String:
	if has_key():
		return "鍵で 扉を開ける"
	return "かんぬきを外す" if _inside() else "鍵が かかっている"


func _process(delta: float) -> void:
	_say -= delta


func interact(_player: Player) -> void:
	if opened:
		return
	if not has_key() and not _inside():
		if _say <= 0.0:
			_say = 2.5
			Game.sfx("clang", -10.0)
			Game.banner.emit("%sが いる" % KeyKeeper.key_name(key_id), "鍵は %sが 持っている" % holder_name(), Color(0.95, 0.8, 0.5))
			var t := create_tween()
			for k in 4:
				t.tween_property(lock, "rotation", 0.22 * (1 if k % 2 == 0 else -1), 0.05)
			t.tween_property(lock, "rotation", 0.0, 0.05)
		return
	opened = true
	Game.collected.append(open_id())
	Game.save_game()
	release()
	Game.sfx("clang", -2.0, 0.0)
	Game.banner.emit("扉が 開いた", "", Color(0.95, 0.85, 0.6))
	var t := create_tween()
	t.tween_property(lock, "position:y", lock.position.y + 26.0, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(lock, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(chain, "position:y", chain.position.y + 18.0, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(chain, "modulate:a", 0.0, 0.3)
	t.tween_callback(func() -> void:
		Game.sfx("slam", -8.0)
		wall.set_deferred("disabled", true))
	t.tween_property(leaf, "scale:x", 0.2, 0.7).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(leaf, "modulate", Color(0.6, 0.6, 0.64), 0.7)
	t.tween_callback(_set_open)


func _set_open() -> void:
	opened = true
	release()
	lock.visible = false
	chain.visible = false
	leaf.scale.x = 0.2
	leaf.modulate = Color(0.6, 0.6, 0.64)
	wall.set_deferred("disabled", true)
	set_deferred("monitoring", false)
