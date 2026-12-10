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
## The held row shows a new value in the frame it changes; at zero a row stays, as `+0` with a
## still ember and `0` (Q2, sonlm 2026-12-03: a row that comes and goes would move the eye's
## landmark). Deposited embers never show here (UX-DR33).
## Banked embers fly in (Story 1.26 AC9; UX-DR137; D6): bank() launches up to FLY_MAX embers from
## the bank's place on screen to the carried icon, and the carried row is the only number that
## waits: it shows the carried count less what is still in the air, so it counts up as they land,
## and is right at the latest FLY_STAGGER * (FLY_MAX - 1) + FLY_TICKS ticks after the bank. Anything
## that lowers carried (a death's cost, a rest's deposit, a new dive, a load) ends every flight at
## once, and so does a new life. Under reduced motion nothing flies and the row is right at once.
## A flying ember is in shapes(), drawn at a place worked out from the tick: nothing moves a node.
## Numbers only, so no string key (UX-DR150). No value changes colour for any event (UX-DR29).
## Gutters routes ChainState.held_changed, DiveState.carried_changed and World.embers_banked here
## and ticks the flicker and the flight.

## The flight (EXPERIENCE Game Feel, Bank). Kept at Story 1.26's laptop look (sonlm, 2026-12-10).
const FLY_MAX := 5  ## embers at most in one bank's flight; each carries an equal share, the last one the remainder too
const FLY_STAGGER := 3  ## ticks (50 ms) from one ember leaving to the next
const FLY_TICKS := 18  ## ticks (300 ms) an ember is in the air

var _held := 0
var _carried := 0
var _stacked := false  # the layout: false the side-by-side rows, true the stacked block
var _frame := 0  # the held ember's frame: 0 the ember, 1 HudArt.EMBER_FLICKER
## Engine.get_physics_frames() when `_frame` last changed. Reset only by a change, never by a new
## value, a new life or a redraw: that is what keeps two changes FLICKER_TICKS apart (AC7).
var _frame_at := 0
var _held_label: Label
var _carried_label: Label
## The embers not landed yet, one bank's after another's: {leaves, amount, from}. `leaves` is the
## physics frame an ember sets off (it lands FLY_TICKS later), `amount` what it carries, `from`
## where it starts, in view pixels. Nothing reads their order: two banks can overlap, and the
## second's first ember leaves before the first's last.
var _flights: Array[Dictionary] = []
var _now := 0  # the physics frame of the last tick() or bank(): what shapes() draws the flight at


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


## DiveState.carried_changed. A lower count is no bank (a death's cost, a rest's deposit, a new
## dive, a load): it ends every flight and shows the count. The same or a higher one shows the
## count less what is still in the air, and flights go on. A bank arrives here first (the dive
## adds at `banked`) and at bank() second, on the same tick, before anything is drawn.
func show_carried(carried: int) -> void:
	if carried < _carried and not _flights.is_empty():
		_flights.clear()
		queue_redraw()
	_carried = carried
	_show_carried()


## World.embers_banked, through Gutters: `amount` embers became carried at `from`, a point of the
## 480 x 270 view (clamped into it), on physics frame `now`. The dive already holds them.
func bank(amount: int, from: Vector2, now: int) -> void:
	if amount <= 0 or Fx.reduced_motion():
		return  # UX-DR127: no flight; show_carried() has shown the count
	var start := from.clamp(Vector2.ZERO, Vector2(HudArt.VIEW_W - 1, HudArt.VIEW_H - 1))
	var k := mini(amount, FLY_MAX)
	@warning_ignore("integer_division")
	var share := amount / k
	for i in k:
		_flights.append({leaves = now + FLY_STAGGER * i, amount = share + (amount - share * k if i == k - 1 else 0), from = start})
	_now = now
	_show_carried()
	queue_redraw()


## A new life (Gutters.bind_player()): nothing is left in the air, and the row is the true count.
func clear_flights() -> void:
	if _flights.is_empty():
		return
	_flights.clear()
	_show_carried()
	queue_redraw()


