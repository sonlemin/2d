extends Node

const Spec := preload("res://tests/spec.gd")
const Rate := preload("res://tests/rate.gd")
const TICKS := 60.0  ## physics ticks/s: what a player sees, one frame per tick
const TICK := 1.0 / TICKS
const SAMPLE_S := 10.0  ## s sampled for a rate: long enough that one tick of error is under 0.01 Hz
## Values the story's ACs fix, which are not GDD thresholds (so not in Spec) and never read from Fx:
const M1_BLINK_LIT_S := 0.25  ## AC8: M1 drew the player for 0.25 s of each 0.4 s blink period; unchanged.
const STEADY_ALPHA_AC3 := 0.5  ## AC3: the steady transparency under reduce flashing.
const POPUP_RISE_AC8 := 14.0  ## px, AC8: M1's popup rise, kept (the design docs give no distance).
## Story 1.26 AC3, never read from Fx:
const POPUP_S := 0.6  ## EXPERIENCE Game Feel, Bank: "the bank popup rises and fades over 600 ms"
const POPUP_HOLD_S := 0.3  ## AC3: alpha 1.0 for the first 0.3 s, then the fade over the last 0.3 s
const CAP_TOP_PX := 3  ## Story 1.17 D4 (probed): a size-8 Label's cap top is 3 px under its top
const CAP_PX := 6  ## DESIGN Typography: Fusion's cap height at 8 px
const AMBER := "ffd27a"  ## DESIGN colors chain-amber
const BANK_SPARKS_AC3 := 12  ## AC3: sparks in a bank's burst
const BANK_SPARKS_REDUCED := 6  ## AC3: under reduce flashing, at half alpha and 1 px
const BANK_BURST_S := 0.3  ## AC3: s the sparks live and the bloom fades over
const BANK_BLOOM_PX := 32.0  ## AC3: the bloom is 32 px across (art/light.png at 0.25)
const BANK_BLOOM_ALPHA_AC3 := 0.5  ## AC3: the bloom starts at half alpha
## Probed on 4.7.2 (Story 1.16 D10): RendererCanvasCull::_cull_canvas_item skips an item whose
## combined modulate alpha is < 0.007, so a warm-up drawn below it draws nothing.
const CANVAS_CULL_ALPHA := 0.007
## Public static functions on Fx that are not effects: the materials, the gate readers, warm-up.
const NOT_EFFECTS := ["unshaded", "additive", "flash_material", "white_flash_allowed", "burst_allowed", "reduce_flashing", "shake_on", "reduced_motion", "warm_up"]
## Story 1.19's hit flash, from its ACs (epics 1.19, UX-DR126), never read from Fx:
const FLASH_TICKS_AC8 := 4  ## 67 ms of white from the hit tick
const DIM_TICKS_AC8 := 6  ## 100 ms of dim under reduce flashing
const DIM_AC8 := 0.6  ## the dim's self_modulate
const INVULN_TICKS := 36  ## Spec.INVULN_S (0.6 s) at 60 ticks/s: hits back to back as each invulnerability ends
const RESPAWN_TICKS := 36  ## World's 0.6 s between a death and the next life (M1's wait, until the death card, 1.29)
## Story 1.25 AC7, never read from Fx: two changes of the held ember's shape are at least this many
## ticks apart, "never more than 3 times a second" (60 ticks a second / Spec.FLASH_HZ_MAX).
const FLICKER_GAP_AC7 := 20
## A PULSE row drawn by its own Fx function -> the case that measures that function's rate. A
## PULSE whose `fn` is neither here nor pulse() fails _test_pulse_sampled (code review of 1.25).
const PULSE_MEASURED := {"flicker_next": "_test_flicker", "alert_alpha": "_test_alert_alpha", "glow_mix": "_test_glow_mix"}
## Story 1.27 AC3, never read from Fx: the alert frame's alpha at the bottom of its pulse.
const ALERT_DIM_AC3 := 0.4
## Fx's shared materials (AR46, Story 1.12 D6): each one built once and reused, never one per effect,
## and the code-built effects free themselves. Story 1.16: the accessibility gate (AR57), the
## flash-rate table held to the cap (NFR8, UX-DR125), the reduced variants (UX-DR126/127) and
## warm-up at room load (D10). Rate caps come from Spec and the ACs' own values from the consts
## above, never from Fx's consts.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/test_fx.gd

var _fail := 0


func run() -> void:
	Game.reset_for_tests()  # pop() and popup() read the gate
	_test_materials()
	await _test_effects()
	_test_gate()
	_test_table()
	_test_reflection()
	_test_blink_sampled()
	_test_pulse_sampled()
	_test_pop_reduced()
	_test_hit_flash()
	_test_hit_flash_reduced()
	_test_hit_flash_flip()
	_test_flash_cap()
	_test_burst_gate()
	_test_flicker()
	await _test_popup_motion()
	_test_popup_place()
	_test_bank_popup()
	await _test_bank_burst()
	_test_chain_rows()
	_test_alert_alpha()
	_test_glow_mix()
	_test_alert_rows()
	await _test_warm_up()
	Game.reset_for_tests()
	print("PASS" if _fail == 0 else "FAILED (%d)" % _fail)


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func _test_materials() -> void:
	var u := Fx.unshaded()
	check(u != null and u == Fx.unshaded(), "Fx.unshaded() returns the same instance twice")
	check(u != null and u.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED and u.blend_mode == CanvasItemMaterial.BLEND_MODE_MIX,
			"...unshaded, mixed: reads in the dark (light_mode %d, blend_mode %d)" % [u.light_mode, u.blend_mode])
	var a := Fx.additive()
	check(a != null and a == Fx.additive(), "Fx.additive() returns the same instance twice")
	check(a != null and a.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED and a.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
			"...unshaded and additive: a sprite glow adds onto the dark (light_mode %d, blend_mode %d)" % [a.light_mode, a.blend_mode])
	check(u != a, "the two are different instances")


## pop() and popup() put one child under the parent they are given (the room, AR23), drawn with the
## shared unshaded material; the sparks free themselves once they finish.
func _test_effects() -> void:
	var parent := Node2D.new()
	add_child(parent)
	Fx.pop(parent, Vector2(10, 10))
	var sparks: Array[Node] = parent.get_children().filter(func(n: Node) -> bool: return n is CPUParticles2D)
	check(sparks.size() == 1 and sparks[0].material == Fx.unshaded(), "pop() adds one CPUParticles2D with Fx.unshaded() (got %s)" % [parent.get_children()])
	Fx.popup(parent, Vector2(10, 10), "x5", Color.WHITE)
	var labels: Array[Node] = parent.get_children().filter(func(n: Node) -> bool: return n is Label)
	check(labels.size() == 1 and labels[0].material == Fx.unshaded(), "popup() adds one Label with Fx.unshaded() (got %s)" % [parent.get_children()])
	# Lifetime 0.35 s of game time (probed: freed after about 0.36 s). The timer runs on game time
	# too, so a time scale left by another test stretches both alike. A freed object compares equal
	# to null, so the premise is checked first.
	var found := sparks.size() == 1
	var p: Node = sparks[0] if found else null
	await get_tree().create_timer(0.6, true, false, false).timeout
	check(found and not is_instance_valid(p), "...and the sparks free themselves after their lifetime (AR46: code-built FX free themselves)")
	parent.queue_free()


