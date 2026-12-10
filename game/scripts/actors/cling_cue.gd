class_name ClingCue
extends Node2D
## The cling cue (Story 1.26 AC8; UX-DR42; D5, D9): a small bar beside the player, on the side
## away from the wall, that drains from the top as the cling grace runs out, in step with the
## gutter's grace bar. Where the eyes are, it says how long the chain is still safe on this wall.
## Shown only while a chain is at stake: clinging, with links, and with grace left. At chain 0
## there is nothing to lose and nothing shows; after the grace runs out the cling goes on bare.
## A child of the Player (D5): it follows the player in world space for free and cannot smear,
## and nothing under ui/ keeps a Player. It reads its parent on its own physics tick (a child
## ticks after its parent, so it sees this tick's cling), which is game time: it stands still in a
## pause and a hitstop, as the grace itself does.
## Not a light and no LightSource: a predator senses nothing of it. Unshaded, or the room's
## darkness would hide it (a cling drops the light to its base).
## Drawn as whole-pixel rects from shapes(), which a headless test reads: _draw() runs there too
## (probed on 4.7.2, code review of 1.26), but its pixels can't be read back. Fx.EFFECTS row
## cling_drain.

const WIDTH := 2  ## DESIGN spacing cling-cue-width 2px
const HEIGHT := 8  ## DESIGN spacing cling-cue-height 8px
const GAP := 2  ## DESIGN spacing cling-cue-gap 2px: outside the player sprite
const SPRITE_HALF_W := 8  ## player.tscn: the sprite is 16 px wide, centred on the origin (x -8 to 7)
const SPRITE_TOP := -12  ## player.tscn: the sprite is 24 px tall, centred on the origin: the bar's top is level with its head
const OUTLINE := 1  ## DESIGN spacing text-outline 1px, on 4 sides, no corners (UX-DR15): the cue is drawn over the play area

var _side := 0  # the wall's side as last drawn: -1 left, 1 right, 0 none
var _px := 0  # the fill's height as last drawn

## The cue's own parent, by the scene (player.tscn), never a lookup: nothing here finds a player
## by group or by type (lint light_query is about predators, which sense light only).
@onready var _player: Player = get_parent()


func _ready() -> void:
	material = Fx.unshaded()
	visible = false
	Game.palette.changed.connect(queue_redraw)  # the outline and the fill are the zone's roles


## The fill's height for a grace fraction: rounded up, so something shows until the tick the
## chain banks (D9; the gutter's bar rounds the same way).
static func height_for(fraction: float) -> int:
	return ceili(HEIGHT * clampf(fraction, 0.0, 1.0))


func _physics_process(_delta: float) -> void:
	var side := _player.cling_side()
	var px := height_for(_player.chain.cling_fraction()) if side != 0 and _player.chain.count > 0 else 0
	if px == _px and (side == _side or px == 0):
		return
	_side = side
	_px = px
	visible = px > 0
	queue_redraw()


## Every rect drawn now, {rect, color}, local to the player: the outline in the zone's surface,
## then the fill in the HP role over it (it reads apart from the amber chain). Empty while hidden.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _px <= 0 or _side == 0:
		return out
	# Wall on the right (1): the bar stands left of the sprite; wall on the left: right of it.
	var x := -SPRITE_HALF_W - GAP - WIDTH if _side > 0 else SPRITE_HALF_W + GAP
	var surface := Game.palette.color(Palettes.Role.SURFACE)
	out.append({rect = Rect2(x - OUTLINE, SPRITE_TOP, WIDTH + 2 * OUTLINE, HEIGHT), color = surface})
	out.append({rect = Rect2(x, SPRITE_TOP - OUTLINE, WIDTH, HEIGHT + 2 * OUTLINE), color = surface})
	out.append({rect = Rect2(x, SPRITE_TOP + HEIGHT - _px, WIDTH, _px), color = Game.palette.color(Palettes.Role.HP)})
	return out


func _draw() -> void:
	for s in shapes():
		draw_rect(s.rect, s.color)
