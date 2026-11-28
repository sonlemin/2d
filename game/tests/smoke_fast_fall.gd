extends Node
## "Down in the air means down" (experiment 2026-11-28, sonlm; spec-down-in-air-fast-fall): with ↓
## held at 0.6 tilt or more, a fall uses full gravity up to 330 px/s and a pogo hit bounces at
## −210 px/s; with ↓ released every M1 number is unchanged. One case per row of the spec's matrix,
## on tests/rooms/moves/t_fast_fall.txt, plus the flash cap (NFR8): two counted pogo hits stay at
## least Spec.POGO_GAP_MIN of real time apart after a short bounce. Three cases hold it: the re-arm
## itself (after a hit taken with ↓ held no swing starts for 20 real ticks; a normal bounce re-arms
## on the cooldown, as M1), the first-contact rebound to a neighbour on the same row, and the
## review's late, deep hit at a capped chain, where the grown pogo box never leaves the row (a
## sweep of timings, each on a fresh room).
## The numbers are the GDD's, as literals: never the tuning values under test.
## The hoverers are held still on their cells: their drift (at most 26 px/s) is not what keeps two
## hits apart, the bounce is, and a still pair makes the reach and the gap the same every run.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_fast_fall.gd

const RoomHarness := preload("res://tests/room_harness.gd")
const Spec := preload("res://tests/spec.gd")
const ROOM := "res://tests/rooms/moves/t_fast_fall.txt"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]
const FAST_MAX := 330.0  ## px/s: GDD Movement "Fast fall": "max 330 px/s"
const FALL_MAX := 210.0  ## px/s: GDD Movement "Gravity": "max fall 210 px/s"
const G_TICK := 15.0  ## px/s a tick of full gravity adds: GDD Movement "900 px/s²" at 60 ticks/s
const FLOAT_TICK := 9.0  ## px/s a tick of the fall's float adds: GDD Movement "×0.6 falling"
const SHORT_BOUNCE := -210.0  ## px/s: GDD Attack "with ↓ held when the hit lands, −210 px/s"
const BOUNCE := -300.0  ## px/s: GDD Attack "A hit bounces you up at −300 px/s"
const JUMP := -330.0  ## px/s: GDD Movement "Jump": "−330 px/s"
const CLING_GRACE := 1.0  ## s: GDD Wall cling: "paused, 1.0 s per chain (a pogo hit refills it)"
const FALL_X := 264.0  ## column 16's centre: open from row 1 to the floor, 48 px clear of every hoverer and 39 px (a dash) clear of the wall
const TOP_Y := 24.0  ## row 1's centre
const STAND_Y := 356.0  ## standing on the floor (row 23's top, body centre 12 px above it)
const REARM_TICKS := 20  ## real ticks: GDD Attack "Short bounce": "the next attack can start 20 ticks, 1/3 s, later at the earliest"
const WALL_X := 330.0  ## the body touching the right wall (column 21), as smoke_player_input places it

var _fail := 0
var _parts: Dictionary
var _room: Room
var _player: Player
var _low_hp := 0  # the lowest HP any case saw: a bank-heal at a later landing must not hide a touch
var _pairs: Array = []  # [[left, right], …] by row
var _singles: Array[Crawler] = []


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	_parts = RoomHarness.build_from_path(self, ROOM)
	_room = _parts.room
	_player = _parts.player
	await frames(2)
	_low_hp = _player.health.hp
	_player.health.changed.connect(func(hp: int) -> void: _low_hp = mini(_low_hp, hp))
	_hold_hoverers()
	await test_fall_speeds()
	await test_release_decay()
	await test_short_bounce()
	await test_bounce_and_rise()
	await test_jump_rise()
	await test_floor()
	await test_wall()
	await test_wall_jump()
	await test_dash()
	await test_lock()
	await test_rearm()
	await test_flash_gap(0)
	await test_flash_gap(19)
	check(_low_hp == Spec.MAX_HP and not _player.is_dead, "no case touched a hoverer's body: every hit above was a pogo hit (lowest hp of the run %d/%d; a 20-link landing bank-heals, so the end's hp alone would hide one touch)" % [_low_hp, Spec.MAX_HP])
	_release_all()
	Game.clock.clear()
	Game.reset_for_tests()
	RoomHarness.free_all(_parts)
	await frames(2)
	await test_deep_hit_sweep()  # after the room above is gone: each trial builds its own at the origin
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


