extends Node
## The gutter HUD on the real World (Story 1.25; FR36, AR39 "HUD after a death"): the frame, the
## HP pips with their crack and blink, the two ember rows with the held flicker, and the autosave
## icon, read from each part's shapes() and the two Labels (pixels can't be read headless).
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_hud.gd
## Every coordinate, grid and time below is this test's own copy of the story's ACs, each with its
## UX-DR or DESIGN citation, and is never read back from HudArt or the parts. HP and blink numbers
## compare with tests/spec.gd. Role colours are DESIGN.md literals, never read from Palettes.
## Frame maths (probed on 4.7.2, Story 1.25): Engine.get_physics_frames() is the same number at
## the physics_frame signal and in that iteration's _physics_process, and goes up after it. So a
## hit the test deals right after `await physics_frame` is on tick 0 of the HUD's own tick of that
## frame, and what the test reads after the k-th further await is the picture of tick k - 1.
## The Player's floor tick banks the chain every tick, so the held-row cases stop the player's tick;
## the blink cases keep it running, because Health.tick() lives there.

const WorldScene := preload("res://scenes/world/world.tscn")
const Spec := preload("res://tests/spec.gd")
const TMP := "user://smoke_hud_tmp"
const ZONE_A := &"t_zone_a"  ## dusk; P on a ledge, no enemy, no anchor
const ZONE_B := &"t_zone_b"  ## umber
const SWAP_A := &"t_swap_a"  ## a floor hole at columns 1-2 down to t_swap_b
const SWAP_B := &"t_swap_b"
const ANCHORS := &"t_anchors"  ## violet; a Lift Station two cells right of P
const STATION := &"station_t_anchors_top"
const ROOM_ZONE := {ZONE_A: &"dusk", ZONE_B: &"umber", SWAP_A: &"dusk", SWAP_B: &"dusk", ANCHORS: &"violet"}

## DESIGN Colors: ui-hp-*, ui-label-*, ui-empty-*, ui-rule-* per zone (UX-DR5, UX-DR6, UX-DR7).
const ROLES := {
	&"dusk": {hp = "d8c3a0", label = "b08a5a", empty = "836548", rule = "6b4a2f"},
	&"umber": {hp = "a99a8c", label = "8f7e70", empty = "726258", rule = "4a3a33"},
	&"violet": {hp = "a9b4c2", label = "6e7b8f", empty = "5c5c73", rule = "2a2440"},
}
const AMBER := "ffd27a"  ## DESIGN chain-amber (UX-DR1): the same in every zone

const VIEW := Vector2i(480, 270)  ## DESIGN spacing native-width / native-height
## UX-DR18, UX-DR30 (AC3): each gutter's two 1 px rules, outer and inner, over the full height.
const RULE_XS: Array[int] = [0, 59, 420, 479]
## UX-DR18: the usable gutter inside the rules, left x 1-58 and right x 421-478, as [first, last].
const USABLE: Array = [[1, 58], [421, 478]]
const GUTTERS: Array = [[0, 59], [420, 479]]
## DESIGN Shapes (UX-DR22), X = a drawn pixel.
const HEART := [".XX.XX.", "XXXXXXX", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
const LINK := ["..XXX..", ".X...X.", ".X...X.", ".X...X.", ".X...X.", ".X...X.", "..XXX.."]
const LANTERN := ["..XXX..", ".X...X.", ".X.X.X.", ".X.X.X.", ".X...X.", ".XXXXX.", "..X.X.."]
const EMBER := [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## DESIGN Shapes: rows 3-5-5-5-3
const EMBER_FLICKER := ["..XX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## AC7, D7: one pixel off the ember
const PIP_CRACK := ["XXX.XXX", "XXX.XXX", "XXXX.XX", "XXX.XXX", "XX.XXXX", "XXX.XXX", "XXX.XXX"]  ## AC5, D6
const HEART_AT := Vector2i(26, 10)  ## AC3: x 26-32 (ledger: lined up with the pips), DESIGN icon-top 10
const LINK_AT := Vector2i(447, 10)  ## AC3: x 447-453, the heart's mirror image (D9)
const PIP_X := 26  ## DESIGN Gutter HUD coordinates "HP pips x 26" (UX-DR32)
const PIP_TOP := 24  ## DESIGN value-top 24
const PIP_PITCH := 10  ## DESIGN pip-pitch 10
const PIP_SIZE := 7  ## DESIGN pip-size 7
const HELD_ICON_AT := Vector2i(14, 96)  ## DESIGN "Held row: icon x 14, y 96" (UX-DR33)
const CARRIED_ICON_AT := Vector2i(14, 108)  ## DESIGN "Carried row: icon x 14, y 108"
const HELD_CAP_AT := Vector2i(22, 95)  ## DESIGN "Held row: +N text x 22, y 95" (the cap top)
const CARRIED_CAP_AT := Vector2i(22, 107)  ## DESIGN "Carried row: text x 22, y 107"
const CAP_TOP := 3  ## Story 1.17: a size-8 Label's cap top is 3 px under its top
const LANTERN_AT := Vector2i(26, 252)  ## AC8: x 26-32, DESIGN autosave-top 252 (UX-DR41)
const CRACK_TICKS := 12  ## AC5: 200 ms at 60 ticks/s
## AC5: the shake's x offset on each tick of the crack.
const SHAKE: Array[int] = [1, 1, 1, -1, -1, -1, 1, 1, 1, 0, 0, 0]
const BLINK_DARK_TICKS := 9  ## the blink is dark for 0.15 s of each 0.4 s period (M1's 0.25 s lit, kept by Story 1.16 AC8)
const STEADY_ALPHA := 0.5  ## AC5, UX-DR126: the blink's steady transparency under reduce flashing
const FLICKER_GAP := 20  ## AC7: ticks between two changes of the held ember, 3 a second (NFR8)
const HOLD_MS := 1000  ## AC8, UX-DR41: the lantern's hold
const TICKS := 60  ## physics ticks a second

## Records the held ember's frame on every physics tick, after Gutters' own tick (it is added as
## the UI layer's last child): 0 the ember, 1 the flicker frame, -1 anything else. `changes` are
## the physics frames on which it differed from the tick before.
class FrameWatch extends Node:
	var read: Callable  # () -> int
	var frames: Array[int] = []
	var changes: Array[int] = []
	var _last := -2

	func _physics_process(_delta: float) -> void:
		var f: int = read.call()
		frames.append(f)
		if _last != -2 and f != _last:
			changes.append(Engine.get_physics_frames())
		_last = f

	func closest() -> int:
		var best := 9999
		for i in range(1, changes.size()):
			best = mini(best, changes[i] - changes[i - 1])
		return best


var _fail := 0
var _world: World
var _zone: StringName
var _spawned: Array[Player] = []
var _rested := 0
var _saved := 0
var _draws := {}  # part name -> draw signals counted
var _bad_rects := 0  # shapes that were not whole-pixel rectangles
var _overlaps := 0  # pixels a part drew twice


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
	for folder: String in ["zones", "swap", "anchors"]:  # one by one: tests/rooms holds a duplicate id on purpose
		RoomLoader.add_root("res://tests/rooms/" + folder)
	test_art()
	await test_alone()
	await test_geometry_and_zones()
	await test_binding()
	await test_after_death()
	await test_pips()
	await test_pips_reduced()
	await test_lethal()
	await test_pause()
	await test_embers()
	await test_tiers()
	await test_rest()
	await test_room_cut()
	await test_flicker()
	await test_save_icon()
	await test_real_save()
	await test_redraws()
	test_sources()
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


func _boot(room: StringName, entry := &"spawn") -> void:
	_spawned.clear()
	_rested = 0
	_world = WorldScene.instantiate()
	_world.start_room = room
	_world.start_entry = entry
	_world.player_spawned.connect(_on_spawned)  # before add_child: the first spawn is inside it
	_world.rested.connect(_on_rested)
	_zone = ROOM_ZONE[room]
	add_child(_world)
	await frames(2)


func _free_world() -> void:
	_world.queue_free()
	await frames(1)
	Game.reset_for_tests()
	Game.store.dir = TMP


func _on_spawned(player: Player) -> void:
	_spawned.append(player)


func _on_rested(_id: StringName, _n: int) -> void:
	_rested += 1


func _on_saved(_n: int) -> void:
	_saved += 1


func _p() -> Player:
	return _spawned[-1]


func _gutters() -> Gutters:
	return _world.get_node("UI/Gutters") as Gutters


func _frame() -> HudFrame:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudFrame)[0]


func _pips() -> HudPips:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudPips)[0]


func _embers() -> HudEmbers:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudEmbers)[0]


