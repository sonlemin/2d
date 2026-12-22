class_name World
extends Node2D
## The game scene (AR19): holds the current room, the player, the camera, the darkness and the UI
## layer. Rooms change only through one swap path (AR24), for the first room, an exit and a
## respawn alike: always deferred, the old room out of the tree before it is freed. A death never
## reloads the scene (AR25): World emits `player_died`, counts the wait the death card fills, then
## rebuilds the respawn room (so enemies killed this dive stay dead) and spawns a fresh Player, then
## emits `player_spawned`, so anything bound to the player rebinds there.
## World owns that wait (Story 1.29 D1) and the card only shows it: `world/` names no UI, a card
## that never opened can't strand the player, and the count stops with a paused tree (Story 1.34).
## World also polls hazards like exits (Story 1.19 D5) and tracks the life's safe ground: the last
## floor tick that touched no hazard, seeded below the entry at every build (D6). A spike returns the
## player there; the Ember Cache drops at Room.floor_spot() of it (Story 1.22).
## A death's cost is applied here (Story 1.22 D3): the rule is SlotState.apply_death(), but the drop
## spot needs the room and the tracker, so a room without World (RoomHarness) costs nothing. Every
## build spawns the slot's cache when it lies in the new room (RoomLoader stays slot-free, D7).
## World also counts the slot's play time (real seconds, `_process`) and its depth record (the
## player's screen row, each tick), and checks a loaded respawn point before the first build
## (Story 1.21).
## World also holds the two commands the anchors and stations call through the `world` group (Story
## 1.24): offer_respawn(), which applies the "deeper" rule to the dive's respawn point, and rest(),
## the Lift Station's rest (heal, deposit, a new dive, a rebuild, the resume save), then `rested`.

## Every (re)spawn, including the first: bind to `player.chain` / the player here, never once.
signal player_spawned(player: Player)
## The player died (Story 1.29): `cause` is a Health.CAUSES id, or &"" for a backstop that is no hit;
## `cost` is last_death_cost(). After the death cost and the death log, on the tick of the death. The
## death card opens on it and the gutter's ember rows count on it; `Player.died` stays World's own.
signal player_died(cause: StringName, cost: Dictionary)
## Every room entry, including the first and a respawn's rebuild, after the player is placed.
signal room_entered(room_id: StringName)
## A rest is over (Story 1.24): healed, `deposited` embers banked for good, a new dive whose respawn
## point is this station, the room rebuilt and the resume save tried. After that build's
## `room_entered`, so a listener sees the new room, the HP and the total together. Story 1.32 hangs
## the rest sequence and the station menu on it.
signal rested(station_id: StringName, deposited: int)
## `amount` embers became carried at `at_view`, a point of the 480 x 270 view (Story 1.26 AC4,
## D6): a chain that ended safely, or an Ember Cache picked up. The gutter flies them into the
## carried row; the dive already holds them. One seam, so Gutters connects once and names no
## Player, and World does the world-to-view step with its own rect.
signal embers_banked(amount: int, at_view: Vector2)

