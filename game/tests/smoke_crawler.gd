extends Node
## A crawler takes more than one hit (experiment 2026-12-02, sonlm: "a bit tankier"; GDD Combat,
## "A hit a crawler survives"). What must hold, each against tests/spec.gd:
## - Spec.CRAWLER_HP hits kill it, slash or pogo, and only the last marks its cell killed.
## - A hit it survives starts the flinch: the sprite squashes and stays dented (its own answer to a
##   hit, for the hits whose burst is quiet), a walker stands still, and neither kind hurts on
##   contact for Spec.CRAWLER_FLINCH.
## - A swing hits a body once, and a crawler takes one hit per Spec.ATTACK_COOLDOWN however the
##   swings are timed: before the guard a hit late in a swing was followed by the next swing's
##   6 frames later (measured 2026-12-02).
## - Every pogo hit is a link (sonlm, 2026-12-02): one hoverer, two links.
## - Two slashes on the cooldown kill a walker that is already touching the player, with no damage.
## - Impact (sonlm, 2026-12-02: "there should be more impact"): the sparks are the kill's, not the
##   hit's before it; a slash that hits freezes the game as a pogo hit does; a hit it survives
##   jolts the sprite away from the hitter; a kill leaves a husk that is thrown away from the hit,
##   shrinks and frees itself, with no change of brightness. A kill inside the burst gap of
##   another kill (two walkers under one slash) is still quiet, and still throws its husk.
## The burst on a hit that does not kill is smoke_burst's; the tuning floors are test_tuning's.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_crawler.gd

const RoomHarness := preload("res://tests/room_harness.gd")
const Spec := preload("res://tests/spec.gd")
const CrawlerScene := preload("res://scenes/actors/crawler.tscn")
const ROOM := "res://tests/rooms/moves/t_fast_fall.txt"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]
const FALL_X := 264.0  ## column 16's centre: open from row 1 to the ledge at row 20, clear of every hoverer
const TOP_Y := 24.0  ## row 1's centre
const STAND_Y := 356.0  ## standing on the floor (row 23's top, body centre 12 px above it)
const FLOOR_X := 60.0  ## on the floor, clear of the wall and 90 px from the hoverer of row 21 (at 120 a slash clipped it when it drifted left)
const ARRIVALS := 5  ## test_slash_phases: the walker arrives 0 to 4 ticks into a slash, so its first hit lands on swing ticks 3 to 7
const OVER := Vector2(0.0, -24.0)  ## the player over a hoverer: inside the pogo box, clear of the body

var _fail := 0
var _parts: Dictionary
var _room: Room
var _player: Player
var _camera: CameraRig
var _cooldown_ticks := 0  # Spec.ATTACK_COOLDOWN in ticks
var _flinch_ticks := 0  # Spec.CRAWLER_FLINCH in ticks
var _seen := {}  # instance ids of the sparks already counted


## A body a swing can hit that never dies and has no guard of its own: it counts its hits, so a
## swing that hit it on every tick it overlapped would show.
class Tough extends CharacterBody2D:
	var hits: Array[int] = []

	func _init() -> void:
		collision_layer = 4
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 10)
		shape.shape = rect
		add_child(shape)

	func take_hit() -> void:
		hits.append(Engine.get_physics_frames())


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	_cooldown_ticks = ceili(Spec.ATTACK_COOLDOWN * Engine.physics_ticks_per_second - 0.001)
	_flinch_ticks = ceili(Spec.CRAWLER_FLINCH * Engine.physics_ticks_per_second - 0.001)
	_parts = RoomHarness.build_from_path(self, ROOM)
	_room = _parts.room
	_player = _parts.player
	_camera = _parts.camera
	await frames(2)
	var hoverers := _hoverers()
	var ok := hoverers.size() == 9
	check(ok, "setup: nine hoverers, drifting (got %d)" % hoverers.size())
	if ok:
		await test_hits_to_kill(hoverers[0])
		await test_flinch_pose(hoverers[1])
		await test_one_hit_per_swing()
		await test_guard(hoverers[2])
		await test_two_links(hoverers[5])
		await test_harmless_flinch(hoverers[6])
		await test_walker_stands()
		await test_two_slashes()
		await test_kill_after_kill()
		await test_slash_phases()
	_release_all()
	Game.clock.clear()
	Game.reset_for_tests()
	RoomHarness.free_all(_parts)
	await frames(2)
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