func _icon() -> HudSaveIcon:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudSaveIcon)[0]


## The two ember counts, picked by position: the upper is the held row's.
func _labels() -> Array[Label]:
	var out: Array[Label] = []
	for n in _world.get_node("UI").find_children("*", "Label", true, false):
		out.append(n as Label)
	out.sort_custom(func(a: Label, b: Label) -> bool: return a.global_position.y < b.global_position.y)
	return out


func _held_text() -> String:
	return _labels()[0].text


func _carried_text() -> String:
	return _labels()[1].text


func _role(role: String) -> String:
	return ROLES[_zone][role]


## Waits until `cond` is true, at most `limit` physics frames. True when it came true.
func _until(cond: Callable, limit := 180) -> bool:
	for i in limit:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


## Kills nothing: waits for the respawn after a death the caller caused, then two frames more.
func _await_respawn(lives_before: int) -> bool:
	var ok: bool = await _until(func() -> bool: return _spawned.size() > lives_before)
	await frames(2)
	return ok


# --- Reading what a part draws ----------------------------------------------------------------------

## Every pixel `shapes` covers -> its colour as hex. Counts shapes that are not whole-pixel
## rectangles and pixels drawn twice on the way (AC9, AC10: corners drawn once).
func _pixels(shapes: Array) -> Dictionary:
	var out := {}
	for s: Dictionary in shapes:
		var r: Rect2 = s.rect
		if r.position != r.position.floor() or r.size != r.size.floor() or r.size.x < 1.0 or r.size.y < 1.0:
			_bad_rects += 1
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				var at := Vector2i(x, y)
				if out.has(at):
					_overlaps += 1
				out[at] = (s.color as Color).to_html(false)
	return out


## The pixels of `grid` with its top-left at `at`, as a set.
func _grid(grid: Array, at: Vector2i) -> Dictionary:
	var out := {}
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			if row[x] == "X":
				out[at + Vector2i(x, y)] = true
	return out


func _square(at: Vector2i, size: int) -> Dictionary:
	var out := {}
	for y in size:
		for x in size:
			out[at + Vector2i(x, y)] = true
	return out


func _outline(at: Vector2i, size: int) -> Dictionary:
	var out := {}
	for y in size:
		for x in size:
			if x == 0 or y == 0 or x == size - 1 or y == size - 1:
				out[at + Vector2i(x, y)] = true
	return out


## True when the pixels of `got` (pixel -> hex) are exactly `want` (a set), all in `colour`.
func _is(got: Dictionary, want: Dictionary, colour: String) -> bool:
	if got.size() != want.size():
		return false
	for at: Vector2i in want:
		if got.get(at) != colour:
			return false
	return true


## The part of `pixels` on rows `top` to `top + height - 1`.
func _band(pixels: Dictionary, top: int, height: int) -> Dictionary:
	var out := {}
	for at: Vector2i in pixels:
		if at.y >= top and at.y < top + height:
			out[at] = pixels[at]
	return out


## What pip `n` is drawn as: "full", "empty", "crack+1" / "crack0" / "crack-1" (the cracked square
## and its x offset), or "?" for anything else.
func _pip(n: int, pixels: Dictionary) -> String:
	var at := Vector2i(PIP_X, PIP_TOP + PIP_PITCH * n)
	var got := _band(pixels, at.y, PIP_SIZE)
	if _is(got, _square(at, PIP_SIZE), _role("hp")):
		return "full"
	if _is(got, _outline(at, PIP_SIZE), _role("empty")):
		return "empty"
	for dx: int in [-1, 0, 1]:
		if _is(got, _grid(PIP_CRACK, at + Vector2i(dx, 0)), _role("hp")):
			return "crack%+d" % dx if dx != 0 else "crack0"
	return "?"


## The four pips top to bottom, e.g. ["full", "full", "full", "crack+1"].
func _row() -> Array:
	var pixels := _pixels(_pips().shapes())
	var out := []
	for n in Spec.MAX_HP:
		out.append(_pip(n, pixels))
	return out


func _alpha() -> float:
	return _pips().modulate.a


## The held ember's frame: 0 the ember, 1 the flicker frame, -1 anything else. Always amber.
func _held_frame() -> int:
	var got := _band(_pixels(_embers().shapes()), HELD_ICON_AT.y, EMBER.size())
	if _is(got, _grid(EMBER, HELD_ICON_AT), AMBER):
		return 0
	if _is(got, _grid(EMBER_FLICKER, HELD_ICON_AT), AMBER):
		return 1
	return -1


func _lantern_shown() -> bool:
	return _is(_pixels(_icon().shapes()), _grid(LANTERN, LANTERN_AT), _role("hp"))


func _inside(x0: int, x1: int, spans: Array) -> bool:
	for span: Array in spans:
		if x0 >= span[0] and x1 <= span[1]:
			return true
	return false


# --- AC9, AC10: HudArt ------------------------------------------------------------------------------

## HudArt's two helpers, and its grids against the sizes DESIGN's tokens give them. The grids'
## pixels themselves are held by the geometry cases, against this test's own copies.
func test_art() -> void:
	var runs := HudArt.runs(["X.XX", "....", "XXXX", ".X.X"], Vector2i(10, 20))
	check(runs == ([Rect2(10, 20, 1, 1), Rect2(12, 20, 2, 1), Rect2(10, 22, 4, 1), Rect2(11, 23, 1, 1), Rect2(13, 23, 1, 1)] as Array[Rect2]),
			"HudArt.runs(): one whole-pixel rect per run of X in a row, placed from the grid's top-left (got %s)" % [runs])
	var outline := HudArt.outline(Rect2(26, 54, 7, 7))
	var px := {}
	var twice := 0
	for r in outline:
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				twice += 1 if px.has(Vector2i(x, y)) else 0
				px[Vector2i(x, y)] = true
	check(outline.size() == 4 and twice == 0 and px.size() == 24 and px.keys().all(func(at: Vector2i) -> bool: return at.x == 26 or at.x == 32 or at.y == 54 or at.y == 60),
			"HudArt.outline(): the four 1 px sides of a 7 x 7 square, 24 pixels, each corner drawn once (%d rects, %d px, %d twice)" % [outline.size(), px.size(), twice])
	var sizes := {}
	for row: Array in [["HEART", HudArt.HEART, HudArt.GUTTER_ICON, 7], ["LINK", HudArt.LINK, HudArt.GUTTER_ICON, 7], ["LANTERN", HudArt.LANTERN, HudArt.AUTOSAVE_ICON, 7],
			["EMBER", HudArt.EMBER, HudArt.EMBER_ICON, 5], ["EMBER_FLICKER", HudArt.EMBER_FLICKER, HudArt.EMBER_ICON, 5], ["PIP_CRACK", HudArt.PIP_CRACK, HudArt.PIP_SIZE, 7]]:
		var grid: Array = row[1]
		var square: bool = grid.size() == row[3] and grid.all(func(line: String) -> bool: return line.length() == row[3] and line.replace("X", "").replace(".", "") == "")
		if not square or row[2] != row[3]:
			sizes[row[0]] = "%d rows, token %d, DESIGN %d" % [grid.size(), row[2], row[3]]
	check(sizes.is_empty(), "every HudArt grid is a square of X and . as large as its DESIGN token: 7 for the heart, the link, the lantern and the cracked pip, 5 for the ember's two frames (wrong: %s)" % [sizes])


# --- AC2: Gutters alone ---------------------------------------------------------------------------