## AR57, D1: the three readers follow Game.settings live, so a DevTools --set applies at once.
func _test_gate() -> void:
	Game.reset_for_tests()
	check(not Fx.reduce_flashing() and Fx.shake_on() and not Fx.reduced_motion(), "the gate at the defaults: reduce flashing off, shake on, reduced motion off (D2)")
	Game.settings.set_value(&"reduce_flashing", true)
	Game.settings.set_value(&"shake", false)
	Game.settings.set_value(&"reduced_motion", true)
	check(Fx.reduce_flashing() and not Fx.shake_on() and Fx.reduced_motion(), "...and each reader follows its setting at once")
	Game.reset_for_tests()
	check(not Fx.reduce_flashing() and Fx.shake_on() and not Fx.reduced_motion(), "...and back after a reset")


## NFR8, UX-DR125: every declared effect is within the cap.
func _test_table() -> void:
	check(not Fx.EFFECTS.is_empty(), "Fx.EFFECTS declares the effects (%d rows)" % Fx.EFFECTS.size())
	for name: StringName in Fx.EFFECTS:
		var e: Dictionary = Fx.EFFECTS[name]
		var shape: bool = e.has("kind") and e.has("hz") and e.has("fn") and e.has("reduced") and e.kind in Fx.Kind.values()
		check(shape, "EFFECTS %s has kind, hz, fn and reduced (got %s)" % [name, e])
		if not shape:
			continue
		check(e.reduced != "" or e.get("why", "") != "", "EFFECTS %s names its reduced variant, or says why it has none" % name)
		if e.kind != Fx.Kind.MOTION:
			check(e.hz <= Spec.FLASH_HZ_MAX, "EFFECTS %s: %s Hz is within the %s flashes/s cap" % [name, e.hz, Spec.FLASH_HZ_MAX])
		match e.kind:
			Fx.Kind.BLINK:
				check(is_equal_approx(e.hz, Spec.BLINK_HZ), "EFFECTS %s: a blink is exactly %s Hz (got %s)" % [name, Spec.BLINK_HZ, e.hz])
			Fx.Kind.PULSE:
				check(e.hz > 0.0 and e.hz <= Spec.PULSE_HZ_MAX, "EFFECTS %s: a pulse is > 0 and <= %s Hz (got %s)" % [name, Spec.PULSE_HZ_MAX, e.hz])
			Fx.Kind.ONCE:
				check(e.hz == 0.0, "EFFECTS %s: a one-shot declares 0 Hz (its rate is its trigger's: smoke_bot holds pogo hits apart; got %s)" % [name, e.hz])
			Fx.Kind.MOTION:
				# Code review 1.16 (sonlm): position or scale only, no brightness change, so declared
				# and not rate-capped. It must say why it is not a flash and has no reduced variant.
				check(e.hz >= 0.0 and e.reduced == "" and e.get("why", "") != "", "EFFECTS %s: a motion row declares its rate (%.2f Hz) and says why it is not capped" % [name, e.hz])
		check(e.fn == "" or (load("res://scripts/core/fx.gd") as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == e.fn),
				"EFFECTS %s: fn '%s' is a function on Fx (or empty)" % [name, e.fn])
	# The rates the game runs are measured on the real actors, not read back from the table:
	# smoke_world times a real lurker's eye pulse, smoke_a11y a real knock's blink.


## D3: a new public static effect function on Fx with no EFFECTS row fails here. It sees Fx's own
## functions only: an effect drawn elsewhere (the light kick, the arcs, the lurker's shiver) is
## declared by hand, and review is what catches a missing row.
func _test_reflection() -> void:
	var covered := {}
	for name: StringName in Fx.EFFECTS:
		covered[Fx.EFFECTS[name].get("fn", "")] = true
	var methods: Array = (load("res://scripts/core/fx.gd") as Script).get_script_method_list()
	var seen := 0
	for m: Dictionary in methods:
		var fn: String = m.name
		if fn.begins_with("_") or not (m.flags & METHOD_FLAG_STATIC) or fn in NOT_EFFECTS:
			continue
		seen += 1
		check(covered.has(fn), "Fx.%s() is an effect with an EFFECTS row (D3)" % fn)
	check(seen >= 4, "...the reflection sees Fx's effect functions (%d)" % seen)


## What a player sees of the blink, one sample per tick over `seconds` of invulnerability counting
## down: the ticks it turns lit (rises), the values drawn, and the length in ticks of every whole lit
## and dark run (a run cut by the start or the end of the window is not a whole one).
func _blink_samples(seconds: float) -> Dictionary:
	var rises: Array[int] = []
	var lit: Array[int] = []
	var dark: Array[int] = []
	var values := {}
	# Sampled half a tick off the tick boundaries, where the blink's edges fall (0.25 s and 0.4 s are
	# whole ticks), so float rounding can't move an edge to the next tick.
	var prev := Fx.blink_alpha(seconds - 0.5 * TICK)
	var run := 1
	var edges := 0
	var i := 0
	while true:
		i += 1
		var r := seconds - (i + 0.5) * TICK
		if r <= 0.0:
			break  # the end of invulnerability (alpha back to 1.0) is not a flash
		var a := Fx.blink_alpha(r)
		values[a] = true
		if a == prev:
			run += 1
			continue
		if edges > 0:
			(lit if prev > a else dark).append(run)
		edges += 1
		run = 1
		if a > prev:
			rises.append(i)
		prev = a
	return {rises = rises, values = values, lit = lit, dark = dark}


func _test_blink_sampled() -> void:
	Game.reset_for_tests()
	var got := _blink_samples(SAMPLE_S)
	var band := Rate.hz_band(got.rises, TICKS)
	check(band.x <= Spec.BLINK_HZ and Spec.BLINK_HZ <= band.y and band.x <= Spec.FLASH_HZ_MAX,
			"the invulnerability blink, sampled at 60 ticks/s, lights %.3f to %.3f times/s over %d blinks (Spec %s, cap %s)" % [band.x, band.y, got.rises.size(), Spec.BLINK_HZ, Spec.FLASH_HZ_MAX])
	var lit_ticks := roundi(M1_BLINK_LIT_S * TICKS)
	var dark_ticks := roundi((1.0 / Spec.BLINK_HZ - M1_BLINK_LIT_S) * TICKS)
	var within := func(runs: Array, want: int) -> bool: return not runs.is_empty() and runs.all(func(n: int) -> bool: return absi(n - want) <= 1)
	check(within.call(got.lit, lit_ticks) and within.call(got.dark, dark_ticks),
			"...lit %d ticks and dark %d of each period, within a tick: M1's 0.25 s of 0.4 s (AC8; lit %d..%d, dark %d..%d)" % [lit_ticks, dark_ticks, got.lit.min(), got.lit.max(), got.dark.min(), got.dark.max()])
	check(got.values.keys().all(func(a: float) -> bool: return a == 0.0 or a == 1.0), "...between 0 and 1 (got %s)" % [got.values.keys()])
	check(Fx.blink_alpha(0.0) == 1.0 and Fx.blink_alpha(-0.1) == 1.0, "...and fully drawn once invulnerability is over")
	Game.settings.set_value(&"reduce_flashing", true)
	got = _blink_samples(SAMPLE_S)
	check(got.rises.is_empty() and got.values.keys() == [STEADY_ALPHA_AC3], "reduce flashing: steady transparency at %s, no change at all (UX-DR126, AC3; %d rises, values %s)" % [STEADY_ALPHA_AC3, got.rises.size(), got.values.keys()])
	check(Fx.blink_alpha(0.0) == 1.0, "...and fully drawn once it is over")
	Game.reset_for_tests()