## Every hoverer of the room, sorted by row, then column (never group order). They keep drifting:
## the flinch and the guard are counted in the crawler's own tick.
func _hoverers() -> Array[Crawler]:
	var all: Array[Crawler] = []
	for n in _room.get_children():
		if n is Crawler and n.hover:
			all.append(n)
	all.sort_custom(func(a: Crawler, b: Crawler) -> bool:
		return a._home.y < b._home.y or (a._home.y == b._home.y and a._home.x < b._home.x))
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


## Between cases: in the open column (or on the floor), long enough that the last swing, cooldown,
## hitstop and invulnerability are over.
func _settle(on_floor := false) -> void:
	_release_all()
	var at := Vector2(FLOOR_X, STAND_Y) if on_floor else Vector2(FALL_X, TOP_Y)
	place(at)
	Game.clock.clear()
	await frames(50)
	place(at)
	await frames(4 if on_floor else 1)


## How many spark bursts (a CPUParticles2D each) are new since the last call: told apart by
## instance, since a burst outlives the gaps measured here.
func _new_sparks() -> int:
	var n := 0
	for node in find_children("*", "CPUParticles2D", true, false):
		var id := node.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			n += 1
	return n


func _husks() -> Array:
	return find_children("*", "Sprite2D", true, false).filter(func(n: Node) -> bool: return n is Fx.Husk and not n.is_queued_for_deletion())


## Untyped: a freed object passed to a typed parameter is a script error on 4.7.2.
func _alive(c) -> bool:
	return is_instance_valid(c) and not c.is_queued_for_deletion()


## The hits themselves, with no player: Spec.CRAWLER_HP of them, the guard waited out between two.
func test_hits_to_kill(c: Crawler) -> void:
	var room_id := c.room_id
	var cell := c.cell
	check(c.hp == Spec.CRAWLER_HP and c.harmful() and c.hittable() and not c.flinching(),
			"a crawler is built with Spec.CRAWLER_HP hits, %d (GDD Combat, enemy table), harmful, hittable and not flinching (hp %d)" % [Spec.CRAWLER_HP, c.hp])
	check(cell != Vector2i(-1, -1) and not Game.dive.is_killed(room_id, cell), "(premise) it was built from a cell, %s, not killed this dive" % [cell])
	var survived := 0
	for i in Spec.CRAWLER_HP - 1:
		c.take_hit()
		if _alive(c) and not Game.dive.is_killed(room_id, cell) and c.hp == Spec.CRAWLER_HP - 1 - i:
			survived += 1
		await frames(_cooldown_ticks + 1)
	check(survived == Spec.CRAWLER_HP - 1, "every hit but the last leaves it alive, one hit down, its cell not marked killed (%d of %d)" % [survived, Spec.CRAWLER_HP - 1])
	c.take_hit()
	check(not _alive(c) and Game.dive.is_killed(room_id, cell), "hit %d kills it and marks its cell killed for the dive" % Spec.CRAWLER_HP)
	await frames(2)


