extends Node
## Smoke test for the death card and the wait it fills (Story 1.29). World owns the wait: a lock of
## 36 ticks, then a skip or tick 300, whatever is on screen. The wanted values below are this test's
## own, from UX-DR81–86 and sonlm's answers of 2026-12-22 and 2026-12-23: the GDD has none of them,
## so they can't live in spec.gd.
const WorldScene := preload("res://scenes/world/world.tscn")

const LOCK_TICKS := 36  ## UX-DR85: 0.6 s
const CARD_TICKS := 300  ## UX-DR85: 5 s (sonlm, 2026-12-22)
const FADE_TICKS := 12  ## AC1: 0.2 s, dim and text together
const PLAY := Rect2(60, 0, 360, 270)  ## the play area of the 480 x 270 view: the dim, and never the gutters
const DIM_ALPHA := 0.7  ## UX-DR81
const TEXT_X := 76  ## UX-DR81: 328 px centred on x 240
const TEXT_W := 328
const PITCH := 12  ## UX-DR81: body-line
const LABEL_TO_CAP := 3  ## a size-8 Label's top to its cap top (TextStyle, probed in 1.17)
const FIRST_CAP := {1: 131, 2: 125, 3: 119, 4: 113}  ## rows on the card -> the first row's cap top (mock: 2, 3 and 4 rows)
## One room per zone, and the zone's surface, HP and label colours (DESIGN; the test's own copy).
const ZONES := {
	&"violet": [&"m1_shaft", "#07142b", "#a8dcf5", "#3083c6"],
	&"dusk": [&"t_zone_a", "#081c22", "#a5e8cf", "#2a9087"],
	&"umber": [&"t_zone_b", "#081826", "#a6e2e2", "#2c8aa7"],
}
## AC3: each cause's two keys. Held to Health.CAUSES in both directions below.
const KEYS := {
	&"crawler_walker": ["DEATH_CRAWLER_WALKER_LINE", "DEATH_CRAWLER_WALKER_TIP"],
	&"crawler_hoverer": ["DEATH_CRAWLER_HOVERER_LINE", "DEATH_CRAWLER_HOVERER_TIP"],
	&"lurker": ["DEATH_LURKER_LINE", "DEATH_LURKER_TIP"],
	&"spikes": ["DEATH_SPIKES_LINE", "DEATH_SPIKES_TIP"],
}
const CLOSERS: Array[StringName] = [&"jump", &"attack"]  ## the only two that close the card (sonlm, 2026-12-22)
const QUIET_TICKS := 24  ## 0.4 s with every gameplay button up before a press may close it, in the card's first 1.5 s
const OPEN_TICKS := 90  ## 1.5 s: from here a fresh Jump or Attack closes it whatever the hands are doing (sonlm, 2026-12-23)
const REVEAL_TICKS := 30  ## 0.5 s: the circle of light that opens from the diver in the new life
const REVEAL_R0 := 24  ## px, its radius on the first tick
const REVEAL_DARK := 0.9  ## the dark outside it: the zone's surface at 90% (decision log, 2026-12-22)
const COUNT_TICKS := 30  ## UX-DR84: 500 ms
const ICON_GAP := 20  ## DESIGN, Ember counter: an icon's picture changes at most once per 20 ticks, 3 a second
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]  ## the arrows: they never close the card (sonlm, 2026-12-22)
const AMBER := "#ffd27a"
## The ember icons as the mock draws them, and where: [x, held y, carried y, cell] side by side and stacked.
const EMBER := [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]
const EMBER_OUTLINE := [".XXX.", "X...X", "X...X", "X...X", ".XXX."]
const ICONS := {false: [14, 96, 108, 1], true: [25, 120, 154, 2]}
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]

var _failures := 0
var _world: World
var _spawned: Array[Player] = []
var _deaths: Array = []  # [cause, cost] of each World.player_died


func run() -> void:
	await test_wait()
	await test_skip_command()
	await test_player_died()
	await test_death_log()
	RoomLoader.add_root("res://tests/rooms/zones")
	await test_causes()
	await test_tier_rows()
	await test_zones()
	await test_fade()
	await test_held_buttons()
	await test_fresh_press()
	await test_leftover_presses()
	await test_arrow_keys()
	await test_reveal()
	await test_reveal_rules()
	await test_pause_and_backstop()
	await test_ember_count()
	await test_ember_count_starts()
	await test_ember_count_ends()
	await test_icon_clock()
	Game.reset_for_tests()
	print("SMOKE PASS" if _failures == 0 else "SMOKE FAILED (%d)" % _failures)


