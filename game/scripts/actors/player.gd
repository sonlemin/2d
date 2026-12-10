class_name Player
extends CharacterBody2D
## The descender. Runs, jumps, dashes, slashes on the ground and pogos (Attack in the air).
## Pogo hits feed the ChainState, which drives Blade Bloom (hitbox scale) and Chain-Light: the light
## radius its LightSource child reports to predators and shows through its BudgetLight (Story 1.20).
## Landing or holding Light past the tap window (Snuff) breaks the chain. A Light tap with 2 or more
## links is a Flare Toss (Story 1.23): half the chain becomes a thrown light that lures predators,
## and the chain goes on at what is left. A hit costs HP (Health, per life); a predator hurts only
## while monitorable. hurt() is the one damage path, for every source (Story 1.19 D2): World's spike
## poll calls it, and so does the contact poll here.
## Reads only its PlayerInput's intents, never Input (AR34, Story 1.8).

signal died
signal chain_changed(count: int)
## A pogo landed and counted: a link, the bounce. Emitted for every counted hit, burst or not.
signal pogo_hit
## A counted pogo hit played its part of the hit burst (the light swell): World kicks its
## CameraRig, which owns the shake (AR27). Not every counted hit does: the burst is rate-capped
## (NFR8, Fx.burst_allowed()). A slash kill's sparks are a burst too and emit nothing.
signal hit_burst
## A chain of `links` ended safely (a landing, a Snuff, a cling timeout, a room exit) and banked
## `embers` (Story 1.26 AC2): `at` is where its popup stands, in world space. World turns it into
## embers_banked for the gutter (D6). Never for a hit that breaks the chain, a death or a toss.
signal chain_banked(links: int, embers: int, at: Vector2)

# Gameplay numbers live in rules/tuning.gd and are read through Game.tuning each tick (AR15).
# These stay local because no system bends them (Story 1.3 D1).
const LIGHT_KICK := 18.0  ## px the visible light flares on a pogo hit; presentation: sensing reads LightSource.radius() (the chain's), never this (M1 player.light_kick).
const HITSTOP_SCALE := 0.05  ## time scale during a pogo hitstop: it only makes the freeze a freeze; its length is Tuning hitstop (Story 1.3 D3).
const FlareScene := preload("res://scenes/actors/flare.tscn")
## The bank popup's bottom centre from the origin: the sprite's top is 12 px up (player.tscn: a
## 16 x 24 sprite centred on the origin), and the popup stands 6 px over it (DESIGN spacing
## popup-lift; In-world UI positions, Bank popup).
const BANK_POPUP_AT := Vector2(0, -18)

var chain := ChainState.new()
var health := Health.new()  ## per-life (AR12): a respawn is a new Player, so full HP (FR13)
var is_dead := false
## The cause id of the hit that killed this life (Health.CAUSES), or &"" for a death with no cause
## (World's backstops, a test's die()). The death card reads it (Story 1.29).
var death_cause: StringName = &""
## The held embers this life's chain lost at its death (chain.lose()). World hands them to the death
## cost (SlotState.apply_death(), Story 1.22 D3), which the tier turns into carried or lost.
var held_at_death := 0