## What a hit it survives shows and how long each part lasts, tick by tick.
func test_flinch_pose(c: Crawler) -> void:
	c.take_hit()
	check(c._sprite.scale.is_equal_approx(Crawler.FLINCH_SCALE) and c.flinching() and not c.harmful() and not c.hittable(),
			"on the tick of a hit it survives: the sprite squashed to %s, flinching, harmless, not hittable (scale %s)" % [Crawler.FLINCH_SCALE, c._sprite.scale])
	var guard_over := -1
	var flinch_over := -1
	var x0 := c.position.x
	for i in range(1, 61):
		await frames(1)
		if guard_over < 0 and c.hittable():
			guard_over = i
		if flinch_over < 0 and c.harmful():
			flinch_over = i
	check(guard_over == _cooldown_ticks, "it can be hit again %d ticks later, Spec.ATTACK_COOLDOWN's %d (GDD: \"cannot be hit again for one attack cooldown\")" % [guard_over, _cooldown_ticks])
	# 0.3 s counted down a sixtieth at a time leaves a float's remainder at tick 18, so it is 19:
	# never under the spec's time, and at most a tick over.
	check(flinch_over >= _flinch_ticks and flinch_over <= _flinch_ticks + 1 and flinch_over > guard_over,
			"it hurts again %d ticks later, Spec.CRAWLER_FLINCH's %d or one more, after the guard has ended" % [flinch_over, _flinch_ticks])
	check(c._sprite.scale.is_equal_approx(Crawler.DENTED_SCALE) and Crawler.DENTED_SCALE != Vector2.ONE and c._sprite.modulate == Color.WHITE and c._sprite.self_modulate == Color.WHITE,
			"a second later the sprite rests dented at %s, a shape and no change of colour (scale %s, modulate %s)" % [Crawler.DENTED_SCALE, c._sprite.scale, c._sprite.modulate])
	check(c.position.x != x0, "a hoverer drifts on through its flinch (x %.1f -> %.1f)" % [x0, c.position.x])


## The Player's own rule, on a body with no guard: a pogo swing held over it for all its ticks hits
## it once, and the next swing hits it again.
func test_one_hit_per_swing() -> void:
	await _settle()
	var tough := Tough.new()
	tough.position = Vector2(FALL_X, 200.0)
	_room.add_child(tough)
	var cd := _player._swing_cd
	var swings := 0
	var chain_before := _player.chain.count
	for i in 60:
		_press_attack(i)
		place(tough.global_position + OVER)  # every tick: the box never leaves the body
		await frames(1)
		if _player._swing_cd > cd:
			swings += 1
		cd = _player._swing_cd
		if swings == 2 and _player._swing_left <= 0.0:
			break
	_release_all()
	check(swings == 2 and tough.hits.size() == 2, "a body held under two whole pogo swings takes one hit from each (swings %d, hits %d)" % [swings, tough.hits.size()])
	check(_player.chain.count == chain_before + 2, "...and each swing counts its one link (chain %d, from %d)" % [_player.chain.count, chain_before])
	tough.queue_free()
	await frames(2)


## The case measured before the guard: the first hit lands late in its swing, Attack is pressed
## all the time and the box never leaves the hoverer, so the next swing starts a few ticks later
## with the hoverer still under it. It must wait out the cooldown from the first hit, and then
## take the hit it has been holding.
func test_guard(c: Crawler) -> void:
	await _settle()
	var hits: Array[int] = []
	var on_hit := func() -> void: hits.append(Engine.get_physics_frames())
	_player.pogo_hit.connect(on_hit)
	var cd := _player._swing_cd
	var wait := -1
	var over := false
	var chain_before := _player.chain.count
	for i in 120:
		_press_attack(i)
		if wait == 0:
			over = true
		wait = maxi(wait - 1, -1)
		if over and _alive(c):
			place(c.global_position + OVER)
		await frames(1)
		var started := _player._swing_cd > cd
		cd = _player._swing_cd
		if started and wait < 0 and not over:
			wait = 6  # into the box late in the first swing
		if hits.size() == Spec.CRAWLER_HP:
			break
	_release_all()
	_player.pogo_hit.disconnect(on_hit)
	var got := hits.size() == Spec.CRAWLER_HP and Spec.CRAWLER_HP >= 2
	check(got and not _alive(c), "a hoverer kept under the pogo box, Attack pressed all the time: %d counted hits kill it (got %d)" % [Spec.CRAWLER_HP, hits.size()])
	if not got:
		return
	var gap := hits[1] - hits[0]
	check(gap >= _cooldown_ticks, "two hits on one crawler are %d frames apart, never under Spec.ATTACK_COOLDOWN's %d (6 before the guard)" % [gap, _cooldown_ticks])
	# The cooldown is game time and the hitstop (0.075 s of real time) stretches it by 4 or 5 frames.
	check(gap <= _cooldown_ticks + 6, "...and the swing that found it guarded takes its hit as the guard ends, not a swing later (%d frames; the cooldown's %d and the hitstop)" % [gap, _cooldown_ticks])
	check(_player.chain.count == chain_before + Spec.CRAWLER_HP, "every hit is a link (chain %d, from %d)" % [_player.chain.count, chain_before])


