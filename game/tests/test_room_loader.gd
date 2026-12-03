extends Node
## Rooms as text (Story 1.5, AR21–AR23): the pure validator, the build and the Room API.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/test_room_loader.gd
## Bad rooms are only ever validated, never loaded: load_room_from_path() push_errors each error,
## and any error line fails the runner. Every node a case builds is freed before the case ends.

const DIR := "res://tests/rooms/"
const M1_SHAFT := "res://rooms/l1/m1_shaft.txt"

var _fail := 0


func run() -> void:
	_test_legend()
	_test_bad_fixtures()
	_test_inline_errors()
	_test_obj_rules()
	await _test_ok_min()
	await _test_spawn_args_before_ready()
	await _test_m1_shaft()
	await _test_killed_cells()
	await _test_spikes()
	await _test_ground_below_fallbacks()
	await _test_floor_spot()
	await _test_entry_objects()
	_test_index_queries()
	print("PASS" if _fail == 0 else "FAILED (%d)" % _fail)


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func _errors_of(path: String) -> Array[String]:
	return RoomLoader.validate(path, RoomLoader.parse(FileAccess.get_file_as_string(path)))


## Story 1.24 (AC1): the legend's two persistent kinds, `A` (lantern anchor) and `S` (Lift Station),
## and the three pure helpers beside is_in_wall().
func _test_legend() -> void:
	var want := {"A": ["anchor", "res://scenes/objects/lantern_anchor.tscn"], "S": ["station", "res://scenes/objects/lift_station.tscn"]}
	for ch: String in want:
		check(RoomLegend.is_known(ch) and RoomLegend.SPAWNS.has(ch), "'%s' is a known legend char with a SPAWNS row" % ch)
		if not RoomLegend.SPAWNS.has(ch):
			continue
		var row: Dictionary = RoomLegend.SPAWNS[ch]
		check((row.scene as PackedScene).resource_path == want[ch][1] and row.args == {}, "'%s' spawns %s with no args (got %s, %s)" % [ch, want[ch][1], (row.scene as PackedScene).resource_path, row.args])
		check(RoomLegend.is_persistent(ch) and RoomLegend.is_entry(ch) and RoomLegend.kind_of(ch) == want[ch][0],
				"'%s' is persistent, an entry, of kind '%s' (got %s, %s, '%s')" % [ch, want[ch][0], RoomLegend.is_persistent(ch), RoomLegend.is_entry(ch), RoomLegend.kind_of(ch)])
		check(not RoomLegend.is_in_wall(ch) and not row.get("killable", false) and not ch in RoomLegend.HAZARDS, "'%s' is not in-wall, killable or a hazard" % ch)
	# Code review of 1.24: validate() holds an obj id to "<kind>_", so a persistent row with no kind
	# would ask every id to start with "_". Every such row, the ones still to come included.
	for ch: String in RoomLegend.SPAWNS:
		if RoomLegend.is_persistent(ch):
			check(RoomLegend.kind_of(ch) != "", "the persistent row '%s' has a kind: its obj ids start with it (got '%s')" % [ch, RoomLegend.kind_of(ch)])
	for ch: String in ["c", "h", "L", "#", ".", "P", "^", "x"]:
		check(not RoomLegend.is_persistent(ch) and not RoomLegend.is_entry(ch) and RoomLegend.kind_of(ch) == "",
				"'%s' is not persistent, no entry, of no kind (near-miss; got %s, %s, '%s')" % [ch, RoomLegend.is_persistent(ch), RoomLegend.is_entry(ch), RoomLegend.kind_of(ch)])


## Each fixture is ok_min with one fault, so its list must be exactly that one message, at the
## file line and column an editor would jump to. bad_duplicate_id also holds the one anchor both of
## its obj= lines name (Story 1.24): a duplicate's second line takes no cell check.
func _test_bad_fixtures() -> void:
	var cases := {
		"bad_unequal_rows": "8:1 row is 6 wide, row 1 is 7",
		"bad_unknown_char": "10:4 unknown char 'x'",
		"bad_duplicate_id": "8:1 duplicate obj id 'anchor_a'",
		"bad_edge_hole": "10:1 hole in the room's edge that is not a declared exit",
	}
	for name: String in cases:
		var path := DIR + name + ".txt"
		var want: String = path + ":" + cases[name]
		var got := _errors_of(path)
		check(got == ([want] as Array[String]), "%s gives exactly '%s' (got %s)" % [name, want, got])


## ok_min's text with one change, validated as if it were the file at `path`.
func _inline(text: String, path := "res://x/ok_min.txt") -> Array[String]:
	return RoomLoader.validate(path, RoomLoader.parse(text))


func _has(errors: Array[String], want: String, what: String) -> void:
	check(want in errors, "%s -> '%s' (got %s)" % [what, want, errors])