## A Gutters built with no World: nothing errors, and it shows a full life with nothing held and the
## live carried count. Freed, it leaves no connection behind on Game's objects.
func test_alone() -> void:
	Game.reset_for_tests()
	Game.store.dir = TMP
	var before := [Game.dive.carried_changed.get_connections().size(), Game.save_succeeded.get_connections().size(), Game.palette.changed.get_connections().size()]
	Game.dive.add_carried(7)
	var g := Gutters.new()
	add_child(g)
	await frames(2)
	_zone = Game.palette.zone()
	var pips: HudPips = g.get_children().filter(func(n: Node) -> bool: return n is HudPips)[0]
	var pixels := _pixels(pips.shapes())
	var row := []
	for n in Spec.MAX_HP:
		row.append(_pip(n, pixels))
	var texts := g.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(g.owner == null and row == ["full", "full", "full", "full"] and texts == ["+0", "7"],
			"Gutters built alone (no owner): %d full pips, +0 held and the live carried count 7 (pips %s, labels %s)" % [Spec.MAX_HP, row, texts])
	Game.dive.add_carried(5)
	texts = g.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(texts == ["+0", "12"] and pips.modulate.a == 1.0, "...it follows Game.dive.carried_changed, and its pips sit at alpha 1.0 (labels %s)" % [texts])
	g.queue_free()
	await frames(2)
	var after := [Game.dive.carried_changed.get_connections().size(), Game.save_succeeded.get_connections().size(), Game.palette.changed.get_connections().size()]
	check(after == before, "...and freed, it leaves no connection on Game.dive, Game.save_succeeded or Game.palette (before %s, after %s)" % [before, after])
	Game.reset_for_tests()
	Game.store.dir = TMP


# --- AC3, AC4, AC6, AC8, AC9, AC10: geometry and colours, in two zones ------------------------------

func test_geometry_and_zones() -> void:
	await _boot(ZONE_A)
	check(Game.palette.zone() == &"dusk", "(premise) t_zone_a is a dusk room (got %s)" % Game.palette.zone())
	# AC10: the parts, after the strips, in order; each a full-rect Control that never takes the mouse.
	var kids := _gutters().get_children()
	var kinds := kids.map(func(n: Node) -> String: return (n.get_script() as Script).get_global_name() if n.get_script() != null else n.get_class())
	check(kinds == ["ColorRect", "ColorRect", "HudFrame", "HudPips", "HudEmbers", "HudSaveIcon"],
			"Gutters' children: the two strips, then HudFrame, HudPips, HudEmbers, HudSaveIcon (got %s)" % [kinds])
	var parts: Array = kids.slice(2)
	check(parts.all(func(c: Control) -> bool: return c.get_global_rect() == Rect2(0, 0, VIEW.x, VIEW.y) and c.mouse_filter == Control.MOUSE_FILTER_IGNORE and c.scene_file_path == ""),
			"...each part a full-rect Control at (0, 0) that ignores the mouse, built in code (no .tscn)")
	_p().health.reset(3)  # one empty pip, so the outline is in the picture; reset() is no hit: no crack
	Game.save_succeeded.emit(1)  # the lantern, as a save shows it
	_embers().show_held(0)
	await _check_geometry("in the start zone (dusk)")
	# A change of zone at a cut: every role colour is the new zone's, amber is unchanged.
	_world.enter_room(ZONE_B, &"up")
	await frames(3)
	_zone = &"umber"
	check(_world.current_room().id == ZONE_B and Game.palette.zone() == &"umber", "(premise) enter_room(t_zone_b): the zone is umber (got %s)" % Game.palette.zone())
	Game.save_succeeded.emit(1)
	await _check_geometry("after the change of zone (umber)")
	_fit()
	await _free_world()


func _check_geometry(where: String) -> void:
	_bad_rects = 0
	_overlaps = 0
	# AC3: the frame.
	var frame := _pixels(_frame().shapes())
	var rules := {}
	for x in RULE_XS:
		for y in VIEW.y:
			rules[Vector2i(x, y)] = true
	var rule_px := {}
	var icon_px := {}
	for at: Vector2i in frame:
		if at.x in RULE_XS:
			rule_px[at] = frame[at]
		else:
			icon_px[at] = frame[at]
	check(_is(rule_px, rules, _role("rule")), "%s: four 1 px rules at x 0, 59, 420, 479 over y 0-269, in the RULE role #%s (%d px)" % [where, _role("rule"), rule_px.size()])
	var want_icons := _grid(HEART, HEART_AT)
	want_icons.merge(_grid(LINK, LINK_AT))
	check(_is(icon_px, want_icons, _role("label")), "...the heart at x 26-32, y 10-16 and the chain link at x 447-453, y 10-16, UX-DR22's grids in the LABEL role #%s, and nothing else in the frame" % _role("label"))
	var right := icon_px.keys().filter(func(at: Vector2i) -> bool: return at.x >= 420)
	check(right.size() == _grid(LINK, LINK_AT).size(), "...nothing but the chain link in the right gutter (%d px)" % right.size())
	# AC4: the pips. Pip n is full while n < HP; the bottom pip empties first.
	var row := _row()
	check(row == ["full", "full", "full", "empty"], "...at 3 HP: three 7 x 7 pips filled in the HP role #%s at x 26, y 24 / 34 / 44, and the bottom one (y 54-60) a 1 px outline in the EMPTY role #%s (got %s)" % [_role("hp"), _role("empty"), row])
	# AC6: the ember rows.
	var embers := _pixels(_embers().shapes())
	check(_is(_band(embers, HELD_ICON_AT.y, 5), _grid(EMBER, HELD_ICON_AT), AMBER) and _is(_band(embers, CARRIED_ICON_AT.y, 5), _grid(EMBER, CARRIED_ICON_AT), _role("hp")) and embers.size() == 42,
			"...the held ember (rows 3-5-5-5-3) at x 14-18, y 96-100 in amber, the carried one at y 108-112 in the HP role, and nothing else")
	var labels := _labels()
	check(labels.size() == 2 and labels[0].global_position == Vector2(HELD_CAP_AT.x, HELD_CAP_AT.y - CAP_TOP) and labels[1].global_position == Vector2(CARRIED_CAP_AT.x, CARRIED_CAP_AT.y - CAP_TOP),
			"...the two counts with their cap tops at (22, 95) and (22, 107): Labels at y 92 and 104 (got %s)" % [labels.map(func(l: Label) -> Vector2: return l.global_position)])
	if labels.size() != 2:
		return
	check(labels.all(func(l: Label) -> bool: return l.theme_type_variation == ThemeBuilder.HUD_VALUE and l.label_settings == null),
			"...both HudValue Labels (the theme's 8 px rows)")
	var colours := labels.map(func(l: Label) -> String: return l.get_theme_color(&"font_color").to_html(false))
	check(colours == [AMBER, _role("hp")], "...the held count in amber and the carried count in the HP role (got %s)" % [colours])
	check(_held_text() == "+0" and _carried_text() == "0", "...at zero the rows stay: +0 and 0 (D8; got '%s', '%s')" % [_held_text(), _carried_text()])
	# AC8: the lantern.
	check(_lantern_shown(), "...the lantern, UX-DR22's grid at x 26-32, y 252-258 in the HP role, after a save")
	# AC9: whole-pixel rectangles, nothing drawn twice, nothing outside the gutters.
	check(_bad_rects == 0 and _overlaps == 0, "...every shape a whole-pixel rectangle and no pixel drawn twice by a part (%d bad, %d twice)" % [_bad_rects, _overlaps])
	var outside := 0
	var on_rule := 0
	for part: Control in [_frame(), _pips(), _embers(), _icon()]:
		for s: Dictionary in part.shapes():
			var r: Rect2 = s.rect
			var x0 := int(r.position.x)
			var x1 := int(r.end.x) - 1
			if not _inside(x0, x1, GUTTERS):
				outside += 1
			elif not _inside(x0, x1, USABLE) and not (part is HudFrame and x0 == x1 and x0 in RULE_XS):
				on_rule += 1
	for l in labels:
		var x0 := int(l.global_position.x)
		var x1 := x0 + int(l.get_minimum_size().x) - 1
		if not _inside(x0, x1, USABLE):
			outside += 1
	check(outside == 0 and on_rule == 0, "...every shape and Label inside x 0-59 or x 420-479, and everything but the rules inside x 1-58 or x 421-478 (%d outside, %d on a rule)" % [outside, on_rule])
	var re := RegEx.create_from_string("^\\+?\\d+$")
	var all_labels := _world.get_node("UI").find_children("*", "Label", true, false)
	check(all_labels.size() == 2 and all_labels.all(func(l: Label) -> bool: return re.search(l.text) != null),
			"...and the only Labels under World's UI layer are the two counts, numbers only: no controls bar, no debug label, no word (got %s)" % [all_labels.map(func(l: Label) -> String: return l.text)])
	var used := {}
	for part: Control in [_frame(), _pips(), _embers(), _icon()]:
		for s: Dictionary in part.shapes():
			used[(s.color as Color).to_html(false)] = true
	var allowed := [AMBER, _role("hp"), _role("label"), _role("empty"), _role("rule")]
	check(used.keys().all(func(c: String) -> bool: return c in allowed), "...and every colour drawn is amber or one of this zone's roles (got %s)" % [used.keys()])
	await frames(1)