var _facing := 1
var _coyote := 0.0
var _dash_left := 0.0
var _dash_dir := 1
var _jumping := false                   ## only a real jump may be cut short by releasing Jump
var _can_dash := true
var _swing_left := 0.0
var _swing_cd := 0.0
var _swing_is_pogo := false
var _swing_hit := false                 ## a swing connects at most once for the chain
var _swing_froze := false               ## a swing that is not a counted pogo freezes the game once, on its first hit (experiment 2026-12-02)
var _swing_struck: Array[int] = []       ## instance ids this swing has hit: a swing hits a body once, however many ticks it overlaps (an enemy can survive a hit since 2026-12-02)
var _clinging := false
var _cling_side := 0
var _kick_left := 0.0
var _flash_start := -1  # Engine.get_physics_frames() of the hit whose flash is drawing; -1 none
var _flash_white := false  # that flash may draw white (the Q1 gap allowed it)
## Engine.get_physics_frames() where the last white hit flash started, for the once-per-second gap
## (Q1); -1 never. Public: World hands it to the next life at a respawn, so the gap holds across a
## death (review of Story 1.19).
var last_white_frame := -1
## The physics frame the last burst played (a hit's sparks, light swell and camera kick, or a
## bank's sparks and bloom), -1 for never: one plays at most once per Fx.BURST_GAP_TICKS (NFR8;
## sonlm, 2026-11-29). Public for the same reason as last_white_frame: World carries it to the
## next life.
var last_burst_frame := -1
var _banked := 0  ## the embers the chain's last `banked` moved, until `ended` takes them: a break emits `banked` first (Story 1.26 AC2)
var _bank_burst := false  ## a safe end is waiting for its sparks: asked at the end of the tick, after the swing (D7)
var _ticking := false  ## inside this Player's own _physics_process, from the input sample to the contact poll
## A safe end made inside this tick, (links, embers), shown at the tick's end unless the player
## died in between (code review of 1.26; sonlm, 2026-12-10). Zero: none.
var _bank_wait := Vector2i.ZERO

@onready var _sprite: Sprite2D = $Sprite
@onready var _slash: Area2D = $Slash
@onready var _pogo: Area2D = $Pogo
@onready var _hurtbox: Area2D = $Hurtbox
## Public for tests and scripted moments (`player.input.lock()`).
@onready var input: PlayerInput = $PlayerInput
## The Chain-Light as predators sense it (AR28): radius() is chain.light_radius(); it sizes the light.
@onready var light_source: LightSource = $LightSource


func _ready() -> void:
	add_to_group("player")
	light_source.radius_fn = chain.light_radius
	chain.changed.connect(_on_chain_changed)
	chain.banked.connect(_on_banked)
	chain.ended.connect(_on_chain_ended)
	_set_swing_visible(false)
	_apply_bloom()
	chain.refill_cling(Game.tuning.f(&"cling_grace"))


func light_radius() -> float:
	return chain.light_radius()


func _physics_process(delta: float) -> void:
	# Before the dead return: a lethal hit flashes too, and its sprite must be restored (AC8).
	_tick_flash()
	_recover_squash()
	if is_dead:
		return
	_ticking = true
	input.sample()  # first, so every read this tick sees this tick's input (Story 1.8 D1)
	_tick_timers(delta)
	_handle_interact()
	_handle_snuff()
	_handle_flare()
	if not _handle_cling(delta):
		_handle_horizontal(delta)
		_handle_vertical(delta)
		_handle_attack()
	move_and_slide()
	if is_on_floor():
		_end_cling()
		chain.refill_cling(Game.tuning.f(&"cling_grace"))
		_coyote = Game.tuning.f(&"coyote_time")
		_can_dash = true
		_jumping = false
		chain.break_chain()  # Landing breaks the chain; the ground is a sanctuary.
	_process_swing()
	_poll_contacts()  # after the landing break, Snuff and cling: a hit on an escape tick finds the chain already banked (D3)
	_ticking = false
	_finish_bank()  # last: a death on this tick shows no bank, and a kill on it asked the burst's gate first (Story 1.26 D7)
	# The light eases in LightSource's own tick, which runs after this one (a child after its parent).


## The pogo squash eases back on the physics tick at one tick = 1/60 s of real time, as CameraRig
## and PlayerInput count it (Story 1.19). Physics ticks run at 60 per real second in a hitstop too,
## so the squash shows through the freeze; `delta / Engine.time_scale` in _process misread the hit
## frame (scaled before the request) and snapped it back at once (ledger, Story 1.16).
func _recover_squash() -> void:
	var real := 1.0 / Engine.physics_ticks_per_second
	_sprite.scale = _sprite.scale.lerp(Vector2.ONE, clampf(12.0 * real, 0.0, 1.0))