func check(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		_failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# --- Setup ----------------------------------------------------------------------------------------

func _boot(room := &"m1_shaft") -> void:
	Game.reset_for_tests()
	_spawned.clear()
	_deaths.clear()
	_world = WorldScene.instantiate()
	_world.start_room = room
	if room == &"t_zone_b":
		_world.start_entry = &"up"
	_world.player_spawned.connect(_on_spawned)
	_world.player_died.connect(_on_died)
	add_child(_world)
	await frames(10)


func _on_spawned(p: Player) -> void:
	_spawned.append(p)


func _on_died(cause: StringName, cost: Dictionary) -> void:
	_deaths.append([cause, cost])


func _p() -> Player:
	return _spawned[-1]


func _free_world() -> void:
	get_tree().paused = false
	_world.queue_free()
	await frames(2)


# --- World's wait (AC6, AC8) ----------------------------------------------------------------------

## No press: the next life comes at tick 300, counted in ticks of an unpaused tree at any time scale.
func test_wait() -> void:
	await _boot()
	check(_world.death_ticks() == -1, "death_ticks() is -1 while the player lives")
	_p().die(&"spikes")
	Game.clock.request(&"smoke_slow", 0.05, 30.0)
	check(_world.death_ticks() == 0, "...and 0 on the tick of the death (got %d)" % _world.death_ticks())
	await frames(50)
	var before := _world.death_ticks()
	check(before == 50 and Engine.time_scale < 0.1, "50 ticks later it is 50, at time scale %.2f (got %d)" % [Engine.time_scale, before])
	get_tree().paused = true
	await frames(100)
	check(_world.death_ticks() == before and _spawned.size() == 1, "a paused tree stops the count (still %d after 100 ticks)" % _world.death_ticks())
	get_tree().paused = false
	await frames(CARD_TICKS - 50 - 1)
	check(_spawned.size() == 1 and _world.death_ticks() == CARD_TICKS - 1, "no respawn by tick %d (count %d)" % [CARD_TICKS - 1, _world.death_ticks()])
	await frames(2)
	check(_spawned.size() == 2 and _world.death_ticks() == -1, "...and one at tick %d, with no press (lives %d, count %d)" % [CARD_TICKS, _spawned.size(), _world.death_ticks()])
	check(not Game.clock.is_active(&"smoke_slow"), "...which cleared the Clock")
	await _free_world()


func test_skip_command() -> void:
	await _boot()
	check(not _world.skip_death(), "skip_death() is refused while the player lives")
	await frames(2)
	check(_spawned.size() == 1, "...and respawns nobody")
	_p().die(&"lurker")
	var refused := 0
	for i in LOCK_TICKS:
		refused += 0 if _world.skip_death() else 1
		await get_tree().physics_frame
	check(refused == LOCK_TICKS and _spawned.size() == 1, "...and on every tick of the %d-tick lock (refused %d)" % [LOCK_TICKS, refused])
	check(_world.death_ticks() == LOCK_TICKS, "(premise) the count stands at %d" % _world.death_ticks())
	get_tree().paused = true
	var in_pause := _world.skip_death()
	get_tree().paused = false
	check(not in_pause and _world.death_ticks() == LOCK_TICKS, "in a paused tree it is refused though the lock is over: the wait stands still there (D1)")
	var first := _world.skip_death()
	var second := _world.skip_death()
	check(first and not second, "at tick %d it is taken, and a second call in the same frame is refused (got %s, %s)" % [LOCK_TICKS, first, second])
	await frames(3)
	check(_spawned.size() == 2 and _world.death_ticks() == -1, "...so exactly one new life spawns (lives %d)" % _spawned.size())
	await _free_world()


## Once per death, after the cost and the log, with a copy of the report.
func test_player_died() -> void:
	await _boot()
	Game.dive.add_carried(3)
	_p().die(&"crawler_hoverer")
	check(_deaths.size() == 1 and _deaths[0][0] == &"crawler_hoverer", "World.player_died fires once with the cause (got %s)" % [_deaths])
	var cost: Dictionary = _deaths[0][1]
	check(cost.tier == &"normal" and cost.carried_cached == 3 and cost == _world.last_death_cost(), "...and the death's cost, already applied (got %s)" % cost)
	cost.carried_cached = 99
	check(_world.last_death_cost().carried_cached == 3, "...as a copy: a listener can't change World's record")
	await _free_world()


## AC9: the log holds each caused death with the room it happened in.
func test_death_log() -> void:
	await _boot()
	_p().die(&"lurker")
	check(Game.slot.deaths == 1 and Game.slot.death_log == [{"cause": "lurker", "room": "m1_shaft"}], "a death by a lurker in m1_shaft is logged (got %s)" % [Game.slot.death_log])
	await frames(LOCK_TICKS)
	_world.skip_death()
	await frames(2)
	_p().die()
	check(_deaths.size() == 2 and _deaths[1][0] == &"", "a backstop's death has no cause (got %s)" % [_deaths[-1][0]])
	check(Game.slot.deaths == 2 and Game.slot.death_log.size() == 1, "...it counts and is not logged (deaths %d, entries %d)" % [Game.slot.deaths, Game.slot.death_log.size()])
	await _free_world()


# --- The card (AC1, AC2, AC3, AC4) ----------------------------------------------------------------

func _card() -> Control:
	return (_world.get_node("UI/ScreenRouter") as ScreenRouter).current()


func _rows() -> Array[Label]:
	var out: Array[Label] = []
	if _card() != null:
		out.assign(_card().find_children("*", "Label", true, false))
	return out


func _texts() -> Array:
	return _rows().map(func(l: Label) -> String: return l.text)


func _want(keys: Array) -> Array:
	return keys.map(func(k: String) -> String: return String(TranslationServer.translate(k)))


## What is wrong with the card's rows as drawn: place, box, colours, outline. Empty when right.
func _row_faults(zone: StringName) -> Array:
	var bad := []
	var rows := _rows()
	for i in rows.size():
		var l := rows[i]
		var cap: int = FIRST_CAP.get(rows.size(), -99) + PITCH * i
		if l.global_position != Vector2(TEXT_X, cap - LABEL_TO_CAP) or l.size.x != TEXT_W:
			bad.append("row %d at %s, %s wide" % [i, l.global_position, l.size.x])
		if l.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER or l.get_line_count() != 1 or l.get_minimum_size().x > TEXT_W:
			bad.append("row %d: alignment %d, %d lines, text %s px" % [i, l.horizontal_alignment, l.get_line_count(), l.get_minimum_size().x])
		var st := l.label_settings
		if st == null or st.font_color != Color(ZONES[zone][2 if i == 0 else 3] as String) or st.font_size != 8:
			bad.append("row %d: colour %s" % [i, st.font_color.to_html(false) if st else "none"])
		if st == null or st.stacked_shadow_count != 4 or range(st.stacked_shadow_count).any(func(n: int) -> bool: return st.get_stacked_shadow_color(n) != Color(ZONES[zone][1] as String)):
			bad.append("row %d: no surface outline" % i)
	return bad


## Kills the player and returns once the card has faded in. The Clock is cleared by the death.
func _kill(cause: StringName) -> void:
	_p().die(cause)
	await frames(FADE_TICKS + 2)


func _next_life() -> void:
	while _world.death_ticks() >= 0 and not _world.skip_death():
		await get_tree().physics_frame
	await frames(2)


## AC3: the two rows of every cause, the one row of none, and the table against Health.CAUSES.
func test_causes() -> void:
	var ours := KEYS.keys()
	var theirs := Health.CAUSES.keys()
	check(ours.all(func(c: StringName) -> bool: return c in theirs) and theirs.all(func(c: StringName) -> bool: return c in ours), "this test names every cause in Health.CAUSES and no other (%s)" % [theirs])
	check(DeathCard.LINES.keys().all(func(c: StringName) -> bool: return c in theirs) and theirs.all(func(c: StringName) -> bool: return DeathCard.LINES.has(c)), "...and so does the card's table: no cause falls back to the no-cause line")
	await _boot()
	check(_card() == null, "no screen is open while the player lives")
	for cause: StringName in KEYS:
		await _kill(cause)
		check(_card() is DeathCard and _texts() == _want(KEYS[cause]) and _row_faults(&"violet").is_empty(),
				"%s: the LINE, then the TIP, at the mock's place in the zone's colours (got %s, faults %s)" % [cause, _texts(), _row_faults(&"violet")])
		await _next_life()
		check(not _card() is DeathCard and _world.get_node("UI/ScreenRouter").find_children("*", "Label", true, false).is_empty(), "...and the card is gone with the next life")
	await _kill(&"")
	check(_texts() == _want(["DEATH_UNKNOWN_LINE"]) and _row_faults(&"violet").is_empty(), "a death with no cause shows its one line, centred (got %s, faults %s)" % [_texts(), _row_faults(&"violet")])
	await _free_world()


## AC4: what follows the tip comes from the death's report. [tier, carried, an earlier cache, keys]
func test_tier_rows() -> void:
	var base: Array = KEYS[&"spikes"]
	for c: Array in [
			[&"normal", 5, 0, ["DEATH_TIER_NORMAL"], "Normal with embers dropped"],
			[&"normal", 0, 0, [], "Normal with nothing carried: nothing was left below, so no line (sonlm, 2026-12-22)"],
			[&"normal", 5, 7, ["DEATH_TIER_NORMAL", "DEATH_CACHE_GONE"], "Normal, dropped, and an earlier cache destroyed"],
			[&"normal", 0, 7, ["DEATH_CACHE_GONE"], "Normal, nothing dropped, an earlier cache destroyed"],
			[&"hard", 5, 0, ["DEATH_TIER_HARD"], "Hard"],
			[&"hard", 0, 0, ["DEATH_TIER_HARD"], "Hard with nothing carried"],
			[&"hard", 5, 7, ["DEATH_TIER_HARD", "DEATH_CACHE_GONE"], "Hard, an earlier cache destroyed"],
			[&"easy", 5, 0, [], "Easy"],
			[&"easy", 5, 7, ["DEATH_CACHE_GONE"], "Easy, an earlier cache destroyed (sonlm, 2026-11-26: any tier)"]]:
		await _boot()
		if c[2] > 0:
			Game.dive.add_carried(c[2])
			Game.slot.apply_death(Game.dive, 0, &"t_zone_b", Vector2(40, 40))  # another room's: this one can't touch it
		Game.slot.set_difficulty(c[0])
		Game.dive.add_carried(c[1])
		_p().die(&"spikes")
		Game.slot.set_difficulty(&"hard" if c[0] == &"easy" else &"easy")  # the report decides, never the live tier
		await frames(FADE_TICKS + 2)
		check(_texts() == _want(base + c[3]) and _row_faults(&"violet").is_empty(), "%s: %d rows (got %s, faults %s)" % [c[4], 2 + c[3].size(), _texts(), _row_faults(&"violet")])
		await _free_world()


## AC1, AC2: the dim and the text in each zone; nothing of the card reaches a gutter.
func test_zones() -> void:
	for zone: StringName in ZONES:
		await _boot(ZONES[zone][0])
		check(Game.palette.zone() == zone, "(premise) %s is a %s room" % [ZONES[zone][0], zone])
		await _kill(&"lurker")
		var dims := _card().find_children("*", "ColorRect", true, false) if _card() else []
		var d: ColorRect = dims[0] if dims.size() == 1 else null
		check(d != null and d.get_global_rect() == PLAY and d.color.is_equal_approx(Color(Color(ZONES[zone][1] as String), DIM_ALPHA)),
				"%s: one dim, the zone's surface at 70%% over exactly the play area (got %s %s)" % [zone, d.get_global_rect() if d else null, d.color if d else null])
		check(_row_faults(zone).is_empty(), "...the rows in the zone's HP and label colours (%s)" % [_row_faults(zone)])
		var out := _rows().filter(func(l: Label) -> bool: return not PLAY.encloses(l.get_global_rect()))
		check(_rows().size() == 2 and out.is_empty(), "...and no row outside the play area")
		var greedy := _card().find_children("*", "Control", true, false).filter(func(n: Control) -> bool: return n.mouse_filter != Control.MOUSE_FILTER_IGNORE)
		check(greedy.is_empty() and _card().mouse_filter == Control.MOUSE_FILTER_IGNORE, "...and nothing of the card takes the mouse")
		await _free_world()


## AC1: the whole card fades in over 12 ticks, the same under reduced motion.
func test_fade() -> void:
	for reduced: bool in [false, true]:
		await _boot()
		Game.settings.set_value(&"reduced_motion", reduced)
		_p().die(&"spikes")
		var got := [_card().modulate.a]
		var last := -1.0
		var falls := 0
		for tick in range(1, FADE_TICKS + 11):
			await get_tree().physics_frame  # this tick is over: the card shows it
			var a := _card().modulate.a
			falls += 1 if a < last else 0
			last = a
			if tick in [1, 6, 12]:
				got.append(snappedf(a, 0.001))
		check(got == [0.0, 0.083, 0.5, 1.0] and falls == 0 and last == 1.0, "reduced motion %s: alpha 0 on the tick of the death, 1/12 a tick later, a half at tick 6, whole at tick %d, and it never falls (got %s, %d falls)" % [reduced, FADE_TICKS, got, falls])
		await _free_world()


# --- Skipping (AC6, AC7) --------------------------------------------------------------------------

## Input.action_press() is read as a press on the tick after the next one: called here, between ticks
## t and t + 1, it is fresh on t + 2 (probed in Story 1.26). The cases below name the tick it is read.
func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## AC6: held since the death, pressed in the lock and held, or tapped in the lock: none ever skips,
## past 1.5 s either (tick 120): a button that stays down is no fresh press.
func test_held_buttons() -> void:
	for c: Array in [[-1, 200, "held since before the death"], [0, 200, "pressed on the first tick after the death and held"], [18, 200, "first pressed on tick 20 and held"], [18, 22, "tapped on tick 20"], [33, 200, "pressed on tick 35, the lock's last, and held"]]:
		await _boot()
		_p().set_physics_process(false)  # the body stays: a held key must not move or bank anything
		if c[0] < 0:
			for a in ACTIONS:
				Input.action_press(a)
			await frames(3)
		_p().die(&"spikes")
		for i in 120:
			if i == c[0]:
				for a in ACTIONS:
					Input.action_press(a)
			if i == c[1]:
				_release_all()
			await get_tree().physics_frame
		check(_spawned.size() == 1 and _card() is DeathCard and _world.death_ticks() == 120, "every action %s: the card stays (tick %d)" % [c[2], _world.death_ticks()])
		_release_all()
		await frames(QUIET_TICKS + 3)
		check(_spawned.size() == 1, "...and letting go is no press")
		Input.action_press(&"jump")
		await frames(2)
		check(_spawned.size() == 2, "...but a fresh press after that closes it")
		_release_all()
		await _free_world()


## AC6, AC7: Jump and Attack close the card at tick 36 and do nothing in the life they start; the
## other actions never do.
func test_fresh_press() -> void:
	for a in ACTIONS:
		await _boot()
		var rests := []
		_world.rested.connect(func(id: StringName, _n: int) -> void: rests.append(id))
		_p().die(&"spikes")
		await frames(LOCK_TICKS - 2)
		Input.action_press(a)
		await frames(1)
		check(_world.death_ticks() == LOCK_TICKS - 1 and _spawned.size() == 1, "(premise) %s is down and tick %d is over" % [a, LOCK_TICKS - 1])
		await frames(1)
		if not a in CLOSERS:
			await frames(20)
			check(_spawned.size() == 1 and _card() is DeathCard, "%s never closes the card" % a)
			Input.action_release(a)
			await _free_world()
			continue
		check(_spawned.size() == 2 and not _card() is DeathCard, "a fresh %s on tick %d closes the card" % [a, LOCK_TICKS])
		await frames(2)
		Input.action_release(a)
		var p := _p()
		var acted := []
		for i in 20:
			await get_tree().physics_frame
			if p._jumping: acted.append("jump")
			if p._swing_left > 0.0: acted.append("swing")
			if p._dash_left > 0.0: acted.append("dash")
		check(acted.is_empty() and rests.is_empty() and get_tree().get_nodes_in_group(Flare.GROUP).is_empty() and not p.is_dead, "...and does nothing in the new life: no jump, swing, dash, rest or flare (got %s, rests %s)" % [acted, rests])
		await _free_world()
	# Past 1.5 s a press needs no quiet before it, and still only Jump and Attack close the card.
	await _boot()
	_p().die(&"spikes")
	await frames(OPEN_TICKS)
	for a in ACTIONS:
		if a in CLOSERS:
			continue
		Input.action_press(a)
		await frames(3)
		Input.action_release(a)
		await frames(1)
	check(_spawned.size() == 1 and _card() is DeathCard and _world.death_ticks() > OPEN_TICKS, "the six other actions, pressed one after another past 1.5 s: the card stays (tick %d)" % _world.death_ticks())
	await _free_world()
	# The debug key is no gameplay action; a new gameplay action must be added to the list.
	var project: Array = InputMap.get_actions().filter(func(n: StringName) -> bool: return not String(n).begins_with("ui_") and not String(n).begins_with("dev_"))
	check(project.size() == FreshPress.PLAY.size() and project.all(func(n: StringName) -> bool: return n in FreshPress.PLAY), "FreshPress waits for every gameplay action of the project and nothing else (project %s)" % [project])
	await _boot()
	_p().die(&"spikes")
	await frames(60)
	Input.action_press(&"dev_overlay")
	await frames(3)
	Input.action_release(&"dev_overlay")
	check(_spawned.size() == 1 and _card() is DeathCard, "the debug overlay's key doesn't close the card")
	await _free_world()


## A key event of `action`, as the InputMap binds it: the one a move action shares (`arrow` true) or
## one no other move action has. Null when the action has none.
func _key_of(action: StringName, arrow: bool) -> InputEventKey:
	for ev: InputEvent in InputMap.action_get_events(action):
		var key := ev as InputEventKey
		if key == null:
			continue
		var shared := MOVES.any(func(m: StringName) -> bool: return m != action and InputMap.action_get_events(m).any(
				func(o: InputEvent) -> bool: return o is InputEventKey and (o as InputEventKey).physical_keycode == key.physical_keycode))
		if shared == arrow:
			return key
	return null


func _send_key(key: InputEventKey, down: bool) -> void:
	var ev := key.duplicate() as InputEventKey
	ev.pressed = down
	Input.parse_input_event(ev)


## Waits until a key event sent with _send_key() has reached the game and one whole physics tick has
## run after it. The engine hands such an event over between two iterations of its main loop, and
## after a slow frame one iteration runs several physics ticks: probed on 4.7.2, a press arrives 1
## tick after it is sent, 3 after a 60 ms frame and 7 after 120 ms. A wait counted in ticks alone can
## end before the card saw the key (it did once, under load, at the code review of 1.29).
func _keys_seen() -> void:
	await get_tree().process_frame  # the rest of this iteration
	await get_tree().process_frame  # the next one: the event was handed over before it began
	await frames(2)  # a whole tick after that, with its deferred respawn


## "The arrows never close it. Z or X closes it" (sonlm, 2026-12-22), with real key events: the Up
## arrow is bound to Jump as well as to move_up, which no action press can show (code review of
## 1.29: Up closed the card).
func test_arrow_keys() -> void:
	var up := _key_of(&"jump", true)
	var jump := _key_of(&"jump", false)
	var attack := _key_of(&"attack", false)
	var left := _key_of(&"move_left", false)
	check(up != null and jump != null and attack != null and left != null, "(premise) Jump has a key it shares with a move action (the Up arrow) and one of its own, Attack and move_left have their own")
	if up == null or jump == null or attack == null or left == null:
		return
	for c: Array in [[up, false, "the arrow that is also bound to Jump"], [left, false, "an arrow"], [jump, true, "Jump's own key"], [attack, true, "Attack's key"]]:
		var key: InputEventKey = c[0]
		await _boot()
		_p().die(&"spikes")
		await frames(60)  # past the lock, with the hands off for more than 0.4 s
		_send_key(key, true)
		await _keys_seen()
		var held_down := Input.is_action_pressed(&"jump") or Input.is_action_pressed(&"attack") or Input.is_action_pressed(&"move_left")
		_send_key(key, false)
		await _keys_seen()
		check(held_down, "(premise) the key event reached the game: its action was down")
		check((_spawned.size() == 2) == c[1], "%s (%s), pressed with quiet hands after the lock: %s (lives %d)" % [c[2], key.as_text_physical_keycode(), "closes the card" if c[1] else "the card stays", _spawned.size()])
		if not c[1]:
			_send_key(jump, true)
			await _keys_seen()
			_send_key(jump, false)
			await _keys_seen()
			check(_spawned.size() == 2, "...and Jump's own key still closes it afterwards")
		check(not ACTIONS.any(func(a: StringName) -> bool: return Input.is_action_pressed(a)), "(premise) every key is up again before the next case")
		await _free_world()
	# By action: a close press on the tick a move action goes down too is the arrow's, not a close.
	await _boot()
	_p().die(&"spikes")
	await frames(60)
	Input.action_press(&"move_up")
	Input.action_press(&"jump")
	await frames(3)
	check(_spawned.size() == 1, "Jump and a move action pressed on one tick: the card stays")
	_release_all()
	await frames(2)
	Input.action_press(&"jump")
	await frames(3)
	check(_spawned.size() == 2, "...and Jump alone closes it")
	_release_all()
	await _free_world()
	# Past 1.5 s the card no longer waits for quiet hands (sonlm, 2026-12-23), and an arrow still
	# never closes it: Left held since before the death, then Up, then the closing key.
	for c: Array in [[jump, "Jump's own key"], [attack, "Attack's key"]]:
		var key: InputEventKey = c[0]
		await _boot()
		_p().set_physics_process(false)  # the body stays: the held arrow must not walk it anywhere
		_send_key(left, true)
		await _keys_seen()
		_p().die(&"spikes")
		await frames(OPEN_TICKS + 2)
		check(_spawned.size() == 1 and _card() is DeathCard and Input.is_action_pressed(&"move_left"), "(premise) an arrow held since before the death: the card is up, %d ticks in" % _world.death_ticks())
		_send_key(up, true)
		await _keys_seen()
		var up_down := Input.is_action_pressed(&"move_up") and Input.is_action_pressed(&"jump")
		_send_key(up, false)
		await _keys_seen()
		check(up_down and _spawned.size() == 1, "the Up arrow, pressed past 1.5 s while another arrow is held: the card stays (lives %d)" % _spawned.size())
		_send_key(key, true)
		await _keys_seen()
		_send_key(key, false)
		await _keys_seen()
		check(_spawned.size() == 2, "%s (%s), pressed past 1.5 s with an arrow held all along: closes the card (lives %d)" % [c[1], key.as_text_physical_keycode(), _spawned.size()])
		_send_key(left, false)
		await _keys_seen()
		check(not ACTIONS.any(func(a: StringName) -> bool: return Input.is_action_pressed(a)), "(premise) every key is up again before the next case")
		await _free_world()


## sonlm's looks. 2026-12-22: "It closed by accident". Presses left over from play never close it,
## whatever they are, until every button has been up together for 0.4 s. 2026-12-23: "I dont think Z
## and X close it". Keys pressed quickly in a row never left that 0.4 s and the card ignored them all,
## so from 1.5 s on a fresh Jump or Attack closes it whatever the hands are doing.
func test_leftover_presses() -> void:
	# Jump and Attack tapped again and again, 12 ticks down and 20 up: never 24 quiet ticks. The
	# presses read on ticks 2, 34 and 66 are leftovers; the next one, read on tick 98, is meant.
	await _boot()
	_p().die(&"spikes")
	for i in 3:
		for a in CLOSERS:
			Input.action_press(a)
		await frames(12)
		_release_all()
		await frames(20)
	check(_spawned.size() == 1 and _world.death_ticks() == 96, "Jump and Attack mashed from the death on, pressed on ticks 2, 34 and 66: the card stays (tick %d, %d lives)" % [_world.death_ticks(), _spawned.size()])
	for a in CLOSERS:
		Input.action_press(a)
	await frames(3)
	check(_spawned.size() == 2, "...and the mash's next press, past 1.5 s, closes it (lives %d)" % _spawned.size())
	_release_all()
	await _free_world()
	# The 1.5 s itself, one tick short and exact, with a move key held from the death on, so the hands
	# are never off. A press made after tick t is read on t + 2.
	for at: int in [OPEN_TICKS - 1, OPEN_TICKS]:
		await _boot()
		_p().set_physics_process(false)  # the body stays: the held key must not move it
		_p().die(&"spikes")
		Input.action_press(&"move_right")
		await frames(at - 2)
		Input.action_press(&"attack")
		await frames(1)
		check(_world.death_ticks() == at - 1 and _spawned.size() == 1, "(premise) Attack is down and tick %d is over" % (at - 1))
		await frames(1)
		check(_spawned.size() == (2 if at == OPEN_TICKS else 1), "a move key held since the death, a fresh Attack on tick %d: the card %s" % [at, "closes" if at == OPEN_TICKS else "stays"])
		_release_all()
		await _free_world()
	# The 0.4 s itself, one tick short and exact, well before 1.5 s.
	for quiet: int in [QUIET_TICKS - 1, QUIET_TICKS]:
		await _boot()
		_p().die(&"spikes")
		Input.action_press(&"move_right")
		await frames(40)
		Input.action_release(&"move_right")
		await frames(quiet)
		Input.action_press(&"attack")
		await frames(3)
		check(_spawned.size() == (2 if quiet == QUIET_TICKS else 1), "all buttons up for %d ticks, then Attack: the card %s" % [quiet, "closes" if quiet == QUIET_TICKS else "stays"])
		_release_all()
		await _free_world()
	# Once the hands were off, a move key held meanwhile changes nothing.
	await _boot()
	_p().set_physics_process(false)
	_p().die(&"spikes")
	await frames(60)
	Input.action_press(&"move_left")
	await frames(10)
	check(_spawned.size() == 1, "(premise) a move key alone does nothing")
	Input.action_press(&"jump")
	await frames(3)
	check(_spawned.size() == 2, "...and Jump closes the card though a move key is down: the hands had been off once")
	_release_all()
	await _free_world()
	# A pause is no time with the hands off.
	await _boot()
	_p().die(&"spikes")
	Input.action_press(&"move_right")
	await frames(60)
	Input.action_release(&"move_right")
	await frames(3)
	get_tree().paused = true
	await frames(40)
	get_tree().paused = false
	Input.action_press(&"jump")
	await frames(4)
	check(_spawned.size() == 1, "the 0.4 s stands still in a pause")
	_release_all()
	await _free_world()
	# Nor is it time on the card: the 1.5 s stands still too.
	await _boot()
	_p().set_physics_process(false)
	_p().die(&"spikes")
	Input.action_press(&"move_right")
	await frames(OPEN_TICKS - 10)
	get_tree().paused = true
	await frames(40)
	get_tree().paused = false
	Input.action_press(&"attack")
	await frames(4)
	check(_spawned.size() == 1 and _world.death_ticks() == OPEN_TICKS - 6, "a pause of 40 ticks is no time on the card: a fresh Attack right after it, on tick %d, leaves it up (tick %d now)" % [OPEN_TICKS - 8, _world.death_ticks()])
	Input.action_release(&"attack")
	await frames(6)
	Input.action_press(&"attack")
	await frames(3)
	check(_spawned.size() == 2, "...and a fresh Attack on tick %d closes it" % (OPEN_TICKS + 2))
	_release_all()
	await _free_world()


# --- The new life opens from the diver (sonlm, 2026-12-22) ------------------------------------------

## The dark of the reveal as {pixel: alpha}, and whether any of it lies over the side bars or twice.
func _dark() -> Dictionary:
	var out := {}
	if _card() == null or not _card().has_method(&"shapes"):
		return out
	for s: Dictionary in _card().shapes():
		var r: Rect2 = s.rect
		if r.position != r.position.round() or r.size != r.size.round() or r.size.x <= 0.0 or r.size.y <= 0.0:
			out[&"bad"] = r
		for x in range(int(r.position.x), int(r.end.x)):
			for y in range(int(r.position.y), int(r.end.y)):
				if out.has(Vector2i(x, y)) or x < 60 or x >= 420 or y < 0 or y >= 270:
					out[&"bad"] = r
				out[Vector2i(x, y)] = (s.color as Color).a
	return out


func test_reveal() -> void:
	await _boot()
	_p().die(&"spikes")
	await frames(LOCK_TICKS)
	_world.skip_death()
	await _new_life_built()
	var at := Vector2i(_world.view_position(_p().global_position).round())
	check(_card() != null and not _card() is DeathCard and _card().get_child_count() == 0, "the new life opens under a screen with no text")
	var open := []  # how many of the 97200 play-area pixels are clear, tick by tick
	var round_ok := true
	# open[i] is read at the start of a physics frame, before its tick: i ticks are over.
	for i in REVEAL_TICKS + 1:
		var dark := _dark()
		check(not dark.has(&"bad"), "tick %d: whole pixels, none drawn twice, none over the side bars" % i) if i in [0, 10, 29] else null
		if i == 0:
			var want := Color(Color(ZONES[&"violet"][1] as String), REVEAL_DARK)
			var colours := {}
			for s: Dictionary in _card().shapes():
				colours[(s.color as Color).to_html()] = true
			check(colours.keys() == [want.to_html()], "one even dark, the zone's surface at %d%% (colours %s)" % [roundi(REVEAL_DARK * 100), colours.keys()])
			for x in range(60, 420):
				for y in 270:
					var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(at))
					if (d < REVEAL_R0 - 1.5) == dark.has(Vector2i(x, y)) and absf(d - REVEAL_R0) > 1.5:
						round_ok = false
		open.append(360 * 270 - dark.size())
		await get_tree().physics_frame
	check(round_ok, "on the first tick a circle of %d px around the diver is clear and the rest is dark" % REVEAL_R0)
	var grows := range(1, open.size()).all(func(i: int) -> bool: return open[i] >= open[i - 1])
	check(grows and open[0] < 3000 and open[REVEAL_TICKS / 2] < 97200 / 2 and open[REVEAL_TICKS - 1] < 97200 and open[REVEAL_TICKS] == 97200, "it only grows, slow then fast, and the whole play area is clear after tick %d and not one sooner (clear px %d, %d, %d, %d)" % [REVEAL_TICKS, open[0], open[REVEAL_TICKS / 2], open[REVEAL_TICKS - 1], open[REVEAL_TICKS]])
	await frames(2)
	check(_card() == null, "...and nothing of it is left")
	await _free_world()