func _pulse_samples(hz: float) -> Array[float]:
	var v: Array[float] = []
	for i in int(SAMPLE_S * TICKS):
		v.append(Fx.pulse(i * TICK, hz))
	return v


## The pulse's rate from the span between its turns, one sample per tick, for every PULSE row.
func _test_pulse_sampled() -> void:
	# The measure itself: a pulse just over the cap is caught, one on it is not (a count over 2 s
	# read 2.1 Hz as 2.0).
	var over := Rate.hz_band(Rate.turns(_pulse_samples(2.1)), TICKS, 2)
	var on := Rate.hz_band(Rate.turns(_pulse_samples(Spec.PULSE_HZ_MAX)), TICKS, 2)
	check(over.x > Spec.PULSE_HZ_MAX and on.x <= Spec.PULSE_HZ_MAX, "the sampled measure tells a 2.1 Hz pulse (%.3f) from one on the %s Hz cap (%.3f)" % [over.x, Spec.PULSE_HZ_MAX, on.x])
	for name: StringName in Fx.EFFECTS:
		var e: Dictionary = Fx.EFFECTS[name]
		if e.kind != Fx.Kind.PULSE or PULSE_MEASURED.has(e.fn):
			continue  # a pulse drawn by its own Fx function is measured on that function
		if not e.fn in ["", "pulse"]:
			check(false, "%s is a PULSE drawn by Fx.%s(), which nothing measures: sample it here or name its case in PULSE_MEASURED" % [name, e.fn])
			continue
		var v := _pulse_samples(e.hz)
		var band := Rate.hz_band(Rate.turns(v), TICKS, 2)
		check(band.x > 0.0 and band.x <= Spec.PULSE_HZ_MAX, "%s, sampled at 60 ticks/s, pulses at least %.3f times/s (cap %s)" % [name, band.x, Spec.PULSE_HZ_MAX])
		check(v.min() >= 0.0 and v.max() <= 1.0, "...within 0..1 (got %.3f..%.3f)" % [v.min(), v.max()])


## Story 1.19 D9: white (the flash material) from the hit tick for 4 ticks, then restored.
func _test_hit_flash() -> void:
	Game.reset_for_tests()
	var m := Fx.flash_material()
	check(m != null and m == Fx.flash_material() and m.shader != null, "Fx.flash_material() is one cached ShaderMaterial")
	check(m != null and m.shader.code.contains("unshaded") and m.shader.code.contains("COLOR.rgb = vec3(1.0)"), "...unshaded, every texel white (probed on 4.7.2)")
	var s := Sprite2D.new()
	var drawn: Array[bool] = []
	var white: Array[bool] = []
	for tick in FLASH_TICKS_AC8 + 2:
		drawn.append(Fx.hit_flash(s, tick))
		white.append(s.material == m and s.self_modulate == Color.WHITE)
	var want_white: Array[bool] = []
	for tick in FLASH_TICKS_AC8 + 2:
		want_white.append(tick < FLASH_TICKS_AC8)
	check(white == want_white and drawn == want_white, "hit_flash() draws white for ticks 0-%d and restores at %d (white %s, running %s)" % [FLASH_TICKS_AC8 - 1, FLASH_TICKS_AC8, white, drawn])
	check(s.material == null and s.self_modulate == Color.WHITE, "...restored: no material, self_modulate white")
	check(not Fx.hit_flash(s, 0, false) and s.material == null and s.self_modulate == Color.WHITE, "a hit inside the gap (white = false) draws nothing at the defaults (Q1)")
	s.free()


## UX-DR126: under reduce flashing, a dim (self_modulate 0.6) for 6 ticks, never the white, and on
## every hit, gap or not.
func _test_hit_flash_reduced() -> void:
	Game.reset_for_tests()
	Game.settings.set_value(&"reduce_flashing", true)
	var dim := Color(DIM_AC8, DIM_AC8, DIM_AC8, 1.0)
	for white: bool in [true, false]:
		var s := Sprite2D.new()
		var seen: Array[bool] = []
		var want: Array[bool] = []
		for tick in DIM_TICKS_AC8 + 2:
			var running := Fx.hit_flash(s, tick, white)
			seen.append(running and s.self_modulate.is_equal_approx(dim) and s.material == null)
			want.append(tick < DIM_TICKS_AC8)
		check(seen == want, "reduce flashing (white %s): self_modulate %s and no material for ticks 0-%d, restored at %d (got %s)" % [white, DIM_AC8, DIM_TICKS_AC8 - 1, DIM_TICKS_AC8, seen])
		check(s.material == null and s.self_modulate == Color.WHITE, "...and restored afterwards")
		s.free()
	Game.reset_for_tests()


## The gate is read on every tick: a setting flipped mid-flash leaves nothing stuck.
func _test_hit_flash_flip() -> void:
	Game.reset_for_tests()
	var s := Sprite2D.new()
	Fx.hit_flash(s, 0)
	Fx.hit_flash(s, 1)
	Game.settings.set_value(&"reduce_flashing", true)
	Fx.hit_flash(s, 2)
	var mid := s.material == null and s.self_modulate.is_equal_approx(Color(DIM_AC8, DIM_AC8, DIM_AC8, 1.0))
	for tick in range(3, DIM_TICKS_AC8 + 1):
		Fx.hit_flash(s, tick)
	check(mid and s.material == null and s.self_modulate == Color.WHITE, "turning reduce flashing on mid-flash switches to the dim, then restores (mid %s)" % mid)
	Fx.hit_flash(s, 0)
	Game.reset_for_tests()
	var back := Fx.hit_flash(s, 3)
	Fx.hit_flash(s, FLASH_TICKS_AC8)
	check(back and s.material == null and s.self_modulate == Color.WHITE, "...and turning it off mid-dim ends on the white's length and restores")
	s.free()
	Game.reset_for_tests()