func _tick_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_swing_cd = maxf(_swing_cd - delta, 0.0)
	health.tick(delta)  # game time: a hitstop pauses it, as M1's _invuln did
	# Story 1.16 D4: alpha, not visible, so the reduce-flashing variant (steady transparency) is the
	# same path; the rate and both variants live in Fx's gate (NFR8, UX-DR126).
	_sprite.modulate.a = Fx.blink_alpha(health.invuln)


## ↓ (FR26, UX-DR118, Story 1.24 D2): runs the nearest interactable in range. The intent is the
## Player's and is true for one of its ticks (PlayerInput fires it standing still on the floor), so
## the Player asks, and an object only answers: any node in group `interactable` with
## can_interact(body) and interact(player). A room's objects tick before the Player and would read
## the edge a tick late. Nearest by position, a tie to the lower x, then the lower y, never group
## order. No consume: the edge clears itself at the next sample(), as light_tap does.
func _handle_interact() -> void:
	if not input.interact:
		return
	var best: Node2D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group(&"interactable"):
		var node := n as Node2D
		if node == null or node.is_queued_for_deletion() or not node.has_method(&"can_interact") \
				or not node.has_method(&"interact") or not node.call(&"can_interact", self):
			continue
		var d := global_position.distance_squared_to(node.global_position)
		var at := node.global_position
		if best == null or d < best_d or (d == best_d and (at.x < best.global_position.x \
				or (at.x == best.global_position.x and at.y < best.global_position.y))):
			best = node
			best_d = d
	if best != null:
		best.call(&"interact", self)


## Held past the tap window = Snuff; PlayerInput times it on real time (FR9). A tap is a Flare Toss
## (_handle_flare()): a hold that became a Snuff releases with no tap, so one press is never both.
func _handle_snuff() -> void:
	if input.snuff_active != chain.snuffed:
		chain.set_snuffed(input.snuff_active)


## Flare Toss (FR14, Story 1.23): a Light tap spends half the chain (ChainState.toss_flare(), which
## refuses under 2 links: on the ground and while snuffed the chain is 0, so neither needs a check)
## and throws a flare burning at the chain's light before the toss. The share of the held embers it
## banks reaches the dive through `banked`, like any bank, and shows no popup: a toss is no end of
## the chain (Story 1.26 AC2).
## No buffer and no cooldown (D5): light_tap is an edge sampled on real ticks, so a tap released in a
## hitstop tosses on that tick, and every toss after the fourth from a full chain needs a pogo.
## The room first: a toss with nowhere to put the flare must not spend the links.
func _handle_flare() -> void:
	if not input.light_tap:
		return
	var room := _fx_parent() as Room
	if room == null:
		return
	var radius := chain.toss_flare()
	if radius <= 0.0:
		return
	var t := Game.tuning
	# Q2 (sonlm, 2026-11-26): at the cap the flare with the least time left goes out and this one
	# takes its place; the toss is never refused, the chain is already spent. With flare_max 5 the
	# player's light and every flare are at most the 6-light budget (AR46).
	Flare.trim(get_tree(), maxi(int(t.f(&"flare_max")) - 1, 0))
	# From a cling (Q1): away from the wall, or it would stick beside you. `_clinging` is last
	# tick's (this runs before _handle_cling()), so the tick a cling starts asks the cling's own
	# start rule: a tap released on that tick threw into the wall, 4 px away (Story 1.23 review).
	# With Down held that rule starts no cling, so there is none to throw away from and the throw
	# follows the facing, as it does off a wall.
	var wall := _cling_side
	if not _clinging:
		wall = _cling_start_side()
	var dir := -wall if wall != 0 else _facing
	# From the body's centre, never a point ahead of it: the body's own space is always open air,
	# so a flare thrown while hugging a wall starts outside the wall and sticks on its first tick.
	room.spawn(FlareScene, room.to_local(global_position),
			{radius = radius, velocity = Vector2(dir * t.f(&"flare_throw_x"), t.f(&"flare_throw_y"))})