## Plain play: fall on a hoverer and pogo, come back down on it and pogo again. Two links from one
## crawler (sonlm, 2026-12-02), the first leaves it dented, the second kills it, and the player is
## never touched. x follows the drift, so the case is about the hits and not the steering.
func test_two_links(c: Crawler) -> void:
	await _settle()
	var hits: Array[Dictionary] = []
	var id := c.get_instance_id()
	var on_hit := func() -> void:
		var alive: bool = is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
		hits.append({frame = Engine.get_physics_frames(), chain = _player.chain.count, alive = alive, hp = instance_from_id(id).hp if alive else 0})
	_player.pogo_hit.connect(on_hit)
	var hp_before := _player.health.hp
	var chain_before := _player.chain.count
	var sparks: Array[int] = []
	_new_sparks()
	place(c.global_position + Vector2(0.0, -70.0))
	for i in 240:
		_press_attack(i)
		if _alive(c):
			_player.global_position.x = c.global_position.x
		await frames(1)
		if hits.size() > sparks.size():
			sparks.append(_new_sparks())
		if hits.size() == Spec.CRAWLER_HP:
			break
	_release_all()
	_player.pogo_hit.disconnect(on_hit)
	var got := hits.size() == Spec.CRAWLER_HP and Spec.CRAWLER_HP == 2
	check(got, "falling on one hoverer with Attack pressed: %d counted hits (got %d)" % [Spec.CRAWLER_HP, hits.size()])
	if not got:
		return
	check(hits[0].chain == chain_before + 1 and hits[0].alive and hits[0].hp == 1, "the first hit is a link and leaves it alive with one hit left (chain %d, from %d; hp %d)" % [hits[0].chain, chain_before, hits[0].hp])
	check(hits[1].chain == chain_before + 2 and not hits[1].alive, "the second, %d frames later, is a link too and kills it (chain %d)" % [hits[1].frame - hits[0].frame, hits[1].chain])
	check(_player.health.hp == hp_before, "the player is never touched between the two (hp %d, from %d)" % [_player.health.hp, hp_before])
	check(sparks == [0, 1], "the sparks are the kill's: none on the hit it survives, one burst on the hit that kills (%s)" % [sparks])


## Contact through the flinch: the player put right on a hoverer that was just hit is not hurt
## until the flinch is over, and is hurt then (so the first half is not a contact that never was).
func test_harmless_flinch(c: Crawler) -> void:
	await _settle()
	var hp_before := _player.health.hp
	c.take_hit()
	var hurt_at := -1
	for i in range(1, 61):
		place(c.global_position)
		await frames(1)
		if _player.health.hp < hp_before:
			hurt_at = i
			break
	check(hurt_at >= _flinch_ticks, "standing in a hoverer that was just hit: no damage for Spec.CRAWLER_FLINCH's %d ticks (hurt at tick %d)" % [_flinch_ticks, hurt_at])
	check(hurt_at >= 0 and hurt_at <= _flinch_ticks + 3, "...and hurt once the flinch is over: the contact was real (tick %d; the overlap list is two frames behind a teleport)" % hurt_at)
	c.die()
	await _settle()
	await frames(40)  # the invulnerability after that hit runs out before the next case


