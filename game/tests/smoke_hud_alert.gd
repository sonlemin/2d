extends Node
## The three warnings of Story 1.27 on the real World (FR18, FR19, AR50; UX-DR29, UX-DR38, UX-DR39,
## UX-DR40, UX-DR43, UX-DR9): the alert frame around the gutters (a telegraph; no eye in them since sonlm's look, 2026-12-17), the eye and
## glow at the play-area edge (a lurker stirring off screen), and the hatch on the chain meter (what
## a Flare Toss would cost while a lurker is a threat). Read from each part's shapes() (pixels can't
## be read headless).
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_hud_alert.gd
## Every size, coordinate, colour and tick below is this test's own copy of the story's ACs, each
## with its DESIGN, GDD or Spec citation, and is never read back from HudArt, Fx or the parts.
## The room is tests/rooms/sensing/t_sensing.txt (one in-wall lurker at (8, 200)), on the real
## World: RoomHarness has no Gutters. The Player's physics is off (standing, it would bank the
## chain every tick), it is placed by hand and the camera is snapped, so the play rect is exact.
## Frame maths (probed on 4.7.2, Stories 1.25 and 1.27): what the test does right after
## `await physics_frame` is seen by that frame's tick, by the lurker first and by Gutters after it
## (the room ticks before the camera rig, and the rig before the UI layer); what it reads after
## the next await is that tick's picture, drawn with `now` = Engine.get_physics_frames() - 1.

const Respawn := preload("res://tests/respawn.gd")
const WorldScene := preload("res://scenes/world/world.tscn")
const LurkerScene := preload("res://scenes/actors/lurker.tscn")
const Spec := preload("res://tests/spec.gd")
const Rate := preload("res://tests/rate.gd")
const TMP := "user://smoke_hud_alert_tmp"
const SENSING := &"t_sensing"  ## violet; 22 columns, 40 rows, one lurker in the left wall
const SWAP_A := &"t_swap_a"  ## dusk; no lurker
const ANCHORS := &"t_anchors"  ## violet; a Lift Station, no lurker
const STATION := &"station_t_anchors_top"
const TICKS := 60  ## physics ticks a second
## The fixture room's lurker, and the player spots smoke_lurker uses with it (written out there):
const LURKER_AT := Vector2(8, 200)
const BESIDE := Vector2(108, 200)  ## the lurker on screen, 100 px away, inside the notice rect
const DECOY_AT := Vector2(58, 170)  ## a flare stand-in 58 px from the lurker, on screen
const BELOW_40 := Vector2(40, 375)  ## the lurker 40 px above the play rect
const BELOW_BAND := Vector2(40, 331)  ## the lurker 4 px inside the play rect's top, in the 8 px band
const FAR := Vector2(300, 620)  ## the lurker 170 px above the view and out of every light's reach
## DESIGN Shapes, X = a drawn pixel: "Eye open 7×5" and "Eye half 7×3".
const EYE_OPEN := ["..XXX..", ".X...X.", "X..X..X", ".X...X.", "..XXX.."]
const EYE_HALF := [".XXXXX.", "X..X..X", ".XXXXX."]
const SEG := Vector2i(12, 6)  ## DESIGN spacing meter-segment-width / -height
const HATCH_PITCH := 3  ## DESIGN spacing hatch-pitch
const VIEW := Vector2i(480, 270)  ## DESIGN spacing native-width x native-height
const GUTTER_W := 60  ## DESIGN spacing gutter-width
## DESIGN spacing: alert-frame 1, eye-width 7, eye-height 5, edge-cue-inset 2, edge-cue-margin 8,
## hatch-pitch 3.
const TOKENS := {ALERT_FRAME = 1, EYE_W = 7, EYE_H = 5, EDGE_CUE_INSET = 2, EDGE_CUE_MARGIN = 8, HATCH_PITCH = 3}
const RED := "d9473f"  ## DESIGN colors predator-red
const AMBER := "ffd27a"  ## DESIGN colors chain-amber
## DESIGN Colors per zone: the edge-cue glow floor ("#b13f39", "#af3e3a", "#ab3c3b"), zone index 0
## (the surface), gutter-<zone>, ui-empty-<zone> and ui-label-<zone>.
const ZONES := {
	&"dusk": {floor = "b13f39", surface = "081c22", gutter = "040f13", empty = "3e6f6c", label = "2a9087"},
	&"umber": {floor = "af3e3a", surface = "081826", gutter = "040d15", empty = "3f6a7c", label = "2c8aa7"},
	&"violet": {floor = "ab3c3b", surface = "07142b", gutter = "040b18", empty = "41668e", label = "3083c6"},
}
const GLOW_CONTRAST := 3.0  ## DESIGN Colors: "the glow must reach 3:1 against zone index 0" (UX-DR9)
const MIN_TICKS := 24  ## EXPERIENCE State Patterns, Alert: "Lasts the telegraph, at least 400 ms"
## DESIGN Components, Flare cost hatch: "it stays for 400 ms from the last tick a lurker was a threat
## (24 ticks, that tick included)" (sonlm at the code review, 2026-12-22).
const COST_HOLD := 24
const ALERT_DIM := 0.4  ## DESIGN Components, Alert frame: "its alpha moves between 1.0 and 0.4"
const PULSE_TICKS := 30.0  ## GDD Lurker: the frame pulses at 2 Hz: one period is 30 ticks
## Where the alert eye stood, x 447-453, y 68-72, until sonlm's laptop look (2026-12-17: "I don't
## think normal players notice it"; "Remove it"). DESIGN has no alert eye now: nothing is drawn here.
const ALERT_EYE := Vector2i(447, 68)
const EDGE_EYE_X := {-1: 62, 1: 411}  ## DESIGN In-world UI positions: the edge eye, x 62-68 left, x 411-417 right
const GLOW_X := {-1: 60, 1: 418}  ## ...its glow on the two columns between the gutter and the eye
const GLOW_W := 2  ## DESIGN spacing edge-glow-width
const GLOW_CORE := 9  ## DESIGN spacing edge-glow-core: the eye's centre row and 4 either side (variant A, sonlm 2026-12-16)
const GLOW_TAIL := 2  ## DESIGN spacing edge-glow-tail
const GLOW_TAIL_ALPHA := 0.5  ## DESIGN Components, Off-screen edge cue: "its tails are predator red at 50%"
const ROW_MIN := 10  ## DESIGN In-world UI positions: the eye's centre row is clamped to y 10-259
const ROW_MAX := 259
const CUE_SPACE := 14  ## DESIGN In-world UI positions: "Two cues on one side closer than 14 rows: one is drawn"
const METER_X := 444  ## DESIGN Gutter HUD coordinates "Chain meter: x 444"
const PITCH := 9  ## DESIGN spacing meter-pitch
const BASE_Y := 258  ## DESIGN spacing meter-base-y: segment 1's top
const SEGMENTS := 20  ## DESIGN Components, Chain meter
const NOTCH := Rect2i(458, 249, 3, 6)  ## DESIGN "Flare notch: x 458, beside segment 2 (y 249-254)"
## GDD Flare Toss: "Cost: half the chain, rounded up. Example: 8 -> 4, 5 -> 2" (what is left), so a
## toss spends 1, 2, 3, 4 and 10 of 2, 3, 5, 8 and 20 links (the story's AC8 table).
const COST := {2: 1, 3: 2, 5: 3, 8: 4, 20: 10}
const RESPAWN_TICKS := 36  ## World.DEATH_LOCK_TICKS 36 (0.6 s): the earliest next life


## A stand-in predator with the HUD's whole contract (Story 1.27 D1), held by the test: where it
## is, and what its three readers say.
class Pred extends Node2D:
	var tele := false
	var hunt := false
	var level := 0

	func _ready() -> void:
		add_to_group(&"predator")

	func telegraphing() -> bool:
		return tele

	func hunting() -> bool:
		return hunt

	func stir_level() -> int:
		return level


## A predator with none of the three readers (E2's Weaver, until E2 answers UX O10).
class Bare extends Node2D:
	func _ready() -> void:
		add_to_group(&"predator")


## A predator with a stir and no place: not a Node2D, so it can raise the hatch and never a cue.
class Flat extends Node:
	var level := 0

	func _ready() -> void:
		add_to_group(&"predator")

	func stir_level() -> int:
		return level


## A predator that only says when it telegraphs.
class TeleOnly extends Node2D:
	var tele := false

	func _ready() -> void:
		add_to_group(&"predator")

	func telegraphing() -> bool:
		return tele


## Every physics tick, after Gutters' own (it is the UI layer's last child): is the edge cue's eye
## drawn without its glow, or the glow without the eye? Runs through every case (UX-DR129).
class CueWatch extends Node:
	var cue: HudEdgeCue
	var ticks := 0
	var with_cue := 0
	var alone := 0

	func _physics_process(_delta: float) -> void:
		var eyes := 0
		var glows := 0
		for s: Dictionary in cue.shapes():
			var x := int(s.rect.position.x)
			if x == 60 or x == 418:
				glows += 1
			else:
				eyes += 1
		ticks += 1
		if eyes > 0 or glows > 0:
			with_cue += 1
		if (eyes > 0) != (glows > 0):
			alone += 1


var _fail := 0
var _world: World
var _l: Lurker
var _spawned: Array[Player] = []
var _entered: Array[Dictionary] = []  # World.room_entered, as it fired: what the HUD showed inside it
var _draws := {}  # part name -> draw signals counted
var _bad := 0  # shapes that were not whole-pixel rectangles
var _twice := 0  # pixels one read found drawn twice
var _watched := 0  # ticks the CueWatches saw, over every case
var _watched_cue := 0  # ...of them with a cue drawn
var _alone := 0  # ...of them with an eye and no glow, or a glow and no eye


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	_wipe_tmp()
	DirAccess.make_dir_recursive_absolute(TMP)
	Game.store.dir = TMP  # nothing here can reach the player's real files
	for folder: String in ["sensing", "swap", "anchors"]:  # one by one: tests/rooms holds a duplicate id on purpose
		RoomLoader.add_root("res://tests/rooms/" + folder)
	test_art()
	test_cue_rule()
	await test_alert()
	await test_alert_merge()
	await test_alert_flash_cap()
	await test_alert_reduced()
	await test_never_recoloured()
	await test_cue()
	await test_cue_places()
	await test_cue_only_off_screen()
	await test_cue_pacing()
	await test_glow()
	await test_two_cues()
	await test_cue_freed()
	await test_hatch()
	await test_hatch_states()
	await test_hatch_flash_cap()
	await test_hatch_hold()
	await test_hatch_no_gap()
	await test_stir_to_hunt_drawn()
	await test_lifetimes()
	await test_pause_and_zone()
	await test_contract()
	await test_alone()
	await test_redraws()
	check(_bad == 0 and _twice == 0, "every shape read here was a whole-pixel rectangle and no pixel was drawn twice by a part (%d bad, %d twice)" % [_bad, _twice])
	check(_alone == 0 and _watched_cue > 100, "on every tick of every case the edge eye and its glow were drawn together or not at all (UX-DR129; %d ticks watched, %d with a cue, %d with one alone)" % [_watched, _watched_cue, _alone])
	Game.reset_for_tests()
	_wipe_tmp()
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