## NFR8, Q1 (D10): the player sprite's brightness, one sample per tick (white 2, lit 1, dark 0), for
## hits back to back as each invulnerability ends, with the white flash gated by
## Fx.white_flash_allowed() and the blink from Fx.blink_alpha(). The most flashes (opposing
## transition pairs) in any 60-tick window. Red-checked with the gap at 0: it reads 4.0.
## `lethal_every` > 0 (review of Story 1.19): every that-many-th hit kills. The dead sprite draws no
## blink (its timers stop), the next life starts RESPAWN_TICKS later, and the gap carries over, as
## World hands it on. A hit due while dead is skipped: nobody is there to take it.
func flash_cap_sim(every: int, total := 600, lethal_every := 0) -> float:
	var s: Array[int] = []
	var hit := -1
	var white_start := -1
	var last_white := -1
	var hits := 0
	var spawn_at := -1  # the tick the next life starts, while dead
	for t in total:
		if spawn_at >= 0 and t >= spawn_at:
			spawn_at = -1
			hit = -1  # a new life: no blink running
		if t > 0 and t % every == 0 and spawn_at < 0:
			hits += 1
			hit = t
			if Fx.white_flash_allowed(last_white, t):
				last_white = t
				white_start = t
			if lethal_every > 0 and hits % lethal_every == 0:
				spawn_at = t + RESPAWN_TICKS
		var v := 1
		if hit >= 0 and spawn_at < 0:
			v = 1 if Fx.blink_alpha(maxf(Spec.INVULN_S - (t - hit) * TICK, 0.0)) > 0.0 else 0
		if white_start >= 0 and t - white_start < FLASH_TICKS_AC8:
			v = 2
		s.append(v)
	# A sliding 60-tick window over the transitions (the same count as trying every window).
	var best := 0
	var changes := 0
	var window := int(TICKS)
	for t in range(1, total):
		if s[t] != s[t - 1]:
			changes += 1
		if t - window >= 1 and s[t - window] != s[t - window - 1]:
			changes -= 1
		best = maxi(best, changes)
	return best / 2.0


## Every cadence a hit can repeat at, from back to back (36 ticks) to one every 2 s, not a sample
## of four (review of Story 1.19); then the same with every hit, every 2nd and every 4th lethal (a
## 1 HP life, a lurker's 2 + 2, four 1 HP hits). The white is drawn at alpha 1: on a dark tick of
## the blink it would be no flash at all.
func _test_flash_cap() -> void:
	Game.reset_for_tests()
	for lethal_every: int in [0, 1, 2, 4]:
		var worst := 0.0
		var worst_at := 0
		for every in range(INVULN_TICKS, 121):
			var got := flash_cap_sim(every, 600, lethal_every)
			if got > worst:
				worst = got
				worst_at = every
		var who: String = {0: "no death", 1: "every hit lethal", 2: "every 2nd hit lethal", 4: "every 4th hit lethal"}[lethal_every]
		check(worst <= Spec.FLASH_HZ_MAX, "hit flash + blink, hits every %d to 120 ticks, %s: at most %.1f flashes in any second (cap %s; worst at every %d)" % [INVULN_TICKS, who, worst, Spec.FLASH_HZ_MAX, worst_at])
	var alphas: Array[float] = []
	for k in FLASH_TICKS_AC8:
		alphas.append(Fx.blink_alpha(Spec.INVULN_S - k * TICK))
	check(alphas.all(func(a: float) -> bool: return a == 1.0), "the blink is lit (alpha 1) on the white flash's %d ticks (got %s)" % [FLASH_TICKS_AC8, alphas])


## The hit bursts that play when hits come every `every` ticks and the caller keeps the Player's
## protocol: ask once per hit tick, record the tick only when the burst plays. `record_all` is the
## wrong protocol (a quiet hit recorded too), for the firing sample.
func burst_sim(every: int, total := 600, record_all := false) -> Array[int]:
	var bursts: Array[int] = []
	var last := -1
	for t in range(0, total, every):
		var loud := Fx.burst_allowed(last, t)
		if loud:
			bursts.append(t)
		if loud or record_all:
			last = t
	return bursts


## NFR8 (sonlm, 2026-11-29): the hit burst plays at most once per Fx.BURST_GAP_TICKS, which is
## Spec.POGO_GAP_MIN, whatever the rate of the hits themselves.
func _test_burst_gate() -> void:
	var gap := Fx.BURST_GAP_TICKS
	check(gap / float(Engine.physics_ticks_per_second) >= Spec.POGO_GAP_MIN and (gap - 1) / float(Engine.physics_ticks_per_second) < Spec.POGO_GAP_MIN,
			"Fx.BURST_GAP_TICKS (%d) is the fewest ticks that make Spec.POGO_GAP_MIN (%.3f s): 3 bursts a second at most, and not one tick more of quiet than the cap needs" % [gap, Spec.POGO_GAP_MIN])
	check(Fx.burst_allowed(-1, 0) and Fx.burst_allowed(-1, 5), "burst_allowed(): never played before (-1) is allowed, at any tick")
	check(not Fx.burst_allowed(100, 100 + gap - 1) and not Fx.burst_allowed(100, 101) and not Fx.burst_allowed(100, 100),
			"...a burst %d ticks ago, 1 tick ago or on this tick is not (the caller asks once per tick, so a second ask on a tick would be a second burst)" % (gap - 1))
	check(Fx.burst_allowed(100, 100 + gap) and Fx.burst_allowed(100, 400), "...and %d ticks ago, or long ago, is (the near-miss)" % gap)
	var worst := 9999
	var worst_at := 0
	var most := 0
	for every in range(1, 61):
		var bursts := burst_sim(every)
		for i in range(1, bursts.size()):
			if bursts[i] - bursts[i - 1] < worst:
				worst = bursts[i] - bursts[i - 1]
				worst_at = every
		for b in bursts:  # the most bursts in any 60-tick window that starts at a burst
			most = maxi(most, bursts.filter(func(x: int) -> bool: return x >= b and x < b + 60).size())
	check(worst >= gap and most <= int(Spec.FLASH_HZ_MAX), "hits every 1 to 60 ticks, the burst recorded only when it plays: two bursts are never under %d ticks apart (closest %d, at a hit every %d ticks) and at most %d start in any second (cap %s)" % [gap, worst, worst_at, most, Spec.FLASH_HZ_MAX])
	var every_18 := burst_sim(18)
	check(every_18.size() >= 10 and every_18[1] - every_18[0] == 36, "...hits every 18 ticks: every second hit plays its burst (%d bursts in 600 ticks, the first two %d apart)" % [every_18.size(), every_18[1] - every_18[0]])
	check(burst_sim(18, 600, true).size() == 1, "...and the wrong protocol is told apart: a quiet hit recorded as a burst would leave hits every 18 ticks silent after the first (the firing sample)")