## Wall cling (hold Jump at a wall while falling): the chain pauses and its light hides.
## Release Jump = kick off the wall; Down = drop. Grace runs out -> the chain breaks (banks).
## Returns true while clinging (normal movement is skipped).
func _handle_cling(delta: float) -> bool:
	var t := Game.tuning
	if not _clinging:
		var side := _cling_start_side()
		if side == 0:
			return false
		_cling_side = side
		_clinging = true
		chain.set_clinging(true)
	# Jump is held all through a cling, so the only press that can be waiting is the one that
	# started it: it went into the cling (M1 never buffered it), not into a jump after the kick.
	input.consume(&"jump_pressed")
	if not input.cling_held:
		_end_cling()
		velocity = Vector2(-_cling_side * t.f(&"wall_kick_x"), t.f(&"wall_kick_y"))
		_facing = -_cling_side
		_sprite.flip_h = _facing < 0
		_kick_left = t.f(&"kick_lock")
		_jumping = false
		return true
	if input.down_held or _wall_side() != _cling_side:
		_end_cling()
		return false
	# The grace is the chain's (Story 1.26 D2): counted here on game time, read by the gutter's
	# grace bar and the cue beside the player.
	if chain.drain_cling(delta):
		chain.break_chain()  # grace is over: the chain ends safely, embers bank
	velocity = Vector2(0.0, t.f(&"cling_slide"))
	return true


func _end_cling() -> void:
	if _clinging:
		_clinging = false
		chain.set_clinging(false)


## The wall this player clings to now (-1 left, 1 right), or 0 while it clings to none. The cue
## beside the player draws on the other side (Story 1.26, UX-DR42).
func cling_side() -> int:
	return _cling_side if _clinging else 0


## The wall a cling starts on this tick (-1 left, 1 right), or 0 when none does: falling, Jump held,
## Down not held, no dash, a wall right beside the body. One rule for _handle_cling() and for the
## toss that runs before it, so both read the same tick the same way.
## Down drops off a wall (FR7), so a cling started with Down held ended on the tick it began, every
## tick, and each of those ticks took the waiting Jump press with it. Since Down in the air means
## down (experiment 2026-11-28, sonlm) a diver holds Down beside walls all the time, and a Jump
## pressed just before the landing was lost: that cling never starts.
func _cling_start_side() -> int:
	if is_on_floor() or velocity.y < 0.0 or _dash_left > 0.0 or not input.cling_held or input.down_held:
		return 0
	return _wall_side()


## Which side (-1 left, 1 right) has a wall right next to the body, or 0.
func _wall_side() -> int:
	for side in [_facing, -_facing]:
		if test_move(global_transform, Vector2(side * 2.0, 0.0)):
			return side
	return 0


func _handle_horizontal(delta: float) -> void:
	var t := Game.tuning
	var dir := input.move.x
	if dir != 0.0:
		_facing = int(signf(dir))
		_sprite.flip_h = _facing < 0
		_slash.scale.x = absf(_slash.scale.x) * _facing
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity.x = t.f(&"dash_speed") * _dash_dir  # direction is locked when the dash starts
		return
	if input.dash_pressed and _can_dash and not is_on_floor():
		_can_dash = false
		_dash_left = t.f(&"dash_time")
		_dash_dir = _facing
		_jumping = false
		velocity = Vector2(t.f(&"dash_speed") * _dash_dir, 0.0)
		return
	var accel := t.f(&"run_accel") if is_on_floor() else t.f(&"air_accel")
	if _kick_left > 0.0:
		_kick_left -= delta
		return
	velocity.x = move_toward(velocity.x, dir * t.f(&"run_speed"), accel * delta)


