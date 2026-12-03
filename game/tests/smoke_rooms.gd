extends Node
## Every room file, checked (Story 1.10, AR50, NFR10): adding a room adds its checks, with no edit
## here (Architecture → Design Guarantees as Tests).
## - Every res://rooms/**/*.txt is validated; each error is a FAIL and the file is never built.
## - Across files: unique room and obj ids, exit targets that exist and have the arrival entry.
## - Per swept room (outside rooms/dev/): spine falls, cling stretches, hazard pits, a safe arrival
##   from below, and the lurker guarantees (Pillar 2: every hunt is telegraphed and escapable).
## smoke_bot plays every spine room top to bottom; room_sweep.gd holds the pure sweeps.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_rooms.gd

const RoomHarness := preload("res://tests/room_harness.gd")
const RoomSweep := preload("res://tests/room_sweep.gd")
const Spec := preload("res://tests/spec.gd")
## A sentinel: a wrong root or a broken walk must not pass as "no rooms, nothing to check".
const M1_SHAFT := "res://rooms/l1/m1_shaft.txt"
## D9: the chain the escape scenarios hold (109.6 px, sensed from 175 px), as M1's tests did.
const ESCAPE_CHAIN := 10
## D9: how far beside the player a forced hunt starts: about half a second at hunt speed.
const ESCAPE_GAP := 48.0
## M1's point-blank Snuff (playtest: "saw it, couldn't escape"): a hunt 18 px away, where a braking
## lurker (≈ 10 px coast) does overlap the player, so "no damage" fails if it stays harmful (monitorable).
const POINT_BLANK_GAP := 18.0
## D9: the telegraph check's light: chain 10, 100 px from the lurker (in reach, on screen).
const TELEGRAPH_GAP := 100.0
## M1's fixed bound ("Snuff -> loses track within 1 s"), kept beside D9's tuning-relative one so a
## longer lurker_lose_track_time can't raise its own bound (review 2026-11-19, sonlm).
const M1_LOSE_TRACK := 1.0
## UX DESIGN.md Layout & Spacing: the 360 px play area, written out, never read from CameraRig
## (as smoke_world does), so the stub can't drift with the code it stands in for.
const PLAY_WIDTH := 360.0
## The escapes, each on a fresh room: [kind, gap] (D9 plus M1's point-blank Snuff).
const ESCAPES := [["Snuff", ESCAPE_GAP], ["Snuff point-blank", POINT_BLANK_GAP], ["landing", ESCAPE_GAP], ["cling", ESCAPE_GAP]]

var _fail := 0
var _parts: Dictionary
var _room: Room
var _player: Player


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func seconds(s: float) -> void:
	await frames(int(ceil(s * Engine.physics_ticks_per_second)))


func run() -> void:
	var swept := _check_files()
	_check_tuning()
	var with_entry := swept.filter(func(r: Dictionary) -> bool: return _entry(r) != &"")
	if with_entry.is_empty():
		check(false, "no swept room has an entry (P or an exit) to load the harness at")
	else:
		await _test_world_stub(with_entry[0])
	for rec: Dictionary in swept:
		await _test_lurkers(rec)
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


# --- Files, validation and the sweeps (D3–D8, D11) -------------------------------------------