## The ticks at which the held ember's frame changes when a caller keeps HudEmbers' protocol: ask
## Fx.flicker_next() once per tick with the ticks since its last change, and reset that count only
## on a change. `on_at` says whether embers are held on a tick. Returns {changes, frames}.
func flicker_sim(total: int, on_at: Callable, frame := 0, since := 0) -> Dictionary:
	var changes: Array[int] = []
	var frames: Array[int] = []
	var last := -since
	for t in total:
		var next := Fx.flicker_next(frame, t - last, on_at.call(t))
		if next != frame:
			frame = next
			last = t
			changes.append(t)
		frames.append(frame)
	return {changes = changes, frames = frames}


func _closest(ticks: Array[int]) -> int:
	var best := 9999
	for i in range(1, ticks.size()):
		best = mini(best, ticks[i] - ticks[i - 1])
	return best


## Story 1.25 AC7 (NFR8, UX-DR125): the held ember's flicker changes shape at most every 20 ticks,
## whatever the held pile does, and rests on the still ember under reduce flashing or with nothing
## held.
func _test_flicker() -> void:
	Game.reset_for_tests()
	check(FLICKER_GAP_AC7 == int(TICKS / Spec.FLASH_HZ_MAX) and Fx.FLICKER_TICKS >= FLICKER_GAP_AC7,
			"Fx.FLICKER_TICKS (%d) is at least the %d ticks that make %s changes a second (60 / Spec.FLASH_HZ_MAX)" % [Fx.FLICKER_TICKS, FLICKER_GAP_AC7, Spec.FLASH_HZ_MAX])
	var always := func(_t: int) -> bool: return true
	var got := flicker_sim(int(SAMPLE_S * TICKS), always)
	var changes: Array[int] = got.changes
	var gaps := {}
	for i in range(1, changes.size()):
		gaps[changes[i] - changes[i - 1]] = true
	check(changes.size() == 29 and changes[0] == FLICKER_GAP_AC7 and gaps.keys() == [FLICKER_GAP_AC7],
			"flicker_next() with embers held for 10 s changes the frame exactly every %d ticks (%d changes, the first at tick %d, gaps %s)" % [FLICKER_GAP_AC7, changes.size(), changes[0] if not changes.is_empty() else -1, gaps.keys()])
	# One pulse is two changes: there and back.
	var hz := (changes.size() - 1) / 2.0 / ((changes[-1] - changes[0]) / TICKS)
	var row: Dictionary = Fx.EFFECTS[&"held_flicker"]
	check(is_equal_approx(hz, row.hz) and hz <= Spec.PULSE_HZ_MAX and hz * 2.0 <= Spec.FLASH_HZ_MAX,
			"...%.2f pulses a second, the held_flicker row's hz (%s): within the %s Hz pulse cap, and %.1f changes a second (cap %s)" % [hz, row.hz, Spec.PULSE_HZ_MAX, hz * 2.0, Spec.FLASH_HZ_MAX])
	check((got.frames as Array).all(func(f: int) -> bool: return f == 0 or f == 1), "...between frames 0 and 1 only")
	# The held pile coming and going every 1 to 60 ticks (a bank, then a new hit), as the burst
	# gate's case does: a free-running phase would change twice around each switch.
	var worst := 9999
	var worst_at := 0
	var seen := 0
	for every in range(1, 61):
		var switching := func(t: int) -> bool: return (t / every) % 2 == 0
		var c: Array[int] = flicker_sim(600, switching).changes
		seen += c.size()
		if _closest(c) < worst:
			worst = _closest(c)
			worst_at = every
	check(seen > 100 and worst >= FLICKER_GAP_AC7, "embers held and banked every 1 to 60 ticks: no two changes are under %d ticks apart (closest %d, switching every %d ticks; %d changes seen)" % [FLICKER_GAP_AC7, worst, worst_at, seen])
	# The measure tells a free-running flicker apart (the firing sample): the same switching with
	# the frame taken straight from the tick's phase.
	var free: Array[int] = []
	var frame := 0
	for t in 600:
		var want := (t / FLICKER_GAP_AC7) % 2 if (t / 7) % 2 == 0 else 0
		if want != frame:
			frame = want
			free.append(t)
	check(_closest(free) < FLICKER_GAP_AC7, "...and a free-running phase with the pile switching every 7 ticks is told apart (its closest two changes are %d ticks apart)" % _closest(free))
	# AC7's worst case: a change, a bank on the next tick, a hit on the tick after.
	var case := func(t: int) -> bool: return t != 21
	var wc: Array[int] = flicker_sim(120, case).changes
	check(wc.slice(0, 3) == ([20, 40, 60] as Array[int]), "a change at tick 20, a bank at 21 and a new hit at 22: the next change waits for tick 40 (got %s)" % [wc.slice(0, 3)])
	# From frame 1 with nothing held it returns to the still ember only once the gap has passed.
	check(Fx.flicker_next(1, FLICKER_GAP_AC7 - 1, false) == 1 and Fx.flicker_next(1, FLICKER_GAP_AC7, false) == 0,
			"from frame 1 with nothing held: frame 1 at %d ticks since the change, the still ember at %d" % [FLICKER_GAP_AC7 - 1, FLICKER_GAP_AC7])
	check(Fx.flicker_next(0, 0, false) == 0 and Fx.flicker_next(0, 600, false) == 0, "...and with nothing held the still ember stays")
	check(Fx.flicker_next(0, FLICKER_GAP_AC7 - 1, true) == 0 and Fx.flicker_next(0, FLICKER_GAP_AC7, true) == 1, "...with embers held, frame 0 turns at %d ticks and not one sooner" % FLICKER_GAP_AC7)
	# Reduce flashing: back to the still ember, and it stays, whether switched on mid-flicker or not.
	Game.settings.set_value(&"reduce_flashing", true)
	check(Fx.flicker_next(1, 5, true) == 1 and Fx.flicker_next(1, FLICKER_GAP_AC7, true) == 0,
			"reduce flashing switched on mid-flicker: frame 1 holds until the gap has passed, then the still ember")
	var reduced := flicker_sim(600, always, 1, 5)
	check(reduced.changes == ([FLICKER_GAP_AC7 - 5] as Array[int]) and reduced.frames[-1] == 0, "...and it stays the still ember for 10 s with embers held (changes at %s)" % [reduced.changes])
	check(flicker_sim(600, always).changes.is_empty(), "...and from the still ember nothing changes at all")
	Game.reset_for_tests()


func _sparks(parent: Node) -> CPUParticles2D:
	Fx.pop(parent, Vector2(10, 10))
	var p := parent.get_child(parent.get_child_count() - 1) as CPUParticles2D
	return p


