class_name LanternAnchor
extends Area2D
## A lantern anchor (FR27, Story 1.24): touch it and it is lit, for good, and it becomes the place a
## death brings you back to when it is deeper than the dive's point. Respawn only: it never heals,
## deposits or saves (a Lift Station does, and is one of these with a rest added).
## Lit is the slot flag whose id is this object's id (D4): the header id is save data, and the next
## resume save writes it. The sprite follows the flag, never a cached bool, so a load, a reset or a
## new game turns it cold again with no rebuild.
## A lantern, not a light (D10, sonlm 2026-11-27): an unshaded sprite that turns from cold to amber.
## No PointLight2D and no LightSource, so it takes no slot of the light budget and lures nothing.
## Touch is polled (AR30), and the offer is made on every touched tick, lit or not (D6): that is
## what makes an already-lit anchor the respawn point again after a rest moved the point up.
## It works without World's commands (D13): in a room with no world node, or under RoomHarness'
## stub, it still lights and nothing else happens.

## The header id (`obj=<id>@c,r`), set by room.spawn()'s args before _ready().
var id: StringName

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	assert(id != &"", "LanternAnchor: no id (RoomLoader gives every persistent object its obj= id)")
	_sprite.material = Fx.unshaded()  # an unlit anchor must read in the dark, or nobody finds it
	_show_lit()
	Game.slot.flag_set.connect(_on_flag_set)  # a method: dropped with the node


func is_lit() -> bool:
	return Game.slot.has_flag(id)


## Room children tick before the Player, so this reads where the player's last tick left them, and
## the overlap list lags a move by one physics step more (probed on 4.7.2, Story 1.24).
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if not body.is_in_group(&"player") or body.get(&"is_dead") != false:
			continue
		Game.slot.set_flag(id)  # a no-op once lit
		var world := get_tree().get_first_node_in_group(&"world")
		if world != null and world.has_method(&"offer_respawn"):
			world.call(&"offer_respawn", id)  # World decides "deeper" (DiveState.is_deeper())
		return


func _on_flag_set(flag: StringName, _value: bool) -> void:
	if flag == id:
		_show_lit()


## Frame 0 cold, frame 1 lit (Fx.EFFECTS `anchor_light`: one steady change, nothing flashes).
func _show_lit() -> void:
	_sprite.frame = 1 if is_lit() else 0