# --- Setup ----------------------------------------------------------------------------------------

func _wipe_tmp() -> void:
	if not DirAccess.dir_exists_absolute(TMP):
		return  # get_files_at() on a missing folder prints an engine ERROR
	for f in DirAccess.get_files_at(TMP):
		DirAccess.remove_absolute(TMP.path_join(f))
	DirAccess.remove_absolute(TMP)


func _boot(room := SENSING) -> void:
	_spawned.clear()
	_entered.clear()
	_draws.clear()
	_world = WorldScene.instantiate()
	_world.start_room = room
	_world.player_spawned.connect(_on_spawned)  # before add_child: the first spawn is inside it
	add_child(_world)
	_world.room_entered.connect(_on_room_entered)  # after Gutters' own connection, so its reset has run
	var watch := CueWatch.new()
	watch.name = "CueWatch"
	watch.cue = _cue()
	_world.get_node("UI").add_child(watch)
	for part: Control in [_alert(), _cue(), _meter()]:
		part.draw.connect(_count_draw.bind((part.get_script() as Script).get_global_name()))
	await frames(4)  # the room's warm-up items are gone (Fx.WARM_FRAMES)
	_p().set_physics_process(false)
	var lurkers := _lurkers()
	_l = lurkers[0] if not lurkers.is_empty() else null
	_draws.clear()


func _free_world() -> void:
	var watch := _world.get_node("UI/CueWatch") as CueWatch
	_watched += watch.ticks
	_watched_cue += watch.with_cue
	_alone += watch.alone
	get_tree().paused = false
	Game.clock.clear()
	_world.queue_free()
	await frames(1)
	Game.reset_for_tests()
	Game.store.dir = TMP


func _on_spawned(player: Player) -> void:
	_spawned.append(player)


func _on_room_entered(room_id: StringName) -> void:
	_entered.append({room = room_id, alert = _alert().shown(), frame = _alert().shapes().size(), cue = _cue().shapes().size(), hatched = _meter().hatched(), chain = _p().chain.count})


func _count_draw(part: String) -> void:
	_draws[part] = _draws.get(part, 0) + 1


func _p() -> Player:
	return _spawned[-1]


func _room() -> Room:
	return _world.current_room()


func _gutters() -> Gutters:
	return _world.get_node("UI/Gutters") as Gutters


func _part(kind: String) -> Control:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).get_global_name() == kind)[0]


func _alert() -> HudAlert:
	return _part("HudAlert") as HudAlert


func _cue() -> HudEdgeCue:
	return _part("HudEdgeCue") as HudEdgeCue


func _meter() -> HudMeter:
	return _part("HudMeter") as HudMeter


## The room's lurkers by position (row, then column), never by group order.
func _lurkers() -> Array[Lurker]:
	var out: Array[Lurker] = []
	for n in _room().get_children():
		if n is Lurker:
			out.append(n)
	out.sort_custom(func(a: Lurker, b: Lurker) -> bool:
		return a.global_position.y < b.global_position.y or (a.global_position.y == b.global_position.y and a.global_position.x < b.global_position.x))
	return out


## An in-room teleport with the camera snapped, so the play rect is exact from this tick on.
func place(pos: Vector2) -> void:
	_p().global_position = pos
	_p().velocity = Vector2.ZERO
	_p().reset_physics_interpolation()
	(_world.get_node("Camera") as CameraRig).snap()


func _chain(n: int) -> void:
	_p().chain.break_chain()
	for i in n:
		_p().chain.add_hit()


func _play() -> Rect2:
	return _world.play_rect()


## The lurker stands still and says what the test forces: its own tick is off.
func _hold(l: Lurker) -> void:
	l.set_physics_process(false)


## A stand-in predator under the room (it frees it), at a world position.
func _pred(pos: Vector2, level := 0, tele := false, hunt := false) -> Pred:
	var s := Pred.new()
	s.position = pos
	s.level = level
	s.tele = tele
	s.hunt = hunt
	_room().add_child(s)
	return s


## A stand-in light, as smoke_lurker's: a LightSource of `kind` with a set radius, under the room.
func _light(kind: StringName, radius: float, pos: Vector2) -> LightSource:
	var s := LightSource.new()
	s.kind = kind
	s.fixed_radius = radius
	s.position = pos
	_room().add_child(s)
	return s


## The most changes of `values` inside any 60-tick window (a second at 60 ticks/s).
static func _max_changes_per_second(values: Array) -> int:
	var at: Array[int] = []
	for i in range(1, values.size()):
		if values[i] != values[i - 1]:
			at.append(i)
	return _most_in_a_second(at)


## The most times `shown` turns true inside any 60-tick window: appearances, the flashes of an
## on/off picture (D15). A series that starts shown appears on its first tick.
static func _max_appearances_per_second(shown: Array) -> int:
	var at: Array[int] = []
	for i in shown.size():
		if shown[i] and (i == 0 or not shown[i - 1]):
			at.append(i)
	return _most_in_a_second(at)


static func _most_in_a_second(at: Array[int]) -> int:
	var most := 0
	for i in at.size():
		var n := 0
		for j in range(i, at.size()):
			if at[j] - at[i] < 60:
				n += 1
		most = maxi(most, n)
	return most


# --- Reading what is drawn --------------------------------------------------------------------------

## A colour as the test compares it: rrggbb when opaque, rrggbbaa otherwise.
func _hex(c: Color) -> String:
	return c.to_html(false) if c.a == 1.0 else c.to_html(true)


## Every pixel `shapes` covers -> its colour (_hex). Counts shapes that are not whole-pixel
## rectangles (_bad) and pixels drawn twice (_twice) on the way.
func _px(shapes: Array) -> Dictionary:
	var out := {}
	for s: Dictionary in shapes:
		var r: Rect2 = s.rect
		if r.position != r.position.floor() or r.size != r.size.floor() or r.size.x < 1.0 or r.size.y < 1.0:
			_bad += 1
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				if out.has(Vector2i(x, y)):
					_twice += 1
				out[Vector2i(x, y)] = _hex(s.color)
	return out


## The X cells of `grid` with its top-left pixel at `at`, all in `colour`.
func _grid(grid: Array, at: Vector2i, colour: String) -> Dictionary:
	var out := {}
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			if row[x] == "X":
				out[at + Vector2i(x, y)] = colour
	return out


## The 1 px outline of the rect at (x, y), w x h, in `colour`.
func _outline(x: int, y: int, w: int, h: int, colour: String) -> Dictionary:
	var out := {}
	for dy in h:
		for dx in w:
			if dx == 0 or dy == 0 or dx == w - 1 or dy == h - 1:
				out[Vector2i(x + dx, y + dy)] = colour
	return out


## A part's picture as a sorted list of its shapes, to compare two reads of it.
func _snap(part: Control) -> Array:
	var out := []
	for s: Dictionary in part.call(&"shapes"):
		out.append("%s %s" % [s.rect, _hex(s.color)])
	out.sort()
	return out


## The alert part as drawn: {shown, alpha (the frame's; -1 when its rects differ in colour or
## are not predator red), frame (pixels, colourless), eye (pixels with colours of anything drawn
## where the removed eye stood: empty)}.
func _alert_read() -> Dictionary:
	var frame := []
	var eye := []
	for s: Dictionary in _alert().shapes():
		var r: Rect2 = s.rect
		if int(r.position.x) >= ALERT_EYE.x and int(r.end.x) <= ALERT_EYE.x + 7 and int(r.position.y) >= ALERT_EYE.y and int(r.end.y) <= ALERT_EYE.y + 5:
			eye.append(s)
		else:
			frame.append(s)
	var alpha := -1.0
	if not frame.is_empty():
		alpha = frame[0].color.a
		for s: Dictionary in frame:
			if s.color != frame[0].color or s.color.to_html(false) != RED:
				alpha = -1.0
	var frame_px := {}
	for at: Vector2i in _px(frame):
		frame_px[at] = true
	return {shown = not _alert().shapes().is_empty(), alpha = alpha, frame = frame_px, eye = _px(eye), rects = frame.map(func(s: Dictionary) -> Rect2: return s.rect)}


## DESIGN Gutter HUD coordinates, Alert frame: the outline of each gutter, x 0-59 and x 420-479.
func _want_frame() -> Dictionary:
	var out := {}
	for at: Vector2i in _outline(0, 0, GUTTER_W, VIEW.y, ""):
		out[at] = true
	for at: Vector2i in _outline(VIEW.x - GUTTER_W, 0, GUTTER_W, VIEW.y, ""):
		out[at] = true
	return out


## The frame's alpha `t` ticks after it appeared (the story's AC3): a 2 Hz sine from 1.0 down to
## ALERT_DIM and back.
func _want_alpha(t: int) -> float:
	return ALERT_DIM + (1.0 - ALERT_DIM) * (0.5 + 0.5 * cos(TAU * t / PULSE_TICKS))


## True when the alert part draws exactly the frame, in predator red at some alpha of the pulse's
## range, and nothing else. (_alert_read() answers -1 for a frame that is not predator red, so
## its alpha is never handed back to _alert_is(): the code review, 2026-12-22.)
func _alert_drawn() -> bool:
	var got := _alert_read()
	return got.shown and got.alpha >= ALERT_DIM - 0.0005 and got.alpha <= 1.0005 and got.frame == _want_frame() and got.eye.is_empty() and got.rects.size() == 8


