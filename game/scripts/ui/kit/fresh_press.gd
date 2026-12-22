class_name FreshPress
extends RefCounted
## "Any fresh press" for a screen that goes on when the player does something (UX-DR85): the death
## card. The first file of the UI kit, the one place under ui/ that may read raw input (AR35).
## Polled on the physics tick. A button already held when the screen opened is not a press: it
## counts only when it goes down again. Story 1.31 replaces this with `menu_confirm`.

## Every gameplay action: a player who wants to go on reaches for whatever is under their thumb.
## Never ui_*, never a dev_* action.
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]


## True on the physics tick any of them goes down.
static func any() -> bool:
	return ACTIONS.any(func(a: StringName) -> bool: return Input.is_action_just_pressed(a))