## Until the deferred rebuild has run: the reveal's first picture, at the start of the new life's
## first physics frame, before any tick of it. On physics_frame, never process_frame: after a slow
## frame one loop iteration runs several physics steps, and the reveal has ticked before the next
## process frame comes (probed in the code review of 1.29: 2 ticks after a 60 ms frame, 6 after 120).
func _new_life_built() -> void:
	while _spawned.size() < 2:
		await get_tree().physics_frame


func test_reveal_rules() -> void:
	# The player acts at once, and the circle goes with them.
	await _boot()
	_p().die(&"spikes")
	await frames(LOCK_TICKS)
	Input.action_press(&"move_right")
	_world.skip_death()
	await _new_life_built()
	var from := _p().global_position.x
	await frames(8)  # early: the circle has not reached the play area's edge, which would cut one side
	var at := Vector2i(_world.view_position(_p().global_position).round())
	var dark := _dark()
	check(_p().global_position.x > from + 5.0 and not dark.is_empty(), "the diver walks while it opens (%.1f px)" % (_p().global_position.x - from))
	var left := range(60, at.x).filter(func(x: int) -> bool: return not dark.has(Vector2i(x, at.y))).size()
	var right := range(at.x, 420).filter(func(x: int) -> bool: return not dark.has(Vector2i(x, at.y))).size()
	check(left < at.x - 60 and right < 420 - at.x, "(premise) the play area's edge cuts neither side of the circle (%d and %d px clear)" % [left, right])
	check(absi(left - right) <= 2, "...and stays in its middle (%d px clear to the left, %d to the right)" % [left, right])
	_release_all()
	# A death while it opens: the card, at once.
	_p().die(&"lurker")
	check(_card() is DeathCard, "a death while it opens shows the card at once")
	await _free_world()
	# A pause stops it.
	await _boot()
	_p().die(&"spikes")
	await frames(LOCK_TICKS)
	_world.skip_death()
	await _new_life_built()
	await frames(8)
	get_tree().paused = true
	await frames(2)
	var held := _dark().size()
	await frames(REVEAL_TICKS)
	check(held > 0 and _dark().size() == held, "a pause stops it (%d dark px, then %d)" % [held, _dark().size()])
	await _free_world()
	# Reduced motion: no circle, the whole play area fades in.
	await _boot()
	Game.settings.set_value(&"reduced_motion", true)
	_p().die(&"spikes")
	await frames(LOCK_TICKS)
	_world.skip_death()
	await _new_life_built()
	var alphas := []
	var whole := true
	for i in REVEAL_TICKS:
		var px := _dark()
		whole = whole and px.size() == 360 * 270
		alphas.append(px.get(Vector2i(100, 100), 0.0))
		await get_tree().physics_frame
	var falls := range(1, alphas.size()).all(func(i: int) -> bool: return alphas[i] < alphas[i - 1])
	check(whole and falls and is_equal_approx(alphas[0], REVEAL_DARK) and alphas[-1] < 0.1, "reduced motion: the whole play area fades in from the same dark, no circle (alpha %.2f to %.2f)" % [alphas[0], alphas[-1]])
	await frames(3)
	check(_card() == null, "...and ends too")
	await _free_world()
	# The picture is chosen when it opens: a setting changed while it runs swaps nothing (a pause and
	# Options, Stories 1.34 and 1.36; pixels already clear would go dark again).
	for fade: bool in [false, true]:
		await _boot()
		Game.settings.set_value(&"reduced_motion", fade)
		_p().die(&"spikes")
		await frames(LOCK_TICKS)
		_world.skip_death()
		await _new_life_built()
		await frames(8)
		var dark_before := _dark().size()
		Game.settings.set_value(&"reduced_motion", not fade)
		await frames(4)
		var dark_after := _dark().size()
		var all_px := 360 * 270
		check((dark_before == all_px and dark_after == all_px) if fade else (dark_before < all_px and dark_after < dark_before),
				"reduced motion switched %s while it opens: it stays %s (%d dark px, then %d)" % ["off" if fade else "on", "the whole-area fade" if fade else "a circle that grows", dark_before, dark_after])
		await _free_world()
	# The first life of a session has no card before it and no reveal.
	await _boot()
	check(_card() == null, "the first life opens with no reveal")
	await _free_world()