## Teleport the player and snap the camera.
func place(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	_parts.camera.snap()


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## Ends a case: stands the player on the floor of the empty column (never a fall from where the
## case ended, which may be straight above another case's hoverers) and lets a hitstop and the
## landing settle. Standing breaks the chain, as any landing does.
func _land() -> void:
	_release_all()
	place(Vector2(FALL_X, STAND_Y))
	for i in 30:
		await frames(1)
		if _player.is_on_floor():
			break
	Game.clock.clear()
	await frames(4)


## Sorted by row, then column, never by group order: rows 6 and 12 hold a pair; 8, 14, 16 and 19 a single.
func _hold_hoverers() -> void:
	var all: Array[Crawler] = []
	for n in _room.get_children():
		if n is Crawler and n.hover:
			n.set_physics_process(false)
			n.position.x = n._home.x
			all.append(n)
	all.sort_custom(func(a: Crawler, b: Crawler) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	var ok := all.size() == 8
	if ok:
		_pairs = [[all[0], all[1]], [all[3], all[4]]]
		_singles = [all[2], all[5], all[6], all[7]]
		for pair: Array in _pairs:
			ok = ok and pair[0].position.y == pair[1].position.y and is_equal_approx(pair[1].position.x - pair[0].position.x, 48.0)
	check(ok, "setup: eight hoverers held still, two pairs 48 px apart on one row each and four singles (got %d)" % all.size())


## 1 while a hoverer is still in the room, 0 once a hit has freed it. Untyped: a freed object passed
## to a typed parameter is a script error on 4.7.2.
func _alive(c) -> int:
	return int(is_instance_valid(c) and not c.is_queued_for_deletion())


## The velocity after each of the next `n` ticks.
func _fall(n: int) -> Array[float]:
	var out: Array[float] = []
	for i in n:
		await frames(1)
		out.append(_player.velocity.y)
	return out


## How many leading values of `got` follow `first`, `first + step`, … capped at `cap`.
func _follows(got: Array[float], first: float, step: float, cap: float) -> int:
	for i in got.size():
		if not is_equal_approx(got[i], minf(first + step * i, cap)):
			return i
	return got.size()


## Matrix "Fast fall": ↓ at 0.6 or more falls at full gravity to 330 px/s; under it, the M1 fall.
## From rest the first tick is at full gravity either way (the float starts once falling).
func test_fall_speeds() -> void:
	_release_all()
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	var slow := await _fall(30)
	check(_follows(slow, G_TICK, FLOAT_TICK, FALL_MAX) == 30 and is_equal_approx(slow[29], FALL_MAX),
			"no ↓: the fall floats (+%.0f px/s a tick) and tops at %.0f px/s, as in M1 (30 ticks; ends %.1f)" % [FLOAT_TICK, FALL_MAX, slow[29]])
	Input.action_press("move_down")
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	var fast := await _fall(30)
	check(_follows(fast, G_TICK, G_TICK, FAST_MAX) == 30 and is_equal_approx(fast[21], FAST_MAX) and fast[20] < FAST_MAX,
			"↓ held: the fall is at full gravity (+%.0f px/s a tick) and tops at %.0f px/s on tick 22 (ends %.1f)" % [G_TICK, FAST_MAX, fast[29]])
	Input.action_press("move_down", 0.59)
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	var under := await _fall(3)
	Input.action_press("move_down", 0.6)
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	var at := await _fall(3)
	check(is_equal_approx(under[2], G_TICK + 2.0 * FLOAT_TICK) and is_equal_approx(at[2], 3.0 * G_TICK),
			"↓ at 0.59 tilt still floats, at 0.6 it falls fast: a stick must lean past about 37° below level, and a full diagonal (0.71) counts as Down (after 3 ticks %.1f / %.1f px/s)" % [under[2], at[2]])
	await _land()


## Matrix "Release mid-fall": from 330 px/s the speed drops by gravity each tick to 210, then stays.
func test_release_decay() -> void:
	Input.action_press("move_down")
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	await frames(24)
	var top := _player.velocity.y
	Input.action_release("move_down")
	var got := await _fall(16)
	var first := 0
	while first < got.size() and is_equal_approx(got[first], FAST_MAX):
		first += 1
	var tail: Array[float] = got.slice(first)
	var steps := 0  # ticks from the first drop until it is at 210
	while steps < tail.size() and tail[steps] > FALL_MAX + 0.01:
		steps += 1
	var low: float = got.min()
	var even := true  # every drop is one tick of gravity
	for i in steps:
		even = even and is_equal_approx(tail[i], FAST_MAX - G_TICK * (i + 1))
	check(is_equal_approx(top, FAST_MAX) and first <= 2 and tail.size() >= 12 and even
			and steps + 1 == 8 and tail.slice(steps).all(func(v: float) -> bool: return is_equal_approx(v, FALL_MAX)),
			"↓ released at %.0f px/s: the speed drops %.0f px/s a tick and is at %.0f on the 8th tick, never in one (first drop after %d ticks; on tick %d)" % [top, G_TICK, FALL_MAX, first, steps + 1])
	check(is_equal_approx(low, FALL_MAX), "...and never goes under %.0f px/s (lowest %.1f)" % [FALL_MAX, low])
	await _land()


## Drops the player onto `target` with Attack pressed all the time, and returns what the hit's tick
## showed: {hit, v, y, links, dash, cling, hitstop, frame}. The dash is spent and the cling grace
## run down first, so `dash` and `cling` show the refill; `hitstop` is the Clock's request, read
## when the hit's tick ends.
func _pogo(target: Crawler, down: bool, above := 60.0) -> Dictionary:
	_release_all()
	place(target.global_position + Vector2(0.0, -above))
	await frames(2)  # in the air first: on a floor the first swing would be a slash
	if down:
		Input.action_press("move_down")
	_player._can_dash = false
	_player._cling_left = 0.2
	var rec := {hit = false, v = 0.0, y = 0.0, links = 0, dash = false, cling = 0.0, hitstop = false, frame = 0}
	var on_hit := func() -> void:
		rec.hit = true
		rec.v = _player.velocity.y
		rec.y = _player.global_position.y
		rec.links = _player.chain.count
		rec.dash = _player._can_dash
		rec.cling = _player._cling_left
		rec.frame = Engine.get_physics_frames()
	_player.pogo_hit.connect(on_hit)
	for i in 90:
		if i % 2 == 0:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		await frames(1)
		if rec.hit:
			rec.hitstop = Game.clock.is_active(&"hitstop")
			break
	Input.action_release("attack")
	_player.pogo_hit.disconnect(on_hit)
	return rec


## Matrix "Short bounce": a hit taken with ↓ held bounces at −210 px/s, about 24 px up, and is a
## pogo hit in every other way.
func test_short_bounce() -> void:
	var rec := await _pogo(_singles[0], true)
	check(rec.hit and is_equal_approx(rec.v, SHORT_BOUNCE), "↓ held when the pogo hits: the bounce is %.0f px/s (got %.1f)" % [SHORT_BOUNCE, rec.v])
	check(rec.links == 1 and rec.dash and is_equal_approx(rec.cling, CLING_GRACE) and rec.hitstop,
			"...and it is a pogo hit all the same: +1 link, the dash and the %.1f s cling grace refilled, the hitstop requested (links %d, dash %s, grace %.2f s, hitstop %s)" % [CLING_GRACE, rec.links, rec.dash, rec.cling, rec.hitstop])
	var top: float = rec.y
	var back := -1  # frames of real time from the hit until the player is back at its height
	for i in 90:
		await frames(1)
		top = minf(top, _player.global_position.y)
		if _player.velocity.y > 0.0 and _player.global_position.y >= rec.y:
			back = Engine.get_physics_frames() - int(rec.frame)
			break
	var rise: float = rec.y - top
	check(rise >= 21.0 and rise <= 26.0, "...rising about 24 px, half the full bounce (got %.1f)" % rise)
	check(back >= 0 and back / 60.0 >= Spec.POGO_GAP_MIN,
			"...and with ↓ held all the way the player is back at the hit's height %.3f s of real time later (%d frames), over Spec.POGO_GAP_MIN %.3f s" % [back / 60.0, back, Spec.POGO_GAP_MIN])
	await _land()


## Matrix "Short bounce" (not held) and "Rising": without ↓ the bounce is M1's −300 px/s, and ↓
## pressed after the hit leaves the rise alone: full gravity on the way up either way, about 50 px.
func test_bounce_and_rise() -> void:
	var rec := await _pogo(_singles[1], false)
	check(rec.hit and is_equal_approx(rec.v, BOUNCE) and rec.links == 1, "no ↓ when the pogo hits: the bounce is %.0f px/s, as in M1 (got %.1f)" % [BOUNCE, rec.v])
	Input.action_press("move_down")
	var top: float = rec.y
	var vs: Array[float] = []
	var scales: Array[float] = []
	for i in 44:
		await frames(1)
		top = minf(top, _player.global_position.y)
		vs.append(_player.velocity.y)
		scales.append(Engine.time_scale)
	# Only ticks well clear of the hitstop count: its ticks are shorter, by the Clock's scale.
	var rising := 0
	var falling := 0
	var odd_up := 0  # rising ticks whose step is not one tick of full gravity
	var odd_down := 0  # the same for falling ticks
	for i in range(2, vs.size()):
		if scales[i] != 1.0 or scales[i - 1] != 1.0 or scales[i - 2] != 1.0 or vs[i] >= FAST_MAX:
			continue
		var full := is_equal_approx(vs[i] - vs[i - 1], G_TICK)
		if vs[i] <= 0.0:
			rising += int(full)
			odd_up += int(not full)
		else:
			falling += int(full)
			odd_down += int(not full)
	var rise: float = rec.y - top
	check(rise >= 45.0 and rise <= 51.0 and rising >= 10 and odd_up == 0,
			"↓ pressed after the hit: the rise is unchanged, about 50 px at full gravity (rose %.1f px; %d rising ticks at +%.0f px/s, %d rising ticks off it)" % [rise, rising, G_TICK, odd_up])
	check(falling >= 5 and odd_down == 0, "...and the fall after the apex is fast: +%.0f px/s a tick, not the float's %.0f (%d falling ticks, %d off it)" % [G_TICK, FLOAT_TICK, falling, odd_down])
	await _land()


## Matrix "Rising", a jump: ↓ held from the floor leaves the jump's height alone (about 60 px, as
## smoke_moves measures it) and makes the way down fast.
func test_jump_rise() -> void:
	place(Vector2(FALL_X, STAND_Y))
	await frames(4)
	Input.action_press("move_down")
	await frames(3)
	var start_y := _player.global_position.y
	var top := start_y
	var fastest := 0.0
	Input.action_press("jump")
	for i in 90:
		await frames(1)
		top = minf(top, _player.global_position.y)
		fastest = maxf(fastest, _player.velocity.y)
		if i > 5 and _player.is_on_floor():
			break
	var peak := start_y - top
	check(peak >= 55.0 and peak <= 66.0, "a jump with ↓ held peaks about 60 px up, as without it (got %.1f)" % peak)
	check(fastest > FALL_MAX + 1.0 and fastest <= FAST_MAX + 0.01, "...and comes down fast (up to %.1f px/s, over the float's %.0f)" % [fastest, FALL_MAX])
	await _land()


func _interacts(n: int) -> int:
	var got := 0
	for i in n:
		await frames(1)
		got += int(_player.input.interact)
	return got


## Matrix "Floor": ↓ on the floor moves nothing, and a fast fall landed with ↓ still held does not
## interact (the arm rule, UX-DR118): a diver never rests by landing on a station.
func test_floor() -> void:
	place(Vector2(FALL_X, STAND_Y))
	await frames(4)
	var at := _player.global_position
	Input.action_press("move_down")
	var moved := false
	for i in 10:
		await frames(1)
		moved = moved or not _player.global_position.is_equal_approx(at) or _player.velocity != Vector2.ZERO
	check(not moved and _player.is_on_floor(), "↓ held standing on the floor moves nothing")
	Input.action_press("move_left")
	await frames(30)
	check(is_equal_approx(_player.velocity.x, -110.0) and _player.velocity.y == 0.0, "...and a run with ↓ held is the M1 run, 110 px/s (got %.1f)" % absf(_player.velocity.x))
	_release_all()
	place(Vector2(FALL_X, STAND_Y - 140.0))
	await frames(3)  # in the air, ↓ seen up: the interact is armed, as on any dive
	Input.action_press("move_down")
	var fired := 0
	var fastest := 0.0
	var landed := false
	for i in 120:
		await frames(1)
		fired += int(_player.input.interact)
		fastest = maxf(fastest, _player.velocity.y)
		if _player.is_on_floor():
			landed = true
			break
	fired += await _interacts(10)
	check(landed and is_equal_approx(fastest, FAST_MAX) and fired == 0, "a fast fall landed with ↓ still held never interacts (landed %s, fell at %.0f px/s, interacts %d)" % [landed, fastest, fired])
	Input.action_release("move_down")
	await frames(3)
	Input.action_press("move_down")
	check(await _interacts(4) == 1, "...↓ let go and pressed again on the floor interacts once: the rule is alive (control)")
	await _land()


## Matrix "Wall": ↓ + Jump at a wall gives no cling, as today (↓ drops off a wall), and the fall
## beside the wall is the fast one.
func test_wall() -> void:
	place(Vector2(WALL_X, 100.0))
	await frames(8)  # well past the coyote time: the Jump below can only cling
	Input.action_press("move_down")
	Input.action_press("jump")
	var clung := false
	var before := _player.velocity.y
	for i in 8:
		await frames(1)
		clung = clung or _player._clinging
	var gained := _player.velocity.y - before
	check(not clung and gained > 6.0 * G_TICK, "↓ + Jump at a wall while falling: no cling, and the fall is fast (clung %s; +%.0f px/s in 8 ticks)" % [clung, gained])
	Input.action_release("move_down")
	for i in 6:
		await frames(1)
		clung = clung or _player._clinging
	check(clung, "...↓ let go with Jump still held: the cling starts (control)")
	await _land()


## A fast fall down `x` with ↓ held and Jump pressed about 3 ticks before the landing, inside the
## 0.10 s jump buffer (FR1). Returns {landed, jumped, clung}: `jumped` is the −330 px/s launch seen.
func _buffered_jump(x: float) -> Dictionary:
	_release_all()
	place(Vector2(x, STAND_Y - 140.0))
	await frames(8)  # past the coyote time: the press can only wait for the floor
	Input.action_press("move_down")
	var out := {landed = false, jumped = false, clung = false, speed = 0.0}
	var pressed := false
	for i in 120:
		await frames(1)
		out.clung = out.clung or _player._clinging
		if not pressed and STAND_Y - _player.global_position.y <= 3.0 * _player.velocity.y / 60.0:
			pressed = true
			out.speed = _player.velocity.y
			Input.action_press("jump")
		elif pressed:
			out.landed = out.landed or _player.is_on_floor()
			if is_equal_approx(_player.velocity.y, JUMP):
				out.jumped = true
				break
			if out.landed and _player.is_on_floor() and i > 110:
				break
	return out


## Review of the experiment: ↓ + Jump beside a wall used to start and end a cling on every tick, and
## each of those ticks took the waiting Jump press, so a Jump pressed just before landing from a
## fast fall along a wall was lost. With ↓ held no cling starts, and the press waits for the floor.
func test_wall_jump() -> void:
	var wall := await _buffered_jump(WALL_X)
	check(wall.jumped and not wall.clung and is_equal_approx(wall.speed, FAST_MAX),
			"a fast fall along a wall, Jump pressed inside the 0.10 s buffer before the landing: the jump comes at the landing, %.0f px/s, and no cling starts (jumped %s, clung %s, pressed at %.0f px/s)" % [JUMP, wall.jumped, wall.clung, wall.speed])
	await _land()
	var open := await _buffered_jump(FALL_X)
	check(open.jumped and not open.clung, "...and the same press away from any wall jumps too (control; jumped %s)" % open.jumped)
	await _land()


## Matrix "Dash": ↓ held during a dash changes nothing: 8 ticks at (260 × facing, 0), as
## smoke_player_input pins it, then the fast fall goes on.
func test_dash() -> void:
	Input.action_press("move_down")
	await frames(2)
	place(Vector2(FALL_X, TOP_Y))
	await frames(3)
	var facing: int = _player._facing
	Input.action_press("dash")
	await frames(1)
	Input.action_release("dash")
	var straight := 0
	var after := 0
	for i in 16:
		await frames(1)
		if is_equal_approx(_player.velocity.x, 260.0 * facing) and _player.velocity.y == 0.0:
			straight += 1
		elif straight > 0:
			after += 1
	check(straight == 8, "a dash with ↓ held still ignores gravity: (260 × facing, 0) for exactly 8 ticks (got %d)" % straight)
	# From rest the first tick is +15 either way, so only a second tick tells fast (30) from float (24).
	check(after >= 2 and is_equal_approx(_player.velocity.y, G_TICK * after) and not is_equal_approx(_player.velocity.y, G_TICK + FLOAT_TICK * (after - 1)),
			"...and the fall after it is the fast one (%.0f px/s after %d ticks; the float would be %.0f)" % [_player.velocity.y, after, G_TICK + FLOAT_TICK * (after - 1)])
	await _land()


## Matrix "lock": a scripted moment turns the intent off like every other, and a held ↓ reads again
## after unlock().
func test_lock() -> void:
	var input: PlayerInput = _player.input
	place(Vector2(FALL_X, TOP_Y))
	await frames(2)
	Input.action_press("move_down")
	await frames(2)
	var before := input.fast_fall_held
	input.lock()
	await frames(2)
	var v := _player.velocity.y
	await frames(1)
	var locked_step := _player.velocity.y - v
	var off := not input.fast_fall_held
	input.unlock()
	await frames(2)
	v = _player.velocity.y
	await frames(1)
	var free_step := _player.velocity.y - v
	check(before and off and is_equal_approx(locked_step, FLOAT_TICK), "lock() turns fast_fall_held off with ↓ still held, and the fall floats again (before %s, off %s, +%.1f px/s a tick)" % [before, off, locked_step])
	check(input.fast_fall_held and is_equal_approx(free_step, G_TICK), "...after unlock() the held ↓ reads again (held %s, +%.1f px/s a tick)" % [input.fast_fall_held, free_step])
	await _land()


## NFR8, the flash cap: each pogo hit plays its sparks, light swell, popup and shake once, so two
## hits must stay Spec.POGO_GAP_MIN of real time apart. The short bounce brings the next hit closer.
## This is the first-contact case: Attack is pressed all the time, so the first hit lands the moment
## the box reaches the row, the bounce lifts the box out again and the neighbour is hit on the way
## back down. Not the worst case: a late press hits with the box deep in the row
## (test_deep_hit_sweep()), and the re-arm is what holds that one (test_rearm()). `links` is the
## chain before the first hit, set with add_hit() in the air: at 19 the first hit caps the chain and
## Blade Bloom has the pogo box at its largest (×1.8).
func test_flash_gap(links: int) -> void:
	var pair: Array = _pairs[0 if links == 0 else 1]
	var other: Array = _pairs[1 if links == 0 else 0]
	var other_before := _alive(other[0]) + _alive(other[1])
	var first: Crawler = pair[0]
	var bx: float = pair[1].global_position.x
	_release_all()
	# 90 px above, but never above row 1: the first pair's row is 80 px under the ceiling's cells.
	place(Vector2(first.global_position.x, maxf(first.global_position.y - 90.0, TOP_Y)))
	await frames(2)  # in the air first: on a floor the first swing would be a slash
	for i in links:
		_player.chain.add_hit()
	var hits: Array[int] = []
	var on_hit := func() -> void: hits.append(Engine.get_physics_frames())
	_player.pogo_hit.connect(on_hit)
	Input.action_press("move_down")
	for i in 240:
		if i % 2 == 0:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		if hits.size() == 1:  # after the first hit, straight for the neighbour
			var dx := bx - _player.global_position.x
			if dx > 2.0:
				Input.action_press("move_right")
			else:
				Input.action_release("move_right")
			if dx < -2.0:
				Input.action_press("move_left")
			else:
				Input.action_release("move_left")
		await frames(1)
		if hits.size() >= 2 or _player.is_on_floor():
			break
	_player.pogo_hit.disconnect(on_hit)
	var chain := _player.chain.count
	var gap := (hits[1] - hits[0]) if hits.size() >= 2 else -1
	await frames(2)  # a hit hoverer frees itself at the end of its frame
	var pair_left := _alive(pair[0]) + _alive(pair[1])
	var other_left := _alive(other[0]) + _alive(other[1])
	check(hits.size() == 2 and chain == mini(links + 2, ChainState.MAX_CHAIN) and pair_left == 0 and other_left == other_before,
			"chain %d, ↓ held, Attack pressed all the time: the rebound reaches the neighbour 48 px along the row, two counted hits, both on this row's pair (hits %d, chain %d; this pair left %d, the other pair %d of %d)" % [links, hits.size(), chain, pair_left, other_left, other_before])
	check(gap >= 0 and gap / 60.0 >= Spec.POGO_GAP_MIN,
			"...and they are %.3f s of real time apart (%d frames), at least Spec.POGO_GAP_MIN %.3f s (NFR8)" % [gap / 60.0, gap, Spec.POGO_GAP_MIN])
	await _land()


## The ticks from a pogo hit on `target` to the start of the next swing, with Attack pressed all
## the time. Both ends are read the same way, between ticks: the hit by its signal (never
## `_swing_hit` alone, which an earlier case's last swing may have left true), the new swing by
## `_swing_hit` going false again, so the difference needs no frame convention.
func _ticks_to_next_swing(target: Crawler, down: bool) -> Dictionary:
	_release_all()
	place(target.global_position + Vector2(0.0, -60.0))
	await frames(2)  # in the air first: on a floor the first swing would be a slash
	if down:
		Input.action_press("move_down")
	var rec := {hit = false, v = 0.0, hit_at = -1, swing_at = -1}
	var on_hit := func() -> void:
		rec.hit = true
		rec.v = _player.velocity.y
	_player.pogo_hit.connect(on_hit)
	for i in 150:
		if i % 2 == 0:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		await frames(1)
		if rec.hit_at < 0 and rec.hit:
			rec.hit_at = i
		elif rec.hit_at >= 0 and not _player._swing_hit:
			rec.swing_at = i
			break
		if rec.hit_at >= 0 and _player.is_on_floor():
			break
	_player.pogo_hit.disconnect(on_hit)
	return rec


## The re-arm (sonlm, 2026-11-28, after the review): a hit taken with ↓ held starts 20 real ticks in
## which no swing can start, so the next counted hit is at least Spec.POGO_GAP_MIN later wherever
## the next target is. The hitstop cannot shorten it: ticks are real time. A normal bounce is M1's:
## the next swing starts when the cooldown allows, sooner than 20 ticks.
func test_rearm() -> void:
	var rec := await _ticks_to_next_swing(_singles[2], true)
	var ticks: int = rec.swing_at - rec.hit_at
	check(rec.hit_at >= 0 and rec.swing_at >= 0 and is_equal_approx(rec.v, SHORT_BOUNCE) and ticks == REARM_TICKS,
			"after a short bounce, Attack pressed all the time: the next swing starts %d ticks after the hit, never sooner and no later (got %d; the bounce %.0f px/s)" % [REARM_TICKS, ticks, rec.v])
	check(ticks / 60.0 >= Spec.POGO_GAP_MIN, "...which is %.3f s of real time, at least Spec.POGO_GAP_MIN %.3f s: a second counted hit cannot come sooner (NFR8)" % [ticks / 60.0, Spec.POGO_GAP_MIN])
	await _land()
	rec = await _ticks_to_next_swing(_singles[3], false)
	ticks = rec.swing_at - rec.hit_at
	check(rec.hit_at >= 0 and rec.swing_at >= 0 and is_equal_approx(rec.v, BOUNCE) and ticks > 0 and ticks < REARM_TICKS,
			"(control) after a normal bounce the next swing starts when the cooldown allows, %d ticks after the hit: under %d, so the re-arm is the short bounce's only (the bounce %.0f px/s)" % [ticks, REARM_TICKS, rec.v])
	await _land()


## One trial of the review's probe, on its own room: a capped chain (19 links before the hit, so
## Blade Bloom has the pogo box at ×1.8), ↓ held, the player 14 px toward the neighbour so the first
## swing reaches only the first hoverer, the first Attack press held back until the feet are `depth`
## px past the line where the grown box first touches the row, and the step to the neighbour
## starting `steer` ticks after the first hit. Returns the frames between two counted hits when the
## second one killed the same-row neighbour, else -1 (the neighbour died uncounted inside the first
## swing, or was never reached).
func _deep_hit_trial(depth: float, steer: int) -> int:
	var parts := RoomHarness.build_from_path(self, ROOM)
	var room: Room = parts.room
	var player: Player = parts.player
	await frames(2)
	var all: Array[Crawler] = []
	for n in room.get_children():
		if n is Crawler and n.hover:
			n.set_physics_process(false)
			n.position.x = n._home.x
			all.append(n)
	all.sort_custom(func(a: Crawler, b: Crawler) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	var first: Crawler = all[3]
	var second: Crawler = all[4]
	var row_y := first.global_position.y
	var bx := second.global_position.x
	player.global_position = first.global_position + Vector2(14.0, -90.0)
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await frames(2)
	for i in 19:
		player.chain.add_hit()
	var hits: Array[int] = []
	var on_hit := func() -> void: hits.append(Engine.get_physics_frames())
	player.pogo_hit.connect(on_hit)
	Input.action_press("move_down")
	# The probe's reference line: the feet's y where a box reaching 30 px × 1.785 under the body's
	# centre first meets a line 8 px over the row. Kept as the probe had it, so its timings repeat.
	var line := (row_y - 8.0) - 30.0 * 1.785 + 12.0
	var pressed := false
	var since := 0
	for i in 300:
		if not pressed and player.global_position.y + 12.0 >= line + depth:
			pressed = true
		if pressed:
			if i % 2 == 0:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
		if hits.size() == 1:
			since += 1
			if since >= steer:
				if bx - player.global_position.x > 2.0:
					Input.action_press("move_right")
				else:
					Input.action_release("move_right")
		await frames(1)
		if hits.size() >= 2 or player.is_on_floor() or player.is_dead:
			break
	_release_all()
	player.pogo_hit.disconnect(on_hit)
	var gap := (hits[1] - hits[0]) if hits.size() >= 2 else -1
	if gap > 0 and _alive(second) == 1:
		gap = -1  # the second hit was on another row
	Game.clock.clear()
	Game.reset_for_tests()
	RoomHarness.free_all(parts)
	await frames(2)
	return gap


## NFR8 at its worst (the review of the experiment): a late press hits with the grown box deep in
## the row, the 24 px bounce never lifts it out, and a step to the neighbour timed for the end of
## the first swing brought two counted hits 19 frames apart before the re-arm (the full bounce: 25
## or more; this sweep with the re-arm switched off: 18 and 19). The sweep goes around the two
## timings that measured 19 (depth 22 and 34, steering from tick 15) and one shallower hit; every trial that reaches the neighbour with a counted hit must
## keep Spec.POGO_GAP_MIN, and at least one must reach it, so the case never passes empty.
func test_deep_hit_sweep() -> void:
	var trials: Array = [[10.0, 15]]
	for depth: float in [22.0, 34.0]:
		for steer: int in [13, 14, 15, 16, 17]:
			trials.append([depth, steer])
	var counted := 0
	var smallest := 9999
	var at := ""
	var under: Array[String] = []
	for trial: Array in trials:
		var gap: int = await _deep_hit_trial(trial[0], trial[1])
		if gap < 0:
			continue
		counted += 1
		if gap < smallest:
			smallest = gap
			at = "depth %.0f px, steering from tick %d" % [trial[0], trial[1]]
		if gap / 60.0 < Spec.POGO_GAP_MIN:
			under.append("depth %.0f steer %d: %d frames" % [trial[0], trial[1], gap])
	check(counted >= 1, "a capped chain, ↓ held, a late first press and a timed step to the neighbour: %d of %d trials end in a second counted hit on the same row" % [counted, trials.size()])
	check(counted >= 1 and under.is_empty(),
			"...and none is under Spec.POGO_GAP_MIN %.3f s of real time: the smallest gap is %d frames (%.3f s), at %s; the re-arm holds it; without it this sweep measures 18 and 19 frames (under: %s)" % [Spec.POGO_GAP_MIN, smallest, smallest / 60.0, at, under])