const PlayerScene := preload("res://scenes/actors/player.tscn")
const EmberCacheScene := preload("res://scenes/objects/ember_cache.tscn")
## Applies the ≤ 6 light budget each physics tick, after the actors (Story 1.12 D5).
const LightBudgetNode := preload("res://scripts/world/light_budget.gd")
## The dive starts here unless the dive holds a respawn point: a loaded slot's resume point
## (Story 1.21), or an anchor or a station touched this dive (Story 1.24).
const START_ROOM := &"m1_shaft"
## s: the most one frame adds to the slot's play time (Story 1.21 D8): a stalled or backgrounded
## frame is not play.
const PLAY_TIME_STEP_MAX := 0.25
## Physics ticks from a death before skip_death() works (UX-DR85: 0.6 s, the M1 respawn delay), so a
## press made in the fight never skips the card. No life starts sooner than this after a death: the
## flash cap (NFR8) is proven across a death on it (test_fx).
const DEATH_LOCK_TICKS := 36
## Physics ticks from a death to the respawn when nothing skips it (UX-DR85: 5 s, sonlm 2026-12-22;
## about 3 s until then).
const DEATH_CARD_TICKS := 300
## Ambient brightness of the dark (CanvasModulate value). `Settings.brightness` picks the level;
## until Options (1.36) it changes only through DevTools' `--set=brightness:N`, for one session.
## Lower = more tension; too low and darkness turns into confusion (Pillar 2).
const AMBIENT_LEVELS: Array[float] = [0.07, 0.16, 0.28, 0.45]
## A blue cast, the deep zone's, since the palettes of 2026-12-21 (sonlm; GDD Art Style): M1's violet
## cast was (1.0, 0.86, 1.57). Its weight on brightness is the same (0.94 of a white's), so no
## brightness level is darker than the one sonlm looked at (level 3, 2026-12-17).
const AMBIENT_TINT := Color(0.82, 0.93, 1.4)  # in every zone until E4 applies the zone palettes to world art (ledger, Story 1.18 D10)

## Where a dive with no respawn point starts, and at which entry. Tests set them before add_child;
## DevTools' --room= sets them from inside _ready, before the first room is built (Story 1.11 D5).
var start_room: StringName = START_ROOM
var start_entry: StringName = &"spawn"

var _room: Room
var _player: Player
var _swap_pending := false
var _death_ticks := -1  # ticks since the death; -1 = alive, or the respawn is already on its way
var _safe_pos := Vector2.ZERO  # room-local (the room and World both sit at the origin, so it is the player's `position`); see last_safe_position()
var _last_white_frame := -1  # the retired Player's last_white_frame, for the next life (Q1)
var _last_burst_frame := -1  # ...and its last_burst_frame: the hit burst's gap holds across a death too (NFR8)
var _play_clock_usec := 0  # Time.get_ticks_usec() at the last frame counted as play; 0 = none since the start or a pause
var _last_death := {}  # the last death's SlotState.apply_death() report; see last_death_cost()

@onready var _darkness: CanvasModulate = $Darkness
@onready var _room_holder: Node2D = $RoomHolder
@onready var _camera: CameraRig = $Camera


func _ready() -> void:
	if OS.is_debug_build():
		add_child(load("res://scripts/dev/dev_tools.gd").new())  # path string, never preload: release presets exclude scripts/dev/ (1.13)
	add_to_group("world")
	var budget := LightBudgetNode.new()
	budget.world = self
	add_child(budget)
	# The entry scene boots Game once: it loads settings.json and the active slot and arms their
	# writes (Stories 1.4 D6, 1.21). A test adds World by hand and is never the current scene, so
	# tests can't touch the player's real files even through World. After DevTools above: an arg
	# that detaches the slot must be applied before the boot loads one (1.21 D12).
	if get_tree().current_scene == self:
		Game.boot()
	_apply_ambient()
	# A method, not a lambda: the connection drops when World is freed.
	Game.settings.changed.connect(_on_setting_changed)
	_check_respawn_point()
	_check_cache_room()
	var point := _respawn_point()
	# Not a physics callback, so the first room needn't wait for the end of the frame.
	_swap_room(point[0], point[1], true)


## AR20: what counts as "on screen", in world coordinates: the play area inside the gutters.
func play_rect() -> Rect2:
	return _camera.play_rect()


## A world position as a point of the 480 x 270 view (Story 1.26 AC4): the play area starts one
## gutter in. From the rig's own rect, never the engine camera (AR6).
func view_position(world_pos: Vector2) -> Vector2:
	return Vector2(CameraRig.GUTTER_WIDTH, 0) + world_pos - play_rect().position


## The player's own place in the view (Story 1.29): the respawn's circle of light opens there. Asked
## here because nothing under `ui/` keeps a Player.
func player_view_position() -> Vector2:
	return view_position(_player.global_position)