## AC6, AC8: a press in a pause is not a skip, and a card that is gone strands nobody.
func test_pause_and_backstop() -> void:
	await _boot()
	_p().die(&"spikes")
	await frames(50)
	get_tree().paused = true
	Input.action_press(&"jump")
	await frames(5)
	Input.action_release(&"jump")
	await frames(5)
	check(_spawned.size() == 1 and _card() != null and _world.death_ticks() == 50, "a press while the tree is paused does nothing (tick %d)" % _world.death_ticks())
	get_tree().paused = false
	await frames(3)
	check(_spawned.size() == 1 and _card() != null, "...nor once it goes on")
	(_world.get_node("UI/ScreenRouter") as ScreenRouter).close()
	await frames(CARD_TICKS - 50)
	check(_spawned.size() == 2, "a card closed under the wait: the respawn still comes (lives %d)" % _spawned.size())
	# A screen that is not the card is not the respawn's to close.
	var other := Control.new()
	(_world.get_node("UI/ScreenRouter") as ScreenRouter).open(other)
	_world.player_spawned.emit(_p())
	check(_card() == other, "player_spawned closes only a death card")
	await _free_world()


# --- The gutter's ember rows (AC5) ----------------------------------------------------------------

func _embers() -> HudEmbers:
	return _world.get_node("UI/Gutters").get_children().filter(func(n: Node) -> bool: return n is HudEmbers)[0]


