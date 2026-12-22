class_name HudMeter
extends Control
## The chain meter of the right gutter (Story 1.26 AC7; UX-DR35, UX-DR36, UX-DR37, UX-DR139): 20
## segments, one per link, lit amber from the bottom; an unlit one is a 1 px outline in the EMPTY
## role, never a dim fill. Beside segment 2 the flare notch marks the links a toss needs. Left of
## the lit stack the cling grace bar shows the grace that is left while a chain is at stake.
## What it does when links go (D4), told apart from ChainState's signals alone:
## - a hit that breaks the chain, and a death: the segments are outlines at once, and the lit
##   ones are drawn again falling and fading for FALL_TICKS (EXPERIENCE "Chain break: chain lost");
## - a safe end: outlines at once, no fall. Its `ended(_, false)` comes in the same call, right
##   after `changed(0)`, so the fall that `changed(0)` started is cleared before anything is drawn
##   (clear_fall()); the embers' flight is that moment's feedback;
## - a Flare Toss never reaches 0: the spent segments are outlines at once.
## The grace bar draws a value the Player counts on game time (ChainState.cling_fraction(), polled
## by Gutters every tick): it stands still in a pause and a hitstop because the Player's tick does,
## and this part keeps no clock for it. The fall counts physics ticks, 60 a real second.
## The flare cost hatch (Story 1.27 AC8; UX-DR38): while Gutters says a lurker is a threat, and for
## COST_HOLD ticks from the last tick it said so, the top lit segments a Flare Toss would spend are
## drawn hatched, diagonal lines in the gutter colour over the amber: a change of shape, so the
## cost reads without colour. Never on a falling segment.
## Nothing here writes `modulate`: a falling segment's alpha is its own colour's.

## Ticks (400 ms) the hatch stays from the last tick a lurker was a threat, that tick included
## (DESIGN Components, Flare cost hatch; sonlm at Story 1.27's code review, 2026-12-22). A lurker's
## `stir` falls to 0 through a telegraph or a hunt and steps up again at most once per 0.35 s
## (21 ticks), so without a hold the hatch dropped out and came back while a lurker that was still
## stirring caught up: measured gone for 4 to 14 ticks after a cut telegraph, 1 after a hunt of a
## flare. 24 covers the 21 and is the alert frame's minimum, so after a telegraph of one tick the
## two end together. It is also the hatch's own cap: two appearances are at least 25 ticks apart,
## 3 a second at most (NFR8), whatever a predator's readers do. Real time, as every HUD clock: a
## hitstop inside the gap can stretch the lurker's 21 ticks past it.
const COST_HOLD := 24
## Ticks (300 ms) a broken chain's segments fall and fade (EXPERIENCE Game Feel, "Chain break").
## Kept at Story 1.26's laptop look (sonlm, 2026-12-10).
const FALL_TICKS := 18
## The fall's distance at tick t is t * t / FALL_DIVISOR px, whole: 0, 3, 12 and 24 px at t 0, 6,
## 12 and 17. Gravity's shape, in screen pixels.
const FALL_DIVISOR := 12

var _count := 0
var _fall_start := -1  # Engine.get_physics_frames() of the break whose fall is drawing; -1 none
var _fall_count := 0  # segments 1 to _fall_count are the ones falling
var _fall_t := 0  # the fall's tick as last drawn
## The fall that was drawing when the last break started its own, as (start, count, tick); x -1
## none. A safe end has no fall, so clear_fall() puts this one back (code review of 1.26).
var _under := Vector3i(-1, 0, 0)
var _cling := false  # show_cling()'s last `on`
var _fraction := 0.0  # show_cling()'s last fraction
var _grace := 0  # the grace bar's height in px as last drawn; 0 none
var _cost := false  # the cost shows: a threat now, or inside COST_HOLD of the last one
var _cost_seen := 0  # Engine.get_physics_frames() of the last tick show_cost() was handed a threat
var _hatched := 0  # hatched segments as last drawn


func _ready() -> void:
	HudArt.place(self)


## The count shown: how many segments are lit (Story 1.27's cost hatch reads it).
func lit() -> int:
	return _count


## ChainState.changed, on physics frame `now`. Higher: the new segments are lit at once. Lower
## and above 0 (a toss): the spent ones are outlines at once. 0 from a live chain: outlines at
## once, and those segments start to fall; a break during a fall restarts it with the new ones
## (a hit's break; a safe end's is taken back by clear_fall(), and the first fall goes on).
func show_count(count: int, now: int) -> void:
	if count == _count:
		return
	_under = Vector3i(_fall_start, _fall_count, _fall_t) if count == 0 else Vector3i(-1, 0, 0)
	if count == 0:
		_fall_start = now
		_fall_count = _count
		_fall_t = 0
	_count = count
	_grace = _grace_height()
	_hatched = hatched()
	queue_redraw()


## ChainState.ended(_, false), through Gutters: a safe end has no fall. A hit's fall that was
## drawing when this end came goes on (DESIGN Components, Chain meter: a new chain during a fall
## lights its segments under the falling ones; a hit, one link and a landing fit in its 18 ticks).
func clear_fall() -> void:
	if _fall_start < 0:
		return
	_fall_start = _under.x
	_fall_count = _under.y
	_fall_t = _under.z
	_under = Vector3i(-1, 0, 0)
	queue_redraw()