## True when the alert part draws exactly the frame at `alpha` and nothing else.
func _alert_is(alpha: float) -> bool:
	var got := _alert_read()
	return got.shown and absf(got.alpha - alpha) < 0.0005 and got.frame == _want_frame() and got.eye.is_empty() and got.rects.size() == 8


## The glow core's colour on physics frame `now` in `zone` (the story's AC7): from the zone's
## floor toward predator red by a 2 Hz sine of the frame number; full red under reduce flashing.
func _want_core(now: int, zone: StringName, reduced := false) -> Color:
	var mix := 1.0 if reduced else 0.5 + 0.5 * sin((now / 60.0) * TAU * 2.0)
	return Color(ZONES[zone].floor).lerp(Color(RED), mix)


## The frame number of the tick whose picture is read now (see the header's frame maths).
func _drawn_frame() -> int:
	return Engine.get_physics_frames() - 1


## What is wrong with the edge cue's picture, against `want`: cues as [side, row, kind] (side -1
## left, 1 right; row the eye's centre row; kind 1 half, 2 open). Empty when it is exactly those:
## each eye on its columns in solid red, its core beside it in the colour of this tick, its two
## tails at half alpha, and nothing else.
func _cue_errors(want: Array, zone := &"violet", reduced := false) -> Array[String]:
	var errors: Array[String] = []
	var eyes := []
	var glows := []
	for s: Dictionary in _cue().shapes():
		var x := int(s.rect.position.x)
		if x == GLOW_X[-1] or x == GLOW_X[1]:
			glows.append(s)
		else:
			eyes.append(s)
	var want_eyes := {}
	var want_glows := {}  # rect -> "core" or "tail"
	for cue: Array in want:
		var side: int = cue[0]
		var row: int = cue[1]
		var grid: Array = EYE_OPEN if cue[2] == 2 else EYE_HALF
		@warning_ignore("integer_division")
		want_eyes.merge(_grid(grid, Vector2i(EDGE_EYE_X[side], row - grid.size() / 2), RED))
		@warning_ignore("integer_division")
		var top := row - GLOW_CORE / 2
		want_glows[Rect2(GLOW_X[side], top, GLOW_W, GLOW_CORE)] = "core"
		want_glows[Rect2(GLOW_X[side], top - GLOW_TAIL, GLOW_W, GLOW_TAIL)] = "tail"
		want_glows[Rect2(GLOW_X[side], top + GLOW_CORE, GLOW_W, GLOW_TAIL)] = "tail"
	if _px(eyes) != want_eyes:
		errors.append("the eyes are not %s (%d px drawn, %d wanted)" % [want, _px(eyes).size(), want_eyes.size()])
	if glows.size() != want_glows.size():
		errors.append("%d glow rects, %d wanted" % [glows.size(), want_glows.size()])
	var core := _want_core(_drawn_frame(), zone, reduced)
	var tail := Color(Color(RED), GLOW_TAIL_ALPHA)
	for s: Dictionary in glows:
		var kind: String = want_glows.get(s.rect, "")
		var c: Color = s.color
		if kind == "":
			errors.append("a glow rect at %s" % [s.rect])
		elif kind == "core" and (c.a != 1.0 or absf(c.r - core.r) > 0.003 or absf(c.g - core.g) > 0.003 or absf(c.b - core.b) > 0.003):
			errors.append("the core is %s, wanted %s" % [c.to_html(), core.to_html()])
		elif kind == "tail" and not c.is_equal_approx(tail):
			errors.append("a tail is %s, wanted %s" % [c.to_html(), tail.to_html()])
	return errors


## The one cue's picture: 0 none, 1 the half eye, 2 the open eye (by the eye's height).
func _cue_kind() -> int:
	var top := 9999
	var bottom := -1
	for s: Dictionary in _cue().shapes():
		var x := int(s.rect.position.x)
		if x == GLOW_X[-1] or x == GLOW_X[1]:
			continue
		top = mini(top, int(s.rect.position.y))
		bottom = maxi(bottom, int(s.rect.end.y) - 1)
	if bottom < 0:
		return 0
	return 2 if bottom - top + 1 == 5 else 1


## The meter's picture at `lit` links with the top `hatched` lit segments hatched (DESIGN
## Components, Chain meter and Flare cost hatch): a hatched segment's cell (dx, dy) is in the
## gutter colour when dx - dy is a multiple of the pitch and amber otherwise.
func _want_meter(lit: int, hatched: int, zone := &"violet") -> Dictionary:
	var z: Dictionary = ZONES[zone]
	var out := {}
	for n in range(1, SEGMENTS + 1):
		var top := BASE_Y - PITCH * (n - 1)
		for dy in SEG.y:
			for dx in SEG.x:
				var at := Vector2i(METER_X + dx, top + dy)
				if n > lit:
					if dx == 0 or dy == 0 or dx == SEG.x - 1 or dy == SEG.y - 1:
						out[at] = z.empty
				elif n > lit - hatched and posmod(dx - dy, HATCH_PITCH) == 0:
					out[at] = z.gutter
				else:
					out[at] = AMBER
	for dy in NOTCH.size.y:
		for dx in NOTCH.size.x:
			out[NOTCH.position + Vector2i(dx, dy)] = z.label
	return out


func _meter_is(lit: int, hatched: int, zone := &"violet") -> bool:
	return _px(_meter().shapes()) == _want_meter(lit, hatched, zone)