## [held, carried] as the two rows read.
func _counts() -> Array:
	var labels: Array = _embers().find_children("*", "Label", true, false)
	labels.sort_custom(func(a: Label, b: Label) -> bool: return a.global_position.y < b.global_position.y)
	return labels.map(func(l: Label) -> String: return l.text)


## The pixels `grid` covers with its top-left at `at`, each cell `cell` px.
static func _grid_px(grid: Array, at: Vector2i, cell: int) -> Dictionary:
	var out := {}
	for y in grid.size():
		for x in (grid[y] as String).length():
			if grid[y][x] == "X":
				for i in cell * cell:
					@warning_ignore("integer_division")
					out[at + Vector2i(x * cell + i % cell, y * cell + i / cell)] = true
	return out


## "solid", "outline" or "?" for each row's icon, by its pixels and its colour.
func _icons(stacked := false) -> Array:
	var spec: Array = ICONS[stacked]
	var out := []
	for row in 2:
		var at := Vector2i(spec[0], spec[1 + row])
		var box := Rect2(at, Vector2(5, 5) * spec[3])
		var px := {}
		var colours := {}
		for s: Dictionary in _embers().shapes():
			var r: Rect2 = s.rect
			if not box.encloses(r):
				continue
			colours[(s.color as Color).to_html(false)] = true
			for x in int(r.size.x):
				for y in int(r.size.y):
					px[Vector2i(r.position) + Vector2i(x, y)] = true
		var want := AMBER if row == 0 else ZONES[&"violet"][2] as String
		var ok := colours.keys() == [want.trim_prefix("#")]
		if ok and px == _grid_px(EMBER_OUTLINE, at, spec[3]):
			out.append("outline")
		elif ok and px == _grid_px(EMBER, at, spec[3]):
			out.append("solid")
		else:
			out.append("?")
	return out