## A new life (Gutters.bind_player()): its count, with no fall and no bar left over.
func reset(count: int) -> void:
	_count = count
	_fall_start = -1
	_under = Vector3i(-1, 0, 0)
	_cling = false
	_fraction = 0.0
	_grace = 0
	_hatched = hatched()  # the cost is Gutters' to give, every tick: a new life keeps what it last said
	queue_redraw()


## Once per physics tick from Gutters: `on` while the bound chain is clinging with links,
## `fraction` the grace that is left, 1.0 to 0.0. Redraws only when the bar's height changes.
func show_cling(on: bool, fraction: float) -> void:
	_cling = on
	_fraction = fraction
	var grace := _grace_height()
	if grace != _grace:
		_grace = grace
		queue_redraw()


## Once per physics tick from Gutters, on frame `now`: `on` while a lurker is a threat (it stirs,
## telegraphs or hunts; Story 1.27 D3). The cost shows while `on` and until COST_HOLD ticks have
## passed since the last such tick. Redraws only when the hatched set changes; a new count is
## show_count()'s, and the chain's end is never held (hatched() is 0 under 2 links).
func show_cost(on: bool, now: int) -> void:
	if on:
		_cost = true
		_cost_seen = now
	elif _cost and now - _cost_seen >= COST_HOLD:
		_cost = false
	_sync_hatch()


## A new room (World.room_entered, through Gutters): the cost of the room that was freed goes at
## once, with no hold left (Story 1.27 D13).
func clear_cost() -> void:
	_cost = false
	_sync_hatch()


func _sync_hatch() -> void:
	var n := hatched()
	if n != _hatched:
		_hatched = n
		queue_redraw()


## How many segments are hatched now, counted from the top of the lit stack: what a Flare Toss
## would spend (half the chain, rounded up; 0 under 2 links, where no toss happens), while the
## cost shows. At 8 links that is 4: segments 5 to 8.
func hatched() -> int:
	return ChainState.flare_cost(_count) if _cost else 0


## The bar is as tall as the lit stack at a full grace (count segments at the pitch, less the gap
## over the top one) and drains from the top. Rounded up (D9), so something shows until the tick
## the chain banks; nothing at chain 0, where there is nothing to lose.
func _grace_height() -> int:
	if not _cling or _count <= 0:
		return 0
	var full := HudArt.METER_PITCH * _count - (HudArt.METER_PITCH - HudArt.METER_H)
	return ceili(full * clampf(_fraction, 0.0, 1.0))


## Once per physics tick, with the frame number. Redraws on each tick of a fall, and on its end.
func tick(now: int) -> void:
	if _fall_start < 0:
		return
	var t := now - _fall_start
	if t >= FALL_TICKS:
		_fall_start = -1
		queue_redraw()
	elif t != _fall_t:
		_fall_t = t
		queue_redraw()


## Segment `n`'s rect, n from 1 at the bottom.
static func segment(n: int) -> Rect2:
	return Rect2(HudArt.METER_X, HudArt.METER_BASE_Y - HudArt.METER_PITCH * (n - 1), HudArt.METER_W, HudArt.METER_H)


## Every rect drawn now, {rect, color} in screen pixels: the segments (whole, hatched or an
## outline), the notch, the falling segments over them, the grace bar.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var empty := Game.palette.color(Palettes.Role.EMPTY)
	var plain := _count - hatched()  # segments 1 to `plain` are whole; the lit ones above are hatched
	for n in range(1, HudArt.METER_SEGMENTS + 1):
		if n <= plain:
			out.append({rect = segment(n), color = Palettes.AMBER})
		elif n <= _count:
			# The lines in the gutter colour and the rest in amber: every pixel once.
			var at := Vector2i(segment(n).position)
			HudArt.add(out, HudArt.runs(HudArt.HATCH, at), Game.palette.color(Palettes.Role.GUTTER))
			HudArt.add(out, HudArt.runs(HudArt.HATCH, at, 1, "."), Palettes.AMBER)
		else:
			HudArt.add(out, HudArt.outline(segment(n)), empty)
	var beside := segment(HudArt.NOTCH_SEGMENT)
	out.append({rect = Rect2(beside.end.x + HudArt.NOTCH_OFFSET, beside.position.y, HudArt.NOTCH_W, HudArt.NOTCH_H), color = Game.palette.color(Palettes.Role.LABEL)})
	if _fall_start >= 0:
		@warning_ignore("integer_division")
		var drop := _fall_t * _fall_t / FALL_DIVISOR
		var fading := Color(Palettes.AMBER, 1.0 - float(_fall_t) / maxi(FALL_TICKS, 1))  # the alpha only falls; never a division by a FALL_TICKS tuned to 0
		for n in range(1, _fall_count + 1):
			var r := segment(n)
			out.append({rect = Rect2(r.position.x, r.position.y + drop, r.size.x, r.size.y), color = fading})
	if _grace > 0:
		var bottom := HudArt.METER_BASE_Y + HudArt.METER_H
		out.append({rect = Rect2(HudArt.METER_X - HudArt.GRACE_GAP - HudArt.GRACE_W, bottom - _grace, HudArt.GRACE_W, _grace), color = Game.palette.color(Palettes.Role.HP)})
	return out


## Game.palette.changed, through Gutters: the outlines, the notch, the bar and the hatch's lines
## take the new roles.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