## AC6: the counts fit. Measured with Label.get_minimum_size(); "to x 42" is the first column past
## the text, as DESIGN's measured widths give it.
func _fit() -> void:
	var held := _labels()[0]
	var carried := _labels()[1]
	var end := func(l: Label) -> int: return int(l.global_position.x + l.get_minimum_size().x)
	_embers().show_held(999)
	var e999: int = end.call(held)
	_embers().show_held(1240)
	var e1240: int = end.call(held)
	check(e999 <= 42 and e1240 <= 46, "+999 ends by x 42 and +1240 by x 46, DESIGN's measured widths (got x %d and x %d)" % [e999, e1240])
	_embers().show_held(111111)
	var ones: int = end.call(held)
	_embers().show_held(999999)
	check(ones == end.call(held), "(premise) digits are one width, so the widest count of d digits is any count of d digits")
	var held_digits := 0
	var carried_digits := 0
	for d in range(1, 12):
		var n := int("9".repeat(d))
		_embers().show_held(n)
		if end.call(held) - 1 <= 58:
			held_digits = d
		_embers().show_carried(n)
		if end.call(carried) - 1 <= 58:
			carried_digits = d
	check(held_digits == 6 and carried_digits == 7, "the largest counts that still end by x 58, the usable gutter's last column: 6 digits after the + (+999999) and 7 carried digits (9999999) (got %d and %d)" % [held_digits, carried_digits])
	_embers().show_held(_p().chain.held)
	_embers().show_carried(Game.dive.carried)


# --- AC2: what Gutters is connected to --------------------------------------------------------------

func _ui_targets(sig: Signal) -> Array:
	var out := []
	for c: Dictionary in sig.get_connections():
		var target: Object = (c.callable as Callable).get_object()
		if target is Node and _gutters().is_ancestor_of(target as Node) or target == _gutters():
			out.append(c.callable)
	return out


func test_binding() -> void:
	await _boot(ZONE_A)
	var p := _p()
	var sigs := {
		"Game.dive.carried_changed": Game.dive.carried_changed, "Game.save_succeeded": Game.save_succeeded,
		"Game.palette.changed": Game.palette.changed, "World.player_spawned": _world.player_spawned,
		"chain.held_changed": p.chain.held_changed, "health.changed": p.health.changed,
		"health.damaged": p.health.damaged, "player.died": p.died,
	}
	var missing := []
	var lambdas := []
	for name: String in sigs:
		var targets := _ui_targets(sigs[name])
		if targets.size() != 1:
			missing.append("%s x%d" % [name, targets.size()])
		for c: Callable in targets:
			if not c.is_standard():
				lambdas.append(name)
	check(missing.is_empty(), "the HUD is connected exactly once to each of %s (wrong: %s)" % [sigs.keys(), missing])
	check(lambdas.is_empty(), "...every connection a method, never a lambda (lambdas: %s)" % [lambdas])
	check(_ui_targets(Game.save_failed).is_empty(), "...and not to Game.save_failed: the crossed lantern is Story 1.39's")
	await _free_world()


# --- AR39: the HUD after a death --------------------------------------------------------------------

func test_after_death() -> void:
	await _boot(ZONE_A)
	var old := _p()
	var old_health: Health = old.health
	var old_chain: ChainState = old.chain
	await frames(1)
	old.hurt(&"crawler_walker")
	await frames(CRACK_TICKS + 2)
	check(_row() == ["full", "full", "full", "empty"], "(premise) a hit on the first life: 3 pips full (got %s)" % [_row()])
	old.die()
	check(await _await_respawn(1), "(premise) the death respawns a new Player")
	var p := _p()
	check(p != old and _row() == ["full", "full", "full", "full"] and _alpha() == 1.0, "after the respawn: %d full pips at alpha 1.0, no crack (got %s, alpha %s)" % [Spec.MAX_HP, _row(), _alpha()])
	await frames(1)
	p.hurt(&"crawler_walker")
	check(_row() == ["full", "full", "full", "crack+1"], "a hit on the new player moves the pips (got %s)" % [_row()])
	p.chain.add_hit()
	check(_held_text() == "+1", "...and a hit counted on the new chain moves the held row (got '%s')" % _held_text())
	await frames(CRACK_TICKS + 2)
	check(_row() == ["full", "full", "full", "empty"] and _held_text() == "+0", "(premise) the crack is over and the floor banked the chain (got %s, '%s')" % [_row(), _held_text()])
	# The old life's objects, driven directly: the HUD must not hear them. (Never break_chain() on
	# the old chain: World's own `banked` connection would move the carried row, and rightly.)
	var before := [_pips().shapes(), _held_text(), _carried_text(), _alpha()]
	old_health.invuln = 0.0
	old_health.hit(&"lurker", 0.6)
	old_health.heal(1)
	old_health.reset(1)
	old_chain.add_hit()
	old_chain.add_hit()
	var with_links := _held_text()  # read before lose(): a leak would show +3 here and +0 after it
	old_chain.lose()
	await frames(2)
	var after := [_pips().shapes(), _held_text(), _carried_text(), _alpha()]
	check(after == before and with_links == before[1], "the old life's Health and ChainState, driven directly (a hit, a heal, a reset, two links, a loss), change nothing in the HUD (held row '%s' with the old chain at 2 links)" % with_links)
	check(old_health.changed.get_connections().is_empty() and old_health.damaged.get_connections().is_empty() and old_chain.held_changed.get_connections().is_empty(),
			"...and they hold no connection of the HUD's any more")
	await _free_world()


# --- AC4, AC5: the pips ---------------------------------------------------------------------------

## Deals `cause` on a tick boundary and reads the pip row and its alpha for `ticks` ticks: the
## picture of tick k is read after the (k + 1)-th await (see the header).
func _hit_and_watch(cause: StringName, ticks: int) -> Dictionary:
	var p := _p()
	await get_tree().physics_frame
	p.hurt(cause)
	var rows := []
	var alphas: Array[float] = []
	var wants: Array[float] = []
	var sprites: Array[float] = []
	var at_signal := _row()
	for k in ticks:
		await get_tree().physics_frame
		rows.append(_row())
		alphas.append(_alpha())
		wants.append(Fx.blink_alpha(p.health.invuln) if is_instance_valid(p) else -1.0)
		sprites.append((p.get_node("Sprite") as Sprite2D).modulate.a if is_instance_valid(p) else -1.0)
	return {at_signal = at_signal, rows = rows, alphas = alphas, wants = wants, sprites = sprites}


## The lengths of the runs of equal values, e.g. [1, 1, 0, 0, 0, 1] -> [[1, 2], [0, 3], [1, 1]].
func _runs(values: Array) -> Array:
	var out := []
	for v: Variant in values:
		if not out.is_empty() and out[-1][0] == v:
			out[-1][1] += 1
		else:
			out.append([v, 1])
	return out