func _handle_vertical(delta: float) -> void:
	if _dash_left > 0.0:
		return  # dash ignores gravity
	var t := Game.tuning
	# Down in the air means down (experiment 2026-11-28, sonlm): a held Down trades the fall's float
	# for full gravity and a higher cap, the player's own choice of speed over warning (Pillar 1).
	# Rising is at full gravity either way, so Down changes nothing on the way up: from a pogo hit
	# to the top of its bounce (24 ticks, longer than NFR8's gap between two counted hits) every
	# tick is the same with Down held, and Down brings no second hit closer than the game has
	# without it.
	var fast := input.fast_fall_held
	var g := t.f(&"gravity") * (t.f(&"fall_gravity_scale") if velocity.y > 0.0 and not fast else 1.0)
	var cap := t.f(&"fast_fall_max") if fast else t.f(&"max_fall")
	if velocity.y > cap:
		# Down released mid-fall: brake at gravity's rate, never in one tick (a 60 px/s cut reads
		# as hitting something).
		velocity.y = maxf(velocity.y - t.f(&"gravity") * delta, cap)
	else:
		velocity.y = minf(velocity.y + g * delta, cap)
	# The press waits jump_buffer (FR1) of real time in PlayerInput, so a hitstop never eats it.
	if input.jump_pressed and _coyote > 0.0:
		velocity.y = t.f(&"jump_velocity")
		_jumping = true
		input.consume(&"jump_pressed")
		_coyote = 0.0
	if input.jump_released and _jumping and velocity.y < 0.0:
		velocity.y *= t.f(&"jump_cut")


func _handle_attack() -> void:
	# A press waits ATTACK_BUFFER of real time for the cooldown (Story 1.8 D9). The cooldown runs on
	# game time, so a press in a pogo's hitstop still runs out first, as in M1 (sonlm, 2026-11-18).
	if not input.attack_pressed or _swing_cd > 0.0:
		return
	input.consume(&"attack_pressed")
	_swing_is_pogo = not is_on_floor()  # in the air, Attack always pogoes (one key, still timed)
	_swing_left = Game.tuning.f(&"pogo_armed") if _swing_is_pogo else Game.tuning.f(&"slash_active")
	_swing_cd = Game.tuning.f(&"attack_cooldown")
	_swing_hit = false
	_swing_struck.clear()
	_swing_froze = false
	_set_swing_visible(true)


func _process_swing() -> void:
	if _swing_left <= 0.0:
		return
	_swing_left -= get_physics_process_delta_time()
	var box := _pogo if _swing_is_pogo else _slash
	# A pogo that reaches the ground (landing frame) is just a downward slash: no bounce, no link.
	var counts := _swing_is_pogo and not is_on_floor()
	# The hit's burst is rate-capped (NFR8): asked once per tick, before the bodies, so every body
	# this tick reaches gets the same answer, and recorded only when a burst plays, so a quiet hit
	# never pushes the next burst back. Quiet or not, the hit itself is whole.
	var now := Engine.get_physics_frames()
	var loud := Fx.burst_allowed(last_burst_frame, now)
	for body in box.get_overlapping_bodies():
		if not body.has_method("take_hit") or body.is_queued_for_deletion():
			continue
		var id := body.get_instance_id()
		if id in _swing_struck:
			continue
		# A crawler that survived a hit cannot be hit again for one cooldown (crawler.gd). It is
		# not struck: this swing takes its hit when the guard ends, if it still reaches.
		if body.has_method(&"hittable") and not body.hittable():
			continue
		_swing_struck.append(id)
		if body.has_method(&"hit_from"):
			body.hit_from(global_position)
		body.take_hit()
		# The sparks are the kill's (sonlm, 2026-12-02): two slashes land inside one burst gap, so
		# sparks on the first hit left every kill that followed it bare. A hit a body survives
		# shows the body's own flinch instead.
		if loud and body.is_queued_for_deletion():
			Fx.pop(_fx_parent(), body.global_position)
			last_burst_frame = now
		if counts and not _swing_hit:
			_swing_hit = true
			_on_pogo_hit(loud)
		elif not counts and not _swing_froze:
			# A slash that hits freezes too, once per swing (experiment 2026-12-02: "more
			# impact"); a counted pogo hit has its own freeze.
			_swing_froze = true
			_freeze_frame()
	if _swing_left <= 0.0:
		_set_swing_visible(false)