## UX-DR126 (D5): half the count and a 1 px max under reduce flashing; the defaults are M1's.
func _test_pop_reduced() -> void:
	Game.reset_for_tests()
	var parent := Node2D.new()
	add_child(parent)
	var p := _sparks(parent)
	check(p != null and p.amount == 14 and p.scale_amount_min == 1.0 and p.scale_amount_max == 2.0, "pop() at the defaults: 14 sparks, 1-2 px, as in M1 (AC8; got %s, %s-%s)" % [p.amount, p.scale_amount_min, p.scale_amount_max])
	Game.settings.set_value(&"reduce_flashing", true)
	p = _sparks(parent)
	check(p != null and p.amount == 7 and p.scale_amount_min == 1.0 and p.scale_amount_max == 1.0, "...reduce flashing: 7 sparks, 1 px, the 1 px floor kept (D5; got %s, %s-%s)" % [p.amount, p.scale_amount_min, p.scale_amount_max])
	Game.reset_for_tests()
	Fx.pop(parent, Vector2(10, 10), 0)
	p = parent.get_child(parent.get_child_count() - 1) as CPUParticles2D
	check(p != null and p.amount == 1, "pop() with a count of 0 still makes one spark: CPUParticles2D rejects an amount below 1 (got %s)" % [p.amount if p != null else -1])
	parent.queue_free()


## UX-DR127, Story 1.26 AC3: a popup rises 14 px over its 0.6 s and stays put under reduced
## motion; either way it is whole for the first 0.3 s, fades over the last 0.3 s without ever
## brightening, and frees itself at 0.6 s. Time is the sum of the process deltas, which is what
## the popup's tween counts.
func _test_popup_motion() -> void:
	for reduced: bool in [false, true]:
		Game.reset_for_tests()
		Game.settings.set_value(&"reduced_motion", reduced)
		var parent := Node2D.new()
		add_child(parent)
		Fx.popup(parent, Vector2(10, 10), "x5", Color.WHITE)
		var l := parent.get_child(0) as Label
		var y0 := l.position.y
		var t := 0.0
		var rise := 0.0
		var whole_until := 0.0  # the last time the alpha was still 1.0
		var alpha_last := 1.0
		var rose := 0  # frames on which the alpha went up
		var sank := 0  # frames on which the popup moved down
		# The longest frame after the first, s. The times below are sums of frame times judged to
		# 0.1 s; the popup's tween counts the same frames, so a long one moves both alike (the
		# first is 0.14 s on every run: it holds the test's own work before the loop). Printed so
		# a failure on a busy host says what it was (code review of 1.26).
		var worst := 0.0
		var left := 600
		while left > 0:
			left -= 1
			await get_tree().process_frame
			worst = maxf(worst, get_process_delta_time()) if left < 599 else 0.0
			if not is_instance_valid(l):
				break
			t += get_process_delta_time()
			sank += 1 if y0 - l.position.y < rise - 0.001 else 0
			rise = y0 - l.position.y
			rose += 1 if l.modulate.a > alpha_last + 0.0001 else 0
			alpha_last = l.modulate.a
			if l.modulate.a == 1.0:
				whole_until = t
		var name := "under reduced motion" if reduced else "at the defaults"
		check(not is_instance_valid(l) and absf(t - POPUP_S) < 0.1, "popup() %s frees itself %s s after it is made (lived %.2f s; longest frame %.2f s)" % [name, POPUP_S, t, worst])
		check(absf(whole_until - POPUP_HOLD_S) < 0.1 and rose == 0 and alpha_last < 0.35,
				"...whole for the first %s s, then it only fades (whole until %.2f s, last alpha seen %.2f, %d frames brighter than the one before)" % [POPUP_HOLD_S, whole_until, alpha_last, rose])
		if reduced:
			check(rise == 0.0 and sank == 0, "...and it stays put (UX-DR127; rose %.2f px)" % rise)
		else:
			check(rise > POPUP_RISE_AC8 - 0.5 and rise <= POPUP_RISE_AC8 + 0.001 and sank == 0, "...and it rises %s px over its life, never down (AC8: M1's rise; got %.2f px)" % [POPUP_RISE_AC8, rise])
		parent.queue_free()
	Game.reset_for_tests()


## Story 1.26 AC3: `at` is the text's bottom centre. The Label is placed on whole pixels so the
## text is centred on at.x and its cap bottom is on at.y (DESIGN In-world UI positions: the bank
## popup's bottom edge is centred on the player). Widths are asked of the font, as Fx does; the
## place they imply is worked out here.
func _test_popup_place() -> void:
	Game.reset_for_tests()
	var parent := Node2D.new()
	add_child(parent)
	var widths := {}
	for row: Array in [["x5", Vector2(100, 50)], ["x12 +78", Vector2(100, 50)], ["x1 +1", Vector2(100.4, 50.3)], ["x20 +210", Vector2(31.5, 200.5)]]:
		var text: String = row[0]
		var at: Vector2 = row[1]
		Fx.popup(parent, at, text, Color.WHITE)
		var l := parent.get_child(parent.get_child_count() - 1) as Label
		var w := TextStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		widths[int(w) % 2] = true
		var p := l.global_position
		var centre := p.x + w * 0.5
		check(p == p.round() and absf(centre - at.x) <= 0.5 + 0.5 * fmod(w, 2.0) and p.y + CAP_TOP_PX + CAP_PX == roundf(at.y),
				"popup('%s') at %s: the Label is on whole pixels, its %d px of text centred on x %s and its cap bottom on y %s (Label at %s)" % [text, at, w, at.x, roundf(at.y), p])
	check(widths.has(0) and widths.has(1), "(premise) the texts tried have an even and an odd width (%s)" % [widths.keys()])
	parent.queue_free()


## Story 1.26 AC3, D8: the bank popup is `x{links} +{embers}` through the string table, in
## chain-amber, 8 px at every count (DESIGN Components, Bank popup).
func _test_bank_popup() -> void:
	Game.reset_for_tests()
	var parent := Node2D.new()
	add_child(parent)
	for row: Array in [[12, 78, "x12 +78"], [1, 1, "x1 +1"], [20, 210, "x20 +210"]]:
		Fx.bank_popup(parent, Vector2(100, 50), row[0], row[1])
		var l := parent.get_child(parent.get_child_count() - 1) as Label
		var ok: bool = l != null and l.text == row[2] and l.label_settings == TextStyle.play_text(Color(AMBER), Game.palette.color(Palettes.Role.SURFACE)) and l.label_settings.font_size == 8
		check(ok, "bank_popup(%d, %d) is one Label reading '%s' in chain-amber play_text at 8 px (got '%s')" % [row[0], row[1], row[2], l.text if l != null else "none"])
	check(parent.get_child_count() == 3, "...one Label per call (got %d)" % parent.get_child_count())
	check(not (load("res://scripts/core/fx.gd") as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "chain_popup"),
			"Fx has no chain_popup(): the popup over each hit is gone (Story 1.26 Q2, sonlm 2026-12-10)")
	parent.queue_free()