## 3 links (6 held) and 30 carried on `tier`, seen for a few ticks, then the death.
func _die_holding(tier: StringName, held_links := 3, carried := 30) -> void:
	Game.slot.set_difficulty(tier)
	_p().set_physics_process(false)
	Game.dive.add_carried(carried)
	for i in held_links:
		_p().chain.add_hit()
	await frames(3)
	_p().die(&"spikes")


## Every tier, in both layouts of the rows: the numbers at ticks 0, 15 and 30, and the icons.
func test_ember_count() -> void:
	for stacked: bool in [false, true]:
		for c: Array in [
				[&"normal", ["+6", "30"], ["+3", "15"], ["+0", "0"], ["outline", "outline"]],
				[&"hard", ["+6", "30"], ["+3", "15"], ["+0", "0"], ["outline", "outline"]],
				[&"easy", ["+6", "30"], ["+3", "33"], ["+0", "36"], ["solid", "solid"]]]:
			await _boot()
			if stacked:
				Game.display.apply(Vector2i(960, 540))
			var where := "%s, %s" % [c[0], "stacked" if stacked else "side by side"]
			await _die_holding(c[0])
			check(_counts() == c[1], "%s: on the tick of the death the rows still read what was on screen, %s (got %s)" % [where, c[1], _counts()])
			await frames(1)
			check(_counts() == c[1] and not "outline" in _icons(stacked), "...drawn so on that tick, with no outline yet (got %s, %s)" % [_counts(), _icons(stacked)])
			var rows := [_counts()]
			for i in COUNT_TICKS:
				await get_tree().physics_frame
				rows.append(_counts())
			check(rows[COUNT_TICKS / 2] == c[2], "...halfway %s (got %s)" % [c[2], rows[COUNT_TICKS / 2]])
			# Easy's carried row moves by 6 over the 30 ticks, so it rounds to its end a little early.
			check(rows[COUNT_TICKS] == c[3] and (rows[COUNT_TICKS - 1] != c[3] or c[0] == &"easy"), "...and %s on tick %d (got %s, then %s)" % [c[3], COUNT_TICKS, rows[COUNT_TICKS - 1], rows[COUNT_TICKS]])
			await frames(25)  # past the flicker's last change
			check(_icons(stacked) == c[4] and _counts() == c[3], "...then the icons are %s (got %s)" % [c[4], _icons(stacked)])
			await _next_life()
			check(_icons(stacked) == ["solid", "solid"], "...and solid again in the next life (got %s)" % [_icons(stacked)])
			Game.display.apply(Vector2i(1440, 810))  # x3: the side-by-side rows, for the cases after this one
			await _free_world()