## `loud`: this hit plays its burst (the light swell, the camera kick). A hit inside
## Fx.BURST_GAP_TICKS of the last burst is quiet: everything else here still happens. No popup
## over the hit since Story 1.26 (Q2, sonlm 2026-12-10): the gutter's chain number pops instead.
func _on_pogo_hit(loud: bool) -> void:
	# The same bounce with Down held or not (feel check 2026-11-29, sonlm: a shorter bounce with
	# Down held was too short to steer and got in the way of a Down held by habit).
	velocity.y = Game.tuning.f(&"pogo_velocity")
	_jumping = false
	_dash_left = 0.0
	_can_dash = true  # pogo refreshes the air dash: keeps the chain steerable
	chain.refill_cling(Game.tuning.f(&"cling_grace"))
	chain.add_hit()
	_sprite.scale = Vector2(0.75, 1.3)  # stretch up out of the bounce
	pogo_hit.emit()
	if loud:
		# Recorded wherever any part of the burst plays: a hit the body survives plays no
		# sparks, and the swell and the kick still count against the gap.
		last_burst_frame = Engine.get_physics_frames()
		light_source.kick(LIGHT_KICK)
		hit_burst.emit()
	_freeze_frame()


## FR4: the Clock times the 75 ms in real time and ends it, even if this player is freed mid-freeze.
func _freeze_frame() -> void:
	var seconds := Game.tuning.f(&"hitstop")
	if seconds <= 0.0:
		return
	Game.clock.request(&"hitstop", HITSTOP_SCALE, seconds)


func _set_swing_visible(on: bool) -> void:
	_slash.visible = on and not _swing_is_pogo
	_pogo.visible = on and _swing_is_pogo


## Only stored: `banked` comes before `ended`, and a Flare Toss emits it with no `ended` at all,
## so what a bank shows is decided in _on_chain_ended(). A toss's share left here is written over
## by the next break's own `banked` (a chain with links always holds embers).
func _on_banked(amount: int) -> void:
	_banked = amount


## The end of the tick, for a bank (Story 1.26 AC2, D7). First a safe end this tick made: it is
## shown now, and not at all if the player died after it (a lethal touch on the landing tick:
## the contact poll runs after the landing break), so no popup stands over a death and no ember
## flies for it (code review of 1.26; sonlm, 2026-12-10). The embers did bank (Story 1.19 D3);
## the death's cost takes them as carried ones.
## Then the sparks and bloom: asked here, so a swing that kills on the landing tick has asked the
## gate first and keeps its sparks. One gate and one stamp with the hit burst: a bank inside
## Fx.BURST_GAP_TICKS of a burst is whole and has no sparks. A rest banks outside this tick (its
## deferred finish), so its sparks play at the end of the next one, in the rebuilt room; a room
## exit's are dropped by World (drop_bank_burst()); a dead player plays none.
func _finish_bank() -> void:
	if _bank_wait != Vector2i.ZERO:
		var waiting := _bank_wait
		_bank_wait = Vector2i.ZERO
		if not is_dead:
			_show_bank(waiting.x, waiting.y)
	if not _bank_burst:
		return
	_bank_burst = false
	if is_dead:
		return
	var now := Engine.get_physics_frames()
	if Fx.burst_allowed(last_burst_frame, now):
		last_burst_frame = now
		Fx.bank_burst(_fx_parent(), global_position)