func _test_inline_errors() -> void:
	var ok := FileAccess.get_file_as_string(DIR + "ok_min.txt")
	var p := "res://x/ok_min.txt"
	check(_inline(ok).is_empty(), "ok_min's text validates clean under any folder (got %s)" % [_inline(ok)])
	check(_inline(ok.replace("\n", "\r\n") + "\n\n").is_empty(), "CRLF line ends and trailing blank lines are ignored")
	_has(_inline(ok.replace("---\n", "")), p + ":1:1 no '---' line between the header and the grid", "no ---")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\ncolour=red")), p + ":4:1 unknown key 'colour'", "an unknown key")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nzone=umber")), p + ":4:1 key 'zone' repeated (first on line 3)", "a repeated key")
	_has(_inline(ok.replace("zone=dusk", "zone=teal")), p + ":3:1 zone 'teal' is not one of dusk, umber, violet", "a bad zone")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nspine=yes")), p + ":4:1 spine 'yes' is not true or false", "a bad spine value")
	_has(_inline(ok.replace("zone=dusk\n", "")), p + ":1:1 missing 'zone='", "a missing zone")
	_has(_inline(ok, "res://x/other.txt"), "res://x/other.txt:2:1 id 'ok_min' is not the file name 'other.txt'", "id != file name")
	_has(_inline(ok.replace("#.....#\n#c", "#..P..#\n#c")), p + ":10:4 second 'P' (one spawn per room)", "two Ps")
	var three_p := _inline(ok.replace("#.....#\n#c", "#..P..#\n#c").replace("#.....#\n#.P", "#...P.#\n#.P"))
	_has(three_p, p + ":8:3 second 'P' (one spawn per room)", "three Ps: the first extra (grid order: the new row-1 P comes first)")
	_has(three_p, p + ":10:4 second 'P' (one spawn per room)", "three Ps: the second extra")
	_has(_inline(ok.replace("#.P.h.#\n###", "#.P.h.#\n#..")), p + ":8:3 'P' has nothing solid below it", "P in mid-air")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nspine=true")), p + ":7:1 spine room is 7 wide, must be 22", "a spine room not 22 wide")
	var exits := "exits=up:ok_min@x2, down:ok_min@x5"
	_has(_inline(ok.replace(exits, "exits=up:ok_min@x3, down:ok_min@x5")), p + ":4:1 up exit column 3 is a solid cell", "an exit on a solid cell")
	_has(_inline(ok.replace(exits, "exits=up:ok_min@x9, down:ok_min@x5")), p + ":4:1 up exit column 9 is outside the inner columns (1..5)", "an exit outside the grid")
	_has(_inline(ok.replace(exits, "exits=up:ok_min@x0, down:ok_min@x5")), p + ":4:1 up exit column 0 is outside the inner columns (1..5)", "an exit on a corner column")
	# The opening stops before the corner, so an open corner is still a hole in the side wall.
	_has(_inline(ok.replace("##.####", "##.....")), p + ":6:7 hole in the room's edge that is not a declared exit", "an opening through the corner")
	_has(_inline(ok.replace("#.....#\n#.P", "#.#...#\n#.P")), p + ":4:1 up exit's entry cell (2, 1) is solid", "a wall in the up exit's entry cell")
	# Story 1.7 D3: an opening that runs wall to wall leaves no floor beside it to arrive on.
	var wide := ok.replace("down:ok_min@x5", "down:ok_min@x1").replace("#####.#", "#.....#")
	check(_inline(wide) == ([p + ":4:1 down exit has no floor beside its opening to arrive on"] as Array[String]),
			"a bottom opening with no floor beside it is the one error (got %s)" % [_inline(wide)])
	var walled := ok.replace("#c....#\n#####.#", "#c..#.#\n#####.#")
	check(_inline(walled).is_empty(), "a floor beside the opening is enough, whatever is above the opening (got %s)" % [_inline(walled)])
	var low := ok.replace("###...L\n#.....#", "###...L\n#####.#")
	check(_inline(low) == ([p + ":4:1 down exit has no floor beside its opening to arrive on"] as Array[String]),
			"a stand cell with a wall right above it has no headroom: the one error (got %s)" % [_inline(low)])
	_has(_inline(ok.replace(exits, "exits=up:ok_min@x4294967298, down:ok_min@x5")), p + ":4:1 exit 'up:ok_min@x4294967298' is not <up|down>:<room_id>@x<col>", "an exit column too long to be a cell")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nobj=a@4294967297,1")), p + ":4:1 obj 'a@4294967297,1' is not <id>@<col>,<row>", "an obj cell too long to be a cell")
	_has(_inline(ok.replace("---\n", "---\n\n")), p + ":6:1 row 1 is empty (a blank line right after '---'?)", "a blank line after ---")
	_has(_inline(ok.replace(exits, exits + ", up:ok_min@x2")), p + ":4:1 two 'up' exits", "two up exits")
	_has(_inline(ok.replace(exits, "exits=left:ok_min@y2")), p + ":4:1 exit 'left:ok_min@y2' is not <up|down>:<room_id>@x<col>", "a left exit (E4)")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nobj=a@9,1")), p + ":4:1 obj cell (9, 1) is outside the 7 x 7 grid", "an obj outside the grid")
	_has(_inline(ok.replace("zone=dusk", "zone=dusk\nobj=a@1")), p + ":4:1 obj 'a@1' is not <id>@<col>,<row>", "a malformed obj")
	# The up exit's opening is col 2 only; removing the exit turns it into a hole.
	_has(_inline(ok.replace(exits, "exits=down:ok_min@x5")), p + ":6:3 hole in the room's edge that is not a declared exit", "an undeclared top opening")
	# M1's in-wall rule looked only at the neighbours; with 1-tile walls the edge counts too (D5).
	check(_inline(ok.replace("###...L", "###...#")).is_empty(), "an edge L counts as solid, like the wall it replaces")
	# Story 1.19 D5: a spike sits on a floor. Firing sample: one over the hoverer (not solid); near-miss:
	# one on the wall row under P's row.
	_has(_inline(ok.replace("#.....#\n#.P", "#...^.#\n#.P")), p + ":7:5 spike with nothing solid below it", "a spike in mid-air")
	check(_inline(ok.replace("#.P.h.#", "#^P.h.#")).is_empty(), "a spike on a floor validates clean (got %s)" % [_inline(ok.replace("#.P.h.#", "#^P.h.#"))])
	# Review of Story 1.19: an arrival cell is never a hazard (the return to safe ground would put the
	# player back in it on every tick). Firing sample and near-miss for each side, on one small room:
	# the up entry cell is (1, 1), the down stand cell (4, 3).
	var arrive := "id=ok_min\nzone=dusk\nexits=up:ok_min@x1, down:ok_min@x5\n---\n#.#####\n#.....#\n###...#\n#..P..#\n#####.#\n"
	check(_inline(arrive).is_empty(), "(premise) the arrival-cell room validates clean (got %s)" % [_inline(arrive)])
	var up_spiked := _inline(arrive.replace("#.....#\n###", "#^....#\n###"))
	check(up_spiked == ([p + ":3:1 up exit's entry cell (1, 1) is a hazard"] as Array[String]), "a spike in the up exit's entry cell is the one error (got %s)" % [up_spiked])
	check(_inline(arrive.replace("#.....#\n###", "#.^...#\n###")).is_empty(), "...a spike beside the entry cell validates clean (near-miss)")
	var down_spiked := _inline(arrive.replace("#..P..#", "#..P^.#"))
	check(down_spiked == ([p + ":3:1 down exit's stand cell (4, 3) is a hazard"] as Array[String]), "a spike in the down exit's stand cell is the one error (got %s)" % [down_spiked])
	check(_inline(arrive.replace("#..P..#", "#.^P..#")).is_empty(), "...a spike two cells from the stand cell validates clean (near-miss)")
	var errs := _inline(ok.replace("zone=dusk", "zone=teal\ncolour=red"))
	check(errs.size() == 2, "every error is reported, not just the first (got %s)" % [errs])
	_test_cling_key(ok, p)