## WCAG 2.x contrast of two colours (as test_palettes measures DESIGN's floors).
static func _contrast(a: Color, b: Color) -> float:
	var lum := func(c: Color) -> float:
		var lin := func(v: float) -> float:
			var v8 := roundf(v * 255.0) / 255.0
			return v8 / 12.92 if v8 <= 0.04045 else pow((v8 + 0.055) / 1.055, 2.4)
		return 0.2126 * lin.call(c.r) + 0.7152 * lin.call(c.g) + 0.0722 * lin.call(c.b)
	var la: float = lum.call(a)
	var lb: float = lum.call(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


# --- AC5: HudArt's tokens and grids -------------------------------------------------------------

## The cells of `grid` that are X, as {Vector2i: true}.
static func _cells(grid: Array) -> Dictionary:
	var out := {}
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			if row[x] == "X":
				out[Vector2i(x, y)] = true
	return out


func test_art() -> void:
	var consts: Dictionary = (HudArt as GDScript).get_script_constant_map()
	var off := {}
	for key: String in TOKENS:
		if consts.get(key) != TOKENS[key]:
			off[key] = consts.get(key)
	check(off.is_empty(), "HudArt's tokens are DESIGN's: alert-frame 1, eye 7 x 5, edge-cue-inset 2, edge-cue-margin 8, hatch-pitch 3 (wrong: %s)" % [off])
	check(not consts.has("ALERT_EYE_TOP"), "...and none for an alert eye: DESIGN has no alert-eye-top since the eye was removed (sonlm, 2026-12-17)")
	check(HudArt.PLAY_X == GUTTER_W and HudArt.PLAY_END == VIEW.x - GUTTER_W, "the play area is x 60 to x 419: PLAY_X 60, PLAY_END 420 (got %s, %s)" % [HudArt.PLAY_X, HudArt.PLAY_END])
	check(HudArt.GUTTER_RECTS == ([Rect2(0, 0, 60, 270), Rect2(420, 0, 60, 270)] as Array[Rect2]),
			"GUTTER_RECTS are the two gutters, x 0-59 and x 420-479, the whole height (got %s)" % [HudArt.GUTTER_RECTS])
	check(Array(HudArt.EYE_OPEN) == EYE_OPEN and Array(HudArt.EYE_HALF) == EYE_HALF,
			"EYE_OPEN (7 x 5) and EYE_HALF (7 x 3) are DESIGN Shapes' rows (got %s, %s)" % [HudArt.EYE_OPEN, HudArt.EYE_HALF])
	check(not consts.has("EYE_CLOSED"), "the 7 x 1 closed eye is not in HudArt: nothing is drawn at stir 0 (D10)")
	# The two eyes share a centre: the half eye is the open one's middle band, so the step from one
	# to the other never moves the picture (D9). Each is its own mirror image, so one grid serves
	# both edges.
	var mirrored := true
	for grid: Array in [EYE_OPEN, EYE_HALF]:
		for row: String in grid:
			mirrored = mirrored and row == row.reverse()
	check(mirrored and EYE_OPEN[2] == EYE_HALF[1], "both eyes are their own mirror image, and the half eye's pupil row is the open eye's (one grid for both edges)")
	# The hatch: 1 px lines from top-left to bottom-right every hatch-pitch (DESIGN Components, Flare
	# cost hatch), by rule: cell (dx, dy) is drawn when dx - dy is a multiple of 3.
	var want := {}
	for dy in SEG.y:
		for dx in SEG.x:
			if posmod(dx - dy, HATCH_PITCH) == 0:
				want[Vector2i(dx, dy)] = true
	var got := _cells(HudArt.HATCH)
	var sized: bool = HudArt.HATCH.size() == SEG.y and Array(HudArt.HATCH).all(func(row: String) -> bool: return row.length() == SEG.x and row.replace("X", "").replace(".", "") == "")
	check(sized and got == want and got.size() == 24, "HATCH is 12 x 6 with the 24 cells where dx - dy is a multiple of 3: diagonal lines down to the right, 48 cells left amber (%d cells)" % got.size())
	# Variant A, sonlm's pick at the art sheet (2026-12-16, "a.A"; D11): a 2 px strip, a 9-row core
	# and 2-row tails at half alpha; two cues nearer than the strip's 13 rows plus one would touch.
	check(HudArt.GLOW_W == 2 and HudArt.GLOW_CORE == 9 and HudArt.GLOW_TAIL == 2 and is_equal_approx(HudArt.GLOW_TAIL_ALPHA, 0.5) and HudArt.CUE_SPACE == 14,
			"the glow's tokens are variant A: 2 px wide, core 9 rows, tails 2 rows at alpha 0.5, CUE_SPACE 14 (got %s, %s, %s, %s, %s)" % [HudArt.GLOW_W, HudArt.GLOW_CORE, HudArt.GLOW_TAIL, HudArt.GLOW_TAIL_ALPHA, HudArt.CUE_SPACE])
	# The glow stands between the gutter and the eye: it must fit in the inset.
	check(HudArt.GLOW_W <= HudArt.EDGE_CUE_INSET, "the glow strip fits in the 2 px between the gutter and the eye, so it shares no pixel with the eye")


# --- AC7: the cue's rule, pure ----------------------------------------------------------------------

func test_cue_rule() -> void:
	var play := Rect2(-4, 1000, 360, 270)  # a play rect somewhere down the shaft
	var c := HudEdgeCue.cue_for(play, Vector2(8, 1100.5), 2)
	check(c.want == 0, "cue_for(): a lurker on screen wants no cue whatever its stir (got %s)" % [c])
	c = HudEdgeCue.cue_for(play, Vector2(8, 960), 2)
	check(c.want == 2 and c.side == -1 and c.row == ROW_MIN, "...40 px above the view in the left half: its stir, the left edge, row %d, the clamp (got %s)" % [ROW_MIN, c])
	c = HudEdgeCue.cue_for(play, Vector2(300, 1300), 1)
	check(c.want == 1 and c.side == 1 and c.row == ROW_MAX, "...below the view in the right half: the right edge, row %d (got %s)" % [ROW_MAX, c])
	c = HudEdgeCue.cue_for(play, Vector2(-34, 1100.5), 1)
	check(c.want == 1 and c.side == -1 and c.row == 100, "...30 px outside the left edge, level with the view: its own row, floored (got %s)" % [c])
	# Rect2.has_point() is half-open (probed): the top row and the left column are on screen, the
	# first row under the view and the first column right of it are not.
	var edges := [HudEdgeCue.cue_for(play, Vector2(8, 1000), 1).want, HudEdgeCue.cue_for(play, Vector2(8, 999.9), 1).want,
			HudEdgeCue.cue_for(play, Vector2(8, 1269.9), 1).want, HudEdgeCue.cue_for(play, Vector2(8, 1270), 1).want]
	check(edges == [0, 1, 0, 1], "...on screen is play.has_point(): the top row is, the row above is not; the last row is, the row under it is not (got %s)" % [edges])
	check(HudEdgeCue.cue_for(play, Vector2(175.9, 900), 1).side == -1 and HudEdgeCue.cue_for(play, Vector2(176, 900), 1).side == 1,
			"...the side is the half of the view the lurker is in: left of the centre column, else right (Q2)")
	check(HudEdgeCue.STEP_TICKS == int(ceil(Spec.STIR_STEP * TICKS)), "STEP_TICKS is Spec.STIR_STEP in ticks, 21 (got %d)" % HudEdgeCue.STEP_TICKS)


# --- AC6: the alert frame (its eye was removed at the laptop look) -------------------------------------------------------------------

func test_alert() -> void:
	await _boot()
	_hold(_l)
	check(not _alert_read().shown and not _alert().shown(), "(premise) no telegraph: the alert part draws nothing")
	await frames(1)
	_l.force(Lurker.State.TELEGRAPH)
	await frames(1)
	var got := _alert_read()
	var want_rects := [Rect2(0, 0, 60, 1), Rect2(0, 269, 60, 1), Rect2(0, 1, 1, 268), Rect2(59, 1, 1, 268),
			Rect2(420, 0, 60, 1), Rect2(420, 269, 60, 1), Rect2(420, 1, 1, 268), Rect2(479, 1, 1, 268)]
	var rects: Array = got.rects
	check(rects.size() == 8 and want_rects.all(func(r: Rect2) -> bool: return rects.has(r)),
			"a forced TELEGRAPH shows the frame on the same tick: eight rects, rows y 0 and y 269 across x 0-59 and x 420-479, columns x 0, 59, 420 and 479 from y 1 to y 268 (got %s)" % [rects])
	check(got.frame == _want_frame() and absf(got.alpha - 1.0) < 0.0005, "...the 1 px outline of both gutters in predator red, at alpha 1.0 on its first tick (alpha %.3f)" % got.alpha)
	check(got.eye.is_empty() and _alert().shapes().size() == 8, "...and nothing else: no eye under the chain number, on x 447-453, y 68-72 (sonlm, 2026-12-17: \"Remove it\"; %d px there, %d shapes in all)" % [got.eye.size(), _alert().shapes().size()])
	check(_alert().shown(), "...shown() is true")
	# 600 ticks of it: the alpha by its formula, no eye, the rate.
	var alphas: Array[float] = [got.alpha]
	var by_rule := true
	var no_eye := true
	for t in range(1, 600):
		await frames(1)
		got = _alert_read()
		alphas.append(got.alpha)
		by_rule = by_rule and _alert_is(_want_alpha(t))
		no_eye = no_eye and got.eye.is_empty()
	check(alphas.min() >= ALERT_DIM - 0.0005 and alphas.max() <= 1.0005 and alphas.min() < ALERT_DIM + 0.01,
			"over 600 ticks the frame's alpha stays inside [%.1f, 1.0] and reaches both ends (%.3f..%.3f)" % [ALERT_DIM, alphas.min(), alphas.max()])
	check(by_rule, "...a sine from 1.0 on the tick it appeared, one period every 30 ticks, the same frame and nothing else on every tick")
	var band := Rate.hz_band(Rate.turns(alphas), TICKS, 2)
	check(band.x > 0.0 and band.x <= Spec.PULSE_HZ_MAX, "...its turns at most Spec.PULSE_HZ_MAX %s a second (%.3f)" % [Spec.PULSE_HZ_MAX, band.x])
	check(no_eye, "...and no eye is drawn in the gutter on any of them")
	_l.force(Lurker.State.IDLE)
	await frames(1)
	check(not _alert_read().shown and not _alert().shown(), "the telegraph over, past the minimum: the frame is gone on that tick")
	# A telegraph of one tick is drawn for exactly the minimum.
	await frames(1)
	_l.force(Lurker.State.TELEGRAPH)
	await frames(1)
	var drawn := 1 if _alert_read().shown else 0
	_l.force(Lurker.State.IDLE)
	var series := [drawn == 1]
	for i in 40:
		await frames(1)
		series.append(_alert_read().shown)
		if series[-1]:
			drawn += 1
	check(drawn == MIN_TICKS and series.slice(0, MIN_TICKS).all(func(v: bool) -> bool: return v), "a telegraph of one tick is drawn for exactly %d ticks, the 400 ms minimum (got %d)" % [MIN_TICKS, drawn])
	await _free_world()


## UX-DR39, D5: overlapping telegraphs are one frame, and the pulse never restarts.
func test_alert_merge() -> void:
	await _boot()
	_hold(_l)
	var second := _room().spawn(LurkerScene, Vector2(8, 300)) as Lurker
	_hold(second)
	await frames(1)
	_l.force(Lurker.State.TELEGRAPH)
	var unbroken := true
	var shown := true
	for t in 70:
		# Tick 20, two thirds through the first pulse: a pulse that restarted here would be at
		# full strength where the unbroken one is near its dimmest (a start one whole period in,
		# at tick 30, would look the same either way: red-checked).
		if t == 20:
			second.force(Lurker.State.TELEGRAPH)  # inside the first one's
		if t == 40:
			_l.force(Lurker.State.IDLE)
		await frames(1)
		unbroken = unbroken and _alert_is(_want_alpha(t))
		shown = shown and _alert_read().shown
	check(shown and unbroken, "a second lurker telegraphing inside the first one's leaves one frame and the alpha series unbroken: 70 ticks from the first appearance (UX-DR39)")
	second.force(Lurker.State.IDLE)
	await frames(1)
	check(not _alert_read().shown, "...and the frame stays until the last telegraph ends, then goes on that tick")
	await _free_world()


## NFR8, D15: a telegraph flipped on and off every tick shows the frame at most 3 times a second.
func test_alert_flash_cap() -> void:
	await _boot()
	_hold(_l)
	await frames(1)
	var shown: Array = []
	for i in 180:
		_l.force(Lurker.State.TELEGRAPH if i % 2 == 0 else Lurker.State.IDLE)
		await frames(1)
		shown.append(_alert_read().shown)
	var most := _max_appearances_per_second(shown)
	check(shown.has(false) and most >= 2, "(premise) a telegraph flipped every tick for 3 s: the frame came and went (%d appearances in the busiest second)" % most)
	check(most <= Spec.FLASH_HZ_MAX, "...appearing at most Spec.FLASH_HZ_MAX %d times in any 60 ticks (got %d)" % [Spec.FLASH_HZ_MAX, most])
	await _free_world()


## UX-DR126: under reduce flashing the frame is solid, and the part draws twice per alert.
func test_alert_reduced() -> void:
	await _boot()
	_hold(_l)
	Game.settings.set_value(&"reduce_flashing", true)
	await frames(2)
	_draws.clear()
	_l.force(Lurker.State.TELEGRAPH)
	var solid := true
	for t in 60:
		await frames(1)
		solid = solid and _alert_is(1.0)
	check(solid, "under reduce flashing the frame's alpha is 1.0 on every tick of a 60-tick telegraph: solid, no pulse")
	_l.force(Lurker.State.IDLE)
	await frames(3)
	check(not _alert_read().shown and _draws.get("HudAlert", 0) == 2, "...and the part drew twice for that alert: once to appear, once to hide (got %d)" % _draws.get("HudAlert", 0))
	await _free_world()


# --- AC10: HUD values are never recoloured ----------------------------------------------------------

func test_never_recoloured() -> void:
	await _boot()
	_hold(_l)
	_p().health.hit(&"crawler_walker", 0.0)
	await frames(35)  # the lost pip's crack (30 ticks) is over
	_chain(12)
	var embers := _part("HudEmbers")
	# Right after a change of the held ember's flicker frame, so none falls between the two reads
	# (two changes are at least 20 ticks apart).
	var last := _snap(embers)
	for i in 60:
		await frames(1)
		var now := _snap(embers)
		if now != last:
			break
		last = now
	var others := ["HudPips", "HudEmbers", "HudChainNumber", "HudFrame", "HudSaveIcon"]
	var before := {}
	for kind: String in others:
		before[kind] = _snap(_part(kind))
	var labels: Array = _gutters().find_children("*", "Label", true, false)
	var texts := labels.map(func(l: Label) -> String: return "%s %s" % [l.text, l.get_theme_color(&"font_color").to_html(false)])
	check(_p().health.hp == 3 and _p().chain.count == 12 and _p().chain.held > 0 and _meter_is(12, 0) and not _alert_read().shown,
			"(premise) HP 3, a chain of 12 with embers held, no alert: the meter is 12 plain amber segments")
	_l.force(Lurker.State.TELEGRAPH)
	await frames(2)
	check(_alert_read().shown, "(premise) the alert is shown")
	var same := others.filter(func(kind: String) -> bool: return _snap(_part(kind)) == before[kind])
	check(same == others, "with the alert shown HudPips, HudEmbers, HudChainNumber, HudFrame and HudSaveIcon draw the same shapes in the same colours (UX-DR29; same: %s)" % [same])
	check(_meter_is(12, 6), "...and the meter differs only by the hatch: segments 7 to 12 hatched, pixel for pixel")
	var texts_now := labels.map(func(l: Label) -> String: return "%s %s" % [l.text, l.get_theme_color(&"font_color").to_html(false)])
	check(texts_now == texts, "...the two count Labels keep their text and colour (%s)" % [texts_now])
	var red_parts := []
	for part in _gutters().get_children():
		if not part.has_method(&"shapes") or part is HudAlert or part is HudEdgeCue:
			continue
		for s: Dictionary in part.call(&"shapes"):
			if s.color.to_html(false) == RED:
				red_parts.append(part.name)
				break
	var red_labels := labels.filter(func(l: Label) -> bool: return l.get_theme_color(&"font_color").to_html(false) == RED)
	check(red_parts.is_empty() and red_labels.is_empty(), "...and predator red is in no part but HudAlert and HudEdgeCue, and in no Label (parts %s, labels %d)" % [red_parts, red_labels.size()])
	await _free_world()


# --- AC7: the edge cue ------------------------------------------------------------------------------

## The real lurker, 40 px above the play rect, with a chain of 20: the half eye on the first tick,
## the open eye 21 ticks later, in the top-left corner with its glow.
func test_cue() -> void:
	await _boot()
	_chain(20)
	place(BELOW_40)
	check(is_equal_approx(_play().position.y - _l.global_position.y, 40.0) and _cue().shapes().is_empty(), "(premise) the lurker is 40 px above the play rect, no cue yet")
	var errors: Array[String] = []
	var kinds := []
	for k in 22:
		await frames(1)
		kinds.append(_cue_kind())
		errors.append_array(_cue_errors([[-1, ROW_MIN, 1 if k < 21 else 2]]))
	check(kinds.slice(0, 21).all(func(v: int) -> bool: return v == 1) and kinds[21] == 2, "the half eye on the first tick and the open eye 21 ticks later (pictures %s)" % [kinds])
	check(errors.is_empty(), "...on the left edge, x 62-68, centred on row 10 (the half eye on rows 9-11, the open one on rows 8-12), with its glow on x 60-61: a core on rows 6-14 in this tick's colour and two 2-row tails at half alpha (%s)" % [errors.slice(0, 3)])
	check(_l.stir == 2 and _l.state == Lurker.State.IDLE and not _alert_read().shown, "...the lurker IDLE at stir 2, and no alert frame: a stirring lurker telegraphs nothing")
	var steady: Array[String] = []
	for k in 60:
		await frames(1)
		steady.append_array(_cue_errors([[-1, ROW_MIN, 2]]))
	check(steady.is_empty(), "...and the open eye stays over the next second, its core following the pulse (%s)" % [steady.slice(0, 3)])
	await _free_world()


## Where a cue stands, with stand-in predators held where the test puts them.
func test_cue_places() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)  # the real lurker on screen, at stir 0: no cue of its own
	var play := _play()
	await frames(1)
	var right := _pred(Vector2(play.get_center().x + 120.0, play.position.y - 40.0), 2)
	await frames(1)
	var errors := _cue_errors([[1, ROW_MIN, 2]])
	check(errors.is_empty(), "a predator above the view in the right half: the open eye at once on the right edge, x 411-417, rows 8-12, its glow on x 418-419 (%s)" % [errors])
	right.level = 0
	await frames(30)
	var below := _pred(Vector2(play.position.x + 40.0, play.end.y + 30.0), 2)
	await frames(1)
	errors = _cue_errors([[-1, ROW_MAX, 2]])
	check(errors.is_empty(), "a predator below the view sits on rows 257-261, 8 px over the play area's bottom (%s)" % [errors])
	below.level = 0
	await frames(30)
	var level := _pred(Vector2(play.position.x - 30.0, play.position.y + 100.5), 1)
	await frames(1)
	errors = _cue_errors([[-1, 100, 1]])
	check(errors.is_empty(), "a predator level with the view and 30 px outside its left edge sits at its own row: the half eye on rows 99-101 (%s)" % [errors])
	# Its place follows the lurker every tick (the view scrolls): a new row, the same picture.
	level.position.y += 37.0
	await frames(1)
	errors = _cue_errors([[-1, 137, 1]])
	check(errors.is_empty(), "...and the next tick it stands 37 rows lower with the predator: a new place at once, the same picture (%s)" % [errors])
	await _free_world()