## Validates every file, runs the cross-file and per-room sweeps, and returns the records of the
## rooms to play (valid, outside rooms/dev/), sorted by path.
func _check_files() -> Array[Dictionary]:
	var files := RoomSweep.room_files()
	check(not files.is_empty(), "found %d room files under %s" % [files.size(), RoomSweep.ROOT])
	check(M1_SHAFT in files, "sentinel: %s is among them" % M1_SHAFT)
	var all: Array[Dictionary] = []  # every readable file, for ids and links
	var swept: Array[Dictionary] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var err := FileAccess.get_open_error()
		if err != OK:
			check(false, "%s is unreadable (%s)" % [path, error_string(err)])
			continue
		var parsed := RoomLoader.parse(text)
		var errors := RoomLoader.validate(path, parsed)
		for e in errors:
			check(false, e)
		var rec := RoomSweep.record(path, parsed)
		all.append(rec)
		if not errors.is_empty():
			continue
		if RoomSweep.is_dev(path):
			check(true, "%s validates clean (a dev room: validated only, never swept or botted)" % path)
		else:
			check(true, "%s validates clean" % path)
			swept.append(rec)
		_check_record(path, rec)
	_fail_each(RoomSweep.duplicate_id_errors(all), "room ids and obj ids are unique across all %d files" % all.size())
	var every := {}
	for rec in all:
		every[rec.id] = rec
	_fail_each(RoomSweep.link_errors(every), "every exit targets a room that has the arrival entry")
	var max_rows := floori(Spec.LEDGE_FALL_MAX / Room.TILE)
	var hazards := RoomLegend.HAZARDS
	var by_id := {}
	for rec in swept:
		by_id[rec.id] = rec
		var id: String = rec.id
		if rec.spine:
			var rows := RoomSweep.safe_rows(rec.grid, rec.clings, hazards)
			var worst := 0
			for i in range(1, rows.size()):
				worst = maxi(worst, rows[i] - rows[i - 1])
			if not rows.is_empty():
				worst = maxi(worst, rows[0] if rec.exits.any(func(e: Dictionary) -> bool: return e.side == "up") else 0)
				worst = maxi(worst, rec.grid.size() - rows[-1] if rec.exits.any(func(e: Dictionary) -> bool: return e.side == "down") else 0)
			_fail_each(RoomSweep.spine_gap_errors(id, rec.grid, rec.clings, hazards, max_rows, rec.exits),
					"%s: no fall from its top entry, between ledge rows (or cling stretches), or to its down exit is over %d rows, Spec.LEDGE_FALL_MAX (worst %d)" % [id, max_rows, worst])
		_fail_each(RoomSweep.stretch_width_errors(id, rec.grid, rec.clings),
				"%s: its %d cling stretches are %d-%d tiles wide (Spec.NARROW_MIN/MAX, GDD Narrow stretch)" % [id, rec.clings.size(), Spec.NARROW_MIN, Spec.NARROW_MAX])
		_fail_each(RoomSweep.hazard_pit_errors(id, rec.grid, rec.clings, hazards, max_rows),
				"%s: every hazard pit has a ledge or cling stretch within %d rows above it (%d hazard chars today)" % [id, max_rows, hazards.size()])
		_fail_each(RoomSweep.arrival_errors(id, rec.grid, rec.exits, RoomSweep.ARRIVAL_CLEAR_CELLS),
				"%s: no enemy spawns within %d cells of the arrival from below" % [id, RoomSweep.ARRIVAL_CLEAR_CELLS])
		# Story 1.24 D12: a respawn on an anchor or a station is the same moment.
		_fail_each(RoomSweep.respawn_errors(id, rec.grid, rec.entry_cells, RoomSweep.ARRIVAL_CLEAR_CELLS),
				"%s: no enemy spawns within %d cells of its %d respawn points (anchors and stations)" % [id, RoomSweep.ARRIVAL_CLEAR_CELLS, rec.entry_cells.size()])
	_fail_each(RoomSweep.exit_fall_errors(by_id, hazards, max_rows),
			"no fall through a down exit into a spine room is over %d rows" % max_rows)
	return swept


## The sweeps read the header with RoomSweep.record(), not the loader: build the valid file and check
## both agree on the exits and obj ids, so a header form the loader learns (E4's side exits) can't
## drop silently out of the link and arrival sweeps (review 2026-11-19).
func _check_record(path: String, rec: Dictionary) -> void:
	var built := RoomLoader.load_room_from_path(path)
	if built == null:
		check(false, "%s validated clean but did not build" % path)
		return
	var exits := built.exits.map(func(e: Dictionary) -> Dictionary: return {side = String(e.side), target = String(e.target), col = e.col})
	var objs := built.objects.keys().map(func(k: StringName) -> String: return String(k))
	objs.sort()
	var mine: Array = rec.objs.duplicate()
	mine.sort()
	check(exits == rec.exits and objs == mine, "%s: the sweeps read the same exits and obj ids the loader builds (exits %s vs %s, objs %s vs %s)" % [path, rec.exits, exits, mine, objs])
	built.queue_free()


## One FAIL per error, or one ok line naming what held.
func _fail_each(errors: Array[String], ok_msg: String) -> void:
	for e in errors:
		check(false, e)
	if errors.is_empty():
		check(true, ok_msg)