## Story 1.26 AC3, D7: a bank's burst is 12 sparks living 0.3 s and a 32 px additive bloom at half
## alpha that fades to nothing over the same 0.3 s; under reduce flashing 6 sparks at half alpha,
## 1 px, and no bloom (UX-DR126, EXPERIENCE "Bank burst and bloom: toned down"). Both free
## themselves. The gate is the caller's (smoke_hud_chain holds it on the real Player).
func _test_bank_burst() -> void:
	Game.reset_for_tests()
	var parent := Node2D.new()
	add_child(parent)
	Fx.bank_burst(parent, Vector2(40, 50))
	var sparks := parent.get_children().filter(func(n: Node) -> bool: return n is CPUParticles2D)
	var blooms := parent.get_children().filter(func(n: Node) -> bool: return n is Sprite2D)
	check(parent.get_child_count() == 2 and sparks.size() == 1 and blooms.size() == 1, "bank_burst() adds one CPUParticles2D and one Sprite2D (got %s)" % [parent.get_children()])
	if sparks.size() != 1 or blooms.size() != 1:
		parent.queue_free()
		return
	var p: CPUParticles2D = sparks[0]
	var b: Sprite2D = blooms[0]
	check(p.amount == BANK_SPARKS_AC3 and is_equal_approx(p.lifetime, BANK_BURST_S) and p.one_shot and p.material == Fx.unshaded() and p.color == Color(AMBER) and p.scale_amount_min == 1.0 and p.scale_amount_max == 2.0 and p.global_position == Vector2(40, 50),
			"...%d sparks living %s s, one shot, unshaded, chain-amber, 1-2 px, at the bank (got %d, %s s, #%s, %s-%s px, %s)" % [BANK_SPARKS_AC3, BANK_BURST_S, p.amount, p.lifetime, p.color.to_html(), p.scale_amount_min, p.scale_amount_max, p.global_position])
	var across := b.texture.get_width() * b.scale.x if b.texture != null else 0.0
	check(b.material == Fx.additive() and b.texture == preload("res://art/light.png") and across == BANK_BLOOM_PX and b.scale.x == b.scale.y and b.modulate == Color(Color(AMBER), BANK_BLOOM_ALPHA_AC3) and b.global_position == Vector2(40, 50),
			"...and the bloom: art/light.png, additive, %s px across, chain-amber at alpha %s, at the bank (got %s px, #%s, %s)" % [BANK_BLOOM_PX, BANK_BLOOM_ALPHA_AC3, across, b.modulate.to_html(), b.global_position])
	var t := 0.0
	var alpha_last := b.modulate.a
	var rose := 0
	var worst := 0.0  # the longest frame after the first, s: printed, as in _test_popup_motion()
	var left := 600
	while left > 0 and is_instance_valid(b):
		left -= 1
		await get_tree().process_frame
		worst = maxf(worst, get_process_delta_time()) if left < 599 else 0.0
		if not is_instance_valid(b):
			break
		t += get_process_delta_time()
		rose += 1 if b.modulate.a > alpha_last + 0.0001 else 0
		alpha_last = b.modulate.a
	check(not is_instance_valid(b) and absf(t - BANK_BURST_S) < 0.1 and rose == 0 and alpha_last < 0.2, "...the bloom only fades, and frees itself %s s in (lived %.2f s, last alpha seen %.2f, %d frames brighter; longest frame %.2f s)" % [BANK_BURST_S, t, alpha_last, rose, worst])
	await get_tree().create_timer(0.3, true, false, false).timeout
	check(not is_instance_valid(p), "...and the sparks free themselves after their lifetime")
	Game.settings.set_value(&"reduce_flashing", true)
	Fx.bank_burst(parent, Vector2(40, 50))
	sparks = parent.get_children().filter(func(n: Node) -> bool: return n is CPUParticles2D and not n.is_queued_for_deletion())
	blooms = parent.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and not n.is_queued_for_deletion())
	var q: CPUParticles2D = sparks[0] if sparks.size() == 1 else null
	check(q != null and blooms.is_empty() and q.amount == BANK_SPARKS_REDUCED and q.color == Color(Color(AMBER), 0.5) and q.scale_amount_min == 1.0 and q.scale_amount_max == 1.0,
			"reduce flashing: %d sparks at half alpha, 1 px, and no bloom (got %s sparks, alpha %s, max %s px, %d blooms)" % [BANK_SPARKS_REDUCED, q.amount if q != null else -1, q.color.a if q != null else -1.0, q.scale_amount_max if q != null else -1.0, blooms.size()])
	Game.reset_for_tests()
	parent.queue_free()


## Story 1.26 AC3: the rows of the effects this story adds, each of the kind the AC names, and
## the per-hit popup's row gone with its function.
func _test_chain_rows() -> void:
	var want := {
		&"bank_popup": [Fx.Kind.ONCE, "bank_popup", "reduced motion"],
		&"bank_burst": [Fx.Kind.ONCE, "bank_burst", "reduce flashing"],
		&"chain_pop": [Fx.Kind.MOTION, "", ""],
		&"chain_step": [Fx.Kind.MOTION, "", ""],
		&"cling_drain": [Fx.Kind.MOTION, "", ""],
		&"meter_fall": [Fx.Kind.ONCE, "", ""],
		&"ember_fly": [Fx.Kind.ONCE, "", "reduced motion"],
	}
	for name: StringName in want:
		var e: Dictionary = Fx.EFFECTS.get(name, {})
		var w: Array = want[name]
		var ok: bool = not e.is_empty() and e.kind == w[0] and e.fn == w[1] and (e.reduced.begins_with(w[2]) if w[2] != "" else e.reduced == "") and e.get("why", "") != ""
		check(ok, "EFFECTS %s: kind %s, fn '%s', reduced variant %s, and a why (got %s)" % [name, Fx.Kind.keys()[w[0]], w[1], "'%s...'" % w[2] if w[2] != "" else "none", e])
	check(not Fx.EFFECTS.has(&"chain_popup"), "EFFECTS has no chain_popup row (Story 1.26 Q2)")


## Story 1.27 AC3, D5: the alert frame's alpha by the ticks since it appeared. Full on the tick it
## appears, never outside [0.4, 1.0], a 2 Hz sine (GDD Lurker: "a pulsing red frame (≤ 2 Hz)"), and
## 1.0 on every tick under reduce flashing (UX-DR126: "solid, no pulse").
func _test_alert_alpha() -> void:
	Game.reset_for_tests()
	var v: Array[float] = []
	for t in int(SAMPLE_S * TICKS):
		v.append(Fx.alert_alpha(t))
	check(is_equal_approx(v[0], 1.0), "alert_alpha(0) is 1.0: the frame appears at full strength (got %.3f)" % v[0])
	check(v.min() >= ALERT_DIM_AC3 - 0.0001 and v.max() <= 1.0001, "...and stays within [%.1f, 1.0] (got %.3f..%.3f)" % [ALERT_DIM_AC3, v.min(), v.max()])
	check(v.min() < ALERT_DIM_AC3 + 0.02, "...and its trough reaches %.1f (got %.3f)" % [ALERT_DIM_AC3, v.min()])
	var band := Rate.hz_band(Rate.turns(v), TICKS, 2)
	check(band.x > 0.0 and band.x <= Spec.PULSE_HZ_MAX and band.y >= Spec.PULSE_HZ_MAX, "...pulsing at %s Hz, sampled at 60 ticks/s (%.3f to %.3f; cap %s)" % [Spec.PULSE_HZ_MAX, band.x, band.y, Spec.PULSE_HZ_MAX])
	# The onset is the strongest moment: nothing after tick 0 is brighter, and the first ticks fall.
	check(v[1] < v[0] and v[2] < v[1], "...and it only dims from the tick it appears (%.3f, %.3f, %.3f)" % [v[0], v[1], v[2]])
	Game.settings.set_value(&"reduce_flashing", true)
	var steady := true
	for t in int(SAMPLE_S * TICKS):
		steady = steady and Fx.alert_alpha(t) == 1.0
	check(steady, "under reduce flashing alert_alpha() is 1.0 on every tick: solid, no pulse (UX-DR126)")
	Game.reset_for_tests()