## World's, at a room exit (code review of 1.26): the bank was made in World's tick, this
## Player's tick of the same frame would play the burst into the old room, and the swap frees
## that room before a frame is drawn. Sparks nobody saw must not stamp the gate: the first kill
## in the new room would be quiet for nothing (NFR8 limits what is seen).
func drop_bank_burst() -> void:
	_bank_burst = false


## Runtime spawns belong to the room, never to World (AR23, D8): the room frees them with itself.
## A bare test player with no World falls back to its parent.
func _fx_parent() -> Node:
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_method("current_room"):
		var room: Node = world.current_room()
		if room != null:
			return room
	return get_parent()


func _on_chain_changed(count: int) -> void:
	_apply_bloom()
	chain_changed.emit(count)


func _apply_bloom() -> void:
	var s := chain.bloom_scale()
	_slash.scale = Vector2(s * _facing, s)
	_pogo.scale = Vector2(s, s)



## Contact damage, polled every tick, never entered/exited (D3): a crawler or a lurker still
## overlapping when the invulnerability ends hits again. One hit per tick: a predator first (the
## larger hit, and deterministic), then a crawler.
## A predator counts only while `monitorable` is true when the poll reads it (Pillar 2: a predator
## damages only while monitorable). The overlap list lags a monitorable change by one physics step
## (probed on 4.7.2), so the poll reads the flag itself: a lurker that lost the scent this tick is
## harmless this tick, with no tick of lag.
## "In time" (D3): predators run before the player, so one already listed on the tick of an escape
## still reads monitorable here and hurts: the player was touched while it was lethal. It re-senses
## on the next tick, so any contact from then on is safe (smoke_rooms pins both sides).
func _poll_contacts() -> void:
	if is_dead or health.invulnerable():
		return
	for area in _hurtbox.get_overlapping_areas():
		if area.is_in_group(&"predator") and area.monitorable and not area.is_queued_for_deletion():
			# Only an enemy may leave contact_cause() out (dev guide); a predator without one would
			# be silently harmless.
			assert(area.has_method(&"contact_cause"), "predator %s has no contact_cause()" % area.name)
			hurt(area.contact_cause(), area.global_position)
			return
	for body in _hurtbox.get_overlapping_bodies():
		if not body.is_in_group(&"enemy") or not body.has_method(&"contact_cause") or body.is_queued_for_deletion():
			continue
		# An active pogo swing on this crawler wins over contact damage.
		if _swing_left > 0.0 and _swing_is_pogo and _pogo.overlaps_body(body):
			continue
		# A crawler that was just hit and lived is harmless through its flinch (crawler.gd).
		if body.has_method(&"harmful") and not body.harmful():
			continue
		hurt(body.contact_cause(), body.global_position)
		return


## The one way damage reaches a player (Story 1.19 D2), for every source. `cause` is a
## Health.CAUSES id; `from` is where the hit came from (knockback away from it), or Vector2.INF for
## none (spikes: World returns the player to safe ground instead). Returns whether it landed: false
## when dead or refused (invulnerable). Lethal first: a lethal hit is a death, so the held embers
## are lost, not banked ("only death loses held embers", GDD Health).
func hurt(cause: StringName, from := Vector2.INF) -> bool:
	if is_dead or health.hit(cause, Game.tuning.f(&"invuln_time")) == 0:
		return false
	if health.is_empty():
		_start_flash()  # a lethal hit flashes too when the gap allows; the flash runs out while dead (AC8)
		die(cause)
		return true
	chain.break_by_hit()  # FR11: held -> carried, and never a bank-heal (D4)
	_end_cling()
	_start_flash()
	_sprite.modulate.a = Fx.blink_alpha(health.invuln)  # from this tick's draw, not the next (steady under reduce flashing)
	if from.is_finite():
		var t := Game.tuning
		_jumping = false
		_dash_left = 0.0
		var away := signf(global_position.x - from.x)
		velocity = Vector2(t.f(&"knockback_x") * (away if away != 0.0 else -_facing), t.f(&"knockback_y"))
	return true


