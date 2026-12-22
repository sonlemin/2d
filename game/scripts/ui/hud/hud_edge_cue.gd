class_name HudEdgeCue
extends Control
## The off-screen edge cue (Story 1.27 AC7; FR18, UX-DR9, UX-DR43, UX-DR129): for a lurker that
## stirs off screen, an eye at the edge of the play area on the lurker's side, level with it, and
## a glow beside the eye. The eye is half-open at stir 1 and open at stir 2; no cue is wanted at
## stir 0 (D10: a lurker that does not stir warns of nothing) or for a lurker on screen, which
## shows itself. One of the few things drawn over the play area (DESIGN Do's and Don'ts).
## - The picture of one cue (none, half, open) changes at most once per STEP_TICKS, however the
##   lurker flips across the play rect's edge (D4, NFR8). Its place follows the lurker every tick.
##   The step has two prices, each under 21 ticks: a cue can stay beside a lurker that has just
##   come on screen, and a cue can come back late for a lurker that was on screen only for a
##   moment after its cue hid (code review, 2026-12-22; ledger, Story 1.30). Neither touches a
##   damage rule: a stirring lurker never hunts, and every telegraph is on screen.
## - The glow is never drawn alone and the eye never without it (UX-DR129). The glow stands on the
##   two columns between the gutter and the eye, so the eye keeps the play area behind it: at its
##   floor the glow is about 1.4 : 1 from the eye's red and would swallow an eye drawn on it (D11).
##   Its core is opaque and moves between the zone's glow floor and predator red, so it is never
##   weaker than the floor over any wall (UX-DR9); its look is sonlm's pick (variant A).
## - Cues are kept by the predator's instance id, never by group order, and a predator that is no
##   longer listed (a freed room) loses its cue at once. reset() forgets them all (D13).
## Time is HUD ticks, handed in by Gutters. Nothing here reads a predator: Gutters hands in what
## cue_for() made of each one's position and stir_level().

## Ticks (0.35 s) between two changes of one cue's picture: the lurker's own stir step
## (Lurker.STIR_STEP_TIME, GDD Lurker: "it steps open or closed at most once per 0.35 s"), so in
## steady play the cue follows `stir` on the same tick.
const STEP_TICKS := 21
## The eye's centre row is kept here, so the open eye keeps EDGE_CUE_MARGIN to the play area's top
## and bottom, and the half and the open eye share a centre: a step never moves the picture (D9).
@warning_ignore("integer_division")
const ROW_MIN := HudArt.EDGE_CUE_MARGIN + HudArt.EYE_H / 2  ## y 10
@warning_ignore("integer_division")
const ROW_MAX := HudArt.VIEW_H - 1 - HudArt.EDGE_CUE_MARGIN - HudArt.EYE_H / 2  ## y 259

var _cues := {}  # predator instance id -> {shown, changed, side, row}
var _drawn: Array = []  # the cues drawn at the last redraw, as [side, row, shown]
var _mix := 1.0  # Fx.glow_mix() of the last show_cues(): the core's place between floor and red


func _ready() -> void:
	HudArt.place(self)


## What one predator asks of the cue, from world values: the play rect, its position, its
## stir_level(). `want` is the picture (0 none, 1 half, 2 open): 0 on screen, whatever its stir
## (the 8 px band inside the play rect stirs; a telegraphing lurker's stir is still falling).
## `side` is -1 for the left edge, 1 for the right: the half of the view it is in (Q2, sonlm
## 2026-12-10). `row` is the eye's centre row on screen: level with the predator, clamped.
static func cue_for(play: Rect2, pos: Vector2, stir: int) -> Dictionary:
	return {
		want = 0 if play.has_point(pos) else stir,
		side = -1 if pos.x < play.get_center().x else 1,
		row = clampi(floori(pos.y - play.position.y), ROW_MIN, ROW_MAX),
	}


