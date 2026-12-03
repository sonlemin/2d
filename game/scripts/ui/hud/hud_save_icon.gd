class_name HudSaveIcon
extends Control
## The autosave icon (Story 1.25 AC8; UX-DR41, UX-DR24): the 7 x 7 lantern at the bottom of the
## left gutter, in the HP role, steady for HOLD_MS after every save that succeeded (a rest, and a
## progress save or a new game too: any written slot is a save). The crossed lantern and "Not
## saved" are Story 1.39's.
## The hold runs on the wall clock from the first frame the icon is processed after it was shown,
## never from the signal (D10): a rest rebuilds the room and saves in one frame, and the engine
## then runs up to 8 physics ticks to catch up before anything is drawn, so ticks, or a clock
## started at the signal, would spend part of the hold unseen. World's play time uses the same
## clock for the same reason.

const HOLD_MS := 1000  ## ms the lantern shows (UX-DR41: "about 1 s")

var _showing := false
var _since_ms := -1  # the wall clock at the first processed frame of this hold; -1 = not started


func _ready() -> void:
	HudArt.place(self)
	set_process(false)


## Game.save_succeeded: show the lantern; a second success while it shows starts the hold again.
func show_saved() -> void:
	_since_ms = -1
	set_process(true)
	if not _showing:
		_showing = true
		queue_redraw()


func showing() -> bool:
	return _showing


## The show / hide rule, with the wall clock in ms as an argument so a test drives it to the
## millisecond: the first call after show_saved() starts the hold, and it ends HOLD_MS later.
func advance(now_ms: int) -> void:
	if not _showing:
		return
	if _since_ms < 0:
		_since_ms = now_ms
	if now_ms - _since_ms >= HOLD_MS:
		_showing = false
		set_process(false)
		queue_redraw()


func _process(_delta: float) -> void:
	advance(Time.get_ticks_msec())


## Every rect drawn now, {rect, color} in screen pixels: the lantern, or nothing.
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _showing:
		HudArt.add(out, HudArt.runs(HudArt.LANTERN, Vector2i(HudArt.LEFT_ICON_X, HudArt.AUTOSAVE_TOP)), Game.palette.color(Palettes.Role.HP))
	return out


## Game.palette.changed, through Gutters.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
