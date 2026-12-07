class_name HudPips
extends Control
## The four HP pips of the left gutter (Story 1.25 AC4, AC5; UX-DR32, UX-DR21, UX-DR138). Full =
## a filled square in the HP role; empty = a 1 px outline in the EMPTY role, never a dim fill. HP
## is lost from the bottom pip up (the HUD mock's 3 / 4). A lost pip cracks and shakes for
## CRACK_TICKS, then is an outline (D6, tune after play); a heal, a rest or a respawn shows the new
## HP at once, with no cue (UX gives a heal no animation).
## Gutters routes the life's Health here and ticks it; this part holds no state object. The
## invulnerability blink is the row's `modulate.a`, set by Gutters (blink()): alpha is not shape,
## so it needs no redraw.
## Time is physics ticks (D7): they run 60 a real second through a hitstop, and
## `delta / Engine.time_scale` misreads on the frame a hit lands.

## Ticks (200 ms) a lost pip is the cracked square: the invulnerability blink's first lit run, so
## the pip cracks while the row is lit, the row goes dark as the crack ends, and it comes back with
## the pip as an outline (D6; EXPERIENCE Game Feel "HP lost").
const CRACK_TICKS := 12
const SHAKE_STEP := 3  ## ticks each shake offset holds (50 ms)
## px in x per step: right, left, right, then still for the last three ticks. Drawn as an offset
## inside the draw, never a node's position (D5). A crack tuned longer than the table (CRACK_TICKS
## is tuned after play) holds its last entry, still, to its end.
const SHAKE_X: Array[int] = [1, -1, 1, 0]

var _hp := Health.MAX
var _crack_start := -1  # Engine.get_physics_frames() of the hit whose crack is drawing; -1 none
var _crack_from := 0  # pips [_crack_from, _crack_to) are the ones that hit emptied
var _crack_to := 0
var _offset := 0  # the shake's x offset as last ticked


func _ready() -> void:
	HudArt.place(self)


## Health.changed: the new HP at once. It never starts a crack and never ends one: `damaged` comes
## first with the HP already lowered, and the `changed` that follows it carries the same value.
func show_hp(hp: int) -> void:
	if hp == _hp:
		return
	_hp = hp
	queue_redraw()


## Health.damaged: the `amount` pips above `hp` (the HP left) just emptied, on physics frame `now`.
## Tick 0 is the hit's own tick whoever dealt it: World's spike poll and the Player's contact poll
## both run before the HUD's tick of that frame.
func crack(hp: int, amount: int, now: int) -> void:
	_hp = hp
	_crack_start = now
	_crack_from = hp
	_crack_to = hp + amount
	_offset = _shake_at(0)
	queue_redraw()


## A new life (Gutters.bind_player()): no crack is left over from the last one.
func clear_crack() -> void:
	if _crack_start < 0:
		return
	_crack_start = -1
	_offset = 0
	queue_redraw()


## Once per physics tick, with the frame number. Redraws only when the picture changes: a new
## shake offset, or the crack's end.
func tick(now: int) -> void:
	if _crack_start < 0:
		return
	var t := now - _crack_start
	if t >= CRACK_TICKS:
		clear_crack()
		return
	var offset := _shake_at(t)
	if offset != _offset:
		_offset = offset
		queue_redraw()


## The invulnerability blink (EFFECTS pip_blink): the whole row's alpha.
func blink(alpha: float) -> void:
	if modulate.a != alpha:
		modulate.a = alpha


## UX-DR127: under reduced motion the cracked square sits still for the same ticks.
func _shake_at(t: int) -> int:
	@warning_ignore("integer_division")
	return 0 if Fx.reduced_motion() else SHAKE_X[mini(t / SHAKE_STEP, SHAKE_X.size() - 1)]


## Every rect drawn now, {rect, color} in screen pixels.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var full := Game.palette.color(Palettes.Role.HP)
	var empty := Game.palette.color(Palettes.Role.EMPTY)
	for n in Health.MAX:
		var at := Vector2i(HudArt.PIP_X, HudArt.VALUE_TOP + HudArt.PIP_PITCH * n)
		var square := Rect2(at, Vector2i(HudArt.PIP_SIZE, HudArt.PIP_SIZE))
		if n < _hp:  # a pip that is full by the current HP never shows a crack
			out.append({rect = square, color = full})
		elif _crack_start >= 0 and n >= _crack_from and n < _crack_to:
			HudArt.add(out, HudArt.runs(HudArt.PIP_CRACK, at + Vector2i(_offset, 0)), full)
		else:
			HudArt.add(out, HudArt.outline(square), empty)
	return out


## Game.palette.changed, through Gutters.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