## Story 1.27 AC3, D6, D12: how far the edge cue's glow is from its floor (0) toward full red (1)
## on a physics frame: a 2 Hz sine (EXPERIENCE A12), and steady at full under reduce flashing.
func _test_glow_mix() -> void:
	Game.reset_for_tests()
	var v: Array[float] = []
	for t in int(SAMPLE_S * TICKS):
		v.append(Fx.glow_mix(1000 + t))
	check(v.min() >= 0.0 and v.max() <= 1.0 and v.min() < 0.02 and v.max() > 0.98, "glow_mix() runs the whole of 0..1 and never leaves it (got %.3f..%.3f)" % [v.min(), v.max()])
	var band := Rate.hz_band(Rate.turns(v), TICKS, 2)
	check(band.x > 0.0 and band.x <= Spec.PULSE_HZ_MAX and band.y >= Spec.PULSE_HZ_MAX, "...pulsing at %s Hz, sampled at 60 ticks/s (%.3f to %.3f; cap %s)" % [Spec.PULSE_HZ_MAX, band.x, band.y, Spec.PULSE_HZ_MAX])
	Game.settings.set_value(&"reduce_flashing", true)
	var steady := true
	for t in int(SAMPLE_S * TICKS):
		steady = steady and Fx.glow_mix(1000 + t) == 1.0
	check(steady, "under reduce flashing glow_mix() is 1.0 on every tick: steady at full red (D12)")
	Game.reset_for_tests()


## Story 1.27 AC3: the rows this story adds, each of the kind the AC names. Four since the alert
## eye was removed at the laptop look (sonlm, 2026-12-17): a row for a thing that is not drawn
## would be a claim nothing holds.
func _test_alert_rows() -> void:
	var want := {
		&"alert_frame": [Fx.Kind.PULSE, "alert_alpha", "reduce flashing"],
		&"edge_glow": [Fx.Kind.PULSE, "glow_mix", "reduce flashing"],
		&"edge_cue": [Fx.Kind.ONCE, "", ""],
		&"cost_hatch": [Fx.Kind.ONCE, "", ""],
	}
	for name: StringName in want:
		var e: Dictionary = Fx.EFFECTS.get(name, {})
		var w: Array = want[name]
		var ok: bool = not e.is_empty() and e.kind == w[0] and e.fn == w[1] and (e.reduced.begins_with(w[2]) if w[2] != "" else e.reduced == "") and e.get("why", "") != ""
		check(ok, "EFFECTS %s: kind %s, fn '%s', reduced variant %s, and a why (got %s)" % [name, Fx.Kind.keys()[w[0]], w[1], "'%s...'" % w[2] if w[2] != "" else "none", e])
	check(not Fx.EFFECTS.has(&"alert_eye"), "EFFECTS has no alert_eye row: the eye in the gutter is gone")
	var hz_ok: bool = Fx.EFFECTS.has(&"alert_frame") and Fx.EFFECTS.has(&"edge_glow") and Fx.EFFECTS[&"alert_frame"].hz == Spec.PULSE_HZ_MAX and Fx.EFFECTS[&"edge_glow"].hz == Spec.PULSE_HZ_MAX
	check(hz_ok, "...and the two pulses declare %s Hz (GDD Lurker; EXPERIENCE A12)" % Spec.PULSE_HZ_MAX)


## D10: one item per cached material, under the parent it is given (the room, AR23), drawn above the
## renderer's cull alpha, alive for two frames whatever the frame time (probed under a renderer,
## code review 1.16: two drawn frames; the 0.05 s timer it replaced drew none after a slow frame),
## and all four gone within a second (Story 1.19 adds the flash material's sprite).
func _test_warm_up() -> void:
	var parent := Node2D.new()
	add_child(parent)
	Fx.warm_up(parent, Vector2(40, 50))
	var kids := parent.get_children()
	var parts := kids.filter(func(n: Node) -> bool: return n is CPUParticles2D)
	var labels := kids.filter(func(n: Node) -> bool: return n is Label)
	var glows := kids.filter(func(n: Node) -> bool: return n is Sprite2D and n.material == Fx.additive())
	var flashes := kids.filter(func(n: Node) -> bool: return n is Sprite2D and n.material == Fx.flash_material())
	check(kids.size() == 4 and parts.size() == 1 and labels.size() == 1 and glows.size() == 1 and flashes.size() == 1, "warm_up() adds four children: sparks, a label, a glow sprite, a flash sprite (got %s)" % [kids])
	if kids.size() != 4 or parts.size() != 1 or labels.size() != 1 or glows.size() != 1 or flashes.size() != 1:
		parent.queue_free()
		return
	check(parts[0].material == Fx.unshaded() and labels[0].material == Fx.unshaded(), "...the sparks and the label with the cached unshaded()")
	check(glows[0].texture == preload("res://art/light.png"), "...the glow sprite with additive() and art/light.png, as BudgetLight's fallback")
	check(flashes[0].texture == preload("res://art/player.png"), "...the flash sprite with flash_material() and art/player.png, what the hit flash draws (Story 1.19)")
	var real := Node2D.new()
	add_child(real)
	Fx.bank_popup(real, Vector2.ZERO, 1, 1)
	check(labels[0].label_settings != null and labels[0].label_settings == (real.get_child(0) as Label).label_settings,
			"...the label with a real bank popup's LabelSettings: the same font, size and outline (Story 1.17 AC4)")
	real.queue_free()
	check(kids.all(func(n: CanvasItem) -> bool: return n.modulate.a >= CANVAS_CULL_ALPHA and n.modulate.a <= 0.02),
			"...each at an alpha no one sees but the renderer still draws (>= %s, probed; got %s)" % [CANVAS_CULL_ALPHA, kids.map(func(n: CanvasItem) -> float: return n.modulate.a)])
	check(kids.all(func(n: CanvasItem) -> bool: return n.get(&"position") == Vector2(40, 50)), "...at the position given (the entry, inside the first view)")
	await get_tree().process_frame
	await get_tree().process_frame
	check(kids.all(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion()), "...all four still there two frames later (Fx.WARM_FRAMES counts frames, not seconds)")
	await get_tree().create_timer(1.0, true, false, false).timeout
	check(parent.get_child_count() == 0, "...and all four free themselves within a second (got %d left)" % parent.get_child_count())
	parent.queue_free()