## Once per physics tick from Gutters, on frame `now`: one entry {id, want, side, row} per
## predator that has stir_level(). A cue's picture takes `want` only when they differ and
## STEP_TICKS have passed since its last change; a predator first seen changes at once.
func show_cues(seen: Array[Dictionary], now: int) -> void:
	var live := {}
	for entry in seen:
		var id: int = entry.id
		live[id] = true
		var cue: Dictionary = _cues.get(id, {})
		if cue.is_empty():
			cue = {shown = 0, changed = now - STEP_TICKS}
			_cues[id] = cue
		if entry.want != cue.shown and now - cue.changed >= STEP_TICKS:
			cue.shown = entry.want
			cue.changed = now
		cue.side = entry.side
		cue.row = entry.row
	for id: int in _cues.keys():
		if not live.has(id):
			_cues.erase(id)
	var drawn := _layout()
	var mix := Fx.glow_mix(now)
	# A new picture, side or row; and while a cue shows, every tick the core's colour moves
	# (never under reduce flashing, where the mix is steady).
	if drawn != _drawn or (not drawn.is_empty() and mix != _mix):
		queue_redraw()
	_drawn = drawn
	_mix = mix


## A new room (World.room_entered, through Gutters): no cue is left from the room that was freed.
func reset() -> void:
	_cues.clear()
	if not _drawn.is_empty():
		_drawn = []
		queue_redraw()


## The cues to draw, as [side, row, shown], most open first. Two on one side nearer than
## HudArt.CUE_SPACE would touch, so one is drawn: the more open; on a tie the upper, then the
## lower instance id. The other keeps its pacing and is drawn again when it has room.
func _layout() -> Array:
	var order: Array = []
	for id: int in _cues:
		var cue: Dictionary = _cues[id]
		if cue.shown > 0:
			order.append([-cue.shown, cue.row, id, cue.side])
	order.sort()
	var out: Array = []
	for item: Array in order:
		var fits := true
		for other: Array in out:
			if other[0] == item[3] and absi(other[1] - item[1]) < HudArt.CUE_SPACE:
				fits = false
				break
		if fits:
			out.append([item[3], item[1], -item[0]])
	return out


## Every rect drawn now, {rect, color} in screen pixels: per cue the eye, the glow's core and its
## two tails. The glow shares no pixel with the eye's 7 x 5 box.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _drawn.is_empty():
		return out
	var core := Game.palette.glow().lerp(Palettes.RED, _mix)
	var tail := Color(Palettes.RED, HudArt.GLOW_TAIL_ALPHA)
	for cue: Array in _drawn:
		var left: bool = cue[0] < 0
		var row: int = cue[1]
		var grid: Array[String] = HudArt.EYE_OPEN if cue[2] >= 2 else HudArt.EYE_HALF
		var eye_x := HudArt.PLAY_X + HudArt.EDGE_CUE_INSET if left else HudArt.PLAY_END - HudArt.EDGE_CUE_INSET - HudArt.EYE_W
		@warning_ignore("integer_division")
		HudArt.add(out, HudArt.runs(grid, Vector2i(eye_x, row - grid.size() / 2)), Palettes.RED)
		var glow_x := HudArt.PLAY_X if left else HudArt.PLAY_END - HudArt.GLOW_W
		@warning_ignore("integer_division")
		var top := row - HudArt.GLOW_CORE / 2
		out.append({rect = Rect2(glow_x, top, HudArt.GLOW_W, HudArt.GLOW_CORE), color = core})
		out.append({rect = Rect2(glow_x, top - HudArt.GLOW_TAIL, HudArt.GLOW_W, HudArt.GLOW_TAIL), color = tail})
		out.append({rect = Rect2(glow_x, top + HudArt.GLOW_CORE, HudArt.GLOW_W, HudArt.GLOW_TAIL), color = tail})
	return out


## Game.palette.changed, through Gutters: the glow's core takes the new zone's floor.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