## A lurker on screen never has a cue: in the 8 px band, and telegraphing with its stir still up.
func test_cue_only_off_screen() -> void:
	await _boot()
	_chain(20)
	place(BELOW_BAND)
	var quiet := true
	for i in 60:
		await frames(1)
		quiet = quiet and _cue().shapes().is_empty()
	check(_play().has_point(_l.global_position) and _l.stir == 2 and _l.stirring and quiet,
			"in the 8 px band (on screen, stir 2) there is no cue over 60 ticks (stir %d)" % _l.stir)
	check(_meter().hatched() == 10, "...and the hatch shows: it stirs, on screen or off (hatched %d)" % _meter().hatched())
	await _free_world()
	# Off screen until the open eye has just appeared, then on screen and noticed.
	await _boot()
	_chain(20)
	place(BELOW_40)
	await frames(22)
	check(_cue_kind() == 2 and _l.stir == 2, "(premise) off screen, the open eye appeared on this tick")
	place(BESIDE)
	var rows := []  # [cue picture, state, stir, on screen]
	for i in 150:
		await frames(1)
		rows.append([_cue_kind(), _l.state, _l.stir, _play().has_point(_l.global_position)])
	var last_cue := -1
	for i in rows.size():
		if rows[i][0] != 0:
			last_cue = i
	var tele_up := rows.filter(func(r: Array) -> bool: return r[1] == Lurker.State.TELEGRAPH and r[2] > 0 and r[0] == 0).size()
	check(rows.all(func(r: Array) -> bool: return r[3]) and rows[0][1] == Lurker.State.TELEGRAPH, "(premise) on screen on every tick from the placing, telegraphing from its first")
	check(last_cue < int(ceil(Spec.STIR_STEP * TICKS)), "a telegraphing lurker on screen has no cue from 21 ticks after it came on screen at the latest, and never again while it stays (the cue's last tick: %d after)" % last_cue)
	check(tele_up > 0, "...with ticks of TELEGRAPH at stir above 0 and no cue (%d): on screen beats stir" % tele_up)
	await _free_world()


## D4, NFR8: the lurker moved across the play rect's top edge every tick: the cue's picture
## changes at most 3 times a second.
func test_cue_pacing() -> void:
	await _boot()
	_chain(20)
	place(BELOW_BAND)
	var top := _play().position.y
	var kinds := []
	var wants := []
	for i in 180:
		_l.global_position = Vector2(LURKER_AT.x, top + (1.0 if i % 2 == 0 else -1.0))
		await frames(1)
		kinds.append(_cue_kind())
		wants.append(0 if _play().has_point(_l.global_position) else _l.stir)
	var most := _max_changes_per_second(kinds)
	check(_max_changes_per_second(wants) > 30 and kinds.has(0) and kinds.has(2) and most >= 2,
			"(premise) 3 s with the lurker on screen and off on alternate ticks at stir 2: what the cue is asked flips every tick, and the cue did change (%d changes in the busiest second)" % most)
	check(most <= Spec.FLASH_HZ_MAX, "the cue's picture changes at most Spec.FLASH_HZ_MAX %d times in any 60 ticks (got %d)" % [Spec.FLASH_HZ_MAX, most])
	await _free_world()


## UX-DR9, D7, D12: the glow's core in each zone, between the zone's floor and predator red.
func test_glow() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	var play := _play()
	_pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 2)
	await frames(2)
	for zone: StringName in [&"dusk", &"umber", &"violet"]:
		Game.palette.set_zone(zone)
		await frames(1)
		var floor_c := Color(ZONES[zone].floor)
		var red := Color(RED)
		var surface := Color(ZONES[zone].surface)
		var mixes: Array[float] = []
		var inside := true
		var weakest := 99.0
		var errors: Array[String] = []
		for t in 120:
			await frames(1)
			errors.append_array(_cue_errors([[-1, ROW_MIN, 2]], zone))
			var core: Color
			for s: Dictionary in _cue().shapes():
				if int(s.rect.size.y) == GLOW_CORE:
					core = s.color
			for ch in 3:
				inside = inside and core[ch] >= minf(floor_c[ch], red[ch]) - 0.0001 and core[ch] <= maxf(floor_c[ch], red[ch]) + 0.0001
			weakest = minf(weakest, _contrast(core, surface))
			mixes.append((core.r - floor_c.r) / (red.r - floor_c.r))
		check(errors.is_empty() and inside, "%s: over 120 ticks the core stays between the floor #%s and #%s (%s)" % [zone, ZONES[zone].floor, RED, errors.slice(0, 2)])
		check(weakest >= GLOW_CONTRAST, "...never under %.1f : 1 against the zone's index 0 #%s (weakest %.2f)" % [GLOW_CONTRAST, ZONES[zone].surface, weakest])
		check(mixes.min() < 0.02 and mixes.max() > 0.98, "...reaching the floor and full red (%.2f..%.2f of the way)" % [mixes.min(), mixes.max()])
		var band := Rate.hz_band(Rate.turns(mixes), TICKS, 2)
		check(band.x > 0.0 and band.x <= Spec.PULSE_HZ_MAX, "...its turns at most Spec.PULSE_HZ_MAX %s a second (%.3f)" % [Spec.PULSE_HZ_MAX, band.x])
	Game.settings.set_value(&"reduce_flashing", true)
	await frames(2)
	_draws.clear()
	var steady: Array[String] = []
	for t in 60:
		await frames(1)
		steady.append_array(_cue_errors([[-1, ROW_MIN, 2]], &"violet", true))
	check(steady.is_empty(), "under reduce flashing the core is steady #%s on every tick (%s)" % [RED, steady.slice(0, 2)])
	check(_draws.get("HudEdgeCue", 0) == 0, "...and a cue that stands still draws nothing more (drew %d times in 60 ticks)" % _draws.get("HudEdgeCue", 0))
	await _free_world()


