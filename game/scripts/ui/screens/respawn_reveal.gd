class_name RespawnReveal
extends Control
## The next life opens as a circle of light from the diver (Story 1.29; sonlm's look, 2026-12-22: the
## cut from the death card to the new room was "too sudden", and "I did not know where I was"). The
## play area stays dark (at DARK, a step darker than the card's dim) and the circle, first just round
## the diver, grows over all of it. It follows the diver, who can act from the first tick: behind a
## diver who jumps away at once the dark comes back for a few ticks, until the circle has grown
## past it (measured in the code review of 1.29: 536 of the 97,200 pixels). The side bars are never
## covered. ScreenRouter opens it in place of the death card and closes it on `finished`.

signal finished

const TICKS := 30  ## ticks (0.5 s) until the whole play area is clear; under the lurker's 0.75 s telegraph, so no attack can start and land behind it
const R0 := 24.0  ## px, the first radius: the diver and a little of the floor
const DARK := 0.9  ## alpha of the zone surface outside the circle: darker than the card's 0.7, so the new room can't be taken for the old one, but a threat's shape still shows through (Pillar 2)

var _world: World
var _t := 0
## Fx.reduced_motion() when it opened: the whole play area fades in and there is no circle. Read
## once: a setting changed while it runs (a pause and Options, Stories 1.34 and 1.36) would swap the
## two pictures mid-way, and pixels already clear would go dark again.
var _fade := false


func setup(world: World) -> void:
	_world = world
	_fade = Fx.reduced_motion()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Physics ticks, like World's own wait; a paused tree stops it (the UI layer runs on in a pause).
func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	_t += 1
	queue_redraw()
	if _t >= TICKS:
		finished.emit()


func _draw() -> void:
	HudArt.play(self, shapes())


## The dark, as whole-pixel rects that never overlap (it is see-through: a pixel drawn twice would
## show). Under reduced motion no circle: the whole play area fades in (UX-DR127).
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var part := clampf(float(_t) / TICKS, 0.0, 1.0)
	if part >= 1.0:
		return out
	var area := Rect2i(HudArt.PLAY_X, 0, HudArt.PLAY_END - HudArt.PLAY_X, HudArt.VIEW_H)
	var surface := Game.palette.color(Palettes.Role.SURFACE)
	if _fade:
		out.append({"rect": Rect2(area), "color": Color(surface, DARK * (1.0 - part))})
		return out
	var dark := Color(surface, DARK)
	var c := Vector2i(_world.player_view_position().round())
	# Slow, then fast: the eye finds the diver first, then the room.
	var r := lerpf(R0, _reach(area, c), part * part)
	var top := clampi(ceili(c.y - r), 0, area.size.y)
	var bottom := clampi(floori(c.y + r), 0, area.size.y)
	_add(out, area.position.x, 0, area.end.x, top, dark)
	for y in range(top, bottom):
		var dy := y + 0.5 - c.y
		var half := roundi(sqrt(maxf(r * r - dy * dy, 0.0)))
		_add(out, area.position.x, y, mini(c.x - half, area.end.x), y + 1, dark)
		_add(out, maxi(c.x + half, area.position.x), y, area.end.x, y + 1, dark)
	_add(out, area.position.x, maxi(bottom, top), area.end.x, area.size.y, dark)
	return out


## px from the diver to the farthest corner of the play area.
static func _reach(area: Rect2i, c: Vector2i) -> float:
	var far := Vector2(maxi(absi(c.x - area.position.x), absi(area.end.x - c.x)), maxi(absi(c.y), absi(area.size.y - c.y)))
	return far.length()


static func _add(out: Array[Dictionary], x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	if x1 > x0 and y1 > y0:
		out.append({"rect": Rect2(x0, y0, x1 - x0, y1 - y0), "color": color})