## Spec, not tuning, is the design (AR49); the tuning must not break it from the other side.
func _check_tuning() -> void:
	var max_fall := Game.tuning.f(&"max_fall")
	check(Spec.LEDGE_FALL_MAX / max_fall <= Spec.LEDGE_FALL_TIME + 1e-6,
			"Spec.LEDGE_FALL_MAX %.0f px at the tuned max fall %.0f px/s takes %.2f s, at most Spec.LEDGE_FALL_TIME %.2f s" % [Spec.LEDGE_FALL_MAX, max_fall, Spec.LEDGE_FALL_MAX / max_fall, Spec.LEDGE_FALL_TIME])
	var telegraph := Game.tuning.f(&"lurker_telegraph_time")
	check(telegraph >= Spec.TELEGRAPH_MIN, "the tuned telegraph %.2f s is at least Spec.TELEGRAPH_MIN %.2f s" % [telegraph, Spec.TELEGRAPH_MIN])
	check(Sensing.NOTICE_MIN_RADIUS >= Spec.NOTICE_MIN_RADIUS, "a lurker never wakes below Spec.NOTICE_MIN_RADIUS (Sensing.NOTICE_MIN_RADIUS %.0f)" % Sensing.NOTICE_MIN_RADIUS)


# --- The harness ------------------------------------------------------------------------------

## D3: the player starts where a diver would: `P`, else the top entry, else the bottom one. A room
## with none of them is entered at its first anchor or station (code review of 1.24: such a room
## was skipped with an `ok`, its lurker guarantees unchecked). No room is like that yet.
func _entry(rec: Dictionary) -> StringName:
	return RoomSweep.start_entry(rec)


func _build(rec: Dictionary) -> void:
	_parts = RoomHarness.build_from_path(self, rec.path, _entry(rec))
	_room = _parts.room
	_player = _parts.player
	Game.clock.clear()
	await frames(2)


## Frees the room and waits until it is gone, so the next build never sees its lurkers or its
## stub World (lurkers take the first node in group `world`).
func _free() -> void:
	RoomHarness.free_all(_parts)
	await get_tree().process_frame
	await get_tree().process_frame
	await frames(1)