## A walker stands still through its flinch and walks on the way it was going.
func test_walker_stands() -> void:
	await _settle()
	var walker: Crawler = _room.spawn(CrawlerScene, Vector2(FLOOR_X, STAND_Y + 6.0), {hover = false})
	await frames(20)
	var before := walker.position.x
	await frames(10)
	var step := (walker.position.x - before) / 10.0
	check(walker.is_on_floor() and absf(step) > 0.2, "(premise) a walker on the floor, walking %.2f px a tick" % step)
	walker.take_hit()
	await frames(2)  # the tick of the hit and one more: the walk already has a move under way
	var held := walker.position.x
	var moved_at := -1
	for i in range(3, 61):
		await frames(1)
		if absf(walker.position.x - held) > 0.05:
			moved_at = i
			break
	check(moved_at >= _flinch_ticks, "hit, it stands still for Spec.CRAWLER_FLINCH's %d ticks (it moved again at tick %d)" % [_flinch_ticks, moved_at])
	await frames(5)
	check(moved_at >= 0 and signf(walker.position.x - held) == signf(step), "...then walks on the way it was going")
	walker.die()
	await frames(2)


## The guarantee the flinch is for: a walker that is already touching the player when the first
## slash lands dies to the second, started on the cooldown, and the player takes no damage. The
## control shows the same contact does hurt when nothing is slashed.
func test_two_slashes() -> void:
	await _settle(true)
	var hp_before := _player.health.hp
	var front := Vector2(8.0 * _player._facing, 6.0)
	var control: Crawler = _room.spawn(CrawlerScene, _player.global_position + front, {hover = false})
	var hurt := false
	for i in 20:
		control.position = _player.global_position + front
		await frames(1)
		hurt = hurt or _player.health.hp < hp_before
	check(hurt, "(control) a walker held 8 px in front of the standing player, nothing slashed: the contact hurts (hp %d, from %d)" % [_player.health.hp, hp_before])
	control.die()
	await _settle(true)
	await frames(40)  # past the invulnerability of the control's hit
	hp_before = _player.health.hp
	var walker: Crawler = _room.spawn(CrawlerScene, _player.global_position + front, {hover = false})
	var id := walker.get_instance_id()
	var hit_frames: Array[int] = []
	var hp_seen := walker.hp
	var sparks: Array[int] = []
	var froze: Array[bool] = []
	var recoil_x := 0.0
	var husks_at_kill := 0
	var husk_away := false
	var husk_looks := true
	_new_sparks()
	for i in 80:
		_press_attack(i)
		if is_instance_id_valid(id) and not walker.is_queued_for_deletion():
			walker.position.x = _player.global_position.x + front.x  # it never backs off: the worst case
		await frames(1)
		var alive := is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
		var hp_now: int = instance_from_id(id).hp if alive else 0
		if hp_now < hp_seen:
			hit_frames.append(Engine.get_physics_frames())
			hp_seen = hp_now
			sparks.append(_new_sparks())
			froze.append(Game.clock.is_active(&"hitstop"))
			if alive:
				recoil_x = walker._sprite.position.x
		if not alive:
			var husks := _husks()
			husks_at_kill = husks.size()
			if husks_at_kill == 1:
				var husk: Sprite2D = husks[0]
				var x0 := husk.global_position.x
				var w0 := husk.scale.x
				var colour := husk.modulate
				await frames(6)
				husk_away = signf(husk.global_position.x - x0) == signf(_player._facing) and absf(husk.global_position.x - x0) > 4.0
				husk_looks = husk.scale.x < w0 and husk.modulate == colour and husk.self_modulate == Color.WHITE and husk.texture == preload("res://art/crawler.png")
			break
	_release_all()
	var dead := not is_instance_id_valid(id) or instance_from_id(id).is_queued_for_deletion()
	check(dead and hit_frames.size() == Spec.CRAWLER_HP and _player.chain.count == 0, "the same walker, Attack pressed all the time: %d slashes kill it, no link (hits %d, chain %d)" % [Spec.CRAWLER_HP, hit_frames.size(), _player.chain.count])
	check(_player.health.hp == hp_before, "...and the player takes no damage: each hit's flinch outlasts the cooldown to the next slash (hp %d, from %d)" % [_player.health.hp, hp_before])
	if hit_frames.size() >= 2:
		var gap := hit_frames[1] - hit_frames[0]
		check(gap >= _cooldown_ticks, "the two slashes land %d frames apart, Spec.ATTACK_COOLDOWN's %d or more" % [gap, _cooldown_ticks])
		check(gap < Fx.BURST_GAP_TICKS and sparks == [0, 1], "(premise) %d frames is inside the burst gap's %d; the hit it survives plays no sparks and the kill plays its burst all the same (%s)" % [gap, Fx.BURST_GAP_TICKS, sparks])
		check(froze == [true, true], "each slash that hits freezes the game, the hitstop a pogo hit has (%s)" % [froze])
	# Read a tick after the hit, so one step of the ease back (a fifth) may already be taken.
	check(signf(recoil_x) == signf(_player._facing) and absf(recoil_x) >= Crawler.RECOIL * 0.79 and absf(recoil_x) <= Crawler.RECOIL + 0.01,
			"the hit it survives jolts its sprite %.0f px away from the player, the body staying put (sprite x %+.1f a tick later, facing %+d)" % [Crawler.RECOIL, recoil_x, _player._facing])
	check(husks_at_kill == 1 and husk_away and husk_looks, "the kill leaves one husk: the crawler's sprite, thrown away from the player and shrinking, its colour unchanged (husks %d, away %s, looks %s)" % [husks_at_kill, husk_away, husk_looks])
	await frames(Fx.HUSK_TICKS + 2)
	check(_husks().is_empty(), "...and the husk frees itself within Fx.HUSK_TICKS, %d ticks" % Fx.HUSK_TICKS)
	await frames(2)


