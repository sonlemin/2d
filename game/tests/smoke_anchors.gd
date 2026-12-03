extends Node
## Interact, lantern anchors and the Lift Station rest on the real World (Story 1.24, FR13, FR22,
## FR26–FR28, AR25): a touch lights a lantern and moves the dive's respawn point down, never up; a
## death respawns there with full HP; ↓ at the station heals, deposits the carried embers, starts a
## new dive there, rebuilds the room and writes the resume save; and the epic's loop on m1_shaft.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_anchors.gd
## Its own room, tests/rooms/anchors/t_anchors.txt. Each case builds its own World and frees it with
## reset_for_tests(), so no case meets another's flags, point or deposit. Slot saves stay unarmed
## except in the two save cases, which point the store at TMP and load slot 1 first.
## Frame maths (probed on 4.7.2, Story 1.24): an Area2D lists a teleported body two physics frames
## after the teleport, and the room's objects tick before the Player, so a touch is read STEP frames
## after place_at(). ↓ is real input: PlayerInput fires `interact` on the tick ↓ crosses 0.6, once
## it has sampled ↓ released, standing still on the floor.

const WorldScene := preload("res://scenes/world/world.tscn")
const FlareScene := preload("res://scenes/actors/flare.tscn")
const RoomHarness := preload("res://tests/room_harness.gd")
const Spec := preload("res://tests/spec.gd")
const TMP := "user://smoke_anchors_tmp"
const ROOM := &"t_anchors"
const STATION := &"station_t_anchors_top"
const ANCHOR_1 := &"anchor_t_anchors_1"
const ANCHOR_2 := &"anchor_t_anchors_2"
## A copy of t_anchors written under TMP, which one case rewrites while its World runs.
const BROKEN := &"t_rest_broken"
const BROKEN_STATION := &"station_t_rest_broken_top"
const WALKER_CELL := Vector2i(7, 18)
## Physics frames from a teleport to the tick after an anchor's poll has read it (see above).
const STEP := 4

## An interactable with no shape: in range when told so, and it counts its interacts. For the
## Player's pick among several (AC6), which one station per room can't show.
class Stub extends Node2D:
	var in_range := true
	var hits := 0

	func _ready() -> void:
		add_to_group(&"interactable")

	func can_interact(_body: Node2D) -> bool:
		return in_range

	func interact(_player: Node2D) -> void:
		hits += 1