## Two cues on one spot: one is drawn, the more open one; on a tie the upper one.
func test_two_cues() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	var play := _play()
	await frames(1)
	var a := _pred(Vector2(play.position.x + 40.0, play.end.y + 20.0), 1)
	var b := _pred(Vector2(play.position.x + 80.0, play.end.y + 40.0), 2)
	await frames(1)
	var errors := _cue_errors([[-1, ROW_MAX, 2]])
	check(errors.is_empty(), "two lurkers under the view on the left, at stir 1 and stir 2: one eye, the open one (%s)" % [errors])
	await frames(29)
	b.level = 0
	await frames(1)
	errors = _cue_errors([[-1, ROW_MAX, 1]])
	check(errors.is_empty(), "...after it closes, the other: the half eye on the same rows (%s)" % [errors])
	a.level = 0
	await frames(30)
	check(_cue().shapes().is_empty(), "(premise) both closed, no cue")
	# A tie: both open, 10 rows apart. The upper one is drawn; 14 rows apart, both are.
	var c := _pred(Vector2(play.position.x - 30.0, play.position.y + 240.5), 2)
	var d := _pred(Vector2(play.position.x - 30.0, play.position.y + 250.5), 2)
	await frames(1)
	errors = _cue_errors([[-1, 240, 2]])
	check(errors.is_empty(), "two open eyes on the left %d rows apart, under %d: one is drawn, the upper one (%s)" % [10, CUE_SPACE, errors])
	d.position.y += 4.0
	await frames(1)
	errors = _cue_errors([[-1, 240, 2], [-1, 254, 2]])
	check(errors.is_empty(), "...and %d rows apart both are drawn, at once: the hidden one kept its picture (%s)" % [CUE_SPACE, errors])
	c.level = 0
	d.level = 0
	await _free_world()


## AC7: "a lurker that is no longer listed loses its entry at once". A predator freed, or taken
## out of the tree, in a room that stays (code review, 2026-12-22: no case held the pruning).
func test_cue_freed() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	var play := _play()
	var above := Vector2(play.position.x + 40.0, play.position.y - 40.0)
	var a := _pred(above, 2)
	await frames(1)
	check(_cue_kind() == 2, "(premise) a stand-in predator stirring above the view: the open edge eye")
	a.queue_free()
	await frames(2)
	check(_cue().shapes().is_empty(), "the predator is freed in a room that stays: its cue is gone, eye and glow (%d shapes left)" % _cue().shapes().size())
	var b := _pred(above, 2)
	await frames(1)
	check(_cue_kind() == 2, "(premise) another one: the open edge eye again, at once")
	_room().remove_child(b)
	await frames(1)
	check(_cue().shapes().is_empty(), "the predator is taken out of the tree: its cue is gone on the next tick (%d shapes left)" % _cue().shapes().size())
	b.queue_free()
	await _free_world()


# --- AC8: the flare cost hatch ----------------------------------------------------------------------

func test_hatch() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	var play := _play()
	var pred := _pred(Vector2(play.position.x + 40.0, play.position.y + 4.0), 1)  # on screen, stirring
	await frames(2)
	var wrong := []
	for links: int in COST:
		_chain(links)
		await frames(1)
		if not _meter_is(links, COST[links]) or _meter().hatched() != COST[links]:
			wrong.append(links)
	check(wrong.is_empty(), "while a lurker stirs, at 2, 3, 5, 8 and 20 links the top 1, 2, 3, 4 and 10 lit segments are hatched, pixel for pixel: 24 cells in the gutter colour and 48 amber each, the others plain (wrong at %s)" % [wrong])
	var none := []
	for links in [0, 1]:
		_chain(links)
		await frames(1)
		if not _meter_is(links, 0) or _meter().hatched() != 0:
			none.append(links)
	check(none.is_empty(), "...and none at 0 and 1 links, where no toss happens (wrong at %s)" % [none])
	check(_cue().shapes().is_empty() and not _alert_read().shown, "...with no cue and no frame: the lurker is on screen and only stirs")
	# A toss shows the new cost on the same tick.
	_chain(8)
	await frames(1)
	check(_meter_is(8, 4), "(premise) 8 links: segments 5 to 8 hatched")
	_p().chain.toss_flare()
	check(_p().chain.count == 4 and _meter().hatched() == 2 and _meter_is(4, 2), "a toss from 8 leaves 4 lit with segments 3 and 4 hatched, in the same call")
	# The threat ends: the hatch stays its own hold, then goes (sonlm, 2026-12-22).
	pred.level = 0
	var after := 0
	for i in 40:
		await frames(1)
		if _meter().hatched() > 0:
			after += 1
	check(after == COST_HOLD - 1 and _meter_is(4, 0), "the stir at 0 with nothing else left: the hatch stays the other %d ticks of its hold, then it is gone (got %d)" % [COST_HOLD - 1, after])
	# A hunt alone, off screen at stir 0: the hatch, and neither a cue nor a frame.
	var hunter := _pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 0, false, true)
	await frames(1)
	check(not play.has_point(hunter.global_position) and _meter_is(4, 2) and _cue().shapes().is_empty() and not _alert_read().shown, "a hunt alone, off screen at stir 0, shows the hatch, with no cue and no frame")
	hunter.hunt = false
	await frames(COST_HOLD + 1)
	check(_meter().hatched() == 0, "(premise) the hold after that hunt is over")
	pred.tele = true
	await frames(1)
	pred.tele = false
	var held := 0
	var framed := 0
	for i in 40:
		await frames(1)
		if _meter().hatched() > 0:
			held += 1
		if _alert_read().shown:
			framed += 1
	check(held == COST_HOLD - 1 and framed == MIN_TICKS - 1, "after a telegraph of one tick the hatch stays the other %d ticks of its own hold and the frame the other %d of its minimum: both end on the same tick (got %d and %d)" % [COST_HOLD - 1, MIN_TICKS - 1, held, framed])
	# The falling segments of a broken chain are never hatched.
	pred.level = 2
	_chain(8)
	await frames(1)
	_p().chain.break_by_hit()
	await frames(2)
	var px := _px(_meter().shapes().filter(func(s: Dictionary) -> bool: return s.color.a < 1.0))
	var amber_only: bool = px.values().all(func(c: String) -> bool: return c.begins_with(AMBER))
	check(_meter().hatched() == 0 and px.size() == 8 * SEG.x * SEG.y and amber_only, "a hit's break: 8 falling segments, whole and unhatched, every falling pixel amber (%d px falling, hatched %d)" % [px.size(), _meter().hatched()])
	await _free_world()


## The real lurker: stirring in the band, through a telegraph, through a hunt of a flare.
func test_hatch_states() -> void:
	await _boot()
	_chain(8)
	place(BELOW_BAND)
	await frames(1)
	check(_l.stir == 1 and _l.state == Lurker.State.IDLE and _meter_is(8, 4) and _cue().shapes().is_empty(),
			"the lurker stirring in the band, on screen: the hatch on its first tick, and no cue (stir %d, hatched %d)" % [_l.stir, _meter().hatched()])
	var flare := _light(Sensing.KIND_FLARE, 120.0, DECOY_AT)
	place(BESIDE)
	var rows := []  # [state, hatched, frame shown]
	for i in 100:
		await frames(1)
		rows.append([_l.state, _meter().hatched(), _alert_read().shown])
	var states := {}
	for r: Array in rows:
		states[r[0]] = true
	check(rows[0][0] == Lurker.State.TELEGRAPH and states.has(Lurker.State.HUNT) and _l.target == flare,
			"(premise) noticed on screen: a telegraph at the flare stand-in from the first tick, then a hunt of it")
	check(rows.all(func(r: Array) -> bool: return r[1] == 4), "...the hatch on every tick from the band through the telegraph and the hunt of the flare: 100 ticks, segments 5 to 8")
	check(rows.all(func(r: Array) -> bool: return r[2] == (r[0] == Lurker.State.TELEGRAPH)), "...and the frame exactly for the telegraph's ticks: it ends when the hunt starts")
	await _free_world()
	# Out of reach: the stir closes in two steps and the hatch goes with it.
	await _boot()
	_chain(20)
	place(BELOW_40)
	await frames(30)
	check(_l.stir == 2 and _meter().hatched() == 10, "(premise) stirring off screen at stir 2, hatched")
	place(FAR)
	var pairs := []
	for i in 100:
		await frames(1)
		pairs.append([_l.stir, _meter().hatched()])
	var closed: int = pairs.map(func(r: Array) -> int: return r[0]).find(0)
	var off: int = pairs.map(func(r: Array) -> int: return r[1]).find(0)
	check(closed > 0 and pairs[-1] == [0, 0] and off == closed + COST_HOLD - 1 and pairs.slice(0, off).all(func(r: Array) -> bool: return r[1] == 10),
			"out of reach the stir closes, the hatch stays the other %d ticks of its hold and then it is gone (stir 0 at tick %d, the hatch off at tick %d)" % [COST_HOLD - 1, closed, off])
	await _free_world()