## Teleport the player and snap the camera, so on-screen checks see the real view.
func place(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	_parts.camera.snap()


## This room's lurkers by position (row, then column), never by group order.
func _lurkers() -> Array[Lurker]:
	var out: Array[Lurker] = []
	for n in _room.get_children():
		if n is Lurker:
			out.append(n)
	out.sort_custom(func(a: Lurker, b: Lurker) -> bool:
		return a.global_position.y < b.global_position.y or (a.global_position.y == b.global_position.y and a.global_position.x < b.global_position.x))
	return out


## Only `keep` acts; every other lurker in the room is paused.
func _only(keep: Lurker) -> void:
	for l in _lurkers():
		l.set_physics_process(l == keep)


func _add_links(n: int) -> void:
	for i in n:
		_player.chain.add_hit()


## The stub World the lurkers read from: the play area between the gutters (AR20).
func _test_world_stub(rec: Dictionary) -> void:
	await _build(rec)
	var w := get_tree().get_first_node_in_group("world")
	check(w == _parts.world and w.has_method("play_rect") and w.play_rect().size.x == PLAY_WIDTH,
			"the harness's stub World is the one node in group world, with a %.0f px play_rect() (UX DESIGN.md)" % PLAY_WIDTH)
	await _free()


# --- Lurker guarantees (D9) -------------------------------------------------------------------

func _test_lurkers(rec: Dictionary) -> void:
	if _entry(rec) == &"":
		check(true, "%s: skipped: no entry to load the room at" % rec.id)
		return
	await _build(rec)
	var count := _lurkers().size()
	await _free()
	if count == 0:
		check(true, "%s: no lurkers, so no lurker checks" % rec.id)
		return
	for i in count:
		await _test_lurker(rec, i)
	await _test_contact(rec)
	for e: Array in ESCAPES:
		await _test_escape(rec, e[0], e[1])
	await _test_tightest_escape(rec)
	await _test_listed_on_landing(rec)


## The per-lurker checks, on a fresh room so one lurker's hunt never leaks into the next.
func _test_lurker(rec: Dictionary, index: int) -> void:
	await _build(rec)
	var lurker := _lurkers()[index]
	var who := "%s lurker %d at %s" % [rec.id, index, Vector2i(lurker.global_position / Room.TILE)]
	_only(null)  # paused: notices() is only asked
	_player.set_physics_process(false)
	# 1. Base light, point-blank.
	_player.chain.break_chain()
	place(lurker.global_position)
	await frames(1)
	check(_player.light_radius() <= Spec.BASE_LIGHT, "%s: base light is at most Spec.BASE_LIGHT %.0f px (got %.1f)" % [who, Spec.BASE_LIGHT, _player.light_radius()])
	check(not lurker.notices(_player.light_source), "%s: base light is never noticed, even point-blank" % who)
	# 2. The notice floor: the largest light under it is never noticed point-blank; one more link
	# (over the lurker's own floor) is, from the same spot, so "never" is not "never on screen".
	var under := 0
	while under < 30 and ChainState.radius_for(under + 1) < Spec.NOTICE_MIN_RADIUS:
		under += 1
	_add_links(under)
	check(under > 0 and _player.light_radius() < Spec.NOTICE_MIN_RADIUS, "%s: setup: chain %d gives %.1f px, the largest light under Spec.NOTICE_MIN_RADIUS %.0f px" % [who, under, _player.light_radius(), Spec.NOTICE_MIN_RADIUS])
	check(not lurker.notices(_player.light_source), "%s: light under Spec.NOTICE_MIN_RADIUS is never noticed, even point-blank (chain %d)" % [who, under])
	var added := 0  # bounded on its own: the chain caps at MAX_CHAIN, so a count bound could never end
	while _player.light_radius() < Sensing.NOTICE_MIN_RADIUS and added < ChainState.MAX_CHAIN:
		_player.chain.add_hit()
		added += 1
	check(lurker.notices(_player.light_source), "%s: control: chain %d (%.1f px) is noticed from the same spot" % [who, _player.chain.count, _player.light_radius()])
	# 3. Off-screen: the biggest light, the lurker just outside the play rect but in its reach.
	_player.chain.break_chain()
	_add_links(ChainState.MAX_CHAIN)
	var side := _place_off_screen(lurker)
	if side == "":
		check(true, "%s: off-screen skipped: no spot in the room puts the lurker off screen within reach" % who)
	else:
		var reach := _player.light_radius() * Sensing.NOTICE_FACTOR
		var d := lurker.global_position.distance_to(_player.global_position)
		check(d <= reach and not _parts.world.play_rect().has_point(lurker.global_position),
				"%s: premise: the player %s it, %.0f px away (reach %.0f px), and it is just outside the play rect" % [who, side, d, reach])
		check(not lurker.notices(_player.light_source), "%s: a lurker outside the play rect never notices, whatever the light (chain %d)" % [who, _player.chain.count])
		# Control: the same light at the same distance with the lurker on screen is noticed, so the
		# verdict above is the screen rule, not distance or light.
		if _place_on_screen(lurker, d):
			check(lurker.notices(_player.light_source), "%s: control: the same light %.0f px away with the lurker on screen is noticed" % [who, d])
		else:
			check(true, "%s: off-screen control skipped: no spot %.0f px away keeps the lurker on screen" % [who, d])
	# 4. The telegraph, measured: frames seen in TELEGRAPH until it ends (it may have started up to a
	# frame before we saw it, so the floor is checked to within one frame).
	_player.chain.break_chain()
	_add_links(ESCAPE_CHAIN)
	var toward := signf(_room.bounds().get_center().x - lurker.global_position.x)
	place(lurker.global_position + Vector2((toward if toward != 0.0 else 1.0) * TELEGRAPH_GAP, 0))
	check(lurker.notices(_player.light_source), "%s: setup: chain %d, %.0f px away on screen, is noticed" % [who, ESCAPE_CHAIN, TELEGRAPH_GAP])
	_only(lurker)
	for i in 10:
		await frames(1)
		if lurker.state == Lurker.State.TELEGRAPH:
			break
	check(lurker.state == Lurker.State.TELEGRAPH, "%s: a big light in range -> it telegraphs" % who)
	var held := 0
	while lurker.state == Lurker.State.TELEGRAPH and held < 600:
		await frames(1)
		held += 1
	var floor_frames := int(ceil(Spec.TELEGRAPH_MIN * Engine.physics_ticks_per_second))
	check(held + 1 >= floor_frames, "%s: the telegraph lasted %d frames, at least Spec.TELEGRAPH_MIN %.2f s (%d frames, to within one)" % [who, held, Spec.TELEGRAPH_MIN, floor_frames])
	check(lurker.state == Lurker.State.HUNT, "%s: hunting after the telegraph" % who)
	var d0 := lurker.global_position.distance_to(_player.global_position)
	await seconds(0.3)
	check(lurker.global_position.distance_to(_player.global_position) < d0, "%s: the hunting lurker closes in" % who)
	await _free()


## Straight below the lurker, else above, else beside it (a room wider than the play area hides
## it behind a gutter), at the first distance where it leaves the play rect (AR20: "on screen" is
## the play rect, so Sensing's SCREEN_MARGIN is what is tested). The player stays inside the
## room and inside the light's reach. Returns where the player is, or "" when no direction works.
func _place_off_screen(lurker: Lurker) -> String:
	var reach := _player.light_radius() * Sensing.NOTICE_FACTOR
	var dirs := {"is below": Vector2.DOWN, "is above": Vector2.UP, "is left of": Vector2.LEFT, "is right of": Vector2.RIGHT}
	for label: String in dirs:
		var d := 0.0
		while d <= reach:
			var pos: Vector2 = lurker.global_position + dirs[label] * d
			if not _room.bounds().has_point(pos):
				break
			place(pos)
			if not _parts.world.play_rect().has_point(lurker.global_position):
				return label
			d += 1.0
	return ""


## The off-screen control: the player `d` px from the lurker (toward the room's middle first) with
## the lurker on screen, inside the margin it notices in. False when no direction works.
func _place_on_screen(lurker: Lurker, d: float) -> bool:
	var toward := signf(_room.bounds().get_center().x - lurker.global_position.x)
	for dir: Vector2 in [Vector2(toward if toward != 0.0 else 1.0, 0), Vector2(-toward, 0), Vector2.DOWN, Vector2.UP]:
		var pos := lurker.global_position + dir * d
		if dir == Vector2.ZERO or not _room.bounds().has_point(pos):
			continue
		place(pos)
		if Sensing.notice_rect(_parts.world.play_rect()).has_point(lurker.global_position):
			return true
	return false


## Contact (the first lurker by position): an IDLE or a TELEGRAPHING lurker deals no damage (Pillar 2:
## the telegraph is the warning, never the attack), a HUNTING one deals exactly 2 (Story 1.19: HP, not
## one-touch death). All in mid-air in the open with the player's physics on (its poll is what
## hurts), the lurker moved onto the player: in its wall pocket the body would be pushed out of the
## tile, and a floor contact breaks the chain (the ground is a sanctuary). Crawlers go first: their
## contact is damage too, and these checks are about the lurker.
func _test_contact(rec: Dictionary) -> void:
	await _build(rec)
	var spot := _open_spot(rec)
	if spot == Vector2.INF:
		check(true, "%s: contact skipped: no open 3 x 4 cells to touch a lurker in" % rec.id)
		await _free()
		return
	var lurker := _lurkers()[0]
	_only(lurker)
	_clear_crawlers()
	var hits := []
	_player.health.damaged.connect(func(amount: int, cause: StringName) -> void: hits.append([amount, cause]))
	place(spot)
	lurker.global_position = _player.global_position
	await frames(3)
	check(lurker.state == Lurker.State.IDLE and hits.is_empty() and _player.health.hp == Spec.MAX_HP,
			"%s: touching an IDLE lurker deals no damage (no telegraph yet; damaged %s, HP %d)" % [rec.id, hits, _player.health.hp])
	_add_links(ESCAPE_CHAIN)  # a big light: the lurker keeps the scent
	lurker.force(Lurker.State.TELEGRAPH, _player.light_source)
	lurker.global_position = _player.global_position
	await frames(3)
	check(lurker.state == Lurker.State.TELEGRAPH and not lurker.monitorable and hits.is_empty() and _player.health.hp == Spec.MAX_HP,
			"%s: touching a TELEGRAPHING lurker deals no damage, even with a big light (the telegraph is the warning; damaged %s)" % [rec.id, hits])
	lurker.force(Lurker.State.HUNT, _player.light_source)
	lurker.global_position = _player.global_position
	var harmful := false
	for i in 3:
		await frames(1)
		harmful = harmful or lurker.monitorable
		if not hits.is_empty():
			break
	var want := [Spec.DAMAGE[&"lurker"], &"lurker"]
	check(harmful and not hits.is_empty() and hits[0] == want and not _player.is_dead and _player.health.hp == Spec.MAX_HP - Spec.DAMAGE[&"lurker"],
			"%s: control: a HUNTING lurker, harmful (monitorable) at contact, deals exactly %d in the same spot, not a death (damaged %s, HP %d)" % [rec.id, Spec.DAMAGE[&"lurker"], hits, _player.health.hp])
	await _free()


## The escape checks are about the lurker: a crawler's contact would be damage too.
func _clear_crawlers() -> void:
	for n in _room.get_children():
		if n is Crawler:
			_room.remove_child(n)
			n.queue_free()


## The first open 3 x 4 block (row, then column) from the top: room for the body to hang in the air
## for a few frames. Its centre cell's centre, or Vector2.INF.
func _open_spot(rec: Dictionary) -> Vector2:
	var g: Array[String] = rec.grid
	for r in range(1, g.size() - 3):
		for c in range(2, g[r].length() - 2):
			var clear := true
			for dy in 4:
				for dx in [-1, 0, 1]:
					clear = clear and not RoomLoader.solid_at(g, Vector2i(c + dx, r + dy)) and g[r + dy][c + dx] == RoomLegend.EMPTY
			if clear:
				return _room.cell_centre(Vector2i(c, r + 1))
	return Vector2.INF


## Pillar 2 (M1 playtest: "saw it, couldn't escape"): a Snuff, a landing or a cling in time saves you
## from a hunting lurker at full speed `gap` px away: no damage from the escape frame to 1.2 s later,
## HP still full (Story 1.19: "not dead" became "no damage", which is stricter). Each on a fresh
## room, with the player's physics on: its contact poll is what would hurt (D3).
## - The Snuff is a real hold of `light` in mid-air (a grounded player has no chain to Snuff: the
##   floor breaks it every tick). The lurker hunts from the hold's tick before the Snuff, so it is
##   harmful (monitorable) the frame before the escape.
## - "Snuff point-blank" (M1's 18 px case) stays a lurker-level check with the player's physics off:
##   with physics on, a hunting lurker on the player hits before any Snuff can land (D3). What it
##   proves is that the lurker drops `monitorable` at once and keeps it off: sampled on every frame
##   to 1.2 s, since with the poll off a "no damage" line could never fail (review of Story 1.19).
func _test_escape(rec: Dictionary, kind: String, gap: float) -> void:
	await _build(rec)
	var lurker := _lurkers()[0]
	_only(null)
	_clear_crawlers()
	var who := "%s %s escape (%.0f px)" % [rec.id, kind, gap]
	var start := Vector2.ZERO
	var toward_wall := ""
	match kind:
		"Snuff":
			start = _open_spot(rec)
			if start == Vector2.INF:
				check(true, "%s: skipped: no open 3 x 4 cells to Snuff in" % who)
				await _free()
				return
		"Snuff point-blank":
			_player.set_physics_process(false)  # lurker level (D3): see the comment above
			start = _player.global_position
		"landing":
			var stand := _stand_position(rec)
			if stand == Vector2.INF:
				check(true, "%s: skipped: no stand cell in %s" % [who, rec.id])
				await _free()
				return
			start = stand + Vector2(0, -6)
		"cling":
			var wall := RoomSweep.cling_wall(rec.grid)
			if wall.is_empty():
				check(true, "%s: skipped: no cling wall in %s" % [who, rec.id])
				await _free()
				return
			# The body (10 px wide) touches the wall face, mid-air.
			var cell: Vector2i = wall.cell
			start = Vector2(cell.x * Room.TILE + 5.5 if wall.side < 0 else (cell.x + 1) * Room.TILE - 5.5, (cell.y + 1) * Room.TILE)
			toward_wall = "move_left" if wall.side < 0 else "move_right"
	var hits := []
	_player.health.damaged.connect(func(amount: int, cause: StringName) -> void: hits.append([amount, cause]))
	place(start)
	if kind == "cling":
		# Fall clear of coyote time first, holding toward the wall, so Jump clings, never jumps.
		Input.action_press(toward_wall)
		await frames(8)
	_add_links(ESCAPE_CHAIN)
	if kind == "landing":
		_player.velocity.y = 60.0  # falling
	var tps: float = Engine.physics_ticks_per_second
	if kind == "Snuff":
		# Hold until held tick ceil(window x 60) - 2 has run: the lurker then hunts on the next tick,
		# and the Snuff lands on the one after (held tick 8 at the 0.12 s default).
		var need := ceili(Game.settings.light_tap_window * tps - 1e-6)
		Input.action_press("light")
		var held := 0
		var pressed_for := 0
		while held < need - 2 and pressed_for < 30:
			await frames(1)
			pressed_for += 1
			held = roundi(_player.input._light_time * tps)
		check(held == need - 2 and not _player.input.snuff_active, "%s: premise: Light held %d ticks, not yet a Snuff (it Snuffs on held tick %d)" % [who, held, need])
	var toward := signf(_room.bounds().get_center().x - _player.global_position.x)
	lurker.global_position = _player.global_position + Vector2((toward if toward != 0.0 else 1.0) * gap, 0)
	lurker.force(Lurker.State.HUNT, _player.light_source)
	lurker._velocity = lurker.global_position.direction_to(_player.global_position) * Game.tuning.f(&"lurker_hunt_speed")
	_only(lurker)
	await frames(1)
	var before := lurker.monitorable
	if kind == "Snuff point-blank":
		_player.chain.set_snuffed(true)
	elif kind == "cling":
		Input.action_press("jump")
	# The escape frame: the Snuff's tick, the first on the floor, the first clinging.
	var waited := 0
	var airborne_snuff := false
	while waited < 30:
		await frames(1)
		waited += 1
		if kind == "Snuff" and _player.input.snuff_active:
			airborne_snuff = not _player.is_on_floor()
		if kind.begins_with("Snuff") or (kind == "landing" and _player.is_on_floor()) or (kind == "cling" and _player._clinging):
			break
		before = lurker.monitorable
	var escaped := (kind == "Snuff" and airborne_snuff and _player.chain.snuffed) or kind == "Snuff point-blank" \
			or (kind == "landing" and _player.is_on_floor()) or (kind == "cling" and _player._clinging)
	check(escaped and before, "%s: premise: it escapes on frame %d%s, and the hunting lurker was harmful (monitorable) the frame before" % [who, waited, " in mid-air" if kind == "Snuff" else ""])
	var since := 0  # frames since the escape frame
	var harmless := not lurker.monitorable
	if not harmless:
		await frames(1)
		since += 1
		harmless = not lurker.monitorable
	check(harmless, "%s: the lurker is harmless (monitorable off) on the escape frame or the one after" % who)
	var lose := int(ceil((Game.tuning.f(&"lurker_lose_track_time") + 0.2) * tps))
	var m1_lose := int(ceil(M1_LOSE_TRACK * tps))
	var total := int(ceil(1.2 * tps))
	var left := 0 if lurker.state != Lurker.State.HUNT else -1
	var rearmed := -1  # the first frame the lurker read monitorable again, once harmless
	while since < maxi(total, maxi(lose, m1_lose)):
		await frames(1)
		since += 1
		if left < 0 and lurker.state != Lurker.State.HUNT:
			left = since
		if rearmed < 0 and since <= total and lurker.monitorable:
			rearmed = since
		if since == total:
			if kind == "Snuff point-blank":
				check(rearmed < 0, "%s: the lurker stays harmless (monitorable off) on every frame from then to 1.2 s later (first monitorable again on frame %d; -1 is never)" % [who, rearmed])
			else:
				check(hits.is_empty() and _player.health.hp == Spec.MAX_HP and not _player.is_dead,
						"%s: no damage from the escape frame to 1.2 s later, HP still %d (damaged %s, HP %d)" % [who, Spec.MAX_HP, hits, _player.health.hp])
	check(left >= 0 and left <= lose, "%s: the lurker leaves HUNT within lose-track + 0.2 s (%d frames; left after %d)" % [who, lose, left])
	check(left >= 0 and left <= m1_lose, "%s: the lurker loses track within %.1f s, whatever the tuning (M1's bound; left after %d frames)" % [who, M1_LOSE_TRACK, left])
	for a in ["move_left", "move_right", "jump", "light"]:
		Input.action_release(a)
	await _free()


## Story 1.19 D3, the tightest in-time escape: the player lands on tick T while the hunting lurker
## (monitorable on T: it ran before the landing) reaches contact on T+1. It runs before the player each
## tick, so its own T+1 update already sees the small light and drops `monitorable`, and it is never
## listed while monitorable: no damage. A guarantee check: the poll's own `monitorable` read is
## red-checked by smoke_health's stale-list case.
func _test_tightest_escape(rec: Dictionary) -> void:
	await _build(rec)
	var who := "%s tightest escape (land on T, contact on T+1)" % rec.id
	var stand := _stand_position(rec)
	if stand == Vector2.INF:
		check(true, "%s: skipped: no stand cell" % who)
		await _free()
		return
	var lurker := _lurkers()[0]
	_only(null)
	_clear_crawlers()
	var hits := []
	_player.health.damaged.connect(func(amount: int, cause: StringName) -> void: hits.append([amount, cause]))
	place(stand + Vector2(0, -6))
	_add_links(ESCAPE_CHAIN)
	_player.velocity.y = 60.0  # falling
	var toward := signf(_room.bounds().get_center().x - _player.global_position.x)
	lurker.global_position = _player.global_position + Vector2((toward if toward != 0.0 else 1.0) * ESCAPE_GAP, 0)
	lurker.force(Lurker.State.HUNT, _player.light_source)
	lurker._velocity = lurker.global_position.direction_to(_player.global_position) * Game.tuning.f(&"lurker_hunt_speed")
	_only(lurker)
	# At least one tick first: is_on_floor() still reads the move before the teleport.
	await frames(1)
	var waited := 1
	while waited < 30 and not _player.is_on_floor():
		await frames(1)
		waited += 1
	check(_player.is_on_floor() and lurker.monitorable and lurker.state == Lurker.State.HUNT,
			"%s: premise: it lands on frame %d with the lurker still hunting and monitorable on that tick" % [who, waited])
	lurker.global_position = _player.global_position  # contact from its T+1 update on
	await frames(1)
	var r := _player.hurt_rect()
	var c := lurker.global_position
	var touching := c.distance_to(Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))) < 7.0
	check(touching and not lurker.monitorable, "%s: premise: on T+1 the lurker touches the Hurtbox and has dropped monitorable (monitorable %s)" % [who, lurker.monitorable])
	await seconds(1.2)
	check(hits.is_empty() and _player.health.hp == Spec.MAX_HP, "%s: no damage, HP still %d (damaged %s)" % [who, Spec.MAX_HP, hits])
	await _free()


