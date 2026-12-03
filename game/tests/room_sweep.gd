extends RefCounted
## The pure room sweeps (Story 1.10 D2): fairness and link checks over parsed room files, so a
## layout change can never quietly break a guarantee (AR50). Every function is static and pure
## over a grid (Array[String], RoomLoader.parse()'s rows) and header facts, and returns errors as
## "<id>: <what>" with 0-based grid rows and columns. smoke_rooms and smoke_bot run them over
## every file under res://rooms; test_room_sweep proves each one on inline grids.
## A helper, not a test (no test_/smoke_ prefix), and no class_name, like spec.gd:
##   const RoomSweep := preload("res://tests/room_sweep.gd")

const Spec := preload("res://tests/spec.gd")
const ROOT := "res://rooms"
## D11, the 1.7 review ("arriving from below can land next to an enemy"): no enemy spawns within
## this many cells (Chebyshev) of a down entry's stand cell. 3 cells is 48 px, about 1.9 s of
## walker travel at 25 px/s: time to see it and step or slash before it reaches you.
const ARRIVAL_CLEAR_CELLS := 3
## D9: a cling wall needs this many rows of open fall beside it, so a cling setup never lands.
const CLING_ROWS := 6

static var _exit_re := RegEx.create_from_string("^(up|down):([a-z][a-z0-9_]*)@x(\\d{1,4})$")
static var _obj_re := RegEx.create_from_string("^([a-z][a-z0-9_]*)@(\\d{1,4}),(\\d{1,4})$")
static var _cling_re := RegEx.create_from_string("^(\\d{1,4})-(\\d{1,4})$")


## Every *.txt under `root`, subfolders included, sorted by path. Empty when `root` can't be
## opened: the caller's sentinels (at least one file, m1_shaft among them) turn that into a FAIL.
static func room_files(root := ROOT) -> Array[String]:
	var out: Array[String] = []
	_walk(root, out)
	out.sort()
	return out