## The embers the flights still carry: what the carried row holds back.
func in_flight() -> int:
	var sum := 0
	for f in _flights:
		sum += f.amount
	return sum


func _show_carried() -> void:
	_show(_carried_label, str(maxi(_carried - in_flight(), 0)), HudArt.BLOCK_CARRIED_Y if _stacked else HudArt.CARRIED_Y)


## The centre of the carried row's icon in the layout in force: where a flying ember lands.
func _carried_centre() -> Vector2:
	var side := float(HudArt.EMBER_ICON * (HudArt.BLOCK_SCALE if _stacked else 1))
	var at := Vector2(HudArt.BLOCK_X, HudArt.BLOCK_CARRIED_Y) if _stacked else Vector2(HudArt.EMBER_X, HudArt.CARRIED_Y)
	return at + Vector2(side, side) * 0.5


## The layout (Gutters, from Game.display's scale): true the stacked block, false the side-by-side
## rows. A change shows both counts again in their new boxes and redraws the icons, with no
## animation; the flicker's frame and its clock go on as they are.
func set_stacked(on: bool) -> void:
	if on == _stacked:
		return
	_stacked = on
	show_held(_held)
	_show_carried()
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
## reads reduce flashing) and the flight. Redraws on a change of the flicker's frame, and on every
## tick while an ember is in the air, the tick the last one lands included.
func tick(now: int) -> void:
	var next := Fx.flicker_next(_frame, now - _frame_at, _held > 0)
	if next != _frame:
		_frame = next
		_frame_at = now
		queue_redraw()
	_now = now
	if _flights.is_empty():
		return
	var flying := _flights.filter(func(f: Dictionary) -> bool: return now < f.leaves + FLY_TICKS)
	if flying.size() != _flights.size():
		_flights.assign(flying)
		_show_carried()  # an ember landed: the row counts up
	queue_redraw()


## Every rect drawn now, {rect, color} in screen pixels: the two row icons, then flying()'s.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var held_grid := HudArt.EMBER_FLICKER if _frame == 1 else HudArt.EMBER
	var x := HudArt.BLOCK_X if _stacked else HudArt.EMBER_X
	var cell := HudArt.BLOCK_SCALE if _stacked else 1
	HudArt.add(out, HudArt.runs(held_grid, Vector2i(x, HudArt.BLOCK_HELD_Y if _stacked else HudArt.HELD_Y), cell), Palettes.AMBER)
	HudArt.add(out, HudArt.runs(HudArt.EMBER, Vector2i(x, HudArt.BLOCK_CARRIED_Y if _stacked else HudArt.CARRIED_Y), cell), Game.palette.color(Palettes.Role.HP))
	out.append_array(flying())
	return out


## The embers in the air now, as shapes() entries (its last ones): each the 5 x 5 ember, x1,
## amber, centred on a point that eases from where it left to the carried icon (slow, then fast:
## u * u), on whole pixels. The target is read here, so a change of layout mid-flight bends the
## path to the new icon. Apart from shapes() so a reader can tell the row icons from them: an
## ember can cross the held row on its way.
func flying() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var target := _carried_centre()
	var half := Vector2(HudArt.EMBER_ICON, HudArt.EMBER_ICON) * 0.5
	for f in _flights:
		if _now < f.leaves:
			continue  # staggered: not off yet
		var u := float(_now - f.leaves) / maxi(FLY_TICKS, 1)  # never a division by a FLY_TICKS tuned to 0
		var at := ((f.from as Vector2).lerp(target, u * u) - half).round()
		HudArt.add(out, HudArt.runs(HudArt.EMBER, Vector2i(at)), Palettes.AMBER)
	return out


## Game.palette.changed, through Gutters: a Label keeps a colour override across a zone change, so
## both are coloured again here, and the icons redraw.
func refresh() -> void:
	_held_label.add_theme_color_override(&"font_color", Palettes.AMBER)
	_carried_label.add_theme_color_override(&"font_color", Game.palette.color(Palettes.Role.HP))
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
