class_name HudEmbers
extends Control
## The two ember rows of the left gutter (Story 1.25 AC6, AC7; UX-DR33, UX-DR14, UX-DR28). Held:
## an amber ember that flickers by one pixel and `+N` in amber. Carried: a solid ember and the
## count in the HP role. Both show a new value in the frame it changes (the count-up and the embers
## flying in are Story 1.26's); at zero a row stays, as `+0` with a still ember and `0` (Q2, sonlm
## 2026-12-03: a row that comes and goes would move the eye's landmark). Deposited embers never
## show here (UX-DR33).
## Numbers only, so no string key (UX-DR150). No value changes colour for any event (UX-DR29).
## Gutters routes ChainState.held_changed and DiveState.carried_changed here and ticks the flicker.

var _held := 0
var _frame := 0  # the held ember's frame: 0 the ember, 1 HudArt.EMBER_FLICKER
## Engine.get_physics_frames() when `_frame` last changed. Reset only by a change, never by a new
## value, a new life or a redraw: that is what keeps two changes FLICKER_TICKS apart (AC7).
var _frame_at := 0
var _held_label: Label
var _carried_label: Label


func _ready() -> void:
	HudArt.place(self)
	_held_label = _row_label(HudArt.HELD_Y)
	_carried_label = _row_label(HudArt.CARRIED_Y)
	show_held(0)
	show_carried(0)
	refresh()


## A row's count: a size-8 Label whose cap top is 1 px above the row's icon (Story 1.17: a Label
## sits CAP_TOP above its cap top).
func _row_label(row_y: int) -> Label:
	var l := Label.new()
	l.theme_type_variation = ThemeBuilder.HUD_VALUE
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(HudArt.EMBER_TEXT_X, row_y - HudArt.EMBER_TEXT_RISE - TextStyle.CAP_TOP)
	add_child(l)
	return l


func show_held(held: int) -> void:
	_held = held
	_held_label.text = "+%d" % held


func show_carried(carried: int) -> void:
	_carried_label.text = str(carried)


func held_label() -> Label:
	return _held_label


func carried_label() -> Label:
	return _carried_label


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
	HudArt.add(out, HudArt.runs(held_grid, Vector2i(HudArt.EMBER_X, HudArt.HELD_Y)), Palettes.AMBER)
	HudArt.add(out, HudArt.runs(HudArt.EMBER, Vector2i(HudArt.EMBER_X, HudArt.CARRIED_Y)), Game.palette.color(Palettes.Role.HP))
	return out


## Game.palette.changed, through Gutters: a Label keeps a colour override across a zone change, so
## both are coloured again here, and the icons redraw.
func refresh() -> void:
	_held_label.add_theme_color_override(&"font_color", Palettes.AMBER)
	_carried_label.add_theme_color_override(&"font_color", Game.palette.color(Palettes.Role.HP))
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