## Story 1.24 (AC2): every obj= line names a persistent char's cell and every persistent char has
## one. Each new error has a firing case that is the whole list (the one fault, nothing beside it)
## and a near-miss that validates clean. The base room is ok_min with an anchor on the standing
## cell (1, 2): the obj line is file line 4, so grid row r is file line 7 + r.
func _test_obj_rules() -> void:
	var ok := FileAccess.get_file_as_string(DIR + "ok_min.txt")
	var p := "res://x/ok_min.txt"
	var with_obj := func(lines: String) -> String:
		return ok.replace("zone=dusk", "zone=dusk\n" + lines)
	var anchored: String = with_obj.call("obj=anchor_a@1,2").replace("#.P.h.#", "#AP.h.#")
	var only := func(text: String, want: Array, what: String) -> void:
		var full: Array[String] = []
		for w: String in want:
			full.append(p + ":" + w)
		check(_inline(text) == full, "%s -> exactly %s (got %s)" % [what, want, _inline(text)])
	check(_inline(anchored).is_empty(), "(premise, and every near-miss' base) ok_min with an A at (1, 2) and obj=anchor_a@1,2 validates clean (got %s)" % [_inline(anchored)])
	# An obj id is an entry name from this story, and three are taken. No rectangle needed.
	for taken: String in ["spawn", "up", "down"]:
		only.call(anchored.replace("obj=anchor_a@", "obj=%s@" % taken), ["4:1 obj id '%s' is an entry name" % taken], "an obj named %s" % taken)
	check(_inline(anchored.replace("obj=anchor_a@", "obj=anchor_spawn@")).is_empty(), "...an id that only holds an entry name validates clean (near-miss)")
	_has(_inline(anchored.replace("obj=anchor_a@", "obj=up@").replace("#.....#\n#c", "#....#\n#c")), p + ":4:1 obj id 'up' is an entry name", "...and it is reported with an unequal row too (a header check)")
	# The cell holds no persistent char.
	only.call(with_obj.call("obj=anchor_a@3,2"), ["4:1 obj 'anchor_a' is at (3, 2), which holds '.', not a persistent object"], "an obj on an empty cell")
	only.call(with_obj.call("obj=anchor_a@4,2"), ["4:1 obj 'anchor_a' is at (4, 2), which holds 'h', not a persistent object"], "an obj on a hoverer (a spawn char that is not persistent)")
	only.call(with_obj.call("obj=anchor_a@0,0"), ["4:1 obj 'anchor_a' is at (0, 0), which holds '#', not a persistent object"], "an obj on a wall")
	# Two lines, one cell. Near-miss: two anchors, two cells, two lines.
	only.call(anchored.replace("obj=anchor_a@1,2", "obj=anchor_a@1,2\nobj=anchor_b@1,2"), ["5:1 obj 'anchor_b' shares the cell (1, 2) with 'anchor_a'"], "two obj lines on one cell")
	var two: String = anchored.replace("obj=anchor_a@1,2", "obj=anchor_a@1,2\nobj=anchor_b@2,5").replace("#c....#", "#cA...#")
	check(_inline(two).is_empty(), "...two anchors on two cells with a line each validate clean (near-miss; got %s)" % [_inline(two)])
	# The id starts with the kind's prefix (AR26).
	only.call(anchored.replace("obj=anchor_a@", "obj=lamp_a@"), ["4:1 obj id 'lamp_a' does not start with 'anchor_' (its cell holds 'A')"], "an anchor whose id has another prefix")
	only.call(anchored.replace("obj=anchor_a@", "obj=anchor@"), ["4:1 obj id 'anchor' does not start with 'anchor_' (its cell holds 'A')"], "an anchor whose id is the bare kind")
	var station: String = anchored.replace("#AP.h.#", "#SP.h.#")
	only.call(station, ["4:1 obj id 'anchor_a' does not start with 'station_' (its cell holds 'S')"], "a station with an anchor's id")
	check(_inline(station.replace("obj=anchor_a@", "obj=station_a@")).is_empty(), "...a station whose id starts with station_ validates clean (near-miss)")
	# A persistent char with no line, at the char's own position (grid row 2 is file line 8 here:
	# no obj line in this header).
	only.call(ok.replace("#.P.h.#", "#AP.h.#"), ["8:2 'A' has no obj= line (a persistent object needs an id)"], "an A with no obj line")
	only.call(ok.replace("#.P.h.#", "#SP.h.#"), ["8:2 'S' has no obj= line (a persistent object needs an id)"], "an S with no obj line")
	# An entry kind stands: a floor below, an open cell above (a respawn puts a 20 px body there).
	only.call(with_obj.call("obj=anchor_a@3,1").replace("#.....#\n#.P", "#..A..#\n#.P"), ["8:4 'A' at (3, 1) is not a standing cell (it needs a floor below and an open cell above)"], "an anchor in mid-air")
	only.call(anchored.replace("#.....#\n#AP", "##....#\n#AP"), ["9:2 'A' at (1, 2) is not a standing cell (it needs a floor below and an open cell above)"], "an anchor with a wall right above it")
	only.call(with_obj.call("obj=station_a@1,4").replace("#.....#\n#c", "#S....#\n#c"), ["11:2 'S' at (1, 4) is not a standing cell (it needs a floor below and an open cell above)"], "a station over a walker (a spawn char is no floor)")
	var floor_anchor: String = with_obj.call("obj=anchor_a@3,5").replace("#c....#", "#c.A..#")
	check(_inline(floor_anchor).is_empty(), "...an anchor on the bottom floor, open above, validates clean (near-miss; got %s)" % [_inline(floor_anchor)])
	# A duplicate id keeps its one error: its second line takes no cell check (here an empty cell).
	only.call(anchored.replace("obj=anchor_a@1,2", "obj=anchor_a@1,2\nobj=anchor_a@3,3"), ["5:1 duplicate obj id 'anchor_a'"], "a duplicate id whose second line names an empty cell")
	# A line outside the grid keeps its one error and takes none of these (no prefix error for 'a').
	only.call(with_obj.call("obj=a@9,1"), ["4:1 obj cell (9, 1) is outside the 7 x 7 grid"], "an obj outside the grid")
	# The cell checks need a rectangle: with an unequal row they are skipped, like the others.
	only.call(with_obj.call("obj=anchor_a@3,2").replace("#.....#\n#c", "#....#\n#c"), ["11:1 row is 6 wide, row 1 is 7"], "an obj on an empty cell in a grid with an unequal row")