## Story 1.19 D3, the other side of the tightest escape: a contact already listed on the landing
## tick T is not "in time". The lurker runs before the player, so on T it still senses the big light
## and reads monitorable when the player's poll runs, after the landing: 2 HP on the landing tick,
## the chain already banked by the floor. The overlap list lags a move by one physics step, so the
## lurker is put on the player two frames before the landing shows. The fall is run twice: once to
## count its frames, once with the lurker.
func _test_listed_on_landing(rec: Dictionary) -> void:
	var who := "%s contact listed on the landing tick" % rec.id
	var land_frame := -1
	for pass_no in 2:
		await _build(rec)
		var stand := _stand_position(rec)
		if stand == Vector2.INF:
			check(true, "%s: skipped: no stand cell" % who)
			await _free()
			return
		var lurker := _lurkers()[0]
		_only(null)
		_clear_crawlers()
		var hits := []
		var ends := []  # [links, by_hit] for every chain end
		_player.health.damaged.connect(func(amount: int, cause: StringName) -> void: hits.append([amount, cause]))
		place(stand + Vector2(0, -6))
		_add_links(ESCAPE_CHAIN)
		_player.chain.ended.connect(func(links: int, by_hit: bool) -> void: ends.append([links, by_hit]))
		_player.velocity.y = 60.0  # falling
		var toward := signf(_room.bounds().get_center().x - _player.global_position.x)
		lurker.global_position = _player.global_position + Vector2((toward if toward != 0.0 else 1.0) * ESCAPE_GAP, 0)
		lurker.force(Lurker.State.HUNT, _player.light_source)
		lurker._velocity = lurker.global_position.direction_to(_player.global_position) * Game.tuning.f(&"lurker_hunt_speed")
		_only(lurker)
		var waited := 0
		var hit_frame := -1
		while waited < 30:
			await frames(1)
			waited += 1
			if hit_frame < 0 and not hits.is_empty():
				hit_frame = waited
			if _player.is_on_floor():
				break
			if pass_no == 1 and waited == land_frame - 2:
				lurker.global_position = _player.global_position
		if pass_no == 0:
			land_frame = waited
			check(_player.is_on_floor() and land_frame >= 3 and hits.is_empty(), "%s: premise: the fall alone lands on frame %d (3 or later), with no damage" % [who, land_frame])
		else:
			check(_player.is_on_floor() and waited == land_frame and hit_frame == land_frame,
					"%s: premise: the same fall lands on frame %d, and the hit shows on that frame, not before (hit on frame %d)" % [who, land_frame, hit_frame])
			check(hits == [[Spec.DAMAGE[&"lurker"], &"lurker"]] and _player.health.hp == Spec.MAX_HP - Spec.DAMAGE[&"lurker"],
					"%s: the lurker deals %d: touched while it was lethal is not in time (D3; damaged %s)" % [who, Spec.DAMAGE[&"lurker"], hits])
			check(ends == [[ESCAPE_CHAIN, false]], "%s: the landing ended the chain before the hit: ended(%d, by_hit false), once (got %s)" % [who, ESCAPE_CHAIN, ends])
		await _free()


## D9: where a landing ends: the room's `P`, else its down entry, else the first ledge cell (row,
## then column) with two empty cells above (no crawler to knock the player off). Vector2.INF when none.
func _stand_position(rec: Dictionary) -> Vector2:
	if _room.has_entry(&"spawn"):
		return _room.entry_position(&"spawn")
	if _room.has_entry(&"down"):
		return _room.entry_position(&"down")
	var g: Array[String] = rec.grid
	for r in range(2, g.size()):
		for c in range(1, g[r].length() - 1):
			if RoomLoader.solid_at(g, Vector2i(c, r)) and g[r - 1][c] == RoomLegend.EMPTY and g[r - 2][c] == RoomLegend.EMPTY:
				return Vector2(c * Room.TILE + Room.TILE / 2.0, r * Room.TILE - 12)
	return Vector2.INF