## D9, D10: the count starts from what was on screen, and only a loss empties an icon.
func test_ember_count_starts() -> void:
	# Embers in the air: 21 banked and none landed, so the row reads 0 and must not jump to 21.
	await _boot()
	_p().set_physics_process(false)
	for i in 6:
		_p().chain.add_hit()
	await frames(1)
	_p().chain.break_chain()
	await frames(4)
	check(_embers().in_flight() == 21 and _counts() == ["+0", "0"], "(premise) 21 embers in the air, the rows +0 and 0 (got %s)" % [_counts()])
	_p().die(&"spikes")
	var seen := {}
	for i in COUNT_TICKS + 2:
		await get_tree().physics_frame
		seen[_counts()] = true
	check(seen.keys() == [["+0", "0"]] and _embers().flying().is_empty(), "a death with every ember in the air: the row never shows the 21 on its way to 0, and nothing flies on (saw %s)" % [seen.keys()])
	await frames(25)
	check(_icons() == ["solid", "solid"], "...and a row that showed nothing keeps its solid icon (got %s)" % [_icons()])
	await _free_world()
	# A bank on the tick of the death: held 6 was on screen, the 6 became carried and then the cache.
	await _boot()
	await _die_holding_banked()
	check(_counts() == ["+6", "0"], "a bank on the death's own tick: the rows start from +6 and 0 (got %s)" % [_counts()])
	await frames(COUNT_TICKS + 1)
	check(_counts() == ["+0", "0"] and _icons() == ["outline", "solid"], "...held counts to +0 and empties, carried was 0 and stays solid (got %s, %s)" % [_counts(), _icons()])
	await _free_world()
	# Nothing held and nothing carried: nothing to count, nothing lost.
	await _boot()
	await _die_holding(&"normal", 0, 0)
	await frames(COUNT_TICKS + 2)
	check(_counts() == ["+0", "0"] and _icons() == ["solid", "solid"], "a death with nothing to lose: +0 and 0, both icons solid (got %s, %s)" % [_counts(), _icons()])
	await _free_world()
	# UX-DR127: no count under reduced motion. The outlines come with the numbers when the icons'
	# clock allows: here the flicker never ran (reduce flashing), and below nothing was held.
	await _boot()
	Game.settings.set_value(&"reduced_motion", true)
	Game.settings.set_value(&"reduce_flashing", true)
	await _die_holding(&"normal")
	await frames(1)
	check(_counts() == ["+0", "0"] and _icons() == ["outline", "outline"], "reduced motion, the ember still: the new values and both outlines on the death's own tick (got %s, %s)" % [_counts(), _icons()])
	await _free_world()
	await _boot()
	Game.settings.set_value(&"reduced_motion", true)
	await _die_holding(&"normal", 0, 30)
	await frames(1)
	check(_counts() == ["+0", "0"] and _icons() == ["solid", "outline"], "reduced motion, nothing held: the carried row is empty and outlined on the death's own tick (got %s, %s)" % [_counts(), _icons()])
	await _free_world()