## Story 1.10 D6: `cling=<from>-<to>` declares a narrow cling stretch, 0-based grid rows,
## inclusive, repeatable like obj (overlaps allowed). ok_min's grid is 7 rows (0..6).
func _test_cling_key(ok: String, p: String) -> void:
	var cling := func(lines: String) -> Array[String]:
		return _inline(ok.replace("zone=dusk", "zone=dusk\n" + lines))
	check(cling.call("cling=1-5").is_empty(), "a cling stretch inside the grid validates clean (got %s)" % [cling.call("cling=1-5")])
	check(cling.call("cling=1-3\ncling=2-6").is_empty(), "cling repeats, and stretches may overlap; the last row (6) is inside (got %s)" % [cling.call("cling=1-3\ncling=2-6")])
	_has(cling.call("cling=1to5"), p + ":4:1 cling '1to5' is not <from>-<to>", "a malformed cling")
	_has(cling.call("cling=-1-5"), p + ":4:1 cling '-1-5' is not <from>-<to>", "a negative cling row")
	_has(cling.call("cling=12345-2"), p + ":4:1 cling '12345-2' is not <from>-<to>", "a cling row too long to be a row")
	_has(cling.call("cling=5-1"), p + ":4:1 cling rows 5-1: <from> must be less than <to>", "a reversed cling")
	_has(cling.call("cling=3-3"), p + ":4:1 cling rows 3-3: <from> must be less than <to>", "a one-row cling (from == to)")
	_has(cling.call("cling=2-7"), p + ":4:1 cling rows 2-7 are outside the 7-row grid", "a cling past the last row")
	var two: Array[String] = cling.call("cling=1-3\ncling=x\ncling=4-9")
	check(two == ([p + ":5:1 cling 'x' is not <from>-<to>", p + ":6:1 cling rows 4-9 are outside the 7-row grid"] as Array[String]),
			"each bad cling line is reported on its own line, the good one is not (got %s)" % [two])


func _test_ok_min() -> void:
	var path := DIR + "ok_min.txt"
	check(_errors_of(path).is_empty(), "ok_min validates clean (got %s)" % [_errors_of(path)])
	var room := RoomLoader.load_room_from_path(path)
	check(room != null, "ok_min builds")
	if room == null:
		return
	add_child(room)
	check(room.id == &"ok_min" and room.zone == &"dusk" and not room.spine, "the header sets id, zone and spine")
	check(room.exits == ([{side = &"up", target = &"ok_min", col = 2, entry_cell = Vector2i(2, 1)},
			{side = &"down", target = &"ok_min", col = 5, entry_cell = Vector2i(4, 5)}] as Array[Dictionary]),
			"the exits are up@2 and down@5, arriving at (2, 1) and on the floor beside the hole at (4, 5) (got %s)" % [room.exits])
	var walkers := 0
	var hovers := 0
	var lurkers := 0
	for n in room.get_children():
		if n is Crawler:
			if n.hover:
				hovers += 1
			else:
				walkers += 1
		elif n is Lurker:
			lurkers += 1
	check(walkers == 1 and hovers == 1 and lurkers == 1, "one c (hover false), one h (hover true), one L (got %d, %d, %d)" % [walkers, hovers, lurkers])
	check(room.is_solid(Vector2i(6, 3)), "the edge lurker's cell is a wall tile")
	check(not room.is_solid(Vector2i(2, 0)) and room.is_solid(Vector2i(3, 0)), "the up exit's cell is open, its neighbour is wall")
	var rims: Array = room.get_node("Rims").get_children().map(func(r: ColorRect) -> Vector2: return r.position)
	rims.sort()
	var want_rims := [Vector2(16, 48), Vector2(16, 96), Vector2(32, 48), Vector2(32, 96), Vector2(48, 96), Vector2(64, 96)]
	check(rims == want_rims, "a rim on every solid cell under an open one, and nowhere else (got %s)" % [rims])
	check(room.bounds() == Rect2(0, 0, 112, 112), "bounds() is 7 x 7 tiles (got %s)" % room.bounds())
	check(room.entry_position(&"spawn") == Vector2(40, 36), "spawn: the P cell, feet on the tile below (got %s)" % room.entry_position(&"spawn"))
	check(room.entry_position(&"up") == Vector2(40, 20), "up: one cell inside the top opening (got %s)" % room.entry_position(&"up"))
	check(room.entry_position(&"down") == Vector2(72, 84), "down: standing on the floor beside the bottom opening, never over it (got %s)" % room.entry_position(&"down"))
	check(room.has_entry(&"spawn") and room.has_entry(&"up") and not room.has_entry(&"nope"), "has_entry knows spawn and up, not nope")
	check(room.cell_centre(Vector2i(1, 5)) == Vector2(24, 88), "cell_centre is the tile's middle")
	room.queue_free()
	await get_tree().process_frame


## AR23: a spawned node's _ready() already sees its args.
func _test_spawn_args_before_ready() -> void:
	var script := GDScript.new()
	script.source_code = "extends Node2D\nvar flag := false\nvar seen := false\nfunc _ready() -> void:\n\tseen = flag\n"
	script.reload()
	var proto := Node2D.new()
	proto.set_script(script)
	var scene := PackedScene.new()
	scene.pack(proto)
	proto.queue_free()
	var room := Room.new()
	add_child(room)
	var node := room.spawn(scene, Vector2(5, 7), {flag = true})
	check(node.get(&"seen") == true and node.position == Vector2(5, 7) and node.get_parent() == room,
			"spawn() sets the args before add_child, so _ready sees them, and the room owns the node")
	room.queue_free()
	await get_tree().process_frame


