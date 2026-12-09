class_name HudEmbers
extends Control
## The two ember rows of the left gutter (Story 1.25 AC6, AC7; UX-DR33, UX-DR14, UX-DR28). Held:
## an amber ember that flickers (its top edge narrows and widens) and `+N` in amber. Carried: a solid ember and the
## count in the HP role. Two layouts (DESIGN Gutter HUD coordinates), and Gutters picks one from
## the pixel scale (set_stacked(); HudArt.stacked_at()):
## - side by side: a 5 px ember left of its 8 px count. The layout from x3 up, and with no window.
## - stacked: the ember drawn x2 with its 16 px count under it, both centred in the gutter. The
##   layout at x2 and smaller (sonlm at the laptop looks: 2026-12-09, at 8 px the carried count
##   could not be read at Deck size, and one count at 16 px beside one at 8 px looked wrong;
##   2026-12-10, the stacked block is "a bit off" on a large screen, so only on a small one).
## Both show a new value in the frame it changes (the count-up and the embers flying in are Story
## 1.26's); at zero a row stays, as `+0` with a still ember and `0` (Q2, sonlm 2026-12-03: a row
## that comes and goes would move the eye's landmark). Deposited embers never show here (UX-DR33).
## Numbers only, so no string key (UX-DR150). No value changes colour for any event (UX-DR29).
## Gutters routes ChainState.held_changed and DiveState.carried_changed here and ticks the flicker.

var _held := 0
var _carried := 0
var _stacked := false  # the layout: false the side-by-side rows, true the stacked block
var _frame := 0  # the held ember's frame: 0 the ember, 1 HudArt.EMBER_FLICKER
## Engine.get_physics_frames() when `_frame` last changed. Reset only by a change, never by a new
## value, a new life or a redraw: that is what keeps two changes FLICKER_TICKS apart (AC7).
var _frame_at := 0
var _held_label: Label
var _carried_label: Label


func _ready() -> void:
	HudArt.place(self)
	_held_label = _row_label()
	_carried_label = _row_label()
	show_held(0)
	show_carried(0)
	refresh()


## A row's count: a Label in a fixed box that aligns its text, so a new count never moves the
## node. _show() gives it its text, its type and its box.
func _row_label() -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func show_held(held: int) -> void:
	_held = held
	_show(_held_label, "+%d" % held, HudArt.BLOCK_HELD_Y if _stacked else HudArt.HELD_Y)


func show_carried(carried: int) -> void:
	_carried = carried
	_show(_carried_label, str(carried), HudArt.BLOCK_CARRIED_Y if _stacked else HudArt.CARRIED_Y)


## The layout (Gutters, from Game.display's scale): true the stacked block, false the side-by-side
## rows. A change shows both counts again in their new boxes and redraws the icons, with no
## animation; the flicker's frame and its clock go on as they are.
func set_stacked(on: bool) -> void:
	if on == _stacked:
		return
	_stacked = on
	show_held(_held)
	show_carried(_carried)
	queue_redraw()


## `text` in the row whose icon's top is `row_y`, in the layout in force.
## Side by side: 8 px, at the left of a box from the text's x to the usable gutter's last column.
## Stacked: 16 px while the text is no wider than the usable gutter, else 8 px (DESIGN Components,
## Ember counter; the agent's default at Story 1.25, a held or a carried count of 100,000 or more),
## its cap top on the same y either way, centred in a box as wide as the usable gutter. The width
## is asked of the font: a Label reports its minimum size only once it is in the tree.
## The box is set again on every count: a Label grows with a wide text and never shrinks by itself.
func _show(label: Label, text: String, row_y: int) -> void:
	label.text = text
	if not _stacked:
		label.theme_type_variation = ThemeBuilder.HUD_VALUE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box(label, Vector2(HudArt.EMBER_TEXT_X, row_y - HudArt.EMBER_TEXT_RISE - TextStyle.CAP_TOP), HudArt.EMBER_TEXT_W)
		return
	var large := TextStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextStyle.SIZE_LARGE).x <= HudArt.USABLE_W
	label.theme_type_variation = ThemeBuilder.HUD_VALUE_LARGE if large else ThemeBuilder.HUD_VALUE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box(label, Vector2(HudArt.USABLE_X, row_y + HudArt.BLOCK_TEXT_DROP - (TextStyle.CAP_TOP_LARGE if large else TextStyle.CAP_TOP)), HudArt.USABLE_W)


## A count's box. When it moves the Label (a change of layout, or of type at 100,000) the move is a
## cut: with physics interpolation on, a Control whose position changes is drawn sliding there
## over the next tick (HudArt's header), so the interpolation is reset.
func _box(label: Label, at: Vector2, width: int) -> void:
	var moved := label.position != at
	label.position = at
	label.size = Vector2(width, 0)
	if moved:
		label.reset_physics_interpolation()


## Once per physics tick, with the frame number: the flicker (Fx.flicker_next() holds the rate and
## reads reduce flashing). Redraws only on a change of frame.
func tick(now: int) -> void:
	var next := Fx.flicker_next(_frame, now - _frame_at, _held > 0)
	if next != _frame:
		_frame = next
		_frame_at = now
		queue_redraw()


## Every rect drawn now, {rect, color} in screen pixels: the two row icons.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var held_grid := HudArt.EMBER_FLICKER if _frame == 1 else HudArt.EMBER
	var x := HudArt.BLOCK_X if _stacked else HudArt.EMBER_X
	var cell := HudArt.BLOCK_SCALE if _stacked else 1
	HudArt.add(out, HudArt.runs(held_grid, Vector2i(x, HudArt.BLOCK_HELD_Y if _stacked else HudArt.HELD_Y), cell), Palettes.AMBER)
	HudArt.add(out, HudArt.runs(HudArt.EMBER, Vector2i(x, HudArt.BLOCK_CARRIED_Y if _stacked else HudArt.CARRIED_Y), cell), Game.palette.color(Palettes.Role.HP))
	return out


## Game.palette.changed, through Gutters: a Label keeps a colour override across a zone change, so
## both are coloured again here, and the icons redraw.
func refresh() -> void:
	_held_label.add_theme_color_override(&"font_color", Palettes.AMBER)
	_carried_label.add_theme_color_override(&"font_color", Game.palette.color(Palettes.Role.HP))
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