func test_pips() -> void:
	await _boot(ZONE_A)
	var p := _p()
	var invuln_ticks := roundi(Spec.INVULN_S * TICKS)
	check(_row() == ["full", "full", "full", "full"] and _alpha() == 1.0 and p.health.hp == Spec.MAX_HP, "(premise) a new life: %d full pips, alpha 1.0" % Spec.MAX_HP)
	var got := await _hit_and_watch(&"crawler_walker", invuln_ticks + 6)
	check(p.health.hp == 3, "(premise) a crawler's hit cost 1 HP")
	check(got.at_signal == ["full", "full", "full", "crack+1"], "a 1 HP hit: the bottom full pip is the cracked square at once, on the hit's own tick (got %s)" % [got.at_signal])
	var want_rows := []
	for k in CRACK_TICKS + 3:
		want_rows.append(["full", "full", "full", ("crack%+d" % SHAKE[k] if SHAKE[k] != 0 else "crack0") if k < CRACK_TICKS else "empty"])
	check(got.rows.slice(0, CRACK_TICKS + 3) == want_rows, "...cracked and shaken +1, +1, +1, -1, -1, -1, +1, +1, +1, 0, 0, 0 over ticks 0-11, then an outline from tick 12 (got %s)" % [got.rows.slice(0, CRACK_TICKS + 3).map(func(r: Array) -> String: return r[3])])
	check(got.rows.slice(CRACK_TICKS).all(func(r: Array) -> bool: return r == ["full", "full", "full", "empty"]), "...and it stays an outline")
	# CRACK_TICKS is tuned after play: a crack longer than the shake's table must hold still past
	# it, never index outside it (the part's own rule, asked directly: the const can't be changed here).
	check(_pips()._shake_at(0) == SHAKE[0] and _pips()._shake_at(CRACK_TICKS) == 0 and _pips()._shake_at(CRACK_TICKS * 4) == 0,
			"...and a crack tuned longer than the shake's table holds still past it: offset 0 at ticks %d and %d" % [CRACK_TICKS, CRACK_TICKS * 4])
	# The blink: the same value as Fx.blink_alpha(health.invuln) and as the player's sprite, on
	# every tick; 2.5 Hz over the 0.6 s, lit 12 ticks, dark 9, lit 15; 1.0 after.
	check(got.alphas == got.wants and got.alphas == got.sprites, "the row's alpha equals Fx.blink_alpha(health.invuln) and the player's sprite's alpha on each of %d ticks" % got.alphas.size())
	var runs := _runs(got.alphas.slice(0, invuln_ticks))
	var period := roundi(TICKS / Spec.BLINK_HZ)
	var shape_ok: bool = runs.size() == 3 and runs[0][0] == 1.0 and runs[1][0] == 0.0 and runs[2][0] == 1.0
	# Counted from the end of the invulnerability: the last whole period is one dark run and one
	# lit run, and what is left before it (0.6 s - 0.4 s) is lit. A hit dealt before the Player's
	# tick, as here and as World's spike poll does, has lost one tick of it by the first picture.
	check(shape_ok and absi(runs[0][1] - (invuln_ticks - period)) <= 1 and absi(runs[1][1] + runs[2][1] - period) <= 1 and absi(runs[1][1] - BLINK_DARK_TICKS) <= 1,
			"...lit, dark, lit over the %d ticks of Spec.INVULN_S: one %d-tick period of Spec.BLINK_HZ with its dark run of %d, after %d lit ticks, each within a tick (runs %s)" % [invuln_ticks, period, BLINK_DARK_TICKS, invuln_ticks - period, runs])
	check(shape_ok and absi(runs[0][1] - CRACK_TICKS) <= 1, "...and the first lit run (%d ticks here; one more for a hit from the Player's own contact poll) is the crack's %d, within a tick: the row goes dark as the crack ends (D6)" % [runs[0][1] if shape_ok else -1, CRACK_TICKS])
	check(got.alphas.slice(invuln_ticks + 1).all(func(a: float) -> bool: return a == 1.0) and p.health.invuln == 0.0, "...and 1.0 once the invulnerability is over")
	# A lurker's hit cracks two together.
	got = await _hit_and_watch(&"lurker", CRACK_TICKS + 2)
	check(p.health.hp == 1, "(premise) a lurker's hit cost 2 HP")
	check(got.at_signal == ["full", "crack+1", "crack+1", "empty"] and got.rows[4] == ["full", "crack-1", "crack-1", "empty"] and got.rows[CRACK_TICKS] == ["full", "empty", "empty", "empty"],
			"a 2 HP hit cracks two pips together, then both are outlines (tick 0 %s, tick 4 %s, tick 12 %s)" % [got.at_signal, got.rows[4], got.rows[CRACK_TICKS]])
	# A heal and a reset show the new HP in the same frame, with no crack.
	p.health.heal(1)
	check(_row() == ["full", "full", "empty", "empty"], "health.heal(1) fills a pip in the same frame (got %s)" % [_row()])
	p.health.heal(2)
	p.health.reset(2)
	check(_row() == ["full", "full", "empty", "empty"], "health.reset(2) shows 2 with no crack (got %s)" % [_row()])
	# A pip that is full by the current HP never shows a crack: a heal in the middle of one.
	await frames(invuln_ticks)
	p.health.reset(Spec.MAX_HP)
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	await frames(3)
	check(_row()[3].begins_with("crack"), "(premise) a crack in flight (got %s)" % [_row()])
	p.health.heal(1)
	check(_row() == ["full", "full", "full", "full"], "a pip healed while it cracks is full at once: a full pip never shows a crack (got %s)" % [_row()])
	await frames(invuln_ticks)
	# bind_player() clears a crack in flight: a new life never starts with the last one's crack.
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	await frames(3)
	check(_row()[3].begins_with("crack"), "(premise) a crack in flight again (got %s)" % [_row()])
	_gutters().bind_player(p)
	check(_row() == ["full", "full", "full", "empty"], "bind_player() clears a crack in flight: the pip is an outline at once (got %s)" % [_row()])
	var bound := [_ui_targets(p.chain.held_changed).size(), _ui_targets(p.health.changed).size(), _ui_targets(p.health.damaged).size(), _ui_targets(p.died).size()]
	check(bound == [1, 1, 1, 1], "...and binding the same player again leaves one connection per signal (got %s)" % [bound])
	await frames(invuln_ticks)
	p.health.reset(Spec.MAX_HP)
	# A death while the row is dark: alpha 1.0 at once, and it stays.
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	var dark: bool = await _until(func() -> bool: return _alpha() == 0.0, invuln_ticks)
	check(dark and p.health.invulnerable(), "(premise) the row is dark in the middle of a blink")
	p.die()
	var after_death: Array[float] = [_alpha()]
	for i in 20:
		await get_tree().physics_frame
		after_death.append(_alpha())
	check(after_death.all(func(a: float) -> bool: return a == 1.0) and p.health.invuln > 0.0, "after player.died the row never blinks and never sits half-transparent: alpha 1.0 at once and on the next 20 ticks, with health.invuln stuck at %.2f" % p.health.invuln)
	check(await _await_respawn(1), "(premise) the respawn")
	check(_row() == ["full", "full", "full", "full"] and _alpha() == 1.0, "...and the next life starts at %d full pips, alpha 1.0" % Spec.MAX_HP)
	await _free_world()


func test_pips_reduced() -> void:
	await _boot(ZONE_A)
	var p := _p()
	var invuln_ticks := roundi(Spec.INVULN_S * TICKS)
	Game.settings.set_value(&"reduced_motion", true)
	var got := await _hit_and_watch(&"crawler_walker", invuln_ticks + 3)
	var cracks: Array = got.rows.slice(0, CRACK_TICKS).map(func(r: Array) -> String: return r[3])
	check(got.at_signal[3] == "crack0" and cracks.all(func(s: String) -> bool: return s == "crack0") and got.rows[CRACK_TICKS][3] == "empty",
			"reduced motion: the cracked square sits still for the same 12 ticks, then an outline (got %s, then %s)" % [cracks, got.rows[CRACK_TICKS][3]])
	check(_runs(got.alphas.slice(0, invuln_ticks)).size() == 3, "...and the blink is unchanged by reduced motion")
	Game.settings.set_value(&"reduced_motion", false)
	Game.settings.set_value(&"reduce_flashing", true)
	got = await _hit_and_watch(&"crawler_walker", invuln_ticks + 3)
	check(p.health.hp == 2, "(premise) a second hit landed")
	check(got.alphas.slice(0, invuln_ticks - 1).all(func(a: float) -> bool: return a == STEADY_ALPHA) and got.alphas[-1] == 1.0 and got.alphas == got.wants,
			"reduce flashing: the row holds a steady %s through the invulnerability and is 1.0 after (runs %s)" % [STEADY_ALPHA, _runs(got.alphas)])
	check(got.rows[1][2] == "crack+1", "...and the crack still shakes: reduce flashing is not reduced motion")
	await _free_world()


