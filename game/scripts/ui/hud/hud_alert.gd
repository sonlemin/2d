class_name HudAlert
extends Control
## The alert of both gutters (Story 1.27 AC6; FR19, UX-DR39, UX-DR40, UX-DR126, UX-DR129): while a
## predator telegraphs, a 1 px predator-red frame around each gutter and the open eye in the right
## one, under the chain number. The frame pulses; the eye is solid, so the alert never rests on
## brightness alone. Nothing else changes: HUD values are never recoloured (UX-DR29).
## - It appears at full strength on the tick a telegraph starts and its pulse counts from that
##   tick. A telegraph that starts while it shows changes nothing: overlapping telegraphs are one
##   frame and the pulse never restarts (D5; EXPERIENCE State Patterns, Alert).
## - It lasts the telegraph and at least MIN_TICKS, so a telegraph cut after one tick still shows
##   a frame that can be seen, and it appears at most 3 times a second (NFR8).
## - reset() hides it at once: a new room (Gutters, on World.room_entered) must not show a
##   warning for a lurker of the room that was freed (D13).
## The pulse and the hold count HUD ticks, handed in by Gutters: real time, 60 a second through a
## hitstop and a pause, where the lurker's telegraph stands still and the frame stays (D6).
## Nothing here writes `modulate`: the frame's alpha is its shapes' own colour.

## Ticks (400 ms) the frame shows at least (EXPERIENCE State Patterns, Alert: "Lasts the
## telegraph, at least 400 ms"; D8 of the UX defaults, reviewed at Story 1.30).
const MIN_TICKS := 24

var _shown := false
var _appeared := 0  # Engine.get_physics_frames() of the tick it appeared; the pulse counts from it
var _alpha := 1.0  # the frame's alpha as last drawn


func _ready() -> void:
	HudArt.place(self)


## Once per physics tick from Gutters, on frame `now`: `on` while some predator is telegraphing.
## Redraws when it appears, when it hides and on a tick whose alpha differs from the last drawn,
## which under reduce flashing is never (Fx.alert_alpha() is 1.0 throughout).
func show_alert(on: bool, now: int) -> void:
	if not _shown:
		if on:
			_shown = true
			_appeared = now
			_alpha = Fx.alert_alpha(0)
			queue_redraw()
		return
	if not on and now - _appeared >= MIN_TICKS:
		_shown = false
		queue_redraw()
		return
	var alpha := Fx.alert_alpha(now - _appeared)
	if alpha != _alpha:
		_alpha = alpha
		queue_redraw()


## True while the frame and the eye are drawn: the telegraph, and what is left of the minimum
## after it. The flare cost hatch follows it (Story 1.27 D3).
func shown() -> bool:
	return _shown


## A new room (World.room_entered, through Gutters): hidden at once, with no hold left.
func reset() -> void:
	if _shown:
		_shown = false
		queue_redraw()


## Every rect drawn now, {rect, color} in screen pixels: the two gutters' outlines (each corner
## once: a pixel drawn twice would be brighter while the frame is dim), then the eye.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _shown:
		return out
	var frame := Color(Palettes.RED, _alpha)
	for gutter in HudArt.GUTTER_RECTS:
		HudArt.add(out, HudArt.outline(gutter), frame)  # outline() is 1 px: DESIGN spacing alert-frame (HudArt.ALERT_FRAME)
	HudArt.add(out, HudArt.runs(HudArt.EYE_OPEN, Vector2i(HudArt.RIGHT_ICON_X, HudArt.ALERT_EYE_TOP)), Palettes.RED)
	return out


## Game.palette.changed, through Gutters. Predator red is the same in every zone; the redraw keeps
## every part on one rule.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