## NFR8: at a still chain the hatch appears at most 3 times a second, however the light or the
## lurker flickers.
func test_hatch_flash_cap() -> void:
	await _boot()
	_chain(8)
	place(BELOW_40)
	var flare := _light(Sensing.KIND_FLARE, 100.0, LURKER_AT + Vector2(30, 0))
	var shown: Array = []
	var flips: Array = []
	var stir_series: Array = []
	for i in 180:
		flare.fixed_radius = 100.0 if i % 2 == 0 else 60.0
		await frames(1)
		shown.append(_meter().hatched() > 0)
		flips.append(_l.stirring)
		stir_series.append(_l.stir)
	var most := _max_appearances_per_second(shown)
	var stirs: Array = stir_series.duplicate()
	check(_l.state == Lurker.State.IDLE and flips.has(true) and flips.has(false) and stirs.has(0) and stirs.has(1) and shown.has(true),
			"(premise) the light flipped every tick for 3 s: the lurker stirring on and off, IDLE throughout, its stir stepping between 0 and 1, the hatch seen")
	check(most <= Spec.FLASH_HZ_MAX, "by the light: the hatch appears at most Spec.FLASH_HZ_MAX %d times in any 60 ticks (got %d)" % [Spec.FLASH_HZ_MAX, most])
	check(not shown.slice(shown.find(true)).has(false), "...and once seen it never leaves while the stir steps down and up again: the hold outlasts the stir's step (off on %d ticks after it appeared)" % shown.slice(shown.find(true)).count(false))
	await _free_world()
	await _boot()
	_chain(20)
	place(BELOW_BAND)
	var edge := Sensing.notice_rect(_play()).position.y
	shown = []
	var states := {}
	for i in 180:
		_l.global_position = Vector2(LURKER_AT.x, edge + (1.0 if i % 4 < 2 else -1.0))
		await frames(1)
		shown.append(_meter().hatched() > 0)
		states[_l.state] = true
	most = _max_appearances_per_second(shown)
	check(states.has(Lurker.State.TELEGRAPH) and states.size() >= 2 and shown.has(true), "(premise) the lurker flipped across the notice edge every two ticks for 3 s: it telegraphed and left the telegraph, the hatch was seen")
	check(most <= Spec.FLASH_HZ_MAX, "across the edge: the hatch appears at most Spec.FLASH_HZ_MAX %d times in any 60 ticks (got %d)" % [Spec.FLASH_HZ_MAX, most])
	await _free_world()


## The hatch's own hold (sonlm at the code review, 2026-12-22): it stays 24 ticks from the last
## tick a predator was a threat, whatever the predator's readers do. hunting() is read as it is,
## every tick, so this is the hold's work alone.
func test_hatch_hold() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	_chain(8)
	var play := _play()
	var pred := _pred(Vector2(play.position.x + 40.0, play.position.y + 40.0))
	await frames(2)
	check(_meter().hatched() == 0, "(premise) a stand-in predator at rest: no hatch")
	# A hunt flipped every tick.
	var shown: Array = []
	for i in 180:
		pred.hunt = i % 2 == 0
		await frames(1)
		shown.append(_meter().hatched() > 0)
	pred.hunt = false
	check(not shown.has(false), "a predator whose hunting() flips every tick for 3 s: the hatch never leaves (off on %d ticks)" % shown.count(false))
	await frames(COST_HOLD + 1)
	# One threat tick in every 25: the hold runs out one tick before the next one.
	shown = []
	for i in 180:
		pred.hunt = i % (COST_HOLD + 1) == 0
		await frames(1)
		shown.append(_meter().hatched() > 0)
	pred.hunt = false
	var most := _max_appearances_per_second(shown)
	check(shown.has(false) and most >= 2, "(premise) one hunting tick in every %d: the hatch came and went (%d appearances in the busiest second)" % [COST_HOLD + 1, most])
	check(most <= Spec.FLASH_HZ_MAX, "...at most Spec.FLASH_HZ_MAX %d times in any 60 ticks, the fastest the hold lets it appear (got %d)" % [Spec.FLASH_HZ_MAX, most])
	check(shown.count(false) == 7, "...off for exactly one tick before each new one (off on %d of 180 ticks, 7 wanted)" % shown.count(false))
	await frames(COST_HOLD + 1)
	# One threat tick in every 24: the next one comes on the tick the hold would end.
	shown = []
	for i in 180:
		pred.hunt = i % COST_HOLD == 0
		await frames(1)
		shown.append(_meter().hatched() > 0)
	pred.hunt = false
	check(not shown.has(false), "one hunting tick in every %d: the hatch never leaves (off on %d ticks)" % [COST_HOLD, shown.count(false)])
	# The chain's end is not held: at once.
	pred.hunt = true
	await frames(1)
	pred.hunt = false
	await frames(1)
	check(_meter_is(8, 4), "(premise) inside the hold, one tick after the last hunting tick: the hatch")
	_p().chain.break_chain()
	check(_meter().hatched() == 0 and _meter_is(0, 0), "the chain ends inside the hold: the hatch is gone in the same call, nothing is held")
	await _free_world()


## The gap the code review measured (2026-12-22), with the real lurker: `stir` falls to 0 through
## a telegraph or a hunt and steps up again at most once per 0.35 s, so when a telegraph was cut
## after its frame's minimum, or a hunt of a flare ended, the hatch was gone (14, 9 and 4 ticks
## after cuts at 40, 45 and 50 ticks; 1 tick after the hunt) and came back, though the lurker
## stirred all the while. With its hold it never leaves.
func test_hatch_no_gap() -> void:
	var gaps := {}
	for cut_after: int in [40, 45, 50]:
		await _boot()
		_chain(20)
		place(BELOW_40)
		await frames(30)
		var before := _l.stir == 2 and _meter().hatched() == 10
		place(BESIDE)
		await frames(cut_after)
		var cut_at_zero := _l.state == Lurker.State.TELEGRAPH and _l.stir == 0
		place(BELOW_40)
		var off := 0
		var stirred := true
		for i in 50:
			await frames(1)
			if _meter().hatched() == 0:
				off += 1
			if i > 0:
				stirred = stirred and _l.stirring
		check(before and cut_at_zero and stirred and _l.stir > 0, "(premise) a telegraph cut after %d ticks with stir at 0, the lurker off screen and stirring from the next tick on, its stir back up (stir %d)" % [cut_after, _l.stir])
		gaps[cut_after] = off
		await _free_world()
	check(gaps.values().all(func(n: int) -> bool: return n == 0), "after a telegraph cut at 40, 45 and 50 ticks the hatch never leaves while the lurker stirs on (ticks without it: %s)" % [gaps])
	# A hunt of a flare that ends while the player's own light still stirs the lurker.
	await _boot()
	_chain(8)
	place(BESIDE)
	var flare := _light(Sensing.KIND_FLARE, 120.0, DECOY_AT)
	var hunted := false
	for i in 120:
		await frames(1)
		if _l.state == Lurker.State.HUNT:
			hunted = true
			break
	await frames(10)
	check(hunted and _l.state == Lurker.State.HUNT and _l.target == flare and _meter().hatched() == 4, "(premise) the lurker hunts the flare stand-in, the hatch shown")
	flare.queue_free()
	_chain(20)
	place(BELOW_40)
	var off_after := 0
	for i in 40:
		await frames(1)
		if _meter().hatched() == 0:
			off_after += 1
	check(_l.state != Lurker.State.HUNT and _l.stir > 0 and off_after == 0, "the flare goes out and the hunt ends with the player's light still stirring the lurker: the hatch never leaves (ticks without it: %d)" % off_after)
	await _free_world()


# --- AR50: stir to hunt, as drawn -------------------------------------------------------------------

## smoke_lurker's test_stir_to_hunt scroll on the real World: the warning a player is shown, not
## only the lurker's states. Off screen and stirring: the edge eye. Every TELEGRAPH tick: the
## lurker inside the play rect, with the alert frame. No hunt without them first.
func test_stir_to_hunt_drawn() -> void:
	await _boot()
	_chain(20)
	place(BELOW_40)
	await frames(30)
	check(_l.stirring and _l.stir == 2 and _cue_kind() == 2, "(premise) stirring off screen at stir 2, the open edge eye drawn, before the scroll")
	var rows := []  # [state, in play rect, cue picture, alert drawn, stir, harmful]
	var y := BELOW_40.y
	var telegraphed := false
	for i in 400:
		if not telegraphed:
			y -= 1.0
			place(Vector2(BELOW_40.x, y))
		await frames(1)
		telegraphed = telegraphed or _l.state == Lurker.State.TELEGRAPH
		rows.append([_l.state, _play().has_point(_l.global_position), _cue_kind(), _alert_drawn(), _l.stir, _l.monitorable])
		if _l.state == Lurker.State.HUNT:
			break
	var first_t := rows.map(func(r: Array) -> int: return r[0]).find(Lurker.State.TELEGRAPH)
	var hunt := rows.size() - 1
	check(first_t >= 0 and rows[hunt][0] == Lurker.State.HUNT, "the scroll brought it on screen: a telegraph at tick %d, then a hunt at tick %d" % [first_t, hunt])
	if first_t < 0 or rows[hunt][0] != Lurker.State.HUNT:
		await _free_world()
		return
	var off := rows.filter(func(r: Array) -> bool: return not r[1] and r[4] > 0)
	check(not off.is_empty() and off.all(func(r: Array) -> bool: return r[2] > 0), "while the lurker was off screen with stir above 0 the edge eye was drawn, on each of those %d ticks" % off.size())
	var tele := rows.slice(first_t, hunt)
	var floor_ticks := int(ceil(Spec.TELEGRAPH_MIN * TICKS))
	check(tele.all(func(r: Array) -> bool: return r[0] == Lurker.State.TELEGRAPH) and tele.size() >= floor_ticks,
			"the hunt came after %d ticks of TELEGRAPH, at least Spec.TELEGRAPH_MIN (%d)" % [tele.size(), floor_ticks])
	check(tele.all(func(r: Array) -> bool: return r[1] and r[3]), "...on every one the lurker inside play_rect(), with the alert frame drawn")
	check(not rows.slice(0, hunt).any(func(r: Array) -> bool: return r[5]), "...and it could not hurt on any tick before the hunt: harmless while it stirred and through every tick the frame was drawn")
	await _free_world()


# --- D13: lifetimes ---------------------------------------------------------------------------------