## Where the kill still has no sparks: two walkers under one slash, the first on its last hit. The
## slash kills it (sparks, recorded) and hits the second, and the next slash kills the second
## inside the burst's gap. That kill is quiet, as the cap requires; its husk is what it shows.
func test_kill_after_kill() -> void:
	await _settle(true)
	var hp_before := _player.health.hp
	var front := Vector2(10.0 * _player._facing, 6.0)
	var a: Crawler = _room.spawn(CrawlerScene, _player.global_position + front, {hover = false})
	var b: Crawler = _room.spawn(CrawlerScene, _player.global_position + front + Vector2(4.0 * _player._facing, 0.0), {hover = false})
	a.hp = 1
	var ids: Array[int] = [a.get_instance_id(), b.get_instance_id()]
	var kills: Array[Dictionary] = []
	var dead := [false, false]
	_new_sparks()
	for i in 80:
		_press_attack(i)
		for n in 2:
			if not dead[n]:
				instance_from_id(ids[n]).position.x = _player.global_position.x + front.x + 4.0 * n * _player._facing
		var husks_before := _husks().size()
		await frames(1)
		for n in 2:
			if not dead[n] and (not is_instance_id_valid(ids[n]) or instance_from_id(ids[n]).is_queued_for_deletion()):
				dead[n] = true
				kills.append({who = n, frame = Engine.get_physics_frames(), sparks = _new_sparks(), husks = _husks().size() - husks_before})
		if dead[0] and dead[1]:
			break
	_release_all()
	var got: bool = kills.size() == 2 and kills[0].who == 0 and kills[1].who == 1
	check(got, "two walkers under one slash, the nearer on its last hit: it dies to the first slash and the other to the next (kills %s)" % [kills.map(func(k: Dictionary) -> int: return k.who)])
	if not got:
		return
	var gap: int = kills[1].frame - kills[0].frame
	check(gap < Fx.BURST_GAP_TICKS and kills[0].sparks == 1 and kills[1].sparks == 0,
			"the second kill comes %d frames after the first, inside the burst gap's %d: the first sparks and the second cannot (sparks %d, %d)" % [gap, Fx.BURST_GAP_TICKS, kills[0].sparks, kills[1].sparks])
	check(kills[0].husks >= 1 and kills[1].husks >= 1, "...and each kill throws its husk, the quiet one too (husks added %d, %d)" % [kills[0].husks, kills[1].husks])
	check(_player.health.hp == hp_before, "...with no damage to the player (hp %d, from %d)" % [_player.health.hp, hp_before])
	await frames(Fx.HUSK_TICKS + 2)