## Embers that just became carried, at a world position: a safe end of the chain (through
## Player.chain_banked) or a recovered Ember Cache, which calls this through the `world` group.
func show_banked(amount: int, at: Vector2) -> void:
	embers_banked.emit(amount, view_position(at))


## The rect the light budget counts as on screen (D2): the whole view, gutters included. A cost
## rule (the engine draws and culls lights against the viewport), not AR20's fairness rule.
func light_rect() -> Rect2:
	return _camera.view_rect()


func current_room() -> Room:
	return _room


## D6: where the player last stood on the floor touching no hazard, room-local, recorded exactly (so
## a return never lands in a spike). Every build seeds it with Room.ground_below(entry), so it is
## per life and per room, and an `up` arrival has clean floor before its first floor tick. The Ember
## Cache drops at Room.floor_spot() of it (Story 1.22 D6), so never in mid-air or over a hazard.
func last_safe_position() -> Vector2:
	return _safe_pos


## The last death's cost, SlotState.apply_death()'s report ({} before any death this session): the
## death card reads what was lost, dropped or destroyed (Story 1.29).
func last_death_cost() -> Dictionary:
	return _last_death.duplicate()  # a copy: no reader changes World's record (D2)


## AR24: the one way into another room for an exit (and later fast travel or a scripted moment).
## A rest stays in its room and goes through rest(), which rebuilds it on the same swap path.
## Deferred, so it never runs inside a physics callback; a second call before it runs is dropped.
## Ignored while the player is dead: the respawn rebuilds the respawn room anyway.
func enter_room(room_id: StringName, entry: StringName) -> void:
	if _swap_pending or not _player_alive():
		return
	_swap_pending = true
	_swap_room.call_deferred(room_id, entry, false)


## FR27, Story 1.24 D5: an anchor or a station the player touches offers itself as the respawn
## point, on every touched tick (D6); it is taken when it is deeper than the dive's point
## (DiveState.is_deeper()). True when the point moved. Called from a room child's tick, which runs
## after World's own and before the Player's: a swap may already be pending (ignored then), and so
## is an offer for a dead player or for an entry this room doesn't list.
## The dive's point counts as this room's only when the room lists it: a point here that the room
## no longer lists (a room edited since the save) has no row to compare, so it reaches the rule as
## no point at all and is replaced.
func offer_respawn(entry: StringName) -> bool:
	if _swap_pending or not _player_alive() or not _room.has_entry(entry):
		return false
	var than_room := Game.dive.respawn_room
	var than_row := 0
	if than_room == _room.id:
		if _room.has_entry(Game.dive.respawn_entry):
			than_row = _room.entry_cell(Game.dive.respawn_entry).y
		else:
			than_room = &""
	if not DiveState.is_deeper(_room.id, _room.entry_cell(entry).y, than_room, than_row):
		return false
	Game.dive.set_respawn(_room.id, entry)
	return true


## The Lift Station's rest (FR28, AR25, Story 1.24 D7): one command. Ignored while a swap is
## pending, the player is dead or `station_id` is not one of the room's entry objects: `spawn`, `up`
## and `down` are entries too, and a rest at `up` would write a resume point in the top opening,
## where an arrival is still falling (code review of 1.24, sonlm). An anchor or a station always
## stands on a floor (the validator's rule), so any entry object is a place to wake at; which kinds
## may rest is their own business, and today only the station calls this.
## It only claims the swap and defers the
## rest to the end of the frame: it is called from the Player's physics tick (through the station's
## interact()), where a room is never built, and the rest of that tick (a swing that kills, a
## contact hit) must be over before the dive is reset: a kill marked after the reset would leave
## that enemy dead in the rebuilt room. With the swap claimed, the exit poll, an offer and a second
## rest are ignored in between.
## Instant, with no input lock and no screen (D7): everything it changes is state.
func rest(station_id: StringName) -> void:
	if _swap_pending or not _player_alive() or not _room.entry_objects.has(station_id):
		return
	_swap_pending = true
	_finish_rest.call_deferred(station_id)


