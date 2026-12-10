extends Node
## The hit burst's rate cap (NFR8, "no more than 3 flashes per second anywhere"; sonlm, 2026-11-29):
## the sparks on each body a swing kills and, for a counted pogo hit, the light swell and the
## camera kick play at most once per Fx.BURST_GAP_TICKS (no popup over a hit since Story 1.26, Q2:
## every hit here is held to none; a bank's burst and the same gate are smoke_hud_chain's). A hit inside the gap is
## whole (the link, the bounce, the hitstop, the kill) and quiet. Before this the cap rested on the
## bounce keeping two hits apart, and it does not always: the cases here are the ones measured
## under Spec.POGO_GAP_MIN on 2026-11-29.
## - Three pogo hits in a row, each under the gap from the one before: loud, quiet, loud. The third
##   is loud only because the quiet one was not recorded as a burst. Run again on hoverers that
##   survive the hit (experiment 2026-12-02): the quiet one shows the crawler's squash and no burst.
## - A second body killed inside the first swing with no link: no second sparks.
## - Three ground slashes, each on the cooldown: loud, quiet, loud. Two bodies under one slash on
##   one tick: both spark.
## - The real case: at a capped chain a late press hits with the grown pogo box deep in the row,
##   and a step to the neighbour takes a second counted hit under the gap; the test fails if that
##   gap ever stops being under it, so it cannot pass while testing nothing.
## The pure rule (19 ticks no, 20 yes) is test_fx's. Hoverers are held still on their cells.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_burst.gd

const RoomHarness := preload("res://tests/room_harness.gd")
const Spec := preload("res://tests/spec.gd")
const ROOM := "res://tests/rooms/moves/t_fast_fall.txt"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]
const BOUNCE := -300.0  ## px/s: GDD Attack "A hit bounces you up at −300 px/s"
const FALL_X := 264.0  ## column 16's centre: open from row 1 to the floor, clear of every hoverer
const TOP_Y := 24.0  ## row 1's centre
const STAND_Y := 356.0  ## standing on the floor (row 23's top, body centre 12 px above it)
const CLING_GRACE := 1.0  ## s: GDD Wall cling: "paused, 1.0 s per chain (a pogo hit refills it)"
const SQUASH := Vector2(0.75, 1.3)  ## the pogo squash on the hit tick (Fx.EFFECTS pogo_squash): motion, never part of the burst
const OVER := Vector2(0.0, -24.0)  ## the player over a hoverer: inside the pogo box (6 to 30 px under the centre), 10 px clear of the body

var _fail := 0
var _gap_frames := 0  # Spec.POGO_GAP_MIN in frames
var _parts: Dictionary
var _room: Room
var _player: Player
var _camera: CameraRig
var _seen := {}  # instance ids of the sparks and labels already counted


## A body a swing can hit and nothing else: on the pogo-able layer, freed by its one hit. A
## CharacterBody2D, as a crawler is: a StaticBody2D added in front of the standing player was
## never listed by the slash box (seen on 4.7.2 while this test was written).
class Dummy extends CharacterBody2D:
	var kills: Array[int]  # the test's list: the hit's physics frame goes in (the body is freed by then)

	func _init() -> void:
		collision_layer = 4
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 10)
		shape.shape = rect
		add_child(shape)

	func take_hit() -> void:
		kills.append(Engine.get_physics_frames())
		queue_free()


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	_gap_frames = ceili(Spec.POGO_GAP_MIN * Engine.physics_ticks_per_second - 0.001)
	check(_gap_frames == Fx.BURST_GAP_TICKS, "setup: Fx.BURST_GAP_TICKS is Spec.POGO_GAP_MIN in frames (%d, %d)" % [Fx.BURST_GAP_TICKS, _gap_frames])
	_build()
	await frames(2)
	var singles := _hoverers(_room)
	var ok := singles.size() == 9
	check(ok, "setup: nine hoverers held still (got %d)" % singles.size())
	if ok:
		# By row, then column: rows 6 and 12 hold a pair (indices 0, 1 and 3, 4), the rest are singles.
		await test_pogo_row([singles[2], singles[5], singles[6]])
		await test_uncounted_kill(singles[0], singles[1])
		await test_slashes()
		await test_two_bodies()
		# The same row of hits on hoverers that survive them: the pair of row 12 and the single of
		# row 19, back at their full hits.
		var tough: Array = [singles[3], singles[4], singles[7]]
		for t: Crawler in tough:
			t.hp = Spec.CRAWLER_HP
		await test_pogo_row(tough, true)
	_teardown()
	await frames(2)
	await test_late_press()  # after the room above is gone: it builds its own at the origin
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


