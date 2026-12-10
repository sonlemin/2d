class_name HudChainNumber
extends Control
## The chain number of the right gutter (Story 1.26 AC6; UX-DR13, UX-DR34, UX-DR135, UX-DR136):
## the count in HudDigits' grids, centred on the gutter's centre column with its cap top on
## value-top. Amber from 1 link up; at 0 it takes HudArt.CHAIN_ZERO_ROLE and stays (a value that
## came and went would move the eye's landmark: Story 1.25 Q2). It takes the next size at 3, 6 and
## 10 links and pops on every link: drawn CHAIN_POP higher for POP_TICKS, then back. A drop (a
## Flare Toss, the chain's end) shows the new count, and a smaller size when it crosses a step,
## with no pop. No alert recolour, ever (UX-DR29).
## The pop is an offset inside the draw, never a node's position (HudArt's header), and the same
## under reduced motion and reduce flashing (EXPERIENCE Game Feel, Chain +1: "Same"): 1 px of
## place in one colour.
## Gutters routes the life's ChainState.changed here and ticks it; this part holds no state object.
## Time is physics ticks: they run 60 a real second through a hitstop, and every hit starts one.

## Ticks (67 ms) the number stands CHAIN_POP higher after a link (DESIGN Typography, Chain number:
## "for 67 ms (4 frames at 60 fps)"). Kept at Story 1.26's laptop look (sonlm, 2026-12-10); still a
## default until Story 1.30's review of the HUD defaults.
const POP_TICKS := 4

var _count := 0
var _pop_start := -1  # Engine.get_physics_frames() of the link whose pop is drawing; -1 none


func _ready() -> void:
	HudArt.place(self)


## ChainState.changed, on physics frame `now`. A higher count starts the pop, and the new size
## shows on its first tick. A lower count starts none and ends none: a pop still running goes on
## under the new count. At the 20-link cap a hit emits no `changed`, so nothing pops (O11, E7).
func show_count(count: int, now: int) -> void:
	if count == _count:
		return
	if count > _count:
		_pop_start = now
	_count = count
	queue_redraw()


## A new life (Gutters.bind_player()): its count, and no pop left over from the last one.
func reset(count: int) -> void:
	_count = count
	_pop_start = -1
	queue_redraw()


## Once per physics tick, with the frame number. Redraws only on the tick the pop ends.
func tick(now: int) -> void:
	if _pop_start >= 0 and now - _pop_start >= POP_TICKS:
		_pop_start = -1
		queue_redraw()


## Every rect drawn now, {rect, color} in screen pixels: the digits' runs.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var size := HudDigits.size_for(_count)
	@warning_ignore("integer_division")
	var x := HudArt.CHAIN_X - HudDigits.width(_count, size) / 2
	var y := HudArt.VALUE_TOP - (HudArt.CHAIN_POP if _pop_start >= 0 else 0)
	var color := Palettes.AMBER if _count > 0 else Game.palette.color(HudArt.CHAIN_ZERO_ROLE)
	HudArt.add(out, HudDigits.number(_count, Vector2i(x, y), size), color)
	return out


## Game.palette.changed, through Gutters: the 0 takes the new zone's role.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