## A lethal hit cracks the pips it emptied for the 12 ticks at alpha 1.0, with no blink; then four
## outlines, steady, until the respawn. Under reduce flashing too, where a blink read from the dead
## life's stuck health.invuln would sit at 0.5.
func test_lethal() -> void:
	for reduced: bool in [false, true]:
		await _boot(ZONE_A)
		Game.settings.set_value(&"reduce_flashing", reduced)
		var p := _p()
		p.health.reset(2)
		check(_row() == ["full", "full", "empty", "empty"], "(premise) 2 HP")
		var got := await _hit_and_watch(&"lurker", CRACK_TICKS + 14)
		var how := "reduce flashing" if reduced else "defaults"
		check(p.is_dead and p.health.hp == 0 and p.health.invuln > 0.0, "(premise, %s) the lurker's hit killed, and the dead life's invulnerability stays at %.2f" % [how, p.health.invuln])
		check(got.at_signal == ["crack+1", "crack+1", "empty", "empty"] and got.rows.slice(0, CRACK_TICKS).all(func(r: Array) -> bool: return r[0].begins_with("crack") and r[1] == r[0] and r[2] == "empty"),
				"a lethal hit (%s) cracks the two pips it emptied for the 12 ticks (tick 0 %s)" % [how, got.at_signal])
		check(got.rows.slice(CRACK_TICKS).all(func(r: Array) -> bool: return r == ["empty", "empty", "empty", "empty"]), "...then four outlines, steady, until the respawn")
		check(got.alphas.all(func(a: float) -> bool: return a == 1.0), "...at alpha 1.0 throughout: a dead life's pips never blink (alphas seen %s)" % [_runs(got.alphas)])
		check(await _await_respawn(1), "(premise) the respawn")
		check(_row() == ["full", "full", "full", "full"] and _alpha() == 1.0, "...and the respawn fills them")
		await _free_world()


# --- A pause and a hitstop (code review of Story 1.25) ------------------------------------------------

## The crack and the flicker count physics ticks, and the UI layer always processes, so they run
## 60 a real second through a pause and a hitstop. The blink follows game time, which a pause
## stops: a pause that landed in the blink's dark run would hide the pips for as long as it
## lasted, so while the tree is paused the row is drawn whole (sonlm, 2026-12-07).
func test_pause() -> void:
	await _boot(ZONE_A)
	var p := _p()
	var invuln_ticks := roundi(Spec.INVULN_S * TICKS)
	var want := []
	for k in CRACK_TICKS + 2:
		want.append(("crack%+d" % SHAKE[k] if SHAKE[k] != 0 else "crack0") if k < CRACK_TICKS else "empty")
	# A pause on the hit's own tick: the crack plays on, tick by tick.
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	get_tree().paused = true
	var left := p.health.invuln
	var rows := []
	var alphas: Array[float] = []
	for k in CRACK_TICKS + 2:
		await get_tree().physics_frame
		rows.append(_row()[3])
		alphas.append(_alpha())
	check(get_tree().paused and left > 0.0 and p.health.invuln == left, "(premise) the tree is paused and the invulnerability stands still at %.2f s" % left)
	check(rows == want, "a pause on the hit's tick: the crack still plays its %d ticks, then an outline (got %s)" % [CRACK_TICKS, rows])
	check(alphas.all(func(a: float) -> bool: return a == 1.0), "...and the row is whole for all of the pause (alphas %s)" % [_runs(alphas)])
	get_tree().paused = false
	alphas.clear()
	var wants: Array[float] = []
	for k in invuln_ticks + 3:
		await get_tree().physics_frame
		alphas.append(_alpha())
		wants.append(Fx.blink_alpha(p.health.invuln))
	check(alphas == wants and _runs(alphas.slice(0, invuln_ticks)).size() == 3 and alphas[-1] == 1.0,
			"resumed, the blink runs the whole of its %s s: lit, dark, lit, equal to Fx.blink_alpha(health.invuln) on every tick (runs %s)" % [Spec.INVULN_S, _runs(alphas)])
	# A pause in the blink's dark run: the pips come back at once and stay; dark again on resume.
	p.health.reset(Spec.MAX_HP)
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	var dark: bool = await _until(func() -> bool: return _alpha() == 0.0, invuln_ticks)
	get_tree().paused = true
	left = p.health.invuln
	alphas.clear()
	for k in 30:
		await get_tree().physics_frame
		alphas.append(_alpha())
	check(dark and left > 0.0 and p.health.invuln == left, "(premise) paused in the blink's dark run, with %.2f s of invulnerability left and standing still" % left)
	check(alphas.all(func(a: float) -> bool: return a == 1.0), "a pause in the blink's dark run: the pips are whole from the next tick and for the 30 ticks of the pause, never hidden (alphas %s)" % [_runs(alphas)])
	get_tree().paused = false
	await frames(2)
	check(_alpha() == 0.0 and Fx.blink_alpha(p.health.invuln) == 0.0, "...and on resume the blink picks up where it stopped: dark again (alpha %s, %.2f s left)" % [_alpha(), p.health.invuln])
	await frames(invuln_ticks)
	# The flicker through a pause: a change every 20 ticks, as ever.
	p.set_physics_process(false)  # the floor tick would bank the chain
	p.chain.add_hit()
	var watch := FrameWatch.new()
	watch.read = _held_frame
	_world.get_node("UI").add_child(watch)
	get_tree().paused = true
	await frames(FLICKER_GAP * 4 + 5)
	var still_paused := get_tree().paused
	get_tree().paused = false
	var gaps := {}
	for i in range(1, watch.changes.size()):
		gaps[watch.changes[i] - watch.changes[i - 1]] = true
	check(still_paused and watch.changes.size() >= 3 and gaps.keys() == [FLICKER_GAP], "through a pause the held ember still changes every %d ticks (%d changes, gaps %s)" % [FLICKER_GAP, watch.changes.size(), gaps.keys()])
	watch.queue_free()
	p.chain.lose()
	p.set_physics_process(true)
	# A hitstop for the whole of a crack: the same 12 real ticks (the crack never reads game time).
	p.health.reset(Spec.MAX_HP)
	await get_tree().physics_frame
	Game.clock.request(&"smoke_hud", 0.05, 0.5)
	p.hurt(&"crawler_walker")
	rows.clear()
	var held := true
	for k in CRACK_TICKS + 2:
		await get_tree().physics_frame
		rows.append(_row()[3])
		held = held and Game.clock.is_active(&"smoke_hud")
	check(held, "(premise) a x0.05 hitstop holds for all of the crack")
	check(rows == want, "through a hitstop the crack is the same %d ticks, then an outline (got %s)" % [CRACK_TICKS, rows])
	Game.clock.clear()
	await _free_world()


# --- AC6: the ember rows ----------------------------------------------------------------------------

func test_embers() -> void:
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)  # the floor tick would bank the chain every tick
	check(_held_text() == "+0" and _carried_text() == "0" and Game.slot.deposited == 0, "(premise) nothing held, carried or deposited")
	var seen := []
	for i in 3:
		p.chain.add_hit()
		seen.append(_held_text())
	check(seen == ["+1", "+3", "+6"], "three counted hits move the held row in the frame of each: +1, +3, +6 (got %s)" % [seen])
	# A real landing: the Player's floor tick banks, World carries the bank to the dive.
	p.set_physics_process(true)
	await frames(2)
	check(p.is_on_floor() and _held_text() == "+0" and _carried_text() == "6", "a landing shows +0 and the carried row up by the same 6 (got '%s', '%s')" % [_held_text(), _carried_text()])
	p.set_physics_process(false)
	for i in ChainState.MAX_CHAIN:
		p.chain.add_hit()
	check(p.chain.count == 20 and _held_text() == "+210", "(premise) 20 links hold 210 (got %d, '%s')" % [p.chain.count, _held_text()])
	p.chain.add_hit()
	check(p.chain.count == 20 and _held_text() == "+230", "at 20 links a further hit still moves the held row: +230 (got '%s')" % _held_text())
	p.chain.break_chain()
	check(_held_text() == "+0" and _carried_text() == "236", "...and a break shows +0 and the carried row up by 230 in the same frame (got '%s', '%s')" % [_held_text(), _carried_text()])
	for i in 8:
		p.chain.add_hit()
	check(_held_text() == "+36", "(premise) 8 links hold 36")
	p.chain.toss_flare()
	check(_held_text() == "+18" and _carried_text() == "254", "a Flare Toss moves both rows: half the pile stays held (+18), half is carried (254) (got '%s', '%s')" % [_held_text(), _carried_text()])
	p.chain.lose()
	# The dive's own changes, with no player involved.
	Game.dive.from_dict({"carried": 55, "respawn_room": "", "respawn_entry": ""})
	check(_carried_text() == "55", "Game.dive.from_dict() moves the carried row (got '%s')" % _carried_text())
	Game.dive.reset()
	check(_carried_text() == "0", "...and Game.dive.reset() empties it (got '%s')" % _carried_text())
	var colours := _labels().map(func(l: Label) -> String: return l.get_theme_color(&"font_color").to_html(false))
	check(colours == [AMBER, _role("hp")], "...and no value changed colour for any of it (got %s)" % [colours])
	await _free_world()


