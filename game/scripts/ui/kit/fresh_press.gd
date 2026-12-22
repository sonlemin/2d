class_name FreshPress
extends RefCounted
## "A press the player means" for a screen that opens in the middle of play (UX-DR85): the death
## card. The first file of the UI kit, the one place under ui/ that may read raw input (AR35).
## At sonlm's look (2026-12-22) any button closed the card, and it "closed by accident": the hands
## were still playing. So only CLOSE counts, and at first only once every gameplay button has been up
## together for QUIET_TICKS since the screen opened. After that a held move key no longer matters.
## That wait is for the first moments only. At the next look (2026-12-23) keys pressed quickly in a
## row never left 0.4 s of quiet, so the card ignored Jump and Attack until it went by itself ("I
## dont think Z and X close it"). From OPEN_TICKS on, a fresh CLOSE press counts whatever the hands
## are doing: a press that late is no leftover of the fight.
## "The arrows never close it" (sonlm's rule, same look) is held per press, not per binding: the Up
## arrow is bound to Jump as well as to move_up, and one key event makes both "just pressed" on the
## same tick (probed on 4.7.2 in the code review of 1.29, where Up closed the card). So a close
## press does not count on a tick a move action goes down too.
## Make one per screen; call poll() once per physics tick the screen takes presses (never in a
## pause: its age stands still there). Story 1.31 replaces CLOSE with `menu_confirm`; the wait for
## quiet hands and its end stay.

## Every gameplay action: what the hands may still be on. Never ui_*, never a dev_* action.
const PLAY: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]
## The two that close it. Never a move key: it is held or tapped all the time.
const CLOSE: Array[StringName] = [&"jump", &"attack"]
## The four that steer: a press that comes with one of them is an arrow's, whatever else the key is
## bound to.
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
## Ticks (0.4 s) with everything up: longer than the gap between two taps in a fight, and under the
## 0.6 s lock, so whoever lets go at the death can close the card as soon as World allows.
const QUIET_TICKS := 24
## Ticks (1.5 s) the screen has been up, from which a fresh CLOSE press needs no quiet before it
## (sonlm, 2026-12-23): long enough that the fight's last presses are over, and early in the card's
## 5 s, so its own key never reads as dead.
const OPEN_TICKS := 90

var _ticks := 0  # polls so far: the screen's age
var _quiet := 0
var _ready_to_close := false  # the hands were off once: it stays so


## True on the physics tick a press may close the screen.
func poll() -> bool:
	_ticks += 1
	var steered := MOVES.any(func(a: StringName) -> bool: return Input.is_action_just_pressed(a))
	var meant := _ready_to_close or _ticks >= OPEN_TICKS
	var hit := meant and not steered and CLOSE.any(func(a: StringName) -> bool: return Input.is_action_just_pressed(a))
	# just_pressed too: a tap that goes down and up inside one tick is no longer "pressed".
	if PLAY.any(func(a: StringName) -> bool: return Input.is_action_pressed(a) or Input.is_action_just_pressed(a)):
		_quiet = 0
	else:
		_quiet += 1
		_ready_to_close = _ready_to_close or _quiet >= QUIET_TICKS
	return hit