## The two icons keep the ember counter's own rule whatever asks for the change: one change of
## picture per 20 ticks (DESIGN; NFR8). Code review of 1.29 measured four changes of the held icon
## inside a second around the earliest restart, and under reduced motion.
func test_icon_clock() -> void:
	# The restart at four moments, counted from the outlines: the earliest (6 ticks after them), one
	# tick before the icons' clock allows a change, on that tick, and long after.
	var icons := []  # the two icons, tick by tick from the death
	var together := true
	for c: Array in [[0, 6, "the earliest restart"], [49, 19, "a restart one tick before the icons may change"],
			[50, 20, "a restart on the tick the icons may change"], [70, 40, "a late restart"]]:
		var first: int = c[0]  # the first tick the restart is asked on; World takes none before tick 36
		await _boot()
		await _die_holding(&"normal")
		icons.clear()
		var spawn_at := -1
		var spawn_rows := []
		var spawn_icons := []
		for i in 95:
			if i >= first:
				_world.skip_death()
			await get_tree().physics_frame
			icons.append(_icons())
			if spawn_at < 0 and _spawned.size() == 2:
				spawn_at = i
				Game.dive.add_carried(5)  # the new life's own number, at once
				spawn_rows = _counts()
				spawn_icons = _icons()
		var out_at := icons.find(["outline", "outline"])
		var solid_at := icons.find(["solid", "solid"], maxi(out_at, 0))
		together = icons.all(func(pair: Array) -> bool: return (pair[0] == "outline") == (pair[1] == "outline"))
		var gap := spawn_at - out_at
		check(out_at >= 0 and gap == c[1], "(premise) %s: the next life came %d ticks after the outlines (the icons' gap is %d)" % [c[2], gap, ICON_GAP])
		# A change is made on a tick, so the embers are back on the new life's first tick at the soonest.
		check(solid_at - out_at == maxi(ICON_GAP, gap + 1) and together, "...both outlines stay until %d ticks after they came, then both embers are back together (outlines at %d, embers at %d)" % [maxi(ICON_GAP, gap + 1), out_at, solid_at])
		check(spawn_rows == ["+0", "5"] and spawn_icons == ["outline", "outline"], "...and no number waits for them: the new life's rows read +0 and 5 on its first tick (got %s, icons %s)" % [spawn_rows, spawn_icons])
		await _free_world()
	# Reduced motion, a death 3 ticks after a flicker change: no count, so the outlines are due at
	# once, and they wait for the icon's clock.
	await _boot()
	Game.settings.set_value(&"reduced_motion", true)
	Game.slot.set_difficulty(&"normal")
	_p().set_physics_process(false)
	Game.dive.add_carried(30)
	for i in 3:
		_p().chain.add_hit()
	icons.clear()
	for i in 3:
		await get_tree().physics_frame
		icons.append(_icons())
	_p().die(&"spikes")
	var rows := _counts()
	for i in 30:
		await get_tree().physics_frame
		icons.append(_icons())
	var flick_at := icons.find(["?", "solid"])  # the flicker frame is neither grid of this test
	var out_at := icons.find(["outline", "outline"])
	together = icons.all(func(pair: Array) -> bool: return (pair[0] == "outline") == (pair[1] == "outline"))
	check(flick_at == 0 and rows == ["+0", "0"], "(premise) reduced motion: the ember flickered 3 ticks before the death, and the rows read +0 and 0 on the death's own tick (got %s)" % [rows])
	check(out_at - flick_at == ICON_GAP and together, "...and both outlines come %d ticks after that flicker change, together, not on the death's tick (flicker at %d, outlines at %d)" % [ICON_GAP, flick_at, out_at])
	await _free_world()


func _die_holding_banked() -> void:
	_p().set_physics_process(false)
	for i in 3:
		_p().chain.add_hit()
	await frames(3)
	_p().chain.break_chain()
	_p().die(&"spikes")


## A value that changes during the count is shown at once, and a new life never inherits one.
func test_ember_count_ends() -> void:
	await _boot()
	await _die_holding(&"easy")
	await frames(10)
	Game.dive.add_carried(4)
	check(_counts() == ["+0", "40"], "a value that changes mid-count ends it: +0 and the true 40 at once (got %s)" % [_counts()])
	await frames(3)
	check(_counts() == ["+0", "40"], "...and it stays so (got %s)" % [_counts()])
	await _free_world()
	# A pause stops World's wait, not the HUD: the rows finish and stay right.
	await _boot()
	await _die_holding(&"normal")
	await frames(5)
	get_tree().paused = true
	await frames(COUNT_TICKS)
	check(_counts() == ["+0", "0"], "the count is the HUD's own, on physics ticks: it ends in a pause too (got %s)" % [_counts()])
	await _free_world()
	# The next life's own values from its first tick, the earliest one a press can start.
	await _boot()
	await _die_holding(&"easy")
	await _next_life()
	check(_spawned.size() == 2 and _counts() == ["+0", "36"], "the next life starts with its own counts (got %s)" % [_counts()])
	await _free_world()