## A death shows +0 at once and the carried row as the tier leaves it (FR25, GDD Difficulty: Easy
## keeps held and carried embers, Normal drops the carried ones as a cache and loses the held ones,
## Hard loses both). The 500 ms count-down is Story 1.29's.
func test_tiers() -> void:
	var want := {&"easy": "36", &"normal": "0", &"hard": "0"}
	for tier: StringName in want:
		await _boot(ZONE_A)
		Game.slot.set_difficulty(tier)
		var p := _p()
		p.set_physics_process(false)
		Game.dive.add_carried(30)
		for i in 3:
			p.chain.add_hit()
		check(_held_text() == "+6" and _carried_text() == "30" and Game.slot.difficulty == tier, "(premise, %s) 6 held, 30 carried" % tier)
		p.die()
		check(_held_text() == "+0" and _carried_text() == want[tier], "a death on %s shows +0 at once and the carried row at %s (got '%s', '%s')" % [tier, want[tier], _held_text(), _carried_text()])
		if tier == &"normal":
			check(Game.slot.has_cache() and Game.slot.cache_amount == 30, "(premise) ...the 30 lie in the Ember Cache")
		await _free_world()


# --- A rest, on the signals alone ---------------------------------------------------------------------

func test_rest() -> void:
	await _boot(ANCHORS)
	var p := _p()
	Game.dive.add_carried(30)
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	await frames(roundi(Spec.INVULN_S * TICKS) + 4)
	check(_row() == ["full", "full", "full", "empty"] and _carried_text() == "30", "(premise) 3 HP and 30 carried before the rest (got %s, '%s')" % [_row(), _carried_text()])
	check(Game.save_now() == ERR_UNCONFIGURED, "(premise) slot saves are unarmed in this World")
	_world.rest(STATION)
	await frames(3)
	check(_rested == 1 and _spawned.size() == 1 and _p() == p, "(premise) one rest, and it kept its Player: no player_spawned")
	check(_row() == ["full", "full", "full", "full"] and _carried_text() == "0" and _held_text() == "+0", "a rest shows %d full pips and 0 carried through the signals alone (got %s, '%s')" % [Spec.MAX_HP, _row(), _carried_text()])
	check(Game.slot.deposited == 30 and _labels().size() == 2 and not _labels().any(func(l: Label) -> bool: return l.text.contains("30")),
			"...and the 30 deposited embers appear nowhere under Gutters (labels %s)" % [_labels().map(func(l: Label) -> String: return l.text)])
	check(_icon().shapes().is_empty() and not _icon().showing(), "...and no lantern: an unarmed save_now() emits nothing")
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	check(_row() == ["full", "full", "full", "crack+1"], "...and the HUD still follows the same Player after it (got %s)" % [_row()])
	await _free_world()


# --- D12: a room cut --------------------------------------------------------------------------------

func test_room_cut() -> void:
	await _boot(SWAP_A)
	var p := _p()
	p.set_physics_process(false)
	for i in 3:
		p.chain.add_hit()
	check(_held_text() == "+6" and _carried_text() == "0", "(premise) a live chain holding 6 in t_swap_a")
	# Through the floor hole at columns 1-2: World's exit poll reads the body centre past the floor.
	p.position = Vector2(32.0, _world.current_room().bounds().end.y + 2.0)
	p.reset_physics_interpolation()
	await frames(3)
	check(_world.current_room().id == SWAP_B and _spawned.size() == 1, "(premise) the cut carried the same Player into t_swap_b")
	check(_held_text() == "+0" and _carried_text() == "6", "after a room cut with a live chain the held row is +0 and the carried row holds the bank: the whole cue at a cut (D12; got '%s', '%s')" % [_held_text(), _carried_text()])
	await _free_world()


# --- AC7: the flicker -------------------------------------------------------------------------------

func test_flicker() -> void:
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)
	var watch := FrameWatch.new()
	watch.read = _held_frame
	_world.get_node("UI").add_child(watch)  # the last child: it ticks after Gutters
	await frames(FLICKER_GAP * 2 + 5)
	check(watch.frames.size() >= FLICKER_GAP * 2 and watch.frames.all(func(f: int) -> bool: return f == 0), "with nothing held the icon is the still ember (%d ticks)" % watch.frames.size())
	p.chain.add_hit()
	watch.frames.clear()
	await frames(FLICKER_GAP * 6 + 5)
	var gaps := {}
	for i in range(1, watch.changes.size()):
		gaps[watch.changes[i] - watch.changes[i - 1]] = true
	check(watch.changes.size() >= 6 and gaps.keys() == [FLICKER_GAP], "with embers held the icon changes every %d ticks exactly (%d changes, gaps %s)" % [FLICKER_GAP, watch.changes.size(), gaps.keys()])
	check(watch.frames.all(func(f: int) -> bool: return f == 0 or f == 1) and watch.frames.has(0) and watch.frames.has(1),
			"...between the ember and its one-pixel flicker frame, always amber (frames seen %s)" % [_runs(watch.frames).slice(0, 4)])
	# The two frames as drawn, each read from shapes() on a tick that shows it.
	var drawn := {}
	for f: int in [1, 0]:
		if await _until(func() -> bool: return _held_frame() == f, FLICKER_GAP * 3):
			drawn[f] = _band(_pixels(_embers().shapes()), HELD_ICON_AT.y, EMBER.size())
	var ember_px: Dictionary = drawn.get(0, {})
	var flicker_px: Dictionary = drawn.get(1, {})
	check(drawn.size() == 2 and ember_px.size() - flicker_px.size() == 1 and flicker_px.keys().all(func(at: Vector2i) -> bool: return ember_px.has(at)) and _embers().modulate == Color.WHITE,
			"...the flicker frame as drawn is the ember less one pixel (%d and %d px), and the part's colour and alpha never change" % [ember_px.size(), flicker_px.size()])
	# AC7's worst case: a change, a bank on the next tick, a hit on the tick after.
	var n := watch.changes.size()
	await _until(func() -> bool: return watch.changes.size() > n, FLICKER_GAP * 2)
	var change := watch.changes[-1]
	check(watch.changes.size() == n + 1 and Engine.get_physics_frames() - change <= 1, "(premise) a change just happened")
	p.chain.break_chain()
	await get_tree().physics_frame
	p.chain.add_hit()
	await frames(FLICKER_GAP * 2)
	check(watch.changes.size() > n + 1 and watch.changes[n + 1] - change == FLICKER_GAP, "a change, a bank on the next tick and a hit on the tick after: the next change is %d ticks on (got %d)" % [FLICKER_GAP, watch.changes[n + 1] - change if watch.changes.size() > n + 1 else -1])
	# Reduce flashing switched on mid-flicker: back to the still ember once the gap has passed.
	check(await _until(func() -> bool: return watch.frames[-1] == 1, FLICKER_GAP * 3), "(premise) the icon is on its flicker frame when reduce flashing is switched on")
	Game.settings.set_value(&"reduce_flashing", true)
	watch.frames.clear()
	await frames(FLICKER_GAP * 4)
	check(watch.frames.slice(FLICKER_GAP + 1).all(func(f: int) -> bool: return f == 0), "reduce flashing switched on mid-flicker: the still ember within %d ticks, and it stays, with embers held" % FLICKER_GAP)
	Game.settings.set_value(&"reduce_flashing", false)
	# A respawn: the flicker's clock is not the life's.
	var on_flicker: bool = await _until(func() -> bool: return watch.frames[-1] == 1, FLICKER_GAP * 3)
	p.die()
	check(await _await_respawn(1) and on_flicker, "(premise) a death and a respawn, the death with the icon on its flicker frame")
	_p().set_physics_process(false)
	_p().chain.add_hit()
	await frames(FLICKER_GAP * 3)
	check(watch.closest() >= FLICKER_GAP, "through all of it (hits, a bank, reduce flashing, a death, a respawn) no two changes were under %d ticks apart (closest %d, %d changes)" % [FLICKER_GAP, watch.closest(), watch.changes.size()])
	watch.queue_free()
	await _free_world()