## The real room: M1's shaft at 22 columns, as sonlm approved it after playing it (Story 1.5 D1).
func _test_m1_shaft() -> void:
	check(_errors_of(M1_SHAFT).is_empty(), "m1_shaft validates clean (got %s)" % [_errors_of(M1_SHAFT)])
	var room := RoomLoader.load_room(&"m1_shaft")
	check(room != null, "load_room(&\"m1_shaft\") resolves through the index and builds")
	if room == null:
		return
	add_child(room)
	check(room.spine and room.zone == &"violet" and room.bounds() == Rect2(0, 0, 352, 1680),
			"a violet spine room, 352 x 1680 (got %s)" % room.bounds())
	var hovers := 0
	var walkers := 0
	var lurkers := 0
	for n in room.get_children():
		if n is Crawler:
			if n.hover:
				hovers += 1
			else:
				walkers += 1
		elif n is Lurker:
			lurkers += 1
	check(hovers == 36 and walkers == 5 and lurkers == 4, "36 hoverers, 5 walkers, 4 lurkers (got %d, %d, %d)" % [hovers, walkers, lurkers])
	# Story 1.24 D11 (Q1, sonlm 2026-11-27): the station on the start ledge, two anchors on the
	# right-hand wall ledges. The ids are save data: never renamed.
	var want_objects := {&"station_m1_top": Vector2i(5, 5), &"anchor_m1_1": Vector2i(20, 23), &"anchor_m1_2": Vector2i(20, 71)}
	check(room.objects == want_objects and room.entry_objects == want_objects, "its three objects, each an entry: station_m1_top (5, 5), anchor_m1_1 (20, 23), anchor_m1_2 (20, 71) (got %s; entries %s)" % [room.objects, room.entry_objects])
	var built := {}
	for n in room.get_children():
		if n is LanternAnchor:
			built[n.id] = [n is LiftStation, n.position]
	check(built == {&"station_m1_top": [true, room.cell_centre(Vector2i(5, 5))], &"anchor_m1_1": [false, room.cell_centre(Vector2i(20, 23))], &"anchor_m1_2": [false, room.cell_centre(Vector2i(20, 71))]},
			"...built as one LiftStation and two LanternAnchors, each with its header id, at its cell's centre (got %s)" % [built])
	check(room.entry_position(&"station_m1_top") == Vector2(88, 84) and room.entry_position(&"anchor_m1_1") == Vector2(328, 372) and room.entry_position(&"anchor_m1_2") == Vector2(328, 1140),
			"...and a respawn stands on each one's cell: (88, 84), (328, 372), (328, 1140) (got %s, %s, %s)" % [room.entry_position(&"station_m1_top"), room.entry_position(&"anchor_m1_1"), room.entry_position(&"anchor_m1_2")])
	check(room.is_solid(Vector2i(5, 6)) and room.is_solid(Vector2i(20, 24)) and room.is_solid(Vector2i(20, 72)), "...the start ledge (row 6) and the right wall ledges (rows 24 and 72) under them")
	# Ledge rows: a solid cell inside the outer walls with an open cell above it.
	var ledges: Array[int] = []
	for r in range(1, room.size_cells.y):
		for c in range(1, room.size_cells.x - 1):
			if room.is_solid(Vector2i(c, r)) and not room.is_solid(Vector2i(c, r - 1)):
				ledges.append(r)
				break
	# This pins the layout sonlm approved; FR57's gap rule is smoke_rooms' sweep, for every spine room (1.10).
	check(ledges == ([6, 24, 41, 57, 72, 85, 103] as Array[int]), "ledge rows 6, 24, 41, 57, 72, 85, 103 (got %s)" % [ledges])
	check(room.exits == ([{side = &"up", target = &"m1_shaft", col = 3, entry_cell = Vector2i(3, 1)},
			{side = &"down", target = &"m1_shaft", col = 1, entry_cell = Vector2i(3, 102)}] as Array[Dictionary]),
			"R16: the exits are up@3 and down@1, both to m1_shaft; arrival from below stands at (3, 102) (got %s)" % [room.exits])
	check(not room.is_solid(Vector2i(1, 104)) and not room.is_solid(Vector2i(2, 104)) and room.is_solid(Vector2i(3, 104)),
			"the floor hole is cols 1-2")
	# Story 1.19 D6 (checked at story creation): column 3 under the top entry first meets solid under P.
	check(room.ground_below(&"up") == room.entry_position(&"spawn"), "ground_below(up) is P's spot: the fall from the top lands on P's ledge (got %s, P %s)" % [room.ground_below(&"up"), room.entry_position(&"spawn")])
	room.queue_free()
	await get_tree().process_frame


## Story 1.7 D5: killable enemies carry their room and cell, and a dive's killed cells are skipped.
func _test_killed_cells() -> void:
	var all := RoomLoader.load_room_from_path(DIR + "ok_min.txt")
	add_child(all)
	var walker: Crawler = null
	var hover: Crawler = null
	var lurker: Lurker = null
	for n in all.get_children():
		if n is Crawler:
			if n.hover:
				hover = n
			else:
				walker = n
		elif n is Lurker:
			lurker = n
	check(walker != null and walker.room_id == &"ok_min" and walker.cell == Vector2i(1, 5), "the walker knows its room and cell (got %s)" % [str([walker.room_id, walker.cell]) if walker else "none"])
	check(hover != null and hover.cell == Vector2i(4, 2), "...and so does the hoverer (got %s)" % (hover.cell if hover else "none"))
	check(lurker != null and not ("cell" in lurker), "a lurker is not killable, so it has no cell")
	var dive := DiveState.new()
	dive.mark_killed(&"ok_min", Vector2i(1, 5))
	var some := RoomLoader.load_room_from_path(DIR + "ok_min.txt", dive)
	add_child(some)
	var cells := some.get_children().filter(func(n: Node) -> bool: return n is Crawler).map(func(c: Crawler) -> Vector2i: return c.cell)
	check(cells == [Vector2i(4, 2)], "with that cell marked killed, the walker is skipped and the hoverer still built (got %s)" % [cells])
	check(some.get_children().any(func(n: Node) -> bool: return n is Lurker), "...and the lurker is still built")
	all.queue_free()
	some.queue_free()
	await get_tree().process_frame


