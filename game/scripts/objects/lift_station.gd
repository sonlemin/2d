class_name LiftStation
extends LanternAnchor
## A Lift Station (FR28, Story 1.24): an anchor you can rest at. The touch, the lit flag and the
## respawn offer are the anchor's, unchanged (GDD Respawn and rest points: both respawn). ↓ while
## standing still in its touch area rests: World heals, deposits the carried embers, starts a new
## dive here and saves (World.rest()).
## It is an interactable (D2): a node in group `interactable` with can_interact(body) and
## interact(player). The Player runs the interact on the tick its intent is true and asks the
## nearest one in range; an NPC (E5) or a journal object (E4) joins the same way.
## Placeholder art; Story 4.6 draws the real station, 1.32 adds the rest sequence and the menu.


func _ready() -> void:
	super._ready()  # an override doesn't chain by itself (probed on 4.7.2): the anchor's setup first
	add_to_group(&"interactable")


## In range is the touch area: where it lights is where ↓ rests. The shape decides, never a
## distance that could disagree with it.
func can_interact(body: Node2D) -> bool:
	return overlaps_body(body)


## Lights itself first, so a rest at a station never leaves it cold whatever the tick order, then
## asks the world to rest. This node is freed by that rest's rebuild, at the end of the frame.
func interact(_player: Node2D) -> void:
	Game.slot.set_flag(id)
	var world := get_tree().get_first_node_in_group(&"world")
	if world != null and world.has_method(&"rest"):
		world.call(&"rest", id)