## The architecture's order (Safe-Cut Room Flow → the rest flow): bank a live chain, heal, deposit,
## a new dive with this station as its point, rebuild, save, announce.
func _finish_rest(station_id: StringName) -> void:
	if not _player_alive():
		# Died in the rest of the tick the ↓ was pressed in: no rest at all; the death takes its
		# course (the respawn claims the swap again when its wait is over).
		_swap_pending = false
		return
	var room_id := _room.id
	# Code review of 1.24 (sonlm, 2026-12-03): the room is asked before anything changes. Built
	# first and failed after, the rest was half done: healed, deposited and the dive emptied, then
	# the player killed by _swap_room()'s backstop, with no save. A room file can only stop loading
	# under a running game in an editor or debug run (a file edited on disk; never from a PCK), an
	# environment error: one warning and no rest at all. inspect() neither builds nor pushes errors.
	var info := RoomLoader.inspect(room_id)
	if not info.known or not info.errors.is_empty() or not station_id in info.entries:
		_swap_pending = false
		push_warning("World: no rest at '%s': room '%s' can't be built again (%s)" % [station_id, room_id,
				"no such room" if not info.known else "; ".join(info.errors.slice(0, 3)) if not info.errors.is_empty() else "the room has no such entry"])
		return
	var chain: ChainState = _player.chain
	if chain.count > 0:
		chain.break_chain()  # as at an exit: a cut never lands mid-chain. On the floor it is already 0
	_player.health.heal(Health.MAX)  # FR12; not reset(), which would also clear invulnerability
	var n := Game.slot.deposit_from(Game.dive)  # FR22: safe forever from here
	# A rest starts a new dive (AR14): nothing carried, every enemy back, and this station the
	# respawn point whatever the old one was (a deeper lit anchor takes over again when touched).
	Game.dive.reset()
	Game.dive.set_respawn(room_id, station_id)
	# The same swap path as an exit: the living player is carried over and placed on the station's
	# cell, flares go with the old room, a cache in this room is spawned again (AR13).
	_swap_room(room_id, station_id, false)
	if not _player_alive():
		# The rebuild failed although the room was valid a moment ago, and _swap_room()'s backstop
		# killed the player: no save, no `rested`. Not reached in a test (the check above refuses first).
		return
	# D8: a save that fails changes nothing else. Game warns and emits save_failed; the heal, the
	# deposit and the new dive stay in memory. Unarmed (a test, a detached DevTools session) it
	# writes nothing and the rest still stands.
	var err := Game.save_now()
	Log.info(Log.SAVE, "rest at %s: %d deposited, %d in all, save %s" % [station_id, n, Game.slot.deposited, error_string(err)])
	rested.emit(station_id, n)


## Play time (Story 1.21 D8): real seconds while World processes, so it stops with
## `SceneTree.paused` (World is pausable) and counts through the death wait. Wall time between
## frames, never `delta / Engine.time_scale`: that misreads on the frame a Clock request lands (the
## delta was scaled before the request), which is every pogo hit's hitstop. Probed on 4.7.2: 12
## hits in 4.00 s counted 5.59 s. Bookkeeping only; nothing here moves.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _play_clock_usec > 0:
		_count_play_time((now - _play_clock_usec) / 1000000.0)
	_play_clock_usec = now


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_play_clock_usec = 0  # the pause is not play: the first frame after it starts the clock again


## One frame's real seconds onto the slot, capped at PLAY_TIME_STEP_MAX. Its own method so a test
## can count a known step.
func _count_play_time(real_seconds: float) -> void:
	Game.slot.add_play_time(minf(real_seconds, PLAY_TIME_STEP_MAX))