static func _walk(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_walk(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.get_extension() == "txt":
			out.append(dir_path.path_join(file))


## D3: rooms under <root>/dev/ (the perf scene, 1.12) are validated only: never swept, never
## botted, never in the fairness checks. They still count for unique ids and links.
static func is_dev(path: String, root := ROOT) -> bool:
	return path.begins_with(root.path_join("dev") + "/")


## The header facts the sweeps read, from RoomLoader.parse(). Lenient: a malformed exit, obj or
## cling line is skipped here, since validate() has already reported it as a FAIL.
## {id, path, grid, spine, exits: [{side, target, col}], objs: Array[String], clings: Array[Vector2i],
## entry_cells: Array[Vector2i], entry_ids: Array[String]}. `entry_cells` (Story 1.24): the cell of
## each `obj=` line whose grid char is an entry kind (an anchor, a station), in header order: where
## a respawn can put the player; `entry_ids` are those lines' ids, index for index (the entry a room
## with no `P` and no exit is loaded at). A cell outside the grid or past a short row is skipped:
## record() also runs on files that failed validation.
static func record(path: String, parsed: Dictionary) -> Dictionary:
	var exits := []
	var objs: Array[String] = []
	var entry_cells: Array[Vector2i] = []
	var entry_ids: Array[String] = []
	var grid: Array = parsed.grid
	var spine := false
	for h: Dictionary in parsed.header:
		match h.key:
			"spine":
				spine = h.value == "true"
			"exits":
				for part: String in h.value.split(",", false):
					var m := _exit_re.search(part.strip_edges())
					if m != null:
						exits.append({side = m.get_string(1), target = m.get_string(2), col = m.get_string(3).to_int()})
			"obj":
				var m := _obj_re.search(h.value)
				if m != null:
					objs.append(m.get_string(1))
					var cell := Vector2i(m.get_string(2).to_int(), m.get_string(3).to_int())
					if cell.y < grid.size() and cell.x < String(grid[cell.y]).length() \
							and RoomLegend.is_entry(String(grid[cell.y])[cell.x]):
						entry_cells.append(cell)
						entry_ids.append(m.get_string(1))
	return {id = path.get_file().get_basename(), path = path, grid = parsed.grid, spine = spine,
			exits = exits, objs = objs, clings = cling_stretches(parsed.header), entry_cells = entry_cells, entry_ids = entry_ids}


## The `cling=<from>-<to>` stretches (D6) as Vector2i(from, to), rows inclusive, in header order.
static func cling_stretches(header: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h: Dictionary in header:
		if h.key != "cling":
			continue
		var m := _cling_re.search(h.value)
		if m != null and m.get_string(1).to_int() < m.get_string(2).to_int():
			out.append(Vector2i(m.get_string(1).to_int(), m.get_string(2).to_int()))
	return out


## D5: a row r in 1..h−1 where some inner column (1..w−2) is solid, is not a hazard, and has two
## cells above it that are neither solid nor a hazard: somewhere to land and stand (the body is
## 20 px tall, so a one-cell notch is no ledge; RoomLoader.down_entry_cell() uses the same rule).
## test_room_loader's definition, plus the hazards (a floor covered in spikes is never a ledge)
## and the headroom.
static func ledge_rows(grid: Array[String], hazards: Array[String]) -> Array[int]:
	var out: Array[int] = []
	for r in range(1, grid.size()):
		for c in range(1, grid[r].length() - 1):
			var cell := Vector2i(c, r)
			if RoomLoader.solid_at(grid, cell) and not _is_hazard(grid, cell, hazards) \
					and _open(grid, cell + Vector2i.UP, hazards) and _open(grid, cell + Vector2i(0, -2), hazards):
				out.append(r)
				break
	return out


## Neither solid nor a hazard (outside the grid counts as open: row 0's ceiling is above it).
static func _open(grid: Array[String], cell: Vector2i, hazards: Array[String]) -> bool:
	return not RoomLoader.solid_at(grid, cell) and not _is_hazard(grid, cell, hazards)


## D5: the rows a fall can end safely on: every ledge row, and every row of a declared cling
## stretch (you can cling anywhere in one). Sorted, no repeats.
static func safe_rows(grid: Array[String], stretches: Array[Vector2i], hazards: Array[String]) -> Array[int]:
	var seen := {}
	for r in ledge_rows(grid, hazards):
		seen[r] = true
	for s in stretches:
		for r in range(s.x, s.y + 1):
			seen[r] = true
	var out: Array[int] = []
	out.assign(seen.keys())
	out.sort()
	return out


## D5, FR57: in a spine room, no fall between consecutive safe rows is over `max_rows`
## (Spec.LEDGE_FALL_MAX in rows: 1.5 s at 210 px/s). FR57 is any fall, so with an up exit the
## fall from the top (row 0) to the first safe row counts, and with a down exit the fall from the
## last safe row to the floor, whatever room is on the other side (review 2026-11-19).
## `exits`: [{side, ...}] as record() gives them.
static func spine_gap_errors(id: String, grid: Array[String], stretches: Array[Vector2i], hazards: Array[String], max_rows: int, exits := []) -> Array[String]:
	var errors: Array[String] = []
	var rows := safe_rows(grid, stretches, hazards)
	if rows.is_empty():
		# A sentinel: with no safe row there is no gap to measure, and nothing to land on.
		errors.append("%s: a spine room with no ledge or cling stretch to land on" % id)
		return errors
	var sides := exits.map(func(e: Dictionary) -> String: return e.side)
	if "up" in sides and rows[0] > max_rows:
		errors.append("%s: the fall from the top entry to row %d is %d rows, over %d" % [id, rows[0], rows[0], max_rows])
	if "down" in sides and grid.size() - rows[-1] > max_rows:
		errors.append("%s: the fall from row %d out of the down exit is %d rows, over %d" % [id, rows[-1], grid.size() - rows[-1], max_rows])
	for i in range(1, rows.size()):
		var gap := rows[i] - rows[i - 1]
		if gap > max_rows:
			errors.append("%s: the fall from row %d to row %d is %d rows, over %d (no ledge or cling stretch between)" % [id, rows[i - 1], rows[i], gap, max_rows])
	return errors


## D5: the fall out of a spine room's down exit into a spine target counts too: from the last safe
## row to the floor (h − row), plus the target's first safe row. A missing target is
## link_errors()'s to report. `rooms_by_id`: id -> record() (the swept rooms only).
static func exit_fall_errors(rooms_by_id: Dictionary, hazards: Array[String], max_rows: int) -> Array[String]:
	var errors: Array[String] = []
	var ids := rooms_by_id.keys()
	ids.sort()
	for id: String in ids:
		var rec: Dictionary = rooms_by_id[id]
		if not rec.spine:
			continue
		for e: Dictionary in rec.exits:
			if e.side != "down" or not rooms_by_id.has(e.target) or not rooms_by_id[e.target].spine:
				continue
			var target: Dictionary = rooms_by_id[e.target]
			var mine := safe_rows(rec.grid, rec.clings, hazards)
			var theirs := safe_rows(target.grid, target.clings, hazards)
			if mine.is_empty() or theirs.is_empty():
				continue  # a spine room with nowhere to land fails spine_gap_errors' sentinel
			var gap: int = (rec.grid.size() - mine[-1]) + theirs[0]
			if gap > max_rows:
				errors.append("%s: the fall from row %d out of the down exit into %s's row %d is %d rows, over %d" % [id, mine[-1], e.target, theirs[0], gap, max_rows])
	return errors


## D6, GDD Narrow stretch: in every row of a declared cling stretch, every maximal run of open
## (non-solid) cells is Spec.NARROW_MIN..NARROW_MAX wide, so the walls are always in reach.
static func stretch_width_errors(id: String, grid: Array[String], stretches: Array[Vector2i]) -> Array[String]:
	var errors: Array[String] = []
	for s in stretches:
		for r in range(s.x, mini(s.y, grid.size() - 1) + 1):
			var c := 0
			var w := grid[r].length()
			while c < w:
				if RoomLoader.solid_at(grid, Vector2i(c, r)):
					c += 1
					continue
				var start := c
				while c < w and not RoomLoader.solid_at(grid, Vector2i(c, r)):
					c += 1
				var run := c - start
				if run < Spec.NARROW_MIN or run > Spec.NARROW_MAX:
					errors.append("%s: cling row %d has an open run %d wide at columns %d-%d; a narrow stretch is %d-%d wide" % [id, r, run, start, c - 1, Spec.NARROW_MIN, Spec.NARROW_MAX])
	return errors


## D7, GDD Sequence Breaking ("every pit of hazards has a ledge or wall to cling to within a
## 210 px/s fall of 1.5 s"): every hazard cell that can be fallen onto (the cell above it is not
## solid) has a safe row in the `max_rows` rows above it.
static func hazard_pit_errors(id: String, grid: Array[String], stretches: Array[Vector2i], hazards: Array[String], max_rows: int) -> Array[String]:
	var errors: Array[String] = []
	if hazards.is_empty():
		return errors
	var rows := safe_rows(grid, stretches, hazards)
	for r in grid.size():
		for c in grid[r].length():
			if not grid[r][c] in hazards or (r > 0 and RoomLoader.solid_at(grid, Vector2i(c, r - 1))):
				continue
			if not rows.any(func(s: int) -> bool: return s >= r - max_rows and s <= r - 1):
				errors.append("%s: the hazard at (%d, %d) has no ledge or cling stretch in the %d rows above it" % [id, c, r, max_rows])
	return errors


## D4: room ids (file base names) and obj ids are unique across files. `files`: [{path, objs}],
## every file including dev rooms. An obj id repeated inside one file is validate()'s error.
static func duplicate_id_errors(files: Array[Dictionary]) -> Array[String]:
	var errors: Array[String] = []
	var room_at := {}  # id -> first path
	var obj_at := {}  # obj id -> first path
	for f in files:
		var path: String = f.path
		var id := path.get_file().get_basename()
		if room_at.has(id):
			errors.append("room id '%s' is in both %s and %s" % [id, room_at[id], path])
		else:
			room_at[id] = path
		var mine := {}
		for o: String in f.objs:
			if mine.has(o):
				continue
			mine[o] = true
			if obj_at.has(o):
				errors.append("obj id '%s' is in both %s and %s" % [o, obj_at[o], path])
			else:
				obj_at[o] = path
	return errors


## D4: every exit target is a room, and has the entry the crossing arrives at: a down exit arrives
## at the target's up entry, an up exit at its down entry (World._on_exit_reached; a swap into a
## room without it push_errors and cancels). A room outside rooms/dev/ never leads into one:
## release exports exclude rooms/dev/ and the sweeps skip it (review 2026-11-19).
## `rooms_by_id`: id -> {exits, path}, every file (a record with no path is not a dev room).
static func link_errors(rooms_by_id: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var ids := rooms_by_id.keys()
	ids.sort()
	for id: String in ids:
		var from_dev := is_dev(rooms_by_id[id].get("path", ""))
		for e: Dictionary in rooms_by_id[id].exits:
			if not rooms_by_id.has(e.target):
				errors.append("%s: %s exit targets '%s', which is no room" % [id, e.side, e.target])
				continue
			if not from_dev and is_dev(rooms_by_id[e.target].get("path", "")):
				errors.append("%s: %s exit targets '%s', a dev room (never exported, never swept)" % [id, e.side, e.target])
			var entry := "up" if e.side == "down" else "down"
			if not rooms_by_id[e.target].exits.any(func(t: Dictionary) -> bool: return t.side == entry):
				errors.append("%s: %s exit arrives at %s's %s entry, but %s has no %s exit" % [id, e.side, e.target, entry, e.target, entry])
	return errors


## D11 (option A, sonlm 2026-11-18): no enemy spawns within `clear_cells` (Chebyshev) of the cell a
## player arriving from below stands on (RoomLoader.down_entry_cell), so nothing walks into them
## before they can act. A room with no down exit has no such arrival.
static func arrival_errors(id: String, grid: Array[String], exits: Array, clear_cells: int) -> Array[String]:
	var errors: Array[String] = []
	for e: Dictionary in exits:
		if e.side != "down":
			continue
		var stand := RoomLoader.down_entry_cell(grid, e.col)
		if stand == RoomLoader.NO_CELL:
			continue  # validate() reports a down exit with no floor beside it
		for r in range(maxi(stand.y - clear_cells, 0), mini(stand.y + clear_cells, grid.size() - 1) + 1):
			for c in range(maxi(stand.x - clear_cells, 0), mini(stand.x + clear_cells, grid[r].length() - 1) + 1):
				if _is_enemy(grid[r][c]):
					errors.append("%s: arriving from below at (%d, %d), a '%s' spawns at (%d, %d), within %d cells" % [id, stand.x, stand.y, grid[r][c], c, r, clear_cells])
	return errors


## Where a test player starts in a room (smoke_rooms, D3): `spawn` when the grid has a `P`, else
## `up`, else `down`, else the first entry object (Story 1.24: an anchor or a station is an entry
## too), else "" (nothing to stand at).
static func start_entry(rec: Dictionary) -> StringName:
	for row: String in rec.grid:
		if row.contains(RoomLegend.SPAWN):
			return &"spawn"
	for e: Dictionary in rec.exits:
		if e.side == "up":
			return &"up"
	if not rec.exits.is_empty():
		return &"down"
	return StringName(rec.entry_ids[0]) if not rec.entry_ids.is_empty() else &""


## Story 1.24 D12: arrival_errors()'s rule for a second kind of arrival. A respawn puts the player
## on an anchor's or a station's cell (record()'s `entry_cells`), and no enemy may spawn within
## `clear_cells` (Chebyshev) of one. Spawn cells only: the sweep is static, so it never sees where
## a walker walks or a hoverer drifts to afterwards (m1_shaft's hoverer on `anchor_m1_2`'s row was
## measured by hand, Story 1.24's Completion Notes).
static func respawn_errors(id: String, grid: Array[String], entry_cells: Array, clear_cells: int) -> Array[String]:
	var errors: Array[String] = []
	for cell: Vector2i in entry_cells:
		for r in range(maxi(cell.y - clear_cells, 0), mini(cell.y + clear_cells, grid.size() - 1) + 1):
			for c in range(maxi(cell.x - clear_cells, 0), mini(cell.x + clear_cells, grid[r].length() - 1) + 1):
				if _is_enemy(grid[r][c]):
					errors.append("%s: respawning at (%d, %d), a '%s' spawns at (%d, %d), within %d cells" % [id, cell.x, cell.y, grid[r][c], c, r, clear_cells])
	return errors


## D9: where a cling escape starts: falling beside a wall face with CLING_ROWS rows of empty cells
## next to it (two columns, so the 10 px body fits; no spawn char, since a crawler there would knock
## the player off). Left-facing walls first (D9's 1-tile left wall comes first in m1_shaft), then
## right-facing, each by row then column. {cell: the first open cell beside the wall, side: -1 for a
## wall on the left, 1 on the right}, or {} when the room has none.
static func cling_wall(grid: Array[String]) -> Dictionary:
	for side in [-1, 1]:
		for r in range(1, grid.size() - CLING_ROWS):
			for c in grid[r].length():
				var clear := true
				for k in CLING_ROWS:
					var row := r + k
					clear = clear and RoomLoader.solid_at(grid, Vector2i(c, row)) \
							and _empty(grid, Vector2i(c - side, row)) and _empty(grid, Vector2i(c - 2 * side, row))
				if clear:
					return {cell = Vector2i(c - side, r), side = side}
	return {}


static func _empty(grid: Array[String], cell: Vector2i) -> bool:
	return cell.y >= 0 and cell.y < grid.size() and cell.x >= 0 and cell.x < grid[cell.y].length() \
			and grid[cell.y][cell.x] == RoomLegend.EMPTY


## c, h and L are enemies. A persistent kind (the anchor `A`, the station `S`, Story 1.24) is not.
static func _is_enemy(ch: String) -> bool:
	return RoomLegend.SPAWNS.has(ch) and not RoomLegend.SPAWNS[ch].get("persistent", false)


static func _is_hazard(grid: Array[String], cell: Vector2i, hazards: Array[String]) -> bool:
	return cell.y >= 0 and cell.y < grid.size() and cell.x >= 0 and cell.x < grid[cell.y].length() \
			and grid[cell.y][cell.x] in hazards