func _build() -> void:
	_parts = RoomHarness.build_from_path(self, ROOM)
	_room = _parts.room
	_player = _parts.player
	_camera = _parts.camera
	_player.hit_burst.connect(_camera.kick.bind(CameraRig.POGO_SHAKE))  # as world.gd wires it
	_seen.clear()


func _teardown() -> void:
	_release_all()
	Game.clock.clear()
	Game.reset_for_tests()
	RoomHarness.free_all(_parts)


## Every hoverer of `room`, held on its cell, sorted by row, then column (never group order).
func _hoverers(room: Room) -> Array[Crawler]:
	var all: Array[Crawler] = []
	for n in room.get_children():
		if n is Crawler and n.hover:
			n.set_physics_process(false)
			n.position.x = n._home.x
			n.hp = 1  # on its last hit: these cases time hits that kill (the two-hit rule is smoke_crawler's)
			all.append(n)
	all.sort_custom(func(a: Crawler, b: Crawler) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return all


func place(pos: Vector2) -> void:
	_player.global_position = pos
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	_camera.snap()


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


func _press_attack(i: int) -> void:
	if i % 2 == 0:
		Input.action_press("attack")
	else:
		Input.action_release("attack")


## Between cases: in the open column, long enough that the last burst, the last cooldown and the
## last shake are over, and every spark and popup so far is counted as old.
func _settle(on_floor := false) -> void:
	_release_all()
	place(Vector2(FALL_X, STAND_Y if on_floor else TOP_Y))
	Game.clock.clear()
	await frames(40)
	place(Vector2(FALL_X, STAND_Y if on_floor else TOP_Y))
	await frames(4 if on_floor else 1)
	_new(&"CPUParticles2D")
	_new(&"Label")


## How many nodes of `type` under this test are new since the last call: the sparks (a
## CPUParticles2D each) and the popups (a Label each) live longer than the gaps measured here, so
## they are told apart by instance, never by a count of what is alive.
func _new(type: StringName) -> int:
	var n := 0
	for node in find_children("*", String(type), true, false):
		var id := node.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			n += 1
	return n


## What one tick with a hit in it showed, read right after the tick.
func _snapshot(shown_before: float) -> Dictionary:
	return {
		sparks = _new(&"CPUParticles2D"),
		popups = _new(&"Label"),
		swell = _player.light_source.shown_radius() - shown_before,
		shake = float(_camera.get("_shake")),
		hitstop = Game.clock.is_active(&"hitstop"),
	}


## Untyped: a freed object passed to a typed parameter is a script error on 4.7.2.
func _alive(c) -> bool:
	return is_instance_valid(c) and not c.is_queued_for_deletion()


## The same by instance id, for a lambda: one that captured the hoverer itself is an engine error
## once the hoverer is freed.
func _alive_id(id: int) -> bool:
	return is_instance_id_valid(id) and _alive(instance_from_id(id))


## Three counted pogo hits, each under Spec.POGO_GAP_MIN after the one before. The player waits in
## the open column and is put over the next hoverer only once a swing is running, so no hoverer is
## ever under a swing that already has its hit. The first hit lands late in its swing, so the
## second (the next swing's first tick) follows closely.
## `survive`: the targets have a hit to spare (experiment 2026-12-02), so nothing vanishes: the
## quiet hit's only sign is the crawler's own squash, which must be there with no burst, and a
## loud hit plays the burst without its sparks, which are a kill's.
func test_pogo_row(targets: Array, survive := false) -> void:
	await _settle()
	var hits: Array[Dictionary] = []
	var bursts: Array[int] = []
	# The dash, the cling grace and the squash as the signal fires: each is spent or reset before
	# every hit below, so what a hit shows is its own refill.
	var on_hit := func() -> void: hits.append({frame = Engine.get_physics_frames(), v = _player.velocity.y, chain = _player.chain.count,
			dash = _player._can_dash, cling = _player.chain.cling_left, squash = _player._sprite.scale})
	var on_burst := func() -> void: bursts.append(Engine.get_physics_frames())
	_player.pogo_hit.connect(on_hit)
	_player.hit_burst.connect(on_burst)
	var snaps: Array[Dictionary] = []
	var cd := _player._swing_cd
	var wait := -1  # ticks until the player goes over the next hoverer; -1: no swing to use yet
	var quiet_shake_before := -1.0  # the shake as the tick of the second hit began
	for i in 160:
		_press_attack(i)
		if wait == 0:
			place(targets[hits.size()].global_position + OVER)
			_player._can_dash = false
			_player.chain.cling_left = 0.2
			_player._sprite.scale = Vector2.ONE
		wait = maxi(wait - 1, -1)
		var shown := _player.light_source.shown_radius()
		var shake := float(_camera.get("_shake"))
		var had := hits.size()
		await frames(1)
		var started := _player._swing_cd > cd  # the cooldown only goes up when a swing starts
		cd = _player._swing_cd
		if hits.size() > had:
			snaps.append(_snapshot(shown))
			if hits.size() == 2:
				quiet_shake_before = shake
			place(Vector2(FALL_X, TOP_Y))
			if hits.size() == 3:
				break
		elif started and wait < 0:
			wait = 6 if hits.is_empty() else 0
	_release_all()
	_player.pogo_hit.disconnect(on_hit)
	_player.hit_burst.disconnect(on_burst)
	var got := hits.size() == 3 and snaps.size() == 3
	check(got, "three hoverers, the player put over each as a swing runs: three counted pogo hits (got %d)" % hits.size())
	if not got:
		return
	var g1: int = hits[1].frame - hits[0].frame
	var g2: int = hits[2].frame - hits[1].frame
	check(g1 > 0 and g1 < _gap_frames and g2 > 0 and g2 < _gap_frames and g1 + g2 >= _gap_frames,
			"(premise) the second hit comes %d frames after the first and the third %d after the second, each under the gap's %d, and the third %d after the first, not under it" % [g1, g2, _gap_frames, g1 + g2])
	var c0: int = hits[0].chain - 1
	check(hits[1].chain == c0 + 2 and hits[2].chain == c0 + 3 and hits.all(func(h: Dictionary) -> bool: return is_equal_approx(h.v, BOUNCE))
			and snaps.all(func(s: Dictionary) -> bool: return s.hitstop) and targets.all(func(t) -> bool: return _alive(t) == survive),
			"every hit is whole, the quiet one too: a link each (chain %d, %d, %d), the %.0f px/s bounce, the hitstop, the hoverer %s" % [hits[0].chain, hits[1].chain, hits[2].chain, BOUNCE, "alive, a hit down" if survive else "gone"])
	if survive:
		# Held still, so no tick has eased the squash yet: each shows the pose its hit set.
		check(targets.all(func(t) -> bool: return t.hp == Spec.CRAWLER_HP - 1 and t._sprite.scale.is_equal_approx(Crawler.FLINCH_SCALE)),
				"...and each crawler shows its own squash, %s, the quiet hit's too: the one sign a hit with no burst and no kill has (the second: %s)" % [Crawler.FLINCH_SCALE, targets[1]._sprite.scale])
	check(hits.all(func(h: Dictionary) -> bool: return h.dash and is_equal_approx(h.cling, CLING_GRACE) and h.squash.is_equal_approx(SQUASH)),
			"...and each refills the dash and the %.1f s cling grace and squashes the sprite to %s, the quiet one too (the second hit: dash %s, grace %.2f s, squash %s)" % [CLING_GRACE, SQUASH, hits[1].dash, hits[1].cling, hits[1].squash])
	check(bursts == [hits[0].frame, hits[2].frame], "hit_burst fires on the first and the third hit and not on the second (hits at %d, %d, %d; bursts at %s)" % [hits[0].frame, hits[1].frame, hits[2].frame, bursts])
	for i in 3:
		var s: Dictionary = snaps[i]
		if i == 1:
			check(s.sparks == 0 and s.popups == 0 and s.swell < 6.0 and quiet_shake_before == 0.0 and s.shake == 0.0,
					"the second hit plays no burst: no sparks, no popup, no light swell, no camera kick (sparks %d, popups %d, light %+.1f px, shake %.2f from %.2f)" % [s.sparks, s.popups, s.swell, s.shake, quiet_shake_before])
		elif survive:
			# The sparks are the kill's (sonlm, 2026-12-02). The rest of the burst plays, and it
			# is recorded: were it not, the second hit above would have been loud as well.
			check(s.sparks == 0 and s.popups == 0 and s.swell > 12.0 and s.shake > 0.0,
					"the %s hit, which the hoverer survives, plays its burst without sparks: the light swell, the camera kick, and no popup over the hit (Story 1.26 Q2; sparks %d, popups %d, light %+.1f px, shake %.2f)" % ["first" if i == 0 else "third", s.sparks, s.popups, s.swell, s.shake])
		else:
			check(s.sparks == 1 and s.popups == 0 and s.swell > 12.0 and s.shake > 0.0,
					"the %s hit plays its burst: one spark burst, the light swell, the camera kick, and no popup over the hit (Story 1.26 Q2; sparks %d, popups %d, light %+.1f px, shake %.2f)" % ["first" if i == 0 else "third", s.sparks, s.popups, s.swell, s.shake])


## A swing counts one hit, and every other body it reaches still takes take_hit(): the second
## hoverer here dies inside the first swing, a few ticks after the counted hit, with no link. Its
## sparks were a second burst inside the gap, and no test counted them (ledger, 2026-11-28).
func test_uncounted_kill(first: Crawler, second: Crawler) -> void:
	await _settle()
	var hits: Array[int] = []
	var on_hit := func() -> void: hits.append(Engine.get_physics_frames())
	_player.pogo_hit.connect(on_hit)
	var chain_before := _player.chain.count  # the case before never landed: its chain is still held
	place(first.global_position + OVER)
	await frames(2)  # in the air, the hoverer listed under the box before the swing starts
	var first_snap := {}
	var second_at := -1
	var second_sparks := -1
	for i in 40:
		_press_attack(i)
		var shown := _player.light_source.shown_radius()
		var had := hits.size()
		await frames(1)
		if had == 0 and hits.size() == 1:
			first_snap = _snapshot(shown)
			place(second.global_position + OVER)
		elif hits.size() >= 1 and second_at < 0 and not _alive(second):
			second_at = Engine.get_physics_frames() - 1  # freed in the tick that has just run
			second_sparks = _new(&"CPUParticles2D")
			break
	_release_all()
	_player.pogo_hit.disconnect(on_hit)
	var gap := second_at - hits[0] if not hits.is_empty() else -1
	check(hits.size() == 1 and second_at >= 0 and _player.chain.count == chain_before + 1 and gap > 0 and gap < _gap_frames,
			"(premise) a second hoverer put under the swing that already has its hit dies %d frames later with no link: one counted hit, one link (chain %d, from %d)" % [gap, _player.chain.count, chain_before])
	check(first_snap.get("sparks", -1) == 1 and second_sparks == 0,
			"...and plays no sparks: the counted hit's burst is the only one in the gap (sparks at the hit %d, at the second kill %d)" % [first_snap.get("sparks", -1), second_sparks])


## Slashes count no hit, but each kill used to spark, and the cooldown lets a slash start every
## 0.22 s (14 frames). Three bodies, each put in front of the player after the slash before it has
## ended: loud, quiet, loud.
func test_slashes() -> void:
	await _settle(true)
	var front := _player.global_position + Vector2(14.0 * _player._facing, 0.0)
	var kills: Array[int] = []
	var sparks: Array[int] = []
	var waiting := false  # a body stands in front, not yet hit
	var cd := _player._swing_cd
	var swing_left := 0  # ticks since the last slash started: the next body goes in after it has ended (0.12 s, 8 ticks)
	var on_floor := _player.is_on_floor()
	for i in 120:
		if not waiting and (kills.is_empty() or swing_left >= 9):
			var dummy := Dummy.new()
			dummy.kills = kills
			dummy.position = front
			_room.add_child(dummy)
			waiting = true
		_press_attack(i)
		await frames(1)
		swing_left += 1
		if _player._swing_cd > cd:
			swing_left = 0
		cd = _player._swing_cd
		if kills.size() > sparks.size():
			sparks.append(_new(&"CPUParticles2D"))
			waiting = false
			if kills.size() == 3:
				break
	_release_all()
	var got := kills.size() == 3
	check(on_floor and got and _player.chain.count == 0, "on the floor, three bodies put in front one after another: three slash kills, no link (kills %d, chain %d)" % [kills.size(), _player.chain.count])
	if not got:
		return
	var g1 := kills[1] - kills[0]
	var g2 := kills[2] - kills[1]
	check(g1 > 0 and g1 < _gap_frames and g2 > 0 and g2 < _gap_frames and g1 + g2 >= _gap_frames,
			"(premise) the kills are %d and %d frames apart, each under the gap's %d, and the third is %d after the first, not under it" % [g1, g2, _gap_frames, g1 + g2])
	check(sparks == [1, 0, 1], "the first and the third kill spark, the second does not (%s)" % [sparks])


## One slash, two bodies in its box on the same tick: the burst is asked for once per tick, before
## the bodies, so both spark. Asked per body, the second would find the gap just started.
func test_two_bodies() -> void:
	await _settle(true)
	var front := _player.global_position + Vector2(14.0 * _player._facing, 0.0)
	var kills: Array[int] = []
	for dy: float in [-3.0, 3.0]:
		var dummy := Dummy.new()
		dummy.kills = kills
		dummy.position = front + Vector2(0.0, dy)
		_room.add_child(dummy)
	await frames(3)  # both listed under the slash box before the swing starts
	var sparks := 0
	for i in 30:
		_press_attack(i)
		await frames(1)
		if not kills.is_empty():
			sparks = _new(&"CPUParticles2D")
			break
	_release_all()
	check(kills.size() == 2 and kills[0] == kills[1], "(premise) two bodies in front, one slash: both die on the same tick (kills at %s)" % [kills])
	check(sparks == 2, "...and both spark: one answer per tick, for every body it reaches (spark bursts %d)" % sparks)


## The case that showed the hole (2026-11-29, with ↓ never pressed): a capped chain (19 links
## before the hit, so Blade Bloom has the pogo box at ×1.8, 43 px of reach under the feet), the
## player 14 px toward a neighbour 48 px along the row, the first Attack press held back until the
## feet are 42 px past the line where the grown box first touches the row, then a step toward the
## neighbour from tick 14 after the hit. The bounce lifts the feet 48 px, so the box is still in
## the row when the cooldown ends, and the neighbour takes a second counted hit 18 frames after
## the first. That gap is the premise: if it is ever at or over the gap's 20, this case fails.
func test_late_press() -> void:
	_build()
	await frames(2)
	var all := _hoverers(_room)
	if all.size() != 9:
		check(false, "the late press: nine hoverers (got %d)" % all.size())
		_teardown()
		return
	var first: Crawler = all[3]
	var second: Crawler = all[4]
	var row_y := first.global_position.y
	var bx := second.global_position.x
	place(first.global_position + Vector2(14.0, -90.0))
	await frames(2)
	for i in 19:
		_player.chain.add_hit()
	var low := [_player.health.hp]
	_player.health.changed.connect(func(hp: int) -> void: low[0] = mini(low[0], hp))
	_new(&"CPUParticles2D")
	_new(&"Label")
	var hits: Array[Dictionary] = []
	var bursts: Array[int] = []
	var second_id := second.get_instance_id()
	var on_hit := func() -> void: hits.append({frame = Engine.get_physics_frames(), v = _player.velocity.y, second = _alive_id(second_id)})
	var on_burst := func() -> void: bursts.append(Engine.get_physics_frames())
	_player.pogo_hit.connect(on_hit)
	_player.hit_burst.connect(on_burst)
	# The feet's y where a box reaching 30 px × 1.785 under the body's centre first meets a line
	# 8 px over the row: the reference the measurement used, kept so its timing repeats.
	var line := (row_y - 8.0) - 30.0 * 1.785 + 12.0
	var pressed := false
	var since := 0
	var snaps: Array[Dictionary] = []
	var shake_before := -1.0
	var held_before := 0
	var held_after := 0
	for i in 300:
		if not pressed and _player.global_position.y + 12.0 >= line + 42.0:
			pressed = true
		if pressed:
			_press_attack(i)
		if hits.size() == 1:
			since += 1
			if since >= 14:
				if bx - _player.global_position.x > 2.0:
					Input.action_press("move_right")
				else:
					Input.action_release("move_right")
		var shown := _player.light_source.shown_radius()
		var shake := float(_camera.get("_shake"))
		var embers := _player.chain.held
		var had := hits.size()
		await frames(1)
		if hits.size() > had:
			snaps.append(_snapshot(shown))
			if hits.size() == 2:
				shake_before = shake
				held_before = embers
				held_after = _player.chain.held
		if hits.size() >= 2 or _player.is_on_floor() or _player.is_dead:
			break
	_release_all()
	_player.pogo_hit.disconnect(on_hit)
	_player.hit_burst.disconnect(on_burst)
	await frames(2)  # a hit hoverer frees itself at the end of its frame
	var left := 0
	for c in all:
		left += int(_alive(c))
	var got := hits.size() == 2 and snaps.size() == 2
	check(got and hits[0].second and not _alive(first) and not _alive(second) and left == 7 and low[0] == Spec.MAX_HP and _player.chain.count == ChainState.MAX_CHAIN,
			"(premise) a capped chain, a late press, a step to the neighbour: two counted hits, the first on the first hoverer alone and the second on its neighbour, no body touched (hits %d, hoverers left %d of 9, lowest hp %d, chain %d)" % [hits.size(), left, low[0], _player.chain.count])
	if got:
		var gap: int = hits[1].frame - hits[0].frame
		check(gap > 0 and gap < _gap_frames, "(premise) the second counted hit comes %d frames after the first, under Spec.POGO_GAP_MIN's %d: the bounce does not keep them apart" % [gap, _gap_frames])
		check(is_equal_approx(hits[1].v, BOUNCE) and snaps[1].hitstop and held_after > held_before,
				"the second hit is whole: the %.0f px/s bounce, the hitstop, and its embers (the cap still pays: %d held, from %d)" % [BOUNCE, held_after, held_before])
		check(bursts == [hits[0].frame] and snaps[0].sparks == 1 and snaps[0].popups == 0 and snaps[0].shake > 0.0,
				"the first hit plays its burst (sparks %d, popups %d, shake %.2f; hit_burst at %s, hits at %d and %d)" % [snaps[0].sparks, snaps[0].popups, snaps[0].shake, bursts, hits[0].frame, hits[1].frame])
		check(snaps[1].sparks == 0 and snaps[1].popups == 0 and snaps[1].swell < 6.0 and shake_before == 0.0 and snaps[1].shake == 0.0,
				"...and the second plays none: no sparks, no popup, no light swell, no camera kick, so the burst stays at one per %d frames (sparks %d, popups %d, light %+.1f px, shake %.2f from %.2f)" % [_gap_frames, snaps[1].sparks, snaps[1].popups, snaps[1].swell, snaps[1].shake, shake_before])
	_teardown()
	await frames(2)