# --- AC8: the autosave icon ---------------------------------------------------------------------------

func test_save_icon() -> void:
	await _boot(ANCHORS)
	var icon := _icon()
	check(not icon.showing() and icon.shapes().is_empty(), "the lantern is hidden at the start")
	check(Game.save_now() == ERR_UNCONFIGURED and not icon.showing(), "a Game.save_now() on an unarmed slot shows nothing")
	# The rule, driven to the millisecond. The hold starts at the first advance() after the show.
	icon.show_saved()
	icon.set_process(false)  # this test is the clock
	check(icon.showing() and _lantern_shown(), "a success shows the lantern at once")
	icon.advance(5000)
	icon.advance(5000 + HOLD_MS - 1)
	var at_999 := icon.showing() and _lantern_shown()
	icon.advance(5000 + HOLD_MS)
	check(at_999 and not icon.showing() and icon.shapes().is_empty(), "the hold: shown at 999 ms, hidden at %d ms" % HOLD_MS)
	icon.show_saved()
	icon.set_process(false)
	icon.advance(0)
	icon.advance(600)
	icon.show_saved()  # a second success while it shows
	icon.set_process(false)
	icon.advance(600)
	icon.advance(HOLD_MS)
	var at_1000 := icon.showing()
	icon.advance(600 + HOLD_MS - 1)
	var at_1599 := icon.showing()
	icon.advance(600 + HOLD_MS)
	check(at_1000 and at_1599 and not icon.showing(), "a second success at 600 ms starts the hold again: shown at 1000 and 1599 ms, hidden at 1600 ms")
	# The clock starts at the first processed frame, never at the signal: a first frame long after
	# the show still gets its whole second.
	Game.save_succeeded.emit(1)
	icon.set_process(false)
	var first_frame := Time.get_ticks_msec() + 60000  # read once: a tick of the clock between two reads would move the edge
	icon.advance(first_frame)
	icon.advance(first_frame + HOLD_MS - 1)
	var late := icon.showing()
	icon.advance(first_frame + HOLD_MS)
	check(late and not icon.showing(), "the hold runs from the first frame the icon is processed, not from the signal: a first frame a minute late still shows it for the whole %d ms" % HOLD_MS)
	icon.advance(123456)
	check(not icon.showing(), "...and advance() on a hidden icon shows nothing")
	Game.save_succeeded.emit(3)
	check(icon.showing(), "any slot's success shows it: the slot number is ignored")
	await _free_world()


## With saves armed, a rest writes the slot and the lantern shows for about a second of real time.
func test_real_save() -> void:
	_wipe_tmp()
	DirAccess.make_dir_recursive_absolute(TMP)
	Game.store.dir = TMP
	Game.load_slot(1)
	_saved = 0
	Game.save_succeeded.connect(_on_saved)
	await _boot(ANCHORS)
	Game.dive.add_carried(30)
	check(_icon().shapes().is_empty(), "(premise) armed saves, nothing saved yet: no lantern")
	_world.rest(STATION)
	await frames(2)
	var t0 := Time.get_ticks_msec()
	check(_rested == 1 and _saved == 1 and FileAccess.file_exists(TMP.path_join("slot_1.json")), "(premise) the rest wrote the slot: one save_succeeded")
	check(_lantern_shown() and _carried_text() == "0", "a rest with saves armed shows the lantern, with 0 carried")
	while Time.get_ticks_msec() - t0 < 800:
		await get_tree().process_frame
	check(_lantern_shown(), "...still shown 0.8 s later")
	while Time.get_ticks_msec() - t0 < 1300:
		await get_tree().process_frame
	check(_icon().shapes().is_empty(), "...and hidden 1.3 s after the rest")
	# A death is no save trigger, asked here because only an armed World can save at all.
	_p().die()
	check(await _await_respawn(1), "(premise) a death and a respawn with saves armed")
	check(_saved == 1 and _icon().shapes().is_empty(), "a death with saves armed saves nothing: no save_succeeded, no lantern (%d save in all)" % _saved)
	Game.save_succeeded.disconnect(_on_saved)
	await _free_world()
	_wipe_tmp()


# --- AC10: a part redraws only when its list changes -------------------------------------------------

func _count_draw(part_name: String) -> void:
	_draws[part_name] = _draws.get(part_name, 0) + 1


func test_redraws() -> void:
	await _boot(ZONE_A)
	var p := _p()
	var parts := {"frame": _frame(), "pips": _pips(), "embers": _embers(), "icon": _icon()}
	await frames(4)
	for part_name: String in parts:
		(parts[part_name] as Control).draw.connect(_count_draw.bind(part_name))
	_draws.clear()
	_pips().queue_redraw()
	await frames(2)
	check(_draws.get("pips", 0) == 1, "(premise) the draw signal counts a redraw headless (got %s)" % [_draws])
	_draws.clear()
	await frames(TICKS)
	check(_draws.is_empty(), "with nothing changing for a second, no part redraws (got %s)" % [_draws])
	await get_tree().physics_frame
	p.hurt(&"crawler_walker")
	await frames(roundi(Spec.INVULN_S * TICKS) + 4)
	var crack_draws: int = _draws.get("pips", 0)
	check(crack_draws >= 3 and crack_draws <= 5 and _draws.keys() == ["pips"], "a hit redraws only the pips, once per change of the crack's picture and never every tick (%d redraws over the crack and the blink; got %s)" % [crack_draws, _draws])
	_draws.clear()
	p.set_physics_process(false)
	p.chain.add_hit()
	await frames(TICKS)
	var flicker_draws: int = _draws.get("embers", 0)
	check(flicker_draws >= 2 and flicker_draws <= 4 and _draws.keys() == ["embers"], "a held pile redraws only the embers, once per flicker frame (%d redraws in a second; got %s)" % [flicker_draws, _draws])
	_draws.clear()
	Game.palette.set_zone(&"violet")
	await frames(2)
	check(_draws.get("frame", 0) == 1 and _draws.get("pips", 0) >= 1 and _draws.get("embers", 0) >= 1, "a palette change redraws the frame once, and the pips and the embers (got %s)" % [_draws])
	await _free_world()


# --- AC2: nothing in ui/ keeps a Player -----------------------------------------------------------------

func test_sources() -> void:
	var hits: Array[String] = []
	var files := 0
	# A member starts its line; a local is indented. Anchored with no leading white space at all:
	# under (?m) a `^\s*` starts its match on the blank line above an indented local (probed on
	# 4.7.2), which then reads as a member.
	var re := RegEx.create_from_string("(?m)^(static[ \\t]+)?var[ \\t]+\\w+[ \\t]*(:[ \\t]*(Array\\[)?Player\\b|:?=.*\\bas[ \\t]+Player\\b)")
	for dir: String in ["res://scripts/ui", "res://scripts/ui/hud"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			files += 1
			var src := FileAccess.get_file_as_string(dir.path_join(f))
			for m in re.search_all(src):
				hits.append("%s: %s" % [f, m.get_string().strip_edges()])
	check(files >= 8 and hits.is_empty(), "no script under ui/ keeps a Player in a member variable (%d files; got %s)" % [files, hits])
	var fires := ["var _player: Player", "static var last := body as Player", "var _lives: Array[Player] = []"]
	var quiet := ["func f() -> void:\n\tvar a := 1\n\n\tvar p: Player = null", "\tvar q := body as Player", "func bind_player(player: Player) -> void:", "var world := owner as World"]
	check(fires.all(func(s: String) -> bool: return re.search(s) != null) and quiet.all(func(s: String) -> bool: return re.search(s) == null),
			"...and the scan tells a member (typed, cast, an array of them) from a local, after a blank line too, from a parameter and from a World member (%d firing samples, %d near-misses)" % [fires.size(), quiet.size()])