## Exits are polled here, not overlapped (D2, as crawler contact is): the body centre past the
## floor or the ceiling crosses that side's exit. Then, on every tick that crossed nothing, the
## depth record (Story 1.21), the safe-ground tracker and the hazard poll (Story 1.19). World runs
## before its children, so all three read the player's last tick.
## While the player is dead only the wait runs (Story 1.29): one tick is 1 / 60 s of real time
## whatever the time scale, and the tree's pause stops it (AR36).
func _physics_process(_delta: float) -> void:
	if _death_ticks >= 0:
		_death_ticks += 1
		if _death_ticks >= DEATH_CARD_TICKS:
			_respawn()
		return
	if _swap_pending or not _player_alive():
		return
	if _poll_exits():
		return
	# D9: the deepest screen row reached, 0 = the top screen. The room's own row in E1 (the bottom
	# loop adds none); E4 adds the room's `map=` row to it.
	Game.slot.record_depth(maxi(floori(_player.position.y / Display.BASE.y), 0))
	var hurt_rect := _player.hurt_rect()
	var touching := _room.touches_hazard(hurt_rect)
	if _player.is_on_floor() and not touching:
		_safe_pos = _player.position
	if touching:
		_on_hazard()


## True when the player crossed an edge this tick (a swap is pending, or the backstop killed them).
func _poll_exits() -> bool:
	var side := &""
	if _player.position.y > _room.bounds().end.y:
		side = &"down"
	elif _player.position.y < 0.0:
		side = &"up"
	if side == &"":
		return false
	var exit := _room.exit(side)
	if exit.is_empty():
		_player.die()  # a closed edge was crossed (tunnelling): never fall forever
		return true
	# Crossing a floor opening arrives at the target's top entry, a ceiling opening at its bottom.
	_on_exit_reached(exit.target, &"up" if side == &"down" else &"down")
	return true


## D5: a spike costs 1 HP with no knockback (the GDD's row is a return, not a push) and, if the
## player lives, returns them to the last safe ground. Q2 (sonlm, 2026-11-22): while invulnerable
## there is no damage, but they are still returned, never left standing in spikes.
func _on_hazard() -> void:
	_player.hurt(&"spikes")
	if not _player_alive():
		return
	_player.place_at(_safe_pos)
	_camera.snap()


func _on_exit_reached(target: StringName, entry: StringName) -> void:
	var chain: ChainState = _player.chain
	if chain.count > 0:
		chain.break_chain()  # FR6, ADR-2 backstop: a cut never lands mid-chain; banks like a landing
		# The bank's popup is this room's and goes with it, and its embers fly (Story 1.26 D11).
		# Its sparks would be played into this room by the Player's tick of this same frame and
		# freed unseen: dropped, so they leave the burst's gate alone (code review of 1.26).
		_player.drop_bank_burst()
	enter_room(target, entry)