## The same guarantee whenever in the first slash the hit lands: the walker is put in front a set
## number of ticks after a slash starts, with Attack pressed all the time. A hit on the slash's
## last active tick is the tight one: the guard then ends on the next slash's last active tick,
## and the flinch a few ticks after that. Only arrivals the running slash still reaches are tried
## (the overlap list is about three ticks behind the move): a walker that arrives between two
## slashes touches a player who has not hit it, which hurts with one-hit crawlers too.
func test_slash_phases() -> void:
	var front := Vector2(8.0 * _player._facing, 6.0)
	var offsets: Array[int] = []  # first hit, in ticks after its slash started
	var bad: Array[String] = []
	for k in ARRIVALS:
		await _settle(true)
		var hp_before := _player.health.hp
		var walker: Crawler = _room.spawn(CrawlerScene, _player.global_position + Vector2(-60.0 * _player._facing, 6.0), {hover = false})
		walker.set_physics_process(false)  # held where the test puts it until it is in front
		var id := walker.get_instance_id()
		var cd := _player._swing_cd
		var swing_age := -1  # ticks since the last slash started
		var placed := false
		var first_hit := -1
		var hp_seen := walker.hp
		for i in 120:
			_press_attack(i)
			var alive := is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
			if alive and (placed or swing_age == k):
				if not placed:
					placed = true
					walker.set_physics_process(true)
				walker.position.x = _player.global_position.x + front.x
			await frames(1)
			swing_age = 0 if _player._swing_cd > cd else (swing_age + 1 if swing_age >= 0 else -1)
			cd = _player._swing_cd
			alive = is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
			var hp_now: int = instance_from_id(id).hp if alive else 0
			if hp_now < hp_seen and first_hit < 0:
				first_hit = swing_age
			hp_seen = hp_now
			if not alive:
				break
		_release_all()
		var dead := not is_instance_id_valid(id) or instance_from_id(id).is_queued_for_deletion()
		if first_hit >= 0 and not first_hit in offsets:
			offsets.append(first_hit)
		if not dead or _player.health.hp != hp_before:
			bad.append("in front %d ticks into a slash: first hit at swing tick %d, walker %s, hp %d from %d" % [k, first_hit, "dead" if dead else "alive", _player.health.hp, hp_before])
		if not dead:
			instance_from_id(id).die()
			await frames(2)
	offsets.sort()
	var slash_ticks := 8  # GDD Attack: "Slash … active 0.12 s": 7.2 ticks, so a slash can hit on 8
	check(bad.is_empty(), "a walker put in front %d different ticks into a slash, Attack pressed all the time: it always dies to the next slash with no damage to the player (%s)" % [ARRIVALS, bad])
	check(offsets.size() == ARRIVALS and offsets.has(slash_ticks - 1) and not offsets.has(0),
			"...and each trial's first hit landed in the slash that was running, one of them on its last active tick, %d (first hits at swing ticks %s)" % [slash_ticks - 1, offsets])