## Story 1.11 D5: the index queries DevTools' --room= uses. They never push_error (the runner is
## the check for that), even for an invalid file.
func _test_index_queries() -> void:
	RoomLoader.add_root("res://tests/rooms")  # once: it walks swap/, input/ and dev_tools/ too
	# StringNames sort by address, so whether a plain sort() of these three happens to come out
	# alphabetical depends on when each was interned, not on the engine or this code: a warning,
	# never a FAIL (review of 1.11). The pair check below holds either way.
	var plain: Array[StringName] = [&"t_swap_b", &"m1_shaft", &"t_swap_a"]
	plain.sort()
	if plain == ([&"m1_shaft", &"t_swap_a", &"t_swap_b"] as Array[StringName]):
		push_warning("test_room_loader: a plain sort() of three StringNames came out alphabetical this run, so the pair check can't tell it from room_ids()' String sort")
	var ids := RoomLoader.room_ids()
	check(ids.has(&"m1_shaft") and ids.has(&"t_swap_a") and ids.has(&"t_swap_b") and ids.has(&"t_dev_room"), "room_ids() holds rooms/ and the added test rooms (got %s)" % [ids])
	var pairs_ok := true
	for i in ids.size() - 1:
		if not String(ids[i]) < String(ids[i + 1]):
			pairs_ok = false
	check(ids.size() >= 4 and pairs_ok, "...alphabetically, each id before the next as Strings (got %s)" % [ids])
	var m1 := RoomLoader.inspect(&"m1_shaft")
	check(m1.known and m1.entries == ([&"anchor_m1_1", &"anchor_m1_2", &"down", &"spawn", &"station_m1_top", &"up"] as Array[StringName]) and m1.errors.is_empty(),
			"inspect(m1_shaft): known, entries exactly anchor_m1_1, anchor_m1_2, down, spawn, station_m1_top, up (the entry objects sorted as Strings with the rest, Story 1.24), no errors (got %s)" % [m1])
	check(RoomLoader.inspect(&"t_dev_room").entries == ([&"anchor_t_dev_room_1", &"down", &"spawn", &"up"] as Array[StringName]), "inspect(t_dev_room): its anchor among the entries, read without building (got %s)" % [RoomLoader.inspect(&"t_dev_room")])
	check(RoomLoader.inspect(&"t_swap_b").entries == ([&"up"] as Array[StringName]), "inspect(t_swap_b): only up (no P) (got %s)" % [RoomLoader.inspect(&"t_swap_b")])
	check(RoomLoader.inspect(&"t_swap_a").entries == ([&"down", &"spawn"] as Array[StringName]), "inspect(t_swap_a): down and spawn (got %s)" % [RoomLoader.inspect(&"t_swap_a")])
	var nope := RoomLoader.inspect(&"nope")
	check(not nope.known and nope.entries.is_empty() and nope.errors.is_empty(), "inspect(nope): not known (got %s)" % [nope])
	var bad := RoomLoader.inspect(&"bad_edge_hole")
	check(bad.known and bad.entries.is_empty() and not bad.errors.is_empty() and bad.errors == _errors_of(DIR + "bad_edge_hole.txt"),
			"inspect(bad_edge_hole): known, no entries, validate()'s errors, and no push_error (got %s)" % [bad])


## Story 1.19 (AC6): the spike `^` parses, is recorded and drawn, its floor gets no rim, and only its
## bottom 8 px hurt. On the hazard test room tests/rooms/hazards/t_spikes.txt.
func _test_spikes() -> void:
	var path := DIR + "hazards/t_spikes.txt"
	check(RoomLegend.is_known("^") and "^" in RoomLegend.HAZARDS, "'^' is a known legend char and a hazard")
	check(_errors_of(path).is_empty(), "t_spikes validates clean (got %s)" % [_errors_of(path)])
	var room := RoomLoader.load_room_from_path(path)
	check(room != null, "t_spikes builds")
	if room == null:
		return
	add_child(room)
	var want_cells: Array[Vector2i] = [Vector2i(6, 12), Vector2i(7, 12), Vector2i(8, 12), Vector2i(9, 12)]
	var cells: Array = room.hazards.keys()
	cells.sort()
	check(cells == want_cells, "room.hazards holds the four spike cells (6-9, 12) (got %s)" % [cells])
	var sprites: Array = room.get_node("Hazards").get_children()
	var at := sprites.map(func(n: Node) -> Vector2: return (n as Sprite2D).position)
	check(sprites.size() == 4 and sprites.all(func(n: Node) -> bool: return n is Sprite2D and n.texture == preload("res://art/spike.png") and n.material == Fx.unshaded())
			and at == want_cells.map(func(c: Vector2i) -> Vector2: return room.cell_centre(c)),
			"each spike is a Sprite2D of art/spike.png at its cell centre, drawn with Fx.unshaded() so it reads in the dark (laptop feel check, 2026-11-22; got %s)" % [at])
	check(not room.is_solid(Vector2i(6, 12)), "a spike is not solid")
	var rims: Array = room.get_node("Rims").get_children().map(func(r: ColorRect) -> Vector2: return r.position)
	var spiked := [Vector2(96, 208), Vector2(112, 208), Vector2(128, 208), Vector2(144, 208)]
	check(not spiked.any(func(v: Vector2) -> bool: return v in rims), "the floor under the spikes gets no rim: it is not a ledge (rims %s)" % [rims])
	check(Vector2(80, 208) in rims and Vector2(160, 208) in rims, "...while the floor on either side of them does")
	# The hurt rect: the bottom 8 px of the cell (y 200..208 for row 12), never the top 8.
	check(room.touches_hazard(Rect2(100, 201, 4, 4)), "touches_hazard: a rect in the bottom 8 px of a spike cell fires")
	check(not room.touches_hazard(Rect2(100, 193, 4, 4)), "...a rect in its top 8 px does not (near-miss)")
	check(not room.touches_hazard(Rect2(100, 192, 4, 8)), "...nor one whose edge only meets the spikes' top at y 200")
	check(not room.touches_hazard(Rect2(84, 201, 12, 4)), "...nor one beside the run whose edge only meets it at x 96")
	check(room.touches_hazard(Rect2(84, 201, 13, 4)), "...one pixel further in, it fires")
	check(room.ground_below(&"up") == Vector2(184, 196) and room.ground_below(&"up") != room.entry_position(&"up"),
			"ground_below(up): the clean floor straight below the top entry, (11, 12) standing (got %s; entry %s)" % [room.ground_below(&"up"), room.entry_position(&"up")])
	check(room.ground_below(&"spawn") == room.entry_position(&"spawn"), "ground_below(spawn) is P's own spot (got %s)" % room.ground_below(&"spawn"))
	room.queue_free()
	await get_tree().process_frame


## D6: ground_below() falls back to the entry itself when the column ends on a spiked floor or in an
## open bottom. Inline rooms, written to user:// and loaded by path.
func _test_ground_below_fallbacks() -> void:
	var dir := "user://test_room_loader_tmp"
	DirAccess.make_dir_recursive_absolute(dir)
	var cases := {
		"t_fall_spiked": ["id=t_fall_spiked\nzone=dusk\nexits=up:t_fall_spiked@x2, down:t_fall_spiked@x5\n---\n##.####\n#.....#\n#.....#\n#.^...#\n#####.#\n",
				"the column ends on a spiked floor"],
		"t_fall_open": ["id=t_fall_open\nzone=dusk\nexits=up:t_fall_open@x5, down:t_fall_open@x5\n---\n#####.#\n#.....#\n#.....#\n#####.#\n",
				"the column ends in the open bottom"],
	}
	for id: String in cases:
		var path := dir.path_join(id + ".txt")
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(cases[id][0])
		f.close()
		var errors := _errors_of(path)
		var room := RoomLoader.load_room_from_path(path) if errors.is_empty() else null
		check(room != null, "%s validates and builds (got %s)" % [id, errors])
		if room != null:
			add_child(room)
			check(room.ground_below(&"up") == room.entry_position(&"up"), "ground_below(up) falls back to the entry itself when %s (got %s)" % [cases[id][1], room.ground_below(&"up")])
			room.queue_free()
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
	await get_tree().process_frame