## The only place a room is built (D1). `respawn`: a fresh Player at `entry` (boot and death);
## otherwise the living player is carried over and placed (an exit, or a rest's rebuild).
func _swap_room(room_id: StringName, entry: StringName, respawn: bool) -> void:
	if not respawn and not _player_alive():
		# Died between the crossing and the end of the frame: never build, visit or announce a room
		# the player didn't reach; the pending respawn rebuilds the respawn room.
		_swap_pending = false
		return
	var room := RoomLoader.load_room(room_id, Game.dive)
	if room != null and not room.has_entry(entry):
		push_error("World: room '%s' has no entry '%s'" % [room_id, entry])
		room.queue_free()
		room = null
	if room == null:  # a content error, already pushed
		_swap_pending = false
		if not respawn:
			_player.die()  # outside the room with nowhere to go: never fall forever
		elif room_id != start_room or entry != start_entry:
			# A respawn point that failed to build: the dive's start instead. A loaded point is
			# checked before the first build (_check_respawn_point()), and DevTools checks --room=
			# before it sets the start, so this is the backstop for a point set in play. The point
			# is cleared, or every later death would try the same room and push the same error.
			Game.dive.set_respawn(&"", &"")
			_swap_room(start_room, start_entry, true)
		else:
			assert(false, "World: the start room '%s' failed to load (errors above)" % start_room)
		return
	if respawn and is_instance_valid(_player):
		_retire_player()  # before the new room's predators run _ready
	if _room != null:
		_room_holder.remove_child(_room)  # its predators and lights leave their groups now
		_room.queue_free()
	_room_holder.add_child(room)
	_room = room
	# Story 1.22 D7: the slot's cache, on every build of its room (the first, an exit, a respawn's
	# rebuild). Here, not in RoomLoader, so rooms still load standalone without a save; the room owns
	# and frees it (AR23). floor_spot() again: a save may be hand-edited or the room edited since.
	if Game.slot.has_cache() and Game.slot.cache_room == room_id:
		room.spawn(EmberCacheScene, room.floor_spot(Game.slot.cache_pos))
	# UX-DR5, Story 1.18 D2: the zone is the room's until E4 adds in-room boundaries and the cross-fade.
	# Before the warm-up, which outlines its label in the active zone's surface (code review of 1.18:
	# set after the camera snap, the warm-up drew the previous zone's). The room's own nodes ran
	# _ready above, on the old zone: whatever reads the palette there re-reads on `changed`.
	Game.palette.set_zone(room.zone)
	Fx.warm_up(room, room.entry_position(entry))  # AR46, Story 1.16 D10: each shared material's first draw is paid at the load
	if respawn:
		_spawn_player(entry)
	else:
		_player.position = room.entry_position(entry)
		# D3: from above the fall carries on across the cut; any other arrival starts still.
		if entry != &"up":
			_player.velocity = Vector2.ZERO
		_player.reset_physics_interpolation()  # AR6: a teleport, never a smear
	_safe_pos = room.ground_below(entry)  # D6: seeded at every build, so per life and per room
	_camera.apply_limits(room.bounds())
	_camera.snap()
	# Before the signals: a handler may call enter_room() again (a scripted moment).
	_swap_pending = false
	if respawn:
		player_spawned.emit(_player)
	Game.slot.visit(room_id)
	room_entered.emit(room_id)


func _player_alive() -> bool:
	return is_instance_valid(_player) and not _player.is_dead


## The dive's respawn point, or the dive's start while none is set (DiveState's rule). Anchors and
## stations set it through offer_respawn(), a rest through rest() (Story 1.24).
func _respawn_point() -> Array[StringName]:
	var room_id := Game.dive.respawn_room if Game.dive.respawn_room != &"" else start_room
	var entry := Game.dive.respawn_entry if Game.dive.respawn_entry != &"" else start_entry
	return [room_id, entry]


## Story 1.21 D13: a respawn point from a save that World can't use (a room that is gone or broken,
## an entry the room doesn't list) is an environment error: one warning, and the dive starts and
## respawns at the start room. Checked before the first build, so it never reaches RoomLoader's
## or `_swap_room()`'s push_error. `inspect().entries` lists `spawn`, the exit sides and every
## anchor and station id, so a point saved at a rest is kept (Story 1.24).
func _check_respawn_point() -> void:
	var room_id := Game.dive.respawn_room
	var entry := Game.dive.respawn_entry
	if room_id == &"" and entry == &"":
		return
	var info := RoomLoader.inspect(room_id)
	if info.known and info.errors.is_empty() and entry in info.entries:
		return
	push_warning("World: the saved respawn point '%s' / '%s' can't be used (%s); starting in %s" % [room_id, entry,
			"no such room" if not info.known else "the room is invalid" if not info.errors.is_empty() else "the room has no such entry", start_room])
	Game.dive.set_respawn(&"", &"")


## A saved Ember Cache in a room RoomLoader doesn't know (a hand-edited save, a room removed since
## the save) never spawns: say so once, instead of nothing (review of Story 1.22, probed). The cache
## stays in the slot, like any other the player doesn't reach: the next death destroys it (D4).
func _check_cache_room() -> void:
	if Game.slot.has_cache() and not RoomLoader.inspect(Game.slot.cache_room).known:
		push_warning("World: the saved Ember Cache lies in '%s', which is no known room; it can't be reached" % Game.slot.cache_room)