## A room swap, a respawn and a rest each leave no frame, no cue and no hatch of the room that
## was freed: inside room_entered, and on the new room's first tick. Only the swap arrives with a
## chain still held (a rest banks it and a death loses it before the rebuild), so only the swap
## holds Gutters' clearing of the cost and of its hold (code review, 2026-12-22: red-checked).
func test_lifetimes() -> void:
	# A room swap.
	await _boot()
	_hold(_l)
	place(BESIDE)
	_chain(8)
	var play := _play()
	_pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 2)
	await frames(1)
	_l.force(Lurker.State.TELEGRAPH)
	await frames(2)
	check(_alert_read().shown and _cue_kind() == 2 and _meter().hatched() == 4, "(premise) a frame, an edge eye and a hatch, the frame 2 ticks into its minimum")
	_world.enter_room(SWAP_A, &"spawn")
	await frames(2)
	_p().set_physics_process(false)
	check(_entered.size() == 1 and _entered[0].room == SWAP_A and not _entered[0].alert and _entered[0].frame == 0 and _entered[0].cue == 0,
			"a room swap: inside room_entered the frame and the cue are already gone (%s)" % [_entered])
	check(_entered.size() == 1 and _entered[0].chain == 8 and _entered[0].hatched == 0,
			"...and the hatch with them, though the chain is still held (8 links: a direct enter_room() banks nothing): this is the check that holds Gutters' clearing of the cost (%s)" % [_entered])
	check(not _alert_read().shown and _cue().shapes().is_empty() and _meter().hatched() == 0 and _p().chain.count == 8, "...and nothing is drawn on the new room's first ticks, the chain still at 8: no minimum and no hold is left over")
	await _free_world()
	# A respawn.
	await _boot()
	_hold(_l)
	place(BESIDE)
	play = _play()
	_pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 2)
	await frames(1)
	_l.force(Lurker.State.TELEGRAPH)
	await frames(2)
	_p().die()
	var lives := _spawned.size()
	var shown_before := false
	for i in RESPAWN_TICKS + 10:
		shown_before = _alert_read().shown and _cue_kind() == 2
		var skipped := _world.skip_death()
		await frames(1)
		if skipped:
			break
	check(_spawned.size() == lives + 1 and shown_before, "(premise) a death with the frame and the edge eye up: they stay until the respawn's rebuild")
	check(_entered.size() == 1 and not _entered[0].alert and _entered[0].cue == 0 and _entered[0].chain == 0 and _entered[0].hatched == 0,
			"a respawn: inside room_entered the frame and the cue are gone (the new life holds no chain, so no hatch either way) (%s)" % [_entered])
	_p().set_physics_process(false)
	await frames(2)
	check(not _alert_read().shown and _cue().shapes().is_empty(), "...and nothing is drawn on the rebuilt room's first ticks")
	await _free_world()
	# A rest, which keeps its Player and emits no player_spawned.
	await _boot(ANCHORS)
	play = _play()
	_pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 2, true)
	_chain(8)
	await frames(2)
	check(_alert_read().shown and _cue_kind() == 2 and _meter().hatched() == 4, "(premise) at a Lift Station with a frame, an edge eye and a hatch")
	var lives_at_rest := _spawned.size()
	_world.rest(STATION)
	await frames(2)
	check(_spawned.size() == lives_at_rest and _entered.size() == 1 and not _entered[0].alert and _entered[0].cue == 0 and _entered[0].chain == 0 and _entered[0].hatched == 0,
			"a rest: no new Player, and inside room_entered the frame and the cue are gone (the rest banked the 8 links before the rebuild, so no hatch either way) (%s)" % [_entered])
	check(not _alert_read().shown and _cue().shapes().is_empty(), "...and nothing is drawn on the rebuilt room's first ticks")
	await _free_world()


## A pause keeps the alert up and pulsing; a new zone redraws both parts.
func test_pause_and_zone() -> void:
	await _boot()
	_chain(20)
	place(BESIDE)
	await frames(6)
	check(_l.state == Lurker.State.TELEGRAPH and _alert_read().shown, "(premise) a real telegraph, the frame shown")
	get_tree().paused = true
	var alphas: Array[float] = []
	var up := true
	for i in 90:
		await frames(1)
		up = up and _alert_read().shown and _l.state == Lurker.State.TELEGRAPH
		alphas.append(_alert_read().alpha)
	check(up and alphas.min() < 0.45 and alphas.max() > 0.95, "a pause of 90 ticks, longer than the telegraph: the lurker stands still in TELEGRAPH and the frame stays up, still pulsing (%.2f..%.2f)" % [alphas.min(), alphas.max()])
	get_tree().paused = false
	await frames(2)
	await _free_world()
	await _boot()
	_hold(_l)
	place(BESIDE)
	var play := _play()
	_pred(Vector2(play.position.x + 40.0, play.position.y - 40.0), 2, true)
	Game.settings.set_value(&"reduce_flashing", true)  # so nothing but the zone redraws a part
	await frames(3)
	_draws.clear()
	await frames(3)
	check(_draws.get("HudAlert", 0) == 0 and _draws.get("HudEdgeCue", 0) == 0, "(premise) a steady frame and cue under reduce flashing draw nothing")
	Game.palette.set_zone(&"dusk")
	await frames(2)
	check(_draws.get("HudAlert", 0) == 1 and _draws.get("HudEdgeCue", 0) == 1, "a new zone redraws both parts once (alert %d, cue %d)" % [_draws.get("HudAlert", 0), _draws.get("HudEdgeCue", 0)])
	Game.settings.set_value(&"reduce_flashing", false)
	var errors: Array[String] = []
	for t in 40:
		await frames(1)
		errors.append_array(_cue_errors([[-1, ROW_MIN, 2]], &"dusk"))
	check(errors.is_empty(), "...and the glow takes the new zone's floor: its core between dusk's #%s and #%s (%s)" % [ZONES[&"dusk"].floor, RED, errors.slice(0, 2)])
	await _free_world()


# --- AC1, AC9: the contract and the binding ---------------------------------------------------------

func test_contract() -> void:
	await _boot()
	_hold(_l)
	place(BESIDE)
	_chain(8)
	var play := _play()
	var bare := Bare.new()
	bare.position = Vector2(play.position.x + 40.0, play.position.y - 40.0)
	_room().add_child(bare)
	var quiet := true
	for i in 60:
		await frames(1)
		quiet = quiet and not _alert_read().shown and _cue().shapes().is_empty() and _meter().hatched() == 0
	check(bare.is_in_group(&"predator") and quiet, "a node in group predator with none of the three readers changes nothing over 60 ticks: no frame, no cue, no hatch (and no error: the runner fails on one)")
	var tele := TeleOnly.new()
	tele.position = bare.position
	tele.tele = true
	_room().add_child(tele)
	await frames(2)
	check(_alert_drawn() and _cue().shapes().is_empty(), "one with only telegraphing() raises the frame, in predator red, and no cue")
	tele.tele = false
	await frames(MIN_TICKS + COST_HOLD + 2)
	check(not _alert_read().shown and _meter().hatched() == 0, "(premise) that telegraph over, the frame's minimum and the hatch's hold run out")
	var flat := Flat.new()
	flat.level = 2
	_room().add_child(flat)
	await frames(2)
	check(flat.is_in_group(&"predator") and _meter_is(8, 4) and _cue().shapes().is_empty() and not _alert_read().shown,
			"one with only stir_level() that is no Node2D raises the hatch, and no cue (it has no place) and no frame: each reader is asked on its own (AC1)")
	var conns := _world.room_entered.get_connections().filter(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == _gutters())
	check(conns.size() == 1 and (conns[0].callable as Callable).is_standard() and (conns[0].callable as Callable).get_method() == &"_on_room_entered",
			"Gutters is connected to World.room_entered exactly once, by a method (%s)" % [conns.map(func(c: Dictionary) -> StringName: return (c.callable as Callable).get_method())])
	var src := FileAccess.get_file_as_string("res://scripts/ui/gutters.gd")
	var code := "\n".join(Array(src.split("\n")).filter(func(line: String) -> bool: return not line.strip_edges().begins_with("#")))
	check(not code.contains("Lurker") and not code.contains(".state") and not code.contains("stirring"), "gutters.gd names no Lurker, and reads no `state` and no `stirring`: the contract is the three readers (AC9)")
	await _free_world()


## Built alone, with no World as its owner, the HUD reads no predator.
func test_alone() -> void:
	var g := Gutters.new()
	add_child(g)
	var pred := Pred.new()
	pred.tele = true
	pred.level = 2
	pred.position = Vector2(-100, -100)
	add_child(pred)
	await frames(3)
	var alert: HudAlert = g.get_children().filter(func(n: Node) -> bool: return n is HudAlert)[0]
	var cue: HudEdgeCue = g.get_children().filter(func(n: Node) -> bool: return n is HudEdgeCue)[0]
	check(g.owner == null and pred.is_in_group(&"predator") and alert.shapes().is_empty() and cue.shapes().is_empty(),
			"Gutters built alone (no owner) reads no predator: a telegraphing, stirring one in the tree raises nothing")
	g.queue_free()
	pred.queue_free()
	await frames(1)
	Game.reset_for_tests()
	Game.store.dir = TMP


# --- Redraws ----------------------------------------------------------------------------------------

func test_redraws() -> void:
	await _boot()
	_chain(8)
	await frames(2)
	_draws.clear()
	await frames(60)
	check(_l.state == Lurker.State.IDLE and _l.stir == 0 and _draws.get("HudAlert", 0) == 0 and _draws.get("HudEdgeCue", 0) == 0 and _draws.get("HudMeter", 0) == 0,
			"with no predator near, 60 ticks draw neither new part, nor the meter (%s)" % [_draws])
	_hold(_l)
	_l.stir = 2  # stirring, held: a steady hatch
	await frames(2)
	_draws.clear()
	await frames(60)
	check(_meter().hatched() == 4 and _draws.get("HudMeter", 0) == 0, "a hatch that stands still draws nothing: the meter redraws only when the hatched set changes (drew %d)" % _draws.get("HudMeter", 0))
	Game.settings.set_value(&"reduce_flashing", true)
	_l.force(Lurker.State.TELEGRAPH)
	await frames(3)
	_draws.clear()
	await frames(60)
	check(_alert_read().shown and _draws.get("HudAlert", 0) == 0, "under reduce flashing a shown frame draws nothing for 60 ticks (drew %d)" % _draws.get("HudAlert", 0))
	Game.settings.set_value(&"reduce_flashing", false)
	await frames(2)
	_draws.clear()
	await frames(30)
	check(_draws.get("HudAlert", 0) >= 28, "...and pulsing, it draws on each tick its alpha moves (%d in 30)" % _draws.get("HudAlert", 0))
	await _free_world()