## Story 1.22 D6: Room.floor_spot() keeps a spot on clean floor exactly and moves any other to the
## nearest clean standing spot, ties to the lower row index, then the lower column. Clean standing
## spots in this room: row 2 at x 40 / 56 (on the ledge), row 5 at x 24 / 40 / 72 / 104 (x 56 is
## a spike, x 88 is over the bottom opening).
func _test_floor_spot() -> void:
	var dir := "user://test_room_loader_tmp"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("t_floor_spot.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("id=t_floor_spot\nzone=dusk\nexits=up:t_floor_spot@x5, down:t_floor_spot@x5\n---\n#####.##\n#......#\n#......#\n#.##...#\n#......#\n#..^...#\n#####.##\n")
	f.close()
	var errors := _errors_of(path)
	var room := RoomLoader.load_room_from_path(path) if errors.is_empty() else null
	check(room != null, "t_floor_spot validates and builds (got %s)" % [errors])
	if room == null:
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(dir)
		return
	add_child(room)
	var cases := [
		[Vector2(24, 84), Vector2(24, 84), "a spot standing on clean floor is kept exactly (near-miss)"],
		[Vector2(21.3, 83.2), Vector2(21.3, 83.2), "...and so is one off the cell centre with the feet 0.8 px above the floor (float drift on a floor tick)"],
		[Vector2(24, 82), Vector2(24, 84), "feet 2 px above the floor float: moved onto it"],
		[Vector2(68, 36), Vector2(56, 36), "a centre hanging past the ledge's edge moves back onto the ledge"],
		[Vector2(56, 84), Vector2(40, 84), "standing over the ^ moves off it, the tie between x 40 and x 72 to the lower column"],
		[Vector2(40, 60), Vector2(40, 36), "mid-air between the ledge and the floor, the tie goes to the lower row index (the ledge)"],
		[Vector2(48, 20), Vector2(40, 36), "mid-air above the ledge, the tie between x 40 and x 56 goes to the lower column"],
		[Vector2(-30, 84), Vector2(24, 84), "outside the room, the nearest clean floor inside it"],
		[Vector2(88, 84), Vector2(72, 84), "over the bottom opening, the floor beside it"],
	]
	for c: Array in cases:
		var got: Vector2 = room.floor_spot(c[0])
		check(got == c[1], "floor_spot(%s): %s (want %s, got %s)" % [c[0], c[2], c[1], got])
	# Review of Story 1.22 (probed): far outside the room the squared distance is inf in 32 bits,
	# and inf is never nearer than anything; floor_spot() measures from the room's edge instead.
	var far: Vector2 = room.floor_spot(Vector2(1e25, 84))
	check(far == Vector2(104, 84), "floor_spot((1e25, 84)): a spot far beyond the room still moves to the nearest clean floor, (104, 84) (got %s)" % far)
	room.queue_free()
	DirAccess.remove_absolute(path)
	# Headroom (review of Story 1.22, probed): the body is 20 px tall, so a one-tile gap under a slab
	# is no place a cache can be touched. Row 4, between the slab (row 3) and the floor (row 5), is
	# such a gap (firing); the slab's top under the ceiling is two tiles high (near-miss).
	var gap_path := dir.path_join("t_floor_gap.txt")
	f = FileAccess.open(gap_path, FileAccess.WRITE)
	f.store_string("id=t_floor_gap\nzone=dusk\nexits=up:t_floor_gap@x6, down:t_floor_gap@x4\n---\n######.##\n#.......#\n#.......#\n#.####..#\n#.......#\n#.####..#\n#.......#\n#.......#\n####.####\n")
	f.close()
	errors = _errors_of(gap_path)
	var gap_room := RoomLoader.load_room_from_path(gap_path) if errors.is_empty() else null
	check(gap_room != null, "t_floor_gap validates and builds (got %s)" % [errors])
	if gap_room != null:
		add_child(gap_room)
		var in_gap := Vector2(56, 68)
		check(not gap_room.is_solid(Vector2i(3, 4)) and gap_room.is_solid(Vector2i(3, 5)) and gap_room.is_solid(Vector2i(3, 3)), "(firing premise) cell (3, 4) is open with floor below and a slab right above")
		check(gap_room.floor_spot(in_gap) == Vector2(56, 36), "floor_spot(%s): a one-tile gap under a slab has no headroom, so the spot moves to the nearest cell that has, the slab's top (56, 36) (got %s)" % [in_gap, gap_room.floor_spot(in_gap)])
		check(gap_room.is_solid(Vector2i(2, 0)) and not gap_room.is_solid(Vector2i(2, 1)), "(near-miss premise) above the slab's top at (2, 2) are one open cell and then the ceiling")
		check(gap_room.floor_spot(Vector2(40, 36)) == Vector2(40, 36), "floor_spot((40, 36)): a two-tile gap has headroom: the spot is kept (got %s)" % gap_room.floor_spot(Vector2(40, 36)))
		gap_room.queue_free()
	DirAccess.remove_absolute(gap_path)
	# AC6: a room with no clean standing cell returns pos. validate() lets none through (P needs a
	# floor, a down exit a clean stand cell), so this one is an up-only room floored with spikes.
	var none_path := dir.path_join("t_floor_none.txt")
	f = FileAccess.open(none_path, FileAccess.WRITE)
	f.store_string("id=t_floor_none\nzone=dusk\nexits=up:t_floor_none@x2\n---\n##.##\n#...#\n#^^^#\n#####\n")
	f.close()
	errors = _errors_of(none_path)
	var none_room := RoomLoader.load_room_from_path(none_path) if errors.is_empty() else null
	check(none_room != null, "t_floor_none validates and builds (got %s)" % [errors])
	if none_room != null:
		add_child(none_room)
		check(none_room.floor_spot(Vector2(40, 20)) == Vector2(40, 20), "floor_spot() in a room with no clean standing cell returns the spot it was given (got %s)" % none_room.floor_spot(Vector2(40, 20)))
		none_room.queue_free()
	DirAccess.remove_absolute(none_path)
	DirAccess.remove_absolute(dir)
	await get_tree().process_frame


## Story 1.24 (AC3, AC4, AC5): a persistent char is spawned with its header id, an entry kind's id
## is an entry of the room, and an anchor id works wherever `spawn` does. Then the two objects'
## own state: lit is the slot flag whose id is the object's id, and the sprite follows the flag.
## An inline room in user://: a station at (1, 2) beside P, an anchor at (3, 5) on the floor.
func _test_entry_objects() -> void:
	var dir := "user://test_room_loader_tmp"
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("t_entry_objs.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("id=t_entry_objs\nzone=dusk\nexits=up:t_entry_objs@x2, down:t_entry_objs@x5\nobj=anchor_t_eo_1@3,5\nobj=station_t_eo_top@1,2\n---\n##.####\n#.....#\n#SP...#\n###...#\n#.....#\n#..A..#\n#####.#\n")
	f.close()
	var errors := _errors_of(path)
	var room := RoomLoader.load_room_from_path(path) if errors.is_empty() else null
	check(room != null, "t_entry_objs validates and builds (got %s)" % [errors])
	if room == null:
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(dir)
		return
	Game.reset_for_tests()
	add_child(room)
	var want := {&"anchor_t_eo_1": Vector2i(3, 5), &"station_t_eo_top": Vector2i(1, 2)}
	check(room.objects == want and room.entry_objects == want, "room.objects and room.entry_objects hold both ids and cells (got %s, %s)" % [room.objects, room.entry_objects])
	var anchor: LanternAnchor = null
	var station: LiftStation = null
	for n in room.get_children():
		if n is LiftStation:
			station = n
		elif n is LanternAnchor:
			anchor = n
	check(anchor != null and anchor.id == &"anchor_t_eo_1" and anchor.position == room.cell_centre(Vector2i(3, 5)), "the A is a LanternAnchor with its header id at its cell's centre")
	check(station != null and station.id == &"station_t_eo_top" and station.position == room.cell_centre(Vector2i(1, 2)), "the S is a LiftStation with its header id at its cell's centre")
	check(RoomLegend.SPAWNS["A"].args == {} and RoomLegend.SPAWNS["S"].args == {}, "...and the legend's shared args are untouched: the id went into a merged copy")
	check(room.has_entry(&"anchor_t_eo_1") and room.has_entry(&"station_t_eo_top") and room.has_entry(&"spawn") and room.has_entry(&"up") and room.has_entry(&"down"),
			"has_entry knows the two objects beside spawn, up and down")
	check(not room.has_entry(&"anchor_nowhere") and not room.has_entry(&"") , "...and answers false for an unknown entry, with no assert (near-miss)")
	check(room.entry_cell(&"spawn") == Vector2i(2, 2) and room.entry_cell(&"up") == Vector2i(2, 1) and room.entry_cell(&"down") == Vector2i(4, 5)
			and room.entry_cell(&"anchor_t_eo_1") == Vector2i(3, 5) and room.entry_cell(&"station_t_eo_top") == Vector2i(1, 2),
			"entry_cell: the P cell, each exit's arrival cell, each object's own cell (got %s)" % [[room.entry_cell(&"spawn"), room.entry_cell(&"up"), room.entry_cell(&"down"), room.entry_cell(&"anchor_t_eo_1"), room.entry_cell(&"station_t_eo_top")]])
	check(room.entry_position(&"anchor_t_eo_1") == Vector2(56, 84) and room.entry_position(&"station_t_eo_top") == Vector2(24, 36),
			"entry_position: feet on the tile below the object's cell, the P formula (got %s, %s)" % [room.entry_position(&"anchor_t_eo_1"), room.entry_position(&"station_t_eo_top")])
	check(room.ground_below(&"anchor_t_eo_1") == room.entry_position(&"anchor_t_eo_1") and room.ground_below(&"station_t_eo_top") == room.entry_position(&"station_t_eo_top"),
			"ground_below of an entry object is its own spot: it stands on a floor")
	if anchor != null and station != null:
		var a_sprite := anchor.get_node(^"Sprite") as Sprite2D
		var s_sprite := station.get_node(^"Sprite") as Sprite2D
		check(a_sprite.material == Fx.unshaded() and s_sprite.material == Fx.unshaded() and a_sprite.hframes == 2 and s_sprite.hframes == 2,
				"both sprites are two frames drawn with Fx.unshaded(): an unlit one must read in the dark")
		check(is_equal_approx(anchor.position.y + a_sprite.position.y + a_sprite.texture.get_height() / 2.0, 6 * Room.TILE)
				and is_equal_approx(station.position.y + s_sprite.position.y + s_sprite.texture.get_height() / 2.0, 3 * Room.TILE),
				"...each with its bottom on the floor, the cell's bottom edge")
		check(not anchor.is_lit() and not station.is_lit() and a_sprite.frame == 0 and s_sprite.frame == 0, "(premise) a fresh slot: both cold, frame 0")
		check(anchor.collision_layer == 0 and anchor.collision_mask == 2 and not anchor.monitorable and station.collision_layer == 0 and station.collision_mask == 2 and not station.monitorable,
				"both see only the player (layer 0, mask 2) and are not monitorable")
		var lights := room.find_children("*", "PointLight2D", true, false)
		check(lights.is_empty() and anchor.find_children("*", "LightSource", true, false).is_empty() and not anchor.is_in_group(&"light_source") and not station.is_in_group(&"light_source"),
				"neither holds a PointLight2D or a LightSource: a lantern is a sprite, not a light (D10; got %d lights)" % lights.size())
		Game.slot.set_flag(&"anchor_t_eo_1")
		check(anchor.is_lit() and a_sprite.frame == 1 and not station.is_lit() and s_sprite.frame == 0, "the flag anchor_t_eo_1 lights that anchor (frame 1) and only it")
		Game.slot.set_flag(&"station_t_eo_top")
		check(station.is_lit() and s_sprite.frame == 1, "the flag station_t_eo_top lights the station: a LiftStation runs the anchor's _ready (frame %d)" % s_sprite.frame)
		Game.slot.reset()
		check(not anchor.is_lit() and a_sprite.frame == 0 and not station.is_lit() and s_sprite.frame == 0, "a reset (a new game, a load without them) turns both cold again with no rebuild: the sprite follows the signal")
		check(station.is_in_group(&"interactable") and not anchor.is_in_group(&"interactable") and station.has_method(&"can_interact") and station.has_method(&"interact"),
				"the station is an interactable (the group, can_interact(), interact()); a plain anchor is not")
	room.queue_free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
	Game.reset_for_tests()
	await get_tree().process_frame