## The old Player leaves: out of groups `player` / `light_source` now, not at the end of the frame.
## Its last white hit flash goes to the next life, so "white at most once per second" (Q1) holds
## across a death: per life, a lethal white and a hit just after the respawn were 37 ticks apart
## (review of Story 1.19). Its last hit burst goes too (NFR8): DEATH_LOCK_TICKS is 36, past the
## burst's 20, so this only matters if the lock is ever made shorter than the gap.
func _retire_player() -> void:
	_last_white_frame = _player.last_white_frame
	_last_burst_frame = _player.last_burst_frame
	remove_child(_player)
	_player.queue_free()
	_player = null


## A fresh Player at `entry` in the current room; the old one, if any, goes first.
func _spawn_player(entry: StringName) -> void:
	if is_instance_valid(_player):
		_retire_player()
	_player = PlayerScene.instantiate()
	_player.last_white_frame = _last_white_frame
	_player.last_burst_frame = _last_burst_frame
	_player.position = _room.entry_position(entry)
	add_child(_player)
	move_child(_player, _room_holder.get_index() + 1)  # the player draws on top of the room
	_player.reset_physics_interpolation()  # AR6: a teleport, never a smear
	# Methods and bound callables, never lambdas capturing the player (a captured RefCounted leaks).
	_player.died.connect(_on_player_died)
	_player.chain.banked.connect(Game.dive.add_carried)  # M1's banked embers are M2's carried ones
	_player.chain.changed.connect(Game.slot.record_chain)
	_player.hit_burst.connect(_camera.kick.bind(CameraRig.POGO_SHAKE))  # the burst, not every hit: it is rate-capped (NFR8)
	_player.chain_banked.connect(_on_chain_banked)
	_camera.follow(_player)


## A life's chain ended safely with embers (Player.chain_banked): the gutter shows them fly.
func _on_chain_banked(_links: int, embers: int, at: Vector2) -> void:
	show_banked(embers, at)


func _on_player_died() -> void:
	# D3: the tier turns the held embers and the carried ones into carried, a cache or nothing.
	# What it cost is kept for last_death_cost(): the gutter's rows count down to it and the death
	# card names it (Story 1.29, through player_died below). No popup since Story 1.26.
	_last_death = Game.slot.apply_death(Game.dive, _player.held_at_death, _room.id, _room.floor_spot(_safe_pos))
	Game.slot.record_death(_player.death_cause, _room.id)
	_death_ticks = 0
	player_died.emit(_player.death_cause, last_death_cost())


## Physics ticks since the player died, or -1 while they live or the respawn is on its way. The death
## card fades by it (Story 1.29 D2), so the card and the wait can never disagree.
func death_ticks() -> int:
	return _death_ticks


## The death card's command: the respawn now. False, and nothing happens, before the lock is over,
## while the player lives, once the respawn is on its way (the wait's last tick included), and in a
## paused tree: the count stands still there, so the wait is not over (D1: World owns the wait; the
## UI layer runs on in a pause and could ask).
func skip_death() -> bool:
	if _death_ticks < DEATH_LOCK_TICKS or get_tree().paused:
		return false
	_respawn()
	return true


## AR25: the respawn room is always rebuilt, even when it is the current room: that is what keeps
## enemies killed this dive dead while the others return to their cells.
## Its callers run inside a physics tick, so the build is deferred, as every swap is.
func _respawn() -> void:
	_death_ticks = -1  # first: a second call this frame finds no death to end
	Game.clock.clear()  # AC3; player.die() already cleared at the moment of death
	var point := _respawn_point()
	_swap_pending = true
	_swap_room.call_deferred(point[0], point[1], true)


func _on_setting_changed(key: StringName) -> void:
	if key == &"brightness":
		_apply_ambient()


func _apply_ambient() -> void:
	var v := AMBIENT_LEVELS[Game.settings.brightness]
	_darkness.color = Color(v * AMBIENT_TINT.r, v * AMBIENT_TINT.g, minf(v * AMBIENT_TINT.b, 1.0))