## Counts the warnings that start with `prefix` (Game's "can't save" ones, as test_saves does;
## World's refused rest). A push_warning's text arrives as `code` (probed on 4.7.2); the mutex as in
## tests/runner.gd.
class Warnings extends Logger:
	var prefix := "Game: "
	var _lock := Mutex.new()
	var _count := 0

	func _log_error(_function: String, _file: String, _line: int, code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING or not code.begins_with(prefix):
			return
		_lock.lock()
		_count += 1
		_lock.unlock()

	func take() -> int:
		_lock.lock()
		var n := _count
		_count = 0
		_lock.unlock()
		return n


var _fail := 0
var _world: World
var _spawned: Array[Player] = []
var _spawned_at: Array[Vector2] = []
var _events: Array = []  # what the connected signals said, in order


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
	RoomLoader.add_root("res://tests/rooms/anchors")  # only this folder: tests/rooms holds a duplicate id on purpose
	var errors: Array = RoomLoader.inspect(ROOM).errors
	check(errors.is_empty(), "t_anchors validates (got %s)" % [errors])
	check(RoomLoader.inspect(ROOM).entries == ([ANCHOR_1, ANCHOR_2, &"down", &"spawn", STATION, &"up"] as Array[StringName]),
			"...and lists its station and two anchors among its entries (got %s)" % [RoomLoader.inspect(ROOM).entries])
	await test_touch_lights()
	await test_respawn_point()
	await test_points_that_are_replaced()
	await test_death()
	await test_interact()
	await test_nearest_interactable()
	await test_rest()
	await test_rest_banks_a_live_chain()
	await test_rest_own_tick()
	await test_after_rest()
	await test_cache_survives()
	await test_refused()
	await test_rest_entry_objects()
	await test_rest_refused_by_a_broken_room()
	await test_real_save()
	await test_failed_save()
	await test_standalone()
	await test_shaft_loop()
	Game.reset_for_tests()
	_wipe_tmp()
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


# --- Setup ----------------------------------------------------------------------------------------

func _wipe_tmp() -> void:
	# A run killed before its cleanup leaves the save cases' slot here, and the next run would load it.
	if not DirAccess.dir_exists_absolute(TMP):
		return  # get_files_at() on a missing folder prints an engine ERROR
	for f in DirAccess.get_files_at(TMP):
		DirAccess.remove_absolute(TMP.path_join(f))
	DirAccess.remove_absolute(TMP)


func _boot(room := ROOM, entry := &"spawn") -> void:
	_spawned.clear()
	_spawned_at.clear()
	_events.clear()
	_world = WorldScene.instantiate()
	_world.start_room = room
	_world.start_entry = entry
	_world.player_spawned.connect(_on_spawned)  # before add_child: the first spawn is inside it
	_world.room_entered.connect(_on_room_entered)
	_world.rested.connect(_on_rested)
	add_child(_world)
	await frames(2)  # two sampled ticks with every key up: ↓ is armed


func _free_world() -> void:
	for a in ["move_left", "move_right", "move_down"]:
		Input.action_release(a)
	for pair: Array in [[Game.slot.flag_set, _on_flag_set], [Game.slot.deposited_changed, _on_deposited], [Game.dive.respawn_changed, _on_respawn_changed],
			[Game.save_succeeded, _on_saved], [Game.save_failed, _on_save_failed]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	_world.queue_free()
	await get_tree().process_frame
	await frames(1)
	Game.reset_for_tests()


func _on_spawned(player: Player) -> void:
	_spawned.append(player)
	_spawned_at.append(player.position)
	_events.append(["spawned"])


func _on_room_entered(id: StringName) -> void:
	_events.append(["room_entered", id])
	for n in _room().get_children():
		if n is Lurker:
			n.set_physics_process(false)  # m1_shaft's: these cases are not about them


func _on_rested(id: StringName, n: int) -> void:
	_events.append(["rested", id, n])


# Methods, never lambdas: a lambda that captured a state object would leak it, and these are
# disconnected in _free_world().
func _on_flag_set(id: StringName, value: bool) -> void:
	_events.append(["flag", id, value])


func _on_deposited(n: int) -> void:
	_events.append(["deposited", n])


func _on_respawn_changed(room_id: StringName, entry: StringName) -> void:
	_events.append(["respawn", room_id, entry])


func _on_hp(hp: int) -> void:
	_events.append(["hp", hp])


func _on_saved(n: int) -> void:
	_events.append(["saved", n])


func _on_save_failed(n: int, _err: Error) -> void:
	_events.append(["save_failed", n])


## How many events of `kind` arrived.
func _count(kind: String) -> int:
	return _events.filter(func(e: Array) -> bool: return e[0] == kind).size()


func _p() -> Player:
	return _spawned[-1]


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _room() -> Room:
	return _world.current_room()


func _point() -> Array:
	return [Game.dive.respawn_room, Game.dive.respawn_entry]


## The anchor or station built on `id`'s cell in the current room, found by position: the node of
## an earlier build is freed by a rest or a respawn, so nothing holds one across a rebuild.
func _obj(id: StringName, room: Room = null) -> LanternAnchor:
	if room == null:
		room = _room()
	if not room.objects.has(id):
		return null  # another room than the case expects: its checks FAIL, never a script error
	var at := room.cell_centre(room.objects[id])
	for n in room.get_children():
		if n is LanternAnchor and not n.is_queued_for_deletion() and n.position == at:
			return n
	return null


func _frame_of(id: StringName) -> int:
	var o := _obj(id)
	return (o.get_node(^"Sprite") as Sprite2D).frame if o != null else -1


## The room's live walkers, by position (row, then column).
func _walkers() -> Array:
	var out := _room().get_children().filter(func(n: Node) -> bool: return n is Crawler and not n.hover and not n.is_queued_for_deletion())
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return out


func _hoverers() -> Array:
	var out := _room().get_children().filter(func(n: Node) -> bool: return n is Crawler and n.hover and not n.is_queued_for_deletion())
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return out


func _flares() -> Array:
	return get_tree().get_nodes_in_group(&"flare").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and n.is_inside_tree())


## Places the player standing on `id`'s cell and waits until its poll has read the touch.
func _stand_on(id: StringName) -> void:
	_p().place_at(_room().entry_position(id))
	await frames(STEP)
	var o := _obj(id)
	check(_p().is_on_floor() and o != null and o.overlaps_body(_p()), "(premise) standing on %s, inside its touch area" % id)


## A real ↓ press while standing still, held `hold` frames, then released and seen released.
func _press_down(hold := 3) -> void:
	Input.action_press("move_down")
	await frames(hold)
	Input.action_release("move_down")
	await frames(2)


func _await_respawn() -> void:
	var n := _spawned.size()
	for i in int((World.RESPAWN_DELAY + 1.0) * Engine.physics_ticks_per_second):
		if _spawned.size() > n:
			break
		await frames(1)
	check(_spawned.size() == n + 1, "(premise) the respawn came")


## The slot file as written, {} when it is missing or doesn't parse.
func _slot_file() -> Dictionary:
	var path := TMP.path_join("slot_1.json")
	var j := JSON.new()
	if not FileAccess.file_exists(path) or j.parse(FileAccess.get_file_as_string(path)) != OK or not j.get_data() is Dictionary:
		return {}
	return j.get_data()


# --- A touch lights ---------------------------------------------------------------------------------

## FR27: walking onto a cold anchor lights it, once, and does nothing else: no heal, no deposit.
func test_touch_lights() -> void:
	await _boot()
	var p := _p()
	check(not Game.slot.has_flag(ANCHOR_1) and not _obj(ANCHOR_1).is_lit() and _frame_of(ANCHOR_1) == 0 and _frame_of(STATION) == 0 and _point() == [&"", &""],
			"(premise) a fresh slot at P: the anchor and the station cold (frame 0), no respawn point: P does not touch the station")
	p.health.reset(2)
	Game.dive.add_carried(30)
	Game.slot.flag_set.connect(_on_flag_set)
	Game.slot.deposited_changed.connect(_on_deposited)
	# The anchor's ledge, two cells left of it; then a real walk onto it.
	p.place_at(Vector2(152, 132))
	await frames(STEP)
	check(p.is_on_floor() and not Game.slot.has_flag(ANCHOR_1), "(premise) on the anchor's ledge, two cells left of it: not yet lit")
	Input.action_press("move_right")
	var walked := 0
	for i in 90:
		await frames(1)
		walked += 1
		if Game.slot.has_flag(ANCHOR_1):
			break
	Input.action_release("move_right")
	var o := _obj(ANCHOR_1)
	check(Game.slot.has_flag(ANCHOR_1) and o.is_lit() and o.overlaps_body(p), "walking onto the cold anchor sets its flag, the object's own id (after %d ticks, at x %.1f)" % [walked, p.position.x])
	check(_events.filter(func(e: Array) -> bool: return e[0] == "flag") == [["flag", ANCHOR_1, true]], "...with flag_set once (got %s)" % [_events])
	check(_frame_of(ANCHOR_1) == 1 and _frame_of(ANCHOR_2) == 0 and _frame_of(STATION) == 0, "...its sprite goes from frame 0 to 1, and only its")
	await frames(30)
	check(_count("flag") == 1 and o.overlaps_body(p), "standing on for 30 more ticks emits nothing more (got %d flag_set)" % _count("flag"))
	check(p.health.hp == 2 and Game.dive.carried == 30 and Game.slot.deposited == 0 and _count("deposited") == 0 and _count("rested") == 0,
			"the touch neither heals nor deposits: HP 2, 30 carried, 0 deposited, no rest (FR27: respawn only; got HP %d, %d, %d)" % [p.health.hp, Game.dive.carried, Game.slot.deposited])
	check(_point() == [ROOM, ANCHOR_1], "...and the anchor is the respawn point (got %s)" % [_point()])
	await _free_world()


# --- The respawn point ------------------------------------------------------------------------------

## FR27, D5: each deeper object replaces the last; walking back onto a higher one changes nothing.
func test_respawn_point() -> void:
	await _boot()
	Game.dive.respawn_changed.connect(_on_respawn_changed)
	check(_point() == [&"", &""], "(premise) the dive has no respawn point")
	await _stand_on(STATION)
	check(_point() == [ROOM, STATION], "the station (row 3) is taken when the dive has no point (got %s)" % [_point()])
	check(not _world.offer_respawn(STATION) and not _world.offer_respawn(&"spawn"), "offering the point itself again, or P on the same row, is false: an equal row is not deeper")
	check(_world.offer_respawn(ANCHOR_1) and _point() == [ROOM, ANCHOR_1] and not _world.offer_respawn(STATION),
			"offer_respawn() of a deeper entry is true and moves the point; of a higher one, false (got %s)" % [_point()])
	await _stand_on(ANCHOR_1)
	check(_point() == [ROOM, ANCHOR_1], "anchor 1 (row 8) is deeper: it replaces the station (got %s)" % [_point()])
	await _stand_on(ANCHOR_2)
	check(_point() == [ROOM, ANCHOR_2], "anchor 2 (row 14) replaces anchor 1 (got %s)" % [_point()])
	await _stand_on(ANCHOR_1)
	check(_point() == [ROOM, ANCHOR_2], "back on anchor 1 the point stays anchor 2: a higher one never takes over (got %s)" % [_point()])
	await _stand_on(STATION)
	check(_point() == [ROOM, ANCHOR_2], "...and on the station too (got %s)" % [_point()])
	await frames(20)
	var moves := _events.filter(func(e: Array) -> bool: return e[0] == "respawn")
	check(moves == [["respawn", ROOM, STATION], ["respawn", ROOM, ANCHOR_1], ["respawn", ROOM, ANCHOR_2]], "respawn_changed fired exactly three times, though the offer is made on every touched tick (got %s)" % [moves])
	check(Game.slot.has_flag(STATION) and Game.slot.has_flag(ANCHOR_1) and Game.slot.has_flag(ANCHOR_2), "...and all three are lit")
	await _free_world()


## AC7: a point in another room is always replaced (rooms have no depth to compare until E4's
## map=), and so is a point in this room that the room does not list (a room edited since the
## save): it has no row to compare, and must never reach Room.entry_cell(), which asserts.
func test_points_that_are_replaced() -> void:
	await _boot()
	await _stand_on(ANCHOR_1)
	check(_point() == [ROOM, ANCHOR_1], "(premise) anchor 1 is the point")
	Game.dive.set_respawn(&"m1_shaft", &"anchor_m1_2")  # another room, and a far lower row (71 against 8)
	await frames(2)
	check(_point() == [ROOM, ANCHOR_1], "a point in another room is replaced by the anchor the player stands on, whatever its row (got %s)" % [_point()])
	Game.dive.set_respawn(ROOM, &"anchor_gone")
	check(not _room().has_entry(&"anchor_gone"), "(premise) a point in this room that the room does not list")
	await frames(2)
	check(_point() == [ROOM, ANCHOR_1], "...and so is a point in this room that the room does not list, with no script error (got %s)" % [_point()])
	# Near-miss: a listed, deeper point in this room is kept.
	Game.dive.set_respawn(ROOM, ANCHOR_2)
	await frames(2)
	check(_point() == [ROOM, ANCHOR_2], "(near-miss) a listed, deeper point in this room is kept while standing on anchor 1 (got %s)" % [_point()])
	await _free_world()


# --- A death ----------------------------------------------------------------------------------------

## FR13, AR25: a death respawns on the dive's point with full HP; enemies killed this dive stay dead
## and the rebuilt anchor reads lit from the flag.
func test_death() -> void:
	await _boot()
	await _stand_on(ANCHOR_2)
	check(_point() == [ROOM, ANCHOR_2], "(premise) anchor 2 is the point")
	var walkers := _walkers()
	check(walkers.size() == 1 and (walkers[0] as Crawler).cell == WALKER_CELL, "(premise) the room's one walker, built from cell %s" % WALKER_CELL)
	(walkers[0] as Crawler).die()
	check(Game.dive.is_killed(ROOM, WALKER_CELL), "(premise) the walker is killed this dive")
	_p().health.reset(1)
	var old_room := _room()
	_p().die()
	await _await_respawn()
	var want := _room().entry_position(ANCHOR_2)
	check(_room() != old_room and _spawned_at[-1] == want and want == Vector2(184, 228), "the new player stands on anchor 2's cell, Room.entry_position() = (184, 228), in a rebuilt room (got %s)" % _spawned_at[-1])
	check(_p().health.hp == Spec.MAX_HP, "...with full HP, Spec.MAX_HP (got %d)" % _p().health.hp)
	check(_world.last_safe_position() == _room().ground_below(ANCHOR_2) and _world.last_safe_position() == want, "...World's safe ground seeded on the anchor's floor (got %s)" % _world.last_safe_position())
	check(_walkers().is_empty(), "...the walker killed this dive is still dead (got %d walkers)" % _walkers().size())
	check(_obj(ANCHOR_2) != null and _obj(ANCHOR_2).is_lit() and _frame_of(ANCHOR_2) == 1 and _frame_of(ANCHOR_1) == 0, "...and the rebuilt anchor reads lit from the flag (frame 1), the untouched one cold")
	await frames(STEP)
	check(_point() == [ROOM, ANCHOR_2] and not _p().is_dead and _p().is_on_floor(), "the life goes on standing there, the point unchanged")
	await _free_world()


# --- Interact ---------------------------------------------------------------------------------------

## FR26, UX-DR118: ↓ rests only standing still inside the station's area, once per press.
func test_interact() -> void:
	await _boot()
	await _stand_on(STATION)
	check(_obj(STATION).can_interact(_p()), "(premise) in range: can_interact() is the touch area")
	Input.action_press("move_down")
	await frames(3)
	check(_count("rested") == 1, "↓ pressed while standing still inside the station's area rests once (got %d)" % _count("rested"))
	await frames(30)
	check(_count("rested") == 1 and _obj(STATION).can_interact(_p()), "holding ↓ on rests no more, though the player stands in the rebuilt station's area: one press, one rest (got %d)" % _count("rested"))
	Input.action_release("move_down")
	await frames(2)
	# Three cells left of the station, on the same ledge.
	_p().place_at(Vector2(24, 52))
	await frames(STEP)
	check(_p().is_on_floor() and not _obj(STATION).can_interact(_p()), "(premise) three cells away on the ledge: out of range")
	var fired := false
	Input.action_press("move_down")
	for i in 5:
		await frames(1)
		fired = fired or _p().input.interact
	Input.action_release("move_down")
	await frames(2)
	check(fired and _count("rested") == 1, "↓ three cells away fires the intent and does nothing (interact seen %s, rested %d)" % [fired, _count("rested")])
	# Running through the area with ↓: not standing still, so the intent never fires.
	await _stand_on(STATION)
	fired = false
	var in_range := true
	Input.action_press("move_right")
	Input.action_press("move_down")
	for i in 3:
		await frames(1)
		fired = fired or _p().input.interact
		in_range = in_range and _obj(STATION).can_interact(_p())
	Input.action_release("move_right")
	Input.action_release("move_down")
	await frames(2)
	check(in_range and not fired and _count("rested") == 1, "↓ with move_right held, inside the area, does nothing (in range %s, interact seen %s, rested %d)" % [in_range, fired, _count("rested")])
	# A fresh press, standing still again, rests: the three refusals above were not a dead key.
	await _stand_on(STATION)
	await _press_down()
	check(_count("rested") == 2, "(control) a fresh ↓ standing still on the station rests again (got %d)" % _count("rested"))
	await _free_world()


## AC6: the Player runs the nearest interactable in range by position, a tie to the lower x, then
## the lower y, never group order. Stubs with no shape, added in the order that group order would
## get wrong. Offsets of 8 px keep each sum inside one float binade, so the ties are exact.
func test_nearest_interactable() -> void:
	await _boot()
	var p := _p()
	check(not _obj(STATION).can_interact(p), "(premise) at P the station is out of range")
	var at := p.global_position
	var mk := func(offset: Vector2) -> Stub:
		var stub := Stub.new()
		stub.position = at + offset
		_room().add_child(stub)
		return stub
	var hits := func(stubs: Array) -> Array:
		return stubs.map(func(st: Stub) -> int: return st.hits)
	# Nearest: the farther one is first in the group.
	var far: Stub = mk.call(Vector2(40, 0))
	var near: Stub = mk.call(Vector2(16, 0))
	await _press_down()
	check(hits.call([far, near]) == [0, 1] and _count("rested") == 0, "↓ runs the nearest interactable in range, not the first in the group (hits far %d, near %d)" % [far.hits, near.hits])
	# A nearer one that is out of range is skipped.
	var out: Stub = mk.call(Vector2(4, 0))
	out.in_range = false
	await _press_down()
	check(hits.call([far, near, out]) == [0, 2, 0], "...and one that answers can_interact() false is skipped, however near (got %s)" % [hits.call([far, near, out])])
	near.in_range = false
	far.in_range = false
	# A tie in distance goes to the lower x: the higher x is first in the group.
	var right: Stub = mk.call(Vector2(8, 0))
	var left: Stub = mk.call(Vector2(-8, 0))
	check(p.global_position == at and at.distance_squared_to(right.position) == at.distance_squared_to(left.position), "(premise) two stubs at exactly the same distance, left and right")
	await _press_down()
	check(hits.call([right, left]) == [0, 1] and p.global_position == at, "a tie goes to the lower x (hits right %d, left %d)" % [right.hits, left.hits])
	right.in_range = false
	left.in_range = false
	# A tie in distance and x goes to the lower y: the higher y is first in the group.
	var below: Stub = mk.call(Vector2(0, 8))
	var above: Stub = mk.call(Vector2(0, -8))
	check(at.distance_squared_to(below.position) == at.distance_squared_to(above.position) and below.position.x == above.position.x, "(premise) two stubs at the same distance and the same x, above and below")
	await _press_down()
	check(hits.call([below, above]) == [0, 1] and p.global_position == at, "...then to the lower y (hits below %d, above %d)" % [below.hits, above.hits])
	below.in_range = false
	above.in_range = false
	# None in range: nothing happens.
	var fired := false
	Input.action_press("move_down")
	for i in 4:
		await frames(1)
		fired = fired or p.input.interact
	Input.action_release("move_down")
	await frames(2)
	check(fired and hits.call([far, near, out, right, left, below, above]) == [0, 2, 0, 0, 1, 0, 1] and _count("rested") == 0, "with none in range ↓ fires the intent and nothing happens (got %s)" % [hits.call([far, near, out, right, left, below, above])])
	await _free_world()


# --- The rest ---------------------------------------------------------------------------------------

## FR28, AR25, D7: heal → deposit → a new dive at this station → the rebuild → `rested`.
func test_rest() -> void:
	await _boot()
	await _stand_on(ANCHOR_2)
	(_walkers()[0] as Crawler).die()
	_room().spawn(FlareScene, Vector2(120, 40), {radius = 80.0, velocity = Vector2.ZERO})
	var p := _p()
	p.health.reset(2)
	Game.dive.add_carried(30)
	await _stand_on(STATION)
	var before := Game.slot.deposited
	check(p.health.hp == 2 and Game.dive.carried == 30 and Game.dive.is_killed(ROOM, WALKER_CELL) and _walkers().is_empty() and _flares().size() == 1 and _point() == [ROOM, ANCHOR_2],
			"(premise) HP 2, 30 carried, the walker killed, a flare burning, the point at anchor 2 (the station is higher: standing on it changed nothing)")
	var old_room := _room()
	var chain := p.chain
	var health := p.health
	_events.clear()
	p.health.changed.connect(_on_hp)
	Game.slot.deposited_changed.connect(_on_deposited)
	Game.dive.respawn_changed.connect(_on_respawn_changed)
	await _press_down()
	check(p.health.hp == Spec.MAX_HP, "the rest heals to Spec.MAX_HP (got %d)" % p.health.hp)
	check(Game.slot.deposited == before + 30 and Game.dive.carried == 0, "...deposits the 30 carried: deposited up by 30, carried 0 (got %d, %d)" % [Game.slot.deposited, Game.dive.carried])
	check(_walkers().size() == 1 and (_walkers()[0] as Crawler).cell == WALKER_CELL and not Game.dive.is_killed(ROOM, WALKER_CELL), "...the killed walker is back: a rest starts a new dive")
	check(_flares().is_empty(), "...no flare burns: they went with the old room (got %d)" % _flares().size())
	check(_point() == [ROOM, STATION], "...and the respawn point is the station, whatever it was (got %s)" % [_point()])
	check(_room() != old_room and not is_instance_valid(old_room), "the room is a new Room instance, the old one freed")
	check(_events == [["hp", Spec.MAX_HP], ["deposited", before + 30], ["respawn", &"", &""], ["respawn", ROOM, STATION], ["room_entered", ROOM], ["rested", STATION, 30]],
			"the order, read from the signals: heal, deposit, the dive reset, the new point, room_entered once, then rested(station, 30) (got %s)" % [_events])
	check(_spawned.size() == 1 and get_tree().get_first_node_in_group("player") == p and p.chain == chain and p.health == health,
			"the Player node survives the rest: no player_spawned, the same node, chain and health objects")
	var want := _room().entry_position(STATION)
	check(p.position.distance_to(want) < 1.0 and p.velocity.length() < 1.0 and p.is_on_floor() and not p.input.is_locked(), "...standing on the station's cell %s, still, input not locked (at %s, velocity %s)" % [want, p.position, p.velocity])
	check(_obj(STATION).is_lit() and _frame_of(STATION) == 1 and _frame_of(ANCHOR_2) == 1, "...the rebuilt station and the anchor lit")
	# A rest with nothing carried still heals, resets, rebuilds and announces; n is 0.
	p.health.reset(3)
	_events.clear()
	var second_room := _room()
	await _press_down()
	check(_events == [["hp", Spec.MAX_HP], ["respawn", &"", &""], ["respawn", ROOM, STATION], ["room_entered", ROOM], ["rested", STATION, 0]] and _room() != second_room and Game.slot.deposited == before + 30,
			"a rest with nothing carried still heals, starts a new dive, rebuilds and emits rested(station, 0): no deposited_changed (got %s)" % [_events])
	await _free_world()


## AC9 step 2: a live chain is banked first, as at an exit, so its embers are deposited with the
## rest. In the air, or the Player's own floor tick would have banked it already (↓ only fires on
## the floor, where the chain is 0: this is the backstop for a rest called any other way).
func test_rest_banks_a_live_chain() -> void:
	await _boot()
	var p := _p()
	Game.slot.deposited_changed.connect(_on_deposited)
	p.place_at(Vector2(120, 100))  # open air under the top ledge
	for i in 3:
		p.chain.add_hit()
	var held := p.chain.held
	# is_on_floor() still holds the last tick's answer here; the room says the spot is open air.
	check(p.chain.count == 3 and held > 0 and Game.dive.carried == 0 and not _room().is_solid(Vector2i(7, 6)) and not _room().is_solid(Vector2i(7, 7)),
			"(premise) placed in open air with a live chain of 3 holding %d embers, nothing carried" % held)
	_events.clear()
	_world.rest(STATION)
	await frames(2)
	check(_events.has(["rested", STATION, held]) and Game.slot.deposited == held and Game.dive.carried == 0 and p.chain.count == 0 and p.chain.held == 0,
			"a rest with a live chain banks it first: its %d embers are deposited with the rest, chain 0 (got %d deposited, %d carried, events %s)" % [held, Game.slot.deposited, Game.dive.carried, _events])
	await _free_world()


# --- The rest's own tick ----------------------------------------------------------------------------

## AC9: rest() only claims the swap; the whole rest runs at the end of the frame, after the rest of
## the tick it was called in.
func test_rest_own_tick() -> void:
	await _boot()
	var walker := _walkers()[0] as Crawler
	_world.rest(STATION)
	walker.die()  # the same frame, as a swing later in the Player's tick would
	check(Game.dive.is_killed(ROOM, WALKER_CELL) and _count("rested") == 0, "(premise) a kill marked right after rest() is called, before the rest has run")
	await frames(2)
	check(_count("rested") == 1 and not Game.dive.is_killed(ROOM, WALKER_CELL) and _walkers().size() == 1, "an enemy killed in the same frame, after rest() was called, is back after it (rested %d, walkers %d)" % [_count("rested"), _walkers().size()])
	# A death in the rest of the tick: no rest at all.
	var p := _p()
	p.health.reset(2)
	Game.dive.add_carried(30)
	Game.slot.set_difficulty(&"hard")  # so the death's cost is plain: the 30 are lost, never a cache
	_events.clear()
	var room := _room()
	_world.rest(STATION)
	p.die()
	await frames(3)
	check(_count("rested") == 0 and _count("room_entered") == 0 and _room() == room, "a player that dies right after rest() is called gets no rest: no rested, no rebuild")
	check(Game.slot.deposited == 0 and p.health.hp == 2, "...nothing deposited and not healed (got %d deposited, HP %d)" % [Game.slot.deposited, p.health.hp])
	check(Game.dive.carried == 0 and _world.last_death_cost().get("carried_lost") == 30, "...the death took its normal course: the Hard tier lost the 30 carried (got %s)" % [_world.last_death_cost()])
	await _await_respawn()
	check(_p() != p and _p().health.hp == Spec.MAX_HP and _point() == [ROOM, STATION], "...and respawns as after any death, at the dive's point (the station, from the first rest)")
	_events.clear()
	_world.rest(STATION)
	await frames(2)
	check(_count("rested") == 1, "(control) the swap is not left claimed: a rest after the respawn works")
	await _free_world()


# --- After the rest ---------------------------------------------------------------------------------

## The epic's sentence (D6): after a rest at the top station, touching an already-lit deeper anchor
## makes it the respawn point again.
func test_after_rest() -> void:
	await _boot()
	await _stand_on(ANCHOR_1)
	await _stand_on(STATION)
	await _press_down()
	check(_count("rested") == 1 and _point() == [ROOM, STATION] and Game.slot.has_flag(ANCHOR_1), "(premise) rested at the station with anchor 1 lit: the point is the station")
	Game.slot.flag_set.connect(_on_flag_set)
	await _stand_on(ANCHOR_1)
	check(_point() == [ROOM, ANCHOR_1], "touching the lit anchor 1 makes it the point again (got %s)" % [_point()])
	check(_count("flag") == 0 and _frame_of(ANCHOR_1) == 1, "...with no new flag_set: it was already lit")
	_p().die()
	await _await_respawn()
	check(_spawned_at[-1] == _room().entry_position(ANCHOR_1), "a death then respawns at anchor 1 (got %s)" % _spawned_at[-1])
	await _free_world()


# --- The cache survives a rest ----------------------------------------------------------------------

## AR13: a rest never touches the Ember Cache; the rebuild spawns it again.
func test_cache_survives() -> void:
	var spot := Vector2(152, 132)  # anchor 1's ledge, clean floor away from the station
	Game.dive.add_carried(9)
	Game.slot.apply_death(Game.dive, 0, ROOM, spot)
	await _boot()
	var caches := _room().get_children().filter(func(n: Node) -> bool: return n is EmberCache)
	check(caches.size() == 1 and caches[0].position == spot and Game.slot.cache_amount == 9, "(premise) the slot's cache of 9 stands in the room at %s" % spot)
	var old: Node = caches[0] if caches.size() == 1 else null
	await _stand_on(STATION)
	await _press_down()
	caches = _room().get_children().filter(func(n: Node) -> bool: return n is EmberCache and not n.is_queued_for_deletion())
	check(_count("rested") == 1 and caches.size() == 1 and caches[0] != old and caches[0].position == spot, "after the rest a cache stands there again, a new node in the rebuilt room (got %d)" % caches.size())
	check(Game.slot.has_cache() and Game.slot.cache_amount == 9 and Game.slot.cache_room == ROOM and Game.slot.deposited == 0, "...the slot's cache untouched: 9 embers, none deposited (got %d, %d deposited)" % [Game.slot.cache_amount, Game.slot.deposited])
	await _free_world()


# --- Refused ----------------------------------------------------------------------------------------

## rest() and offer_respawn() do nothing while dead, with a swap pending, or for an entry the room
## does not list.
func test_refused() -> void:
	await _boot()
	Game.dive.add_carried(30)
	_p().health.reset(2)
	_events.clear()
	Game.dive.respawn_changed.connect(_on_respawn_changed)
	Game.slot.deposited_changed.connect(_on_deposited)
	# An unknown entry.
	_world.rest(&"station_nowhere")
	check(not _world.offer_respawn(&"anchor_nowhere"), "offer_respawn() of an entry the room does not list is false")
	await frames(2)
	check(_events.is_empty() and Game.dive.carried == 30 and _p().health.hp == 2, "...and neither it nor rest() of one changes anything (got %s)" % [_events])
	# A swap pending: an exit crossing claimed it earlier in the frame.
	_world.enter_room(ROOM, &"up")
	_world.rest(STATION)
	check(not _world.offer_respawn(ANCHOR_1), "offer_respawn() with a swap pending is false")
	await frames(2)
	check(_events == [["room_entered", ROOM]] and Game.dive.carried == 30 and _p().health.hp == 2 and _point() == [&"", &""], "rest() with a swap pending does nothing: only the pending swap's room_entered (got %s)" % [_events])
	# Two rests in one frame: the first claims the swap.
	_events.clear()
	_world.rest(STATION)
	_world.rest(STATION)
	await frames(2)
	check(_count("rested") == 1 and _count("room_entered") == 1, "a second rest() in the same frame is ignored: one rest (got %s)" % [_events])
	# Dead.
	Game.dive.add_carried(30)
	Game.slot.set_difficulty(&"easy")  # the death keeps the carried embers, so a deposit would show
	_p().die()
	_events.clear()
	var deposited := Game.slot.deposited
	_world.rest(STATION)
	check(not _world.offer_respawn(ANCHOR_2), "offer_respawn() while the player is dead is false")
	await frames(3)
	check(_events.is_empty() and Game.slot.deposited == deposited and Game.dive.carried == 30 and _point() == [ROOM, STATION], "rest() while dead does nothing: no signal, nothing deposited, the point unchanged (got %s)" % [_events])
	await _await_respawn()
	await _free_world()


## Code review of 1.24 (sonlm, 2026-12-03): rest() takes one of the room's entry objects only.
## `spawn`, `up` and `down` are entries too (has_entry() is true for them), and a rest at `up` would
## write a resume point in the top opening. An anchor is an entry object: it stands on a floor.
func test_rest_entry_objects() -> void:
	await _boot()
	Game.dive.add_carried(30)
	_p().health.reset(2)
	_events.clear()
	Game.dive.respawn_changed.connect(_on_respawn_changed)
	Game.slot.deposited_changed.connect(_on_deposited)
	for entry: StringName in [&"spawn", &"up", &"down"]:
		check(_room().has_entry(entry) and not _room().entry_objects.has(entry), "(premise) '%s' is an entry of the room and no entry object" % entry)
		_world.rest(entry)
		await frames(2)
		check(_events.is_empty() and Game.dive.carried == 30 and Game.slot.deposited == 0 and _p().health.hp == 2 and _point() == [&"", &""],
				"rest('%s') does nothing: no signal, 30 carried, 0 deposited, HP 2, no point (got %s)" % [entry, _events])
	_world.rest(ANCHOR_1)
	await frames(2)
	check(_events.has(["rested", ANCHOR_1, 30]) and Game.slot.deposited == 30 and _p().health.hp == Health.MAX and _point() == [ROOM, ANCHOR_1],
			"(near-miss) rest() of an anchor's id rests there: an anchor is an entry object (got %s)" % [_events])
	await _free_world()


## Code review of 1.24 (sonlm, 2026-12-03): a room that can't be built again refuses the rest
## before anything changes (it was healed, deposited, the dive emptied, then the player killed by
## the swap's backstop with no save). The room is a copy of t_anchors under TMP, rewritten without
## its station's obj= line while World stands in it, as an edited file under a debug run would be.
func test_rest_refused_by_a_broken_room() -> void:
	var warnings := Warnings.new()
	warnings.prefix = "World: no rest"
	OS.add_logger(warnings)
	DirAccess.make_dir_recursive_absolute(TMP)
	var path := TMP.path_join("%s.txt" % BROKEN)
	var whole := FileAccess.get_file_as_string("res://tests/rooms/anchors/t_anchors.txt").replace(String(ROOM), String(BROKEN))
	var broken := whole.replace("obj=%s@4,3\n" % BROKEN_STATION, "")
	_write(path, whole)
	RoomLoader.add_root(TMP)
	check(RoomLoader.inspect(BROKEN).errors.is_empty() and BROKEN_STATION in RoomLoader.inspect(BROKEN).entries and broken != whole,
			"(premise) the copy validates and lists its station (got %s)" % [RoomLoader.inspect(BROKEN).errors])
	await _boot(BROKEN)
	var p := _p()
	p.health.reset(2)
	Game.dive.add_carried(30)
	Game.dive.respawn_changed.connect(_on_respawn_changed)
	Game.slot.deposited_changed.connect(_on_deposited)
	await _stand_on(BROKEN_STATION)
	_write(path, broken)
	check(not RoomLoader.inspect(BROKEN).errors.is_empty(), "(premise) rewritten, the file no longer validates (got %s)" % [RoomLoader.inspect(BROKEN).errors])
	_events.clear()
	warnings.take()
	await _press_down()
	check(_events.is_empty() and p.health.hp == 2 and Game.dive.carried == 30 and Game.slot.deposited == 0,
			"↓ at the station of a room that no longer loads is no rest: no signal, HP 2, 30 carried, 0 deposited (got HP %d, %d, %d, %s)" % [p.health.hp, Game.dive.carried, Game.slot.deposited, _events])
	check(not p.is_dead and _spawned.size() == 1 and _point() == [BROKEN, BROKEN_STATION] and is_instance_valid(_obj(BROKEN_STATION)),
			"...the player lives, the old room stands and the point is as the touch left it (got %s)" % [_point()])
	check(warnings.take() == 1, "...with one warning")
	# The swap was released, so with the file whole again the next ↓ rests.
	_write(path, whole)
	await _press_down()
	check(_events.has(["rested", BROKEN_STATION, 30]) and p.health.hp == Health.MAX and Game.slot.deposited == 30 and Game.dive.carried == 0,
			"...and once the file is whole the next ↓ rests: the swap was released (got %s)" % [_events])
	OS.remove_logger(warnings)
	await _free_world()
	DirAccess.remove_absolute(path)


# --- A real save ------------------------------------------------------------------------------------

## FR29: the rest writes the resume save: the station as the resume point, the deposit, the new
## dive and the lit ids. A fresh World after a load wakes the player on the station.
func test_real_save() -> void:
	DirAccess.make_dir_recursive_absolute(TMP)
	Game.store.dir = TMP
	Game.load_slot(1)
	await _boot()
	Game.save_succeeded.connect(_on_saved)
	Game.save_failed.connect(_on_save_failed)
	await _stand_on(ANCHOR_1)
	await _stand_on(ANCHOR_2)
	check(_slot_file().is_empty(), "lighting a lantern saves nothing (D4): no slot file yet")
	Game.dive.add_carried(30)
	await _stand_on(STATION)
	_events.clear()
	await _press_down()
	check(_count("rested") == 1 and _count("saved") == 1 and _count("save_failed") == 0, "(premise) one rest, one save_succeeded (got %s)" % [_events])
	# find() is -1 for an event that never came, which is "before" everything: each must be there.
	var built := _events.find(["room_entered", ROOM])
	var saved := _events.find(["saved", 1])
	var rested := _events.find(["rested", STATION, 30])
	check(built >= 0 and built < saved and saved < rested, "...the save after the rebuild and before `rested` (got %s)" % [_events])
	var file := _slot_file()
	var slot: Dictionary = file.get("slot", {})
	check(slot.get("resume_room") == "t_anchors" and slot.get("resume_entry") == "station_t_anchors_top", "the file's resume point is the room and the station (got '%s' / '%s')" % [slot.get("resume_room"), slot.get("resume_entry")])
	check(slot.get("deposited") == 30.0, "...its deposited is 30 (got %s)" % [slot.get("deposited")])
	check(file.get("dive") == {"carried": 0.0, "respawn_room": "t_anchors", "respawn_entry": "station_t_anchors_top"}, "...its dive holds 0 carried at the station (got %s)" % [file.get("dive")])
	check(slot.get("flags") == ["anchor_t_anchors_1", "anchor_t_anchors_2", "station_t_anchors_top"], "...and the lit ids are under flags, sorted (got %s)" % [slot.get("flags")])
	check(Game.slot.resume_room == ROOM and Game.slot.resume_entry == STATION, "...and the slot's resume point in memory moved with the file")
	await _free_world()
	check(not Game.slot.has_flag(STATION) and Game.slot.deposited == 0, "(premise) reset: nothing lit or deposited in memory")
	Game.store.dir = TMP
	check(Game.load_slot(1) == SaveStore.Found.USABLE, "(premise) the slot loads")
	await _boot(&"m1_shaft")  # the loaded point wins over the start room
	check(_room().id == ROOM and _spawned_at[-1] == _room().entry_position(STATION), "a fresh World after the load wakes the player on the station's cell (room %s, at %s)" % [_room().id, _spawned_at[-1]])
	check(_frame_of(STATION) == 1 and _frame_of(ANCHOR_1) == 1 and _frame_of(ANCHOR_2) == 1 and Game.slot.deposited == 30 and Game.dive.carried == 0, "...with the station and both anchors lit, 30 deposited, 0 carried")
	await _free_world()
	_wipe_tmp()


# --- A failed save ----------------------------------------------------------------------------------

## D8: a save that fails changes nothing else: memory stays the truth, and play goes on.
func test_failed_save() -> void:
	var warnings := Warnings.new()
	OS.add_logger(warnings)
	DirAccess.make_dir_recursive_absolute(TMP)
	Game.store.dir = TMP
	Game.load_slot(1)
	await _boot()
	Game.save_succeeded.connect(_on_saved)
	Game.save_failed.connect(_on_save_failed)
	var p := _p()
	p.health.reset(2)
	Game.dive.add_carried(30)
	await _stand_on(STATION)
	Game.store.dir = TMP.path_join("missing")
	_events.clear()
	warnings.take()
	await _press_down()
	Game.store.dir = TMP
	check(_count("save_failed") == 1 and _count("saved") == 0 and warnings.take() == 1, "a rest whose save fails: one save_failed and one warning (got %s)" % [_events])
	check(_count("rested") == 1 and Game.slot.deposited == 30 and Game.dive.carried == 0 and p.health.hp == Spec.MAX_HP and _point() == [ROOM, STATION],
			"...the deposit, the heal and the new dive stay in memory, and `rested` still fires (got %d deposited, HP %d)" % [Game.slot.deposited, p.health.hp])
	check(Game.slot.resume_room == &"" and _slot_file().is_empty(), "...the slot's resume point did not move: no file holds it")
	var x := p.position.x
	Input.action_press("move_right")
	await frames(12)
	Input.action_release("move_right")
	check(not get_tree().paused and not p.is_dead and not p.input.is_locked() and p.position.x > x + 4.0, "...and play goes on: not paused, alive, walking (x %.1f -> %.1f)" % [x, p.position.x])
	OS.remove_logger(warnings)
	await _free_world()
	_wipe_tmp()


# --- A standalone room ------------------------------------------------------------------------------

## D13: under RoomHarness (a world stub with no commands) an anchor still lights, and ↓ at the
## station does nothing, with no script error (the runner fails on one).
func test_standalone() -> void:
	var h := RoomHarness.build(self, ROOM)
	var p: Player = h.player
	var room: Room = h.room
	await frames(2)
	check(not h.world.has_method(&"offer_respawn") and not h.world.has_method(&"rest"), "(premise) the harness' world stub has neither command")
	p.health.reset(2)
	Game.dive.add_carried(30)
	p.place_at(room.entry_position(ANCHOR_1))
	await frames(STEP)
	var anchor := _obj(ANCHOR_1, room)
	check(Game.slot.has_flag(ANCHOR_1) and anchor.is_lit() and (anchor.get_node(^"Sprite") as Sprite2D).frame == 1, "standalone: an anchor the player stands on lights")
	check(Game.dive.respawn_room == &"" and Game.dive.respawn_entry == &"", "...and nothing else happens: no respawn point without World (got %s)" % [[Game.dive.respawn_room, Game.dive.respawn_entry]])
	p.place_at(room.entry_position(STATION))
	await frames(STEP)
	var station := _obj(STATION, room) as LiftStation
	check(station != null and station.can_interact(p) and Game.slot.has_flag(STATION), "(premise) standing on the station, in range, and it lit by touch")
	var fired := false
	Input.action_press("move_down")
	for i in 4:
		await frames(1)
		fired = fired or p.input.interact
	Input.action_release("move_down")
	await frames(2)
	check(fired, "(premise) ↓ fired the interact intent")
	check(p.health.hp == 2 and Game.dive.carried == 30 and Game.slot.deposited == 0 and is_instance_valid(station) and station.get_parent() == room and room.is_inside_tree() and not room.is_queued_for_deletion(),
			"standalone: ↓ at the station does nothing: HP 2, 30 carried, 0 deposited, the room and its station still standing (got HP %d, %d, %d)" % [p.health.hp, Game.dive.carried, Game.slot.deposited])
	RoomHarness.free_all(h)
	await get_tree().process_frame
	await frames(1)
	Game.reset_for_tests()


# --- The epic's loop, on the real shaft (AC15) --------------------------------------------------------

func test_shaft_loop() -> void:
	await _boot(&"m1_shaft")
	var p := _p()
	Game.slot.flag_set.connect(_on_flag_set)
	check(_point() == [&"", &""] and not Game.slot.has_flag(&"station_m1_top"), "(premise) m1_shaft at P: no point, the station cold")
	# From P over the station.
	Input.action_press("move_right")
	for i in 90:
		await frames(1)
		if Game.slot.has_flag(&"station_m1_top"):
			break
	Input.action_release("move_right")
	await frames(2)
	check(Game.slot.has_flag(&"station_m1_top") and _frame_of(&"station_m1_top") == 1 and _point() == [&"m1_shaft", &"station_m1_top"], "walking right from P lights the station and makes it the point (at x %.1f; got %s)" % [p.position.x, _point()])
	# Onto the first anchor's ledge.
	await _stand_on(&"anchor_m1_1")
	check(Game.slot.has_flag(&"anchor_m1_1") and _point() == [&"m1_shaft", &"anchor_m1_1"], "on anchor_m1_1's ledge: lit, and the point (got %s)" % [_point()])
	# An enemy killed and a chain banked.
	var hoverers := _hoverers()
	check(hoverers.size() == 36, "(premise) the shaft's 36 hoverers")
	var killed: Vector2i = (hoverers[0] as Crawler).cell
	(hoverers[0] as Crawler).die()
	for i in 3:
		p.chain.add_hit()
	p.chain.break_chain()
	var carried := Game.dive.carried
	check(carried > 0 and Game.dive.is_killed(&"m1_shaft", killed), "(premise) an enemy killed and a chain banked: %d carried" % carried)
	# Through the floor hole (columns 1-2), which loops to the top.
	_events.clear()
	p.place_at(Vector2(32, 1620))
	for i in 180:
		await frames(1)
		if _count("room_entered") > 0 and p.is_on_floor():
			break
	check(_count("room_entered") == 1 and p.is_on_floor() and p.position.distance_to(_room().entry_position(&"spawn")) < 8.0, "falling through the floor hole arrives at the top and lands on the start ledge (at %s)" % p.position)
	check(_hoverers().size() == 35 and Game.dive.carried == carried and _point() == [&"m1_shaft", &"anchor_m1_1"], "(premise) the same dive: the enemy still dead, the embers carried, the point anchor_m1_1")
	# To the station, and ↓.
	Input.action_press("move_right")
	for i in 90:
		await frames(1)
		if _obj(&"station_m1_top").can_interact(p):
			break
	Input.action_release("move_right")
	await frames(3)
	check(_obj(&"station_m1_top").can_interact(p) and p.is_on_floor(), "(premise) walked to the station, standing in its area (x %.1f)" % p.position.x)
	_events.clear()
	await _press_down()
	check(_events.has(["rested", &"station_m1_top", carried]), "↓ at the station rests: rested(station_m1_top, %d) (got %s)" % [carried, _events])
	check(_hoverers().size() == 36 and not Game.dive.is_killed(&"m1_shaft", killed), "...the enemy is back (got %d hoverers)" % _hoverers().size())
	check(Game.dive.carried == 0 and Game.slot.deposited == carried, "...the carried embers are deposited (got %d carried, %d deposited)" % [Game.dive.carried, Game.slot.deposited])
	check(_point() == [&"m1_shaft", &"station_m1_top"], "...and the point is station_m1_top (got %s)" % [_point()])
	# The lit anchor, touched again.
	_events.clear()
	await _stand_on(&"anchor_m1_1")
	check(_point() == [&"m1_shaft", &"anchor_m1_1"] and _count("flag") == 0, "anchor_m1_1, already lit, is touched again and is the point again, with no new flag_set (got %s)" % [_point()])
	await _free_world()