## The hit flash from this tick (Story 1.19 D9): drawn here for the hit tick, then ticked in
## _physics_process by physics frames, so a hit before or after this player's own tick shows the
## same 4 ticks. White at most once per Fx.HIT_FLASH_GAP_TICKS (Q1); Fx owns the gate and the dim.
## A hit inside the gap shows no white, a killing blow included (sonlm, review of Story 1.19: a dim
## or a white there reaches 3.5 flashes per second in a back-to-back death, over NFR8's cap of 3);
## the death card is the killing blow's feedback (Story 1.29).
func _start_flash() -> void:
	var now := Engine.get_physics_frames()
	_flash_white = Fx.white_flash_allowed(last_white_frame, now)
	if _flash_white:
		last_white_frame = now
	_flash_start = now if Fx.hit_flash(_sprite, 0, _flash_white) else -1


func _tick_flash() -> void:
	if _flash_start >= 0 and not Fx.hit_flash(_sprite, Engine.get_physics_frames() - _flash_start, _flash_white):
		_flash_start = -1


## FR12, D4: a chain banked safely (a landing, a Snuff, a cling timeout, a room exit) of
## bank_heal_min links or more heals 1 HP. A hit never does, and a death is no `ended` at all.
## A safe end that banked embers also shows the bank (Story 1.26 AC2). Inside this Player's own
## tick (a landing, a Snuff, a cling timeout) it waits for the tick's end, where a death in
## between cancels it (_finish_bank()). From outside it (World's exit poll, a rest's finish) it is
## shown at once: nothing of this tick can kill in between, and a rest's deposit must find the
## flight already started to end it.
func _on_chain_ended(links: int, by_hit: bool) -> void:
	var amount := _banked
	_banked = 0
	if by_hit or is_dead:
		return
	health.bank_heal(links, int(Game.tuning.f(&"bank_heal_min")))
	if amount <= 0:
		return
	if _ticking:
		_bank_wait = Vector2i(links, amount)
		return
	_show_bank(links, amount)


## The bank as shown: the popup, chain_banked for the gutter's flight, and the sparks' flag for
## _finish_bank().
func _show_bank(links: int, amount: int) -> void:
	var at := global_position + BANK_POPUP_AT
	Fx.bank_popup(_fx_parent(), at, links, amount)
	_bank_burst = true
	chain_banked.emit(links, amount, at)


## The Hurtbox in world space, for World's hazard poll (Story 1.19 D5). The room sits at the world
## origin, so world space is also room-local (World._poll_exits() reads positions the same way).
func hurt_rect() -> Rect2:
	var shape := _hurtbox.get_node("Shape") as CollisionShape2D
	var size := (shape.shape as RectangleShape2D).size
	return Rect2(shape.global_position - size / 2.0, size)


## An in-room teleport (World's spike return): still, out of any cling, dash or swing, no coyote
## jump, and never a smear (AR6).
func place_at(pos: Vector2) -> void:
	position = pos
	velocity = Vector2.ZERO
	_end_cling()
	_dash_left = 0.0
	_swing_left = 0.0
	_set_swing_visible(false)
	_coyote = 0.0
	_jumping = false
	_kick_left = 0.0  # no wall-kick lockout carried to the new spot
	reset_physics_interpolation()


## `cause`: the Health.CAUSES id that killed (hurt() passes it); &"" for a death with no cause
## (World's tunnelling and failed-room backstops, tests). The death card reads death_cause (1.29).
func die(cause: StringName = &"") -> void:
	if is_dead:
		return
	death_cause = cause
	is_dead = true
	light_source.extinguish()  # D5: nothing senses a dead player; a hunt of this light ends at once
	_end_cling()
	Game.clock.clear()  # a death mid-hitstop must not leave the respawn frozen
	# The chain stops at once; what its held embers become is the tier's (World's death cost, D3).
	held_at_death = chain.lose()
	velocity = Vector2.ZERO
	_set_swing_visible(false)
	died.emit()
