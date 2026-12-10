extends Node
## Headless test runner for the pure chain logic.
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/test_chain_state.gd
## Exits 0 when every test passes and 1 otherwise.

const ChainStateScript := preload("res://scripts/rules/chain_state.gd")

var _failures: int = 0
var _checks: int = 0


func run() -> void:
	for t in [
		"test_hit_increments",
		"test_land_breaks",
		"test_snuff_breaks_and_dims",
		"test_snuff_at_zero",
		"test_snuffed_hits_add_nothing",
		"test_cap_clamps",
		"test_curves_monotonic",
		"test_changed_signal",
		"test_embers_held_banked_lost",
		"test_cling_pauses_and_hides",
		"test_break_by_hit_banks",
		"test_ended_only_above_zero",
		"test_lose_emits_no_ended",
		"test_snuff_ended_not_by_hit",
		"test_hit_while_clinging_banks",
		"test_flare_cost",
		"test_toss_links",
		"test_toss_refused",
		"test_toss_share",
		"test_toss_at_cap",
		"test_toss_signals",
		"test_toss_radius",
		"test_toss_snuffed",
		"test_toss_chain_goes_on",
		"test_held_changed_on_hits",
		"test_held_changed_at_the_cap",
		"test_held_changed_on_every_end",
		"test_held_changed_silent",
		"test_held_changed_is_last",
		"test_held_changed_fields_first",
		"test_grace_starts_empty",
		"test_grace_refill",
		"test_grace_drains_to_its_tick",
		"test_grace_fraction_ends",
		"test_grace_refill_mid_drain",
		"test_grace_zero",
		"test_grace_is_silent_and_apart",
		"test_links_always_hold_embers",
	]:
		call(t)
	if _failures == 0:
		print("ALL PASS (%d checks)" % _checks)
	else:
		printerr("%d FAILED of %d checks" % [_failures, _checks])


func check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)


func test_hit_increments() -> void:
	var c = ChainStateScript.new()
	var r0: float = c.light_radius()
	var b0: float = c.bloom_scale()
	c.add_hit()
	check(c.count == 1, "pogo hit -> chain 1")
	check(c.light_radius() > r0, "pogo hit grows light")
	check(c.bloom_scale() > b0, "pogo hit grows bloom")


func test_land_breaks() -> void:
	var c = ChainStateScript.new()
	for i in 5:
		c.add_hit()
	c.break_chain()
	check(c.count == 0, "landing resets chain")
	check(is_equal_approx(c.light_radius(), ChainStateScript.BASE_RADIUS), "landing resets light")
	check(is_equal_approx(c.bloom_scale(), ChainStateScript.BASE_BLOOM), "landing resets bloom")


func test_snuff_breaks_and_dims() -> void:
	var c = ChainStateScript.new()
	for i in 4:
		c.add_hit()
	c.set_snuffed(true)
	check(c.count == 0, "snuff breaks chain")
	check(is_equal_approx(c.light_radius(), ChainStateScript.SNUFF_RADIUS), "snuff dims to minimum")
	c.set_snuffed(false)
	check(is_equal_approx(c.light_radius(), ChainStateScript.BASE_RADIUS), "release snuff -> base light")


func test_snuff_at_zero() -> void:
	var c = ChainStateScript.new()
	c.set_snuffed(true)
	check(c.count == 0, "snuff at 0 keeps 0")
	check(c.light_radius() < ChainStateScript.BASE_RADIUS, "snuff at 0 still dims")


func test_snuffed_hits_add_nothing() -> void:
	var c = ChainStateScript.new()
	c.set_snuffed(true)
	c.add_hit()
	check(c.count == 0, "pogo while snuffed adds no link")


func test_cap_clamps() -> void:
	var c = ChainStateScript.new()
	for i in ChainStateScript.MAX_CHAIN + 5:
		c.add_hit()
	check(c.count == ChainStateScript.MAX_CHAIN, "chain clamps at MAX_CHAIN")
	check(is_equal_approx(c.light_radius(), ChainStateScript.radius_for(ChainStateScript.MAX_CHAIN)), "radius clamps")
	check(is_equal_approx(ChainStateScript.radius_for(999), ChainStateScript.radius_for(ChainStateScript.MAX_CHAIN)), "radius_for clamps")
	check(is_equal_approx(ChainStateScript.bloom_for(999), ChainStateScript.bloom_for(ChainStateScript.MAX_CHAIN)), "bloom_for clamps")


func test_curves_monotonic() -> void:
	for n in ChainStateScript.MAX_CHAIN:
		check(ChainStateScript.radius_for(n + 1) > ChainStateScript.radius_for(n), "radius strictly grows at %d" % n)
		check(ChainStateScript.bloom_for(n + 1) > ChainStateScript.bloom_for(n), "bloom strictly grows at %d" % n)
	check(ChainStateScript.radius_for(-3) == ChainStateScript.radius_for(0), "negative links clamp to 0")


func test_changed_signal() -> void:
	var c = ChainStateScript.new()
	var seen: Array[int] = []
	c.changed.connect(func(n: int) -> void: seen.append(n))
	c.add_hit()
	c.add_hit()
	c.break_chain()
	c.break_chain()  # already 0: must not emit again
	check(seen == [1, 2, 0], "changed emits on real changes only (got %s)" % [seen])


## M1 reward: hits fill a held pile; a safe break banks it (once); death loses it.
func test_embers_held_banked_lost() -> void:
	var c = ChainStateScript.new()
	var got := []
	c.banked.connect(func(a): got.append(a))
	for i in 4:
		c.add_hit()
	var expect := 0
	for n in range(1, 5):
		expect += ChainStateScript.ember_value(n)
	check(c.held == expect, "4 hits hold the sum of ember_value(1..4) (got %d)" % c.held)
	check(ChainStateScript.ember_value(5) >= ChainStateScript.ember_value(4), "a later hit is worth at least as much")
	c.break_chain()
	check(got == [expect] and c.held == 0, "landing banks the held embers exactly once")
	c.break_chain()
	check(got.size() == 1, "breaking an empty chain banks nothing")
	c.add_hit(); c.add_hit()
	c.set_snuffed(true)
	check(got.size() == 2 and c.held == 0, "Snuff is a safe exit: it banks too")
	c.set_snuffed(false)
	c.add_hit(); c.add_hit(); c.add_hit()
	var held_before: int = c.held
	var lost: int = c.lose()
	check(lost == held_before and lost > 0 and c.held == 0 and c.count == 0, "death loses the held embers")
	check(got.size() == 2, "death banks nothing")
	c.count = ChainStateScript.MAX_CHAIN
	var h0: int = c.held
	c.add_hit()
	check(c.held > h0, "hits at the chain cap still pay embers")


## Wall cling: the chain and held embers survive, but the light drops to base (lurkers lose you).
func test_cling_pauses_and_hides() -> void:
	var c = ChainStateScript.new()
	for i in 6:
		c.add_hit()
	var held: int = c.held
	c.set_clinging(true)
	check(c.count == 6 and c.held == held, "clinging keeps the chain and the held embers")
	check(is_equal_approx(c.light_radius(), ChainStateScript.BASE_RADIUS), "clinging drops the light to base")
	c.set_clinging(false)
	check(is_equal_approx(c.light_radius(), ChainStateScript.radius_for(6)), "letting go restores the chain-light")


## Story 1.19 (FR11, D4): any hit banks the held embers and resets the count, like a landing, but
## `ended` says it was a hit: banked first, then ended(n, true).
func test_break_by_hit_banks() -> void:
	var c = ChainStateScript.new()
	var seen := []
	c.banked.connect(func(a: int) -> void: seen.append(["banked", a]))
	c.ended.connect(func(n: int, by_hit: bool) -> void: seen.append(["ended", n, by_hit]))
	for i in 3:
		c.add_hit()
	var held: int = c.held
	c.break_by_hit()
	check(c.count == 0 and c.held == 0, "a hit resets the count and empties the held pile")
	check(seen == [["banked", held], ["ended", 3, true]], "a hit banks the held embers, then emits ended(3, true) (got %s)" % [seen])
	seen.clear()
	for i in 2:
		c.add_hit()
	c.break_chain()
	check(seen.size() == 2 and seen[1] == ["ended", 2, false], "a landing emits ended(2, false) (got %s)" % [seen])


## break_chain() runs on every floor tick: `ended` only when there was a chain to end.
func test_ended_only_above_zero() -> void:
	var c = ChainStateScript.new()
	var ends := []
	c.ended.connect(func(n: int, by_hit: bool) -> void: ends.append([n, by_hit]))
	c.break_chain()
	c.break_by_hit()
	check(ends.is_empty(), "no ended at count 0, for a landing or a hit (got %s)" % [ends])


## A death loses the held embers and is no end: nothing can bank-heal from it.
func test_lose_emits_no_ended() -> void:
	var c = ChainStateScript.new()
	var ends := []
	c.ended.connect(func(n: int, by_hit: bool) -> void: ends.append([n, by_hit]))
	for i in 12:
		c.add_hit()
	c.lose()
	check(ends.is_empty(), "lose() emits no ended (got %s)" % [ends])


func test_snuff_ended_not_by_hit() -> void:
	var c = ChainStateScript.new()
	var ends := []
	c.ended.connect(func(n: int, by_hit: bool) -> void: ends.append([n, by_hit]))
	for i in 5:
		c.add_hit()
	c.set_snuffed(true)
	check(ends == [[5, false]], "a Snuff ends the chain safely: ended(5, false) (got %s)" % [ends])


## A cling pauses the chain (count and held kept); a hit there still banks the held embers.
func test_hit_while_clinging_banks() -> void:
	var c = ChainStateScript.new()
	var got := []
	c.banked.connect(func(a: int) -> void: got.append(a))
	for i in 4:
		c.add_hit()
	var held: int = c.held
	c.set_clinging(true)
	c.break_by_hit()
	check(got == [held] and c.held == 0 and c.count == 0, "a hit while clinging banks the %d held embers and resets the count (got %s)" % [held, got])


# --- Flare Toss (Story 1.23, FR14) ---------------------------------------------------------------

## A chain of `links` hits with its signals recorded in `seen` (in order).
func _chain_of(links: int, seen: Array) -> Object:
	var c = ChainStateScript.new()
	for i in links:
		c.add_hit()
	c.banked.connect(func(a: int) -> void: seen.append(["banked", a]))
	c.changed.connect(func(n: int) -> void: seen.append(["changed", n]))
	c.ended.connect(func(n: int, by_hit: bool) -> void: seen.append(["ended", n, by_hit]))
	return c


## The links a toss spends, 0-20, against a literal list (half, rounded up; nothing under 2).
func test_flare_cost() -> void:
	var want := [0, 0, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10]
	var got := []
	for n in want.size():
		got.append(ChainStateScript.flare_cost(n))
	check(got == want, "flare_cost(0..20) is half the links rounded up, 0 under 2 (got %s)" % [got])
	check(ChainStateScript.flare_cost(-3) == 0, "flare_cost() of a negative count is 0")
	check(ChainStateScript.FLARE_MIN_LINKS == 2, "a toss needs 2 links (GDD Flare Toss; got %d)" % ChainStateScript.FLARE_MIN_LINKS)


## The GDD's examples by literal, then the small and the capped chain. A toss never ends a chain.
func test_toss_links() -> void:
	for pair: Array in [[8, 4], [5, 2], [2, 1], [3, 1], [20, 10]]:
		var seen := []
		var c = _chain_of(pair[0], seen)
		var r: float = c.toss_flare()
		check(c.count == pair[1] and r > 0.0, "a toss at chain %d leaves %d (got %d, radius %.1f)" % [pair[0], pair[1], c.count, r])
		check(c.count >= 1 and not seen.any(func(s: Array) -> bool: return s[0] == "ended"), "...and never ends the chain: at least 1 link left, no `ended` (count %d, signals %s)" % [c.count, seen])


## Under 2 links: 0.0, no signal, count and held untouched.
func test_toss_refused() -> void:
	for links in [0, 1]:
		var seen := []
		var c = _chain_of(links, seen)
		var held: int = c.held
		var r: float = c.toss_flare()
		check(r == 0.0 and seen.is_empty() and c.count == links and c.held == held,
				"a toss at chain %d is refused: 0.0, no signal, count and held untouched (got %.1f, %s, count %d, held %d)" % [links, r, seen, c.count, c.held])


## The share of the held embers that banks: held x spent / count, floored; the rest stays held.
func test_toss_share() -> void:
	for row: Array in [[8, 36, 18, 18], [5, 15, 9, 6], [3, 6, 4, 2]]:
		var seen := []
		var c = _chain_of(row[0], seen)
		check(c.held == row[1], "(premise) a chain of %d holds %d embers (got %d)" % [row[0], row[1], c.held])
		c.toss_flare()
		var banked: int = seen[0][1] if not seen.is_empty() and seen[0][0] == "banked" else -1
		check(banked == row[2] and c.held == row[3], "a toss at chain %d with %d held banks %d and keeps %d (got %d, %d)" % [row[0], row[1], row[2], row[3], banked, c.held])
		check(banked + c.held == row[1], "...banked + held after is the held before (%d + %d = %d)" % [banked, c.held, row[1]])


## At the cap, the hits past it still paid: 25 hits hold 310 at count 20.
func test_toss_at_cap() -> void:
	var seen := []
	var c = _chain_of(25, seen)
	check(c.count == 20 and c.held == 310, "(premise) 25 hits: count 20, held 310 (got %d, %d)" % [c.count, c.held])
	c.toss_flare()
	check(seen == [["banked", 155], ["changed", 10]] and c.count == 10 and c.held == 155, "a toss there banks 155 and leaves count 10, held 155 (got %s, %d, %d)" % [seen, c.count, c.held])


## One `banked` with the share, then exactly one `changed` with the new count, and never `ended`:
## a toss is a partial bank, so nothing that hangs on a chain's end (the bank-heal) can fire.
func test_toss_signals() -> void:
	var seen := []
	var c = _chain_of(12, seen)
	c.toss_flare()
	check(seen == [["banked", 39], ["changed", 6]], "a toss at chain 12 emits banked(39), then changed(6), and no ended (got %s)" % [seen])
	# Every field before any signal (review of 1.22): a listener reads the new count and held.
	var at_banked := []
	var d = ChainStateScript.new()
	for i in 8:
		d.add_hit()
	var weak: WeakRef = weakref(d)  # the lambda must not hold `d`: a chain that owns its own listener never frees
	d.banked.connect(func(_a: int) -> void: at_banked.append([weak.get_ref().count, weak.get_ref().held]))
	d.toss_flare()
	check(at_banked == [[4, 18]], "...and both fields are set before banked fires (a listener saw count, held %s)" % [at_banked])
	# Through the public API the share is always >= 1 (held >= count from the first hit), so the
	# `share > 0` guard is reached by emptying the held pile on this test's own ChainState.
	seen.clear()
	var e = _chain_of(4, seen)
	e.held = 0
	var r: float = e.toss_flare()
	check(r > 0.0 and seen == [["changed", 2]] and e.held == 0, "with nothing held a toss still spends the links: no banked, one changed(2) (got %s)" % [seen])


## The flare burns at the chain's own light before the toss, on and off a wall (D3); after it the
## player's light and Blade Bloom follow the new count.
func test_toss_radius() -> void:
	var c = _chain_of(8, [])
	var r: float = c.toss_flare()
	check(is_equal_approx(r, ChainStateScript.radius_for(8)) and absf(r - 102.2) < 0.05, "a toss at chain 8 returns radius_for(8), 102.2 px (got %.2f)" % r)
	check(is_equal_approx(c.light_radius(), ChainStateScript.radius_for(4)) and is_equal_approx(c.bloom_scale(), ChainStateScript.bloom_for(4)),
			"...and light_radius() and bloom_scale() follow the new count, 4 (got %.1f, %.3f)" % [c.light_radius(), c.bloom_scale()])
	var w = _chain_of(8, [])
	w.set_clinging(true)
	check(is_equal_approx(w.light_radius(), ChainStateScript.BASE_RADIUS), "(premise) clinging, light_radius() is the base 40 px")
	r = w.toss_flare()
	check(is_equal_approx(r, ChainStateScript.radius_for(8)), "a toss from a cling still returns radius_for(8): the cling shields the light, it doesn't shrink the chain (got %.2f)" % r)
	check(w.count == 4 and w.clinging and is_equal_approx(w.light_radius(), ChainStateScript.BASE_RADIUS), "...the count halves, and the cling and its 40 px light go on")


## A Snuff breaks the chain and a snuffed hit adds no link, so a snuffed toss is always refused (D4).
func test_toss_snuffed() -> void:
	var seen := []
	var c = _chain_of(6, [])
	c.set_snuffed(true)
	c.add_hit()
	c.add_hit()
	c.banked.connect(func(a: int) -> void: seen.append(a))
	var r: float = c.toss_flare()
	check(r == 0.0 and c.count == 0 and seen.is_empty(), "snuffed, a toss is refused: 0.0, count 0, nothing banked (got %.1f, %d, %s)" % [r, c.count, seen])


## The chain goes on: the next hit pays ember_value(count + 1) on top of the held that stayed.
func test_toss_chain_goes_on() -> void:
	var c = _chain_of(8, [])
	c.toss_flare()
	var held: int = c.held
	c.add_hit()
	check(c.count == 5 and c.held == held + ChainStateScript.ember_value(5), "after a toss at 8, the next hit makes link 5 and pays ember_value(5) on top of the %d kept (got count %d, held %d)" % [held, c.count, c.held])
	# The rest banks as a chain of its own length: its end is a real end.
	var ends := []
	c.ended.connect(func(n: int, by_hit: bool) -> void: ends.append([n, by_hit]))
	c.break_chain()
	check(ends == [[5, false]] and c.held == 0, "...and a landing then ends a chain of 5: ended(5, false) (got %s)" % [ends])


# --- Story 1.25 AC1: `held_changed`, the held pile's own signal (D3) --------------------------

## A chain of `links` hits that records every signal it emits afterwards, `held_changed` included.
func _chain_all(links: int, seen: Array) -> Object:
	var c = _chain_of(links, seen)
	c.held_changed.connect(func(h: int) -> void: seen.append(["held_changed", h]))
	return c


## Every hit that counts says what the pile holds now.
func test_held_changed_on_hits() -> void:
	var c = ChainStateScript.new()
	var seen: Array[int] = []
	c.held_changed.connect(func(h: int) -> void: seen.append(h))
	for i in 4:
		c.add_hit()
	check(seen == [1, 3, 6, 10], "held_changed carries the new pile on every counted hit: 1, 3, 6, 10 (got %s)" % [seen])


## At 20 links `changed` stays quiet and the pile still grows: the one place a player watches the
## count, and the reason the signal exists (GDD: hits past the cap keep paying).
func test_held_changed_at_the_cap() -> void:
	var c = ChainStateScript.new()
	for i in ChainStateScript.MAX_CHAIN:
		c.add_hit()
	var seen := []
	c.changed.connect(func(n: int) -> void: seen.append(["changed", n]))
	c.held_changed.connect(func(h: int) -> void: seen.append(["held_changed", h]))
	c.add_hit()
	c.add_hit()
	check(c.count == 20 and seen == [["held_changed", 230], ["held_changed", 250]],
			"at the 20-link cap a hit emits held_changed (210 + 20, then + 20) and no changed (got %s)" % [seen])


## The four methods that empty or shrink the pile: a safe end, a hit's end, a toss, a death.
func test_held_changed_on_every_end() -> void:
	var seen := []
	var c = _chain_all(5, seen)
	c.break_chain()
	check(seen.has(["held_changed", 0]) and seen.count(["held_changed", 0]) == 1, "break_chain() emits held_changed(0) once (got %s)" % [seen])
	seen.clear()
	c = _chain_all(5, seen)
	c.break_by_hit()
	check(seen.count(["held_changed", 0]) == 1, "break_by_hit() emits held_changed(0) once (got %s)" % [seen])
	seen.clear()
	c = _chain_all(12, seen)
	c.toss_flare()
	check(c.held == 39 and seen.count(["held_changed", 39]) == 1, "toss_flare() at chain 12 emits held_changed with what is left, 78 - 39 (got %s)" % [seen])
	seen.clear()
	c = _chain_all(5, seen)
	c.lose()
	check(seen.count(["held_changed", 0]) == 1, "lose() emits held_changed(0) once (got %s)" % [seen])


## Never when the pile did not move.
func test_held_changed_silent() -> void:
	var seen := []
	var c = _chain_all(0, seen)
	c.snuffed = true
	c.add_hit()
	check(seen.is_empty() and c.held == 0, "a snuffed hit emits nothing (got %s)" % [seen])
	c.snuffed = false
	c.break_chain()
	c.break_by_hit()
	check(seen.is_empty(), "a break with an empty pile emits no held_changed (got %s)" % [seen])
	c.add_hit()
	seen.clear()
	check(c.toss_flare() == 0.0 and seen.is_empty() and c.held == 1, "a toss under FLARE_MIN_LINKS emits nothing and keeps the pile (got %s)" % [seen])
	c.break_chain()
	seen.clear()
	check(c.lose() == 0 and seen.is_empty(), "lose() with nothing held emits no held_changed (got %s)" % [seen])
	# A pile emptied behind a live chain (reached only by poking the field, as test_toss_signals
	# does): the links end or are spent, the pile did not move.
	c = _chain_all(4, seen)
	c.held = 0
	seen.clear()
	c.toss_flare()
	check(seen == [["changed", 2]], "a toss with nothing held spends the links and emits no held_changed (got %s)" % [seen])
	c.break_chain()
	check(seen == [["changed", 2], ["changed", 0], ["ended", 2, false]], "...and so does the break after it (got %s)" % [seen])
	c = _chain_all(3, seen)
	c.held = 0
	seen.clear()
	c.lose()
	check(seen == [["changed", 0]], "...and lose() with links and an empty pile (got %s)" % [seen])


## It is the last signal of each method, after `changed`, `banked` and `ended`, whose order and
## arguments stay as they were.
func test_held_changed_is_last() -> void:
	var seen := []
	var c = _chain_all(0, seen)
	c.add_hit()
	check(seen == [["changed", 1], ["held_changed", 1]], "add_hit(): changed, then held_changed (got %s)" % [seen])
	seen.clear()
	c = _chain_all(3, seen)
	c.break_chain()
	check(seen == [["banked", 6], ["changed", 0], ["ended", 3, false], ["held_changed", 0]], "break_chain(): banked, changed, ended, then held_changed (got %s)" % [seen])
	seen.clear()
	c = _chain_all(3, seen)
	c.break_by_hit()
	check(seen == [["banked", 6], ["changed", 0], ["ended", 3, true], ["held_changed", 0]], "break_by_hit(): banked, changed, ended, then held_changed (got %s)" % [seen])
	seen.clear()
	c = _chain_all(8, seen)
	c.toss_flare()
	check(seen == [["banked", 18], ["changed", 4], ["held_changed", 18]], "toss_flare(): banked, changed, then held_changed (got %s)" % [seen])
	seen.clear()
	c = _chain_all(3, seen)
	c.lose()
	check(seen == [["changed", 0], ["held_changed", 0]], "lose(): changed, then held_changed (got %s)" % [seen])


## Every field is set before it fires: a listener reads the final count and pile.
func test_held_changed_fields_first() -> void:
	var at := []
	var c = ChainStateScript.new()
	var weak: WeakRef = weakref(c)  # the lambda must not hold `c` (as in test_toss_signals)
	c.held_changed.connect(func(h: int) -> void: at.append([h, weak.get_ref().count, weak.get_ref().held]))
	for i in 8:
		c.add_hit()
	at.clear()
	c.toss_flare()
	c.add_hit()
	c.break_chain()
	check(at == [[18, 4, 18], [23, 5, 23], [0, 0, 0]], "at held_changed a listener sees the final count and held: a toss, a hit, a landing (got %s)" % [at])


# --- The cling grace (Story 1.26 AC1, D2; GDD chain-end table "Wall cling: paused, 1.0 s per chain")

## A new chain holds no grace: the Player refills it (a new life, a landing, a pogo hit).
func test_grace_starts_empty() -> void:
	var c = ChainStateScript.new()
	check(c.cling_left == 0.0 and c.cling_grace == 0.0, "a new ChainState has no cling grace (got %s of %s)" % [c.cling_left, c.cling_grace])
	check(c.cling_fraction() == 0.0, "...and its fraction is 0.0 (got %s)" % c.cling_fraction())


func test_grace_refill() -> void:
	var c = ChainStateScript.new()
	c.refill_cling(1.0)
	check(c.cling_left == 1.0 and c.cling_grace == 1.0, "refill_cling(1.0) sets what is left and what it was filled to (got %s of %s)" % [c.cling_left, c.cling_grace])
	check(c.cling_fraction() == 1.0, "a full grace is the fraction 1.0 (got %s)" % c.cling_fraction())
	c.refill_cling(0.5)
	check(c.cling_left == 0.5 and c.cling_grace == 0.5, "a second refill replaces both, a shorter one too (got %s of %s)" % [c.cling_left, c.cling_grace])


## drain_cling() is the Player's old `_cling_left -= delta; if _cling_left <= 0.0`: the same
## subtraction, so the chain banks on the same tick it always did.
func test_grace_drains_to_its_tick() -> void:
	var c = ChainStateScript.new()
	c.refill_cling(1.0)
	var out: Array[bool] = []
	for i in 5:
		out.append(c.drain_cling(0.25))
	check(out == [false, false, false, true, true], "1.0 s drained by 0.25 s runs out on the fourth drain and stays out (got %s)" % [out])
	check(c.cling_left == -0.25, "the drain never clamps: what is left goes under 0 (got %s)" % c.cling_left)
	check(c.cling_grace == 1.0, "draining leaves what it was filled to (got %s)" % c.cling_grace)
	# At the game's tick: the same tick as the plain subtraction the Player did.
	var delta := 1.0 / 60.0
	var plain := 1.0
	var plain_tick := 0
	while plain > 0.0:
		plain -= delta
		plain_tick += 1
	c.refill_cling(1.0)
	var tick := 0
	var done := false
	while not done and tick < 1000:
		done = c.drain_cling(delta)
		tick += 1
	check(tick == plain_tick, "1.0 s at 60 ticks a second runs out on the tick the plain subtraction does (%d, got %d)" % [plain_tick, tick])
	check(plain_tick >= 60 and plain_tick <= 61, "...which is the 60th or the 61st (float steps; got %d)" % plain_tick)
	check(c.cling_left == plain, "...with the same value left (got %s, the subtraction %s)" % [c.cling_left, plain])


func test_grace_fraction_ends() -> void:
	var c = ChainStateScript.new()
	c.refill_cling(1.0)
	c.drain_cling(0.25)
	check(c.cling_fraction() == 0.75, "0.75 s of 1.0 s is the fraction 0.75 (got %s)" % c.cling_fraction())
	c.drain_cling(0.75)
	check(c.cling_fraction() == 0.0, "an empty grace is the fraction 0.0 (got %s)" % c.cling_fraction())
	c.drain_cling(0.5)
	check(c.cling_left < 0.0 and c.cling_fraction() == 0.0, "under 0 the fraction stays 0.0 (got %s for %s left)" % [c.cling_fraction(), c.cling_left])
	c.refill_cling(2.0)
	c.cling_left = 3.0  # nothing in the game does this; the fraction is clamped all the same
	check(c.cling_fraction() == 1.0, "over what it was filled to the fraction stays 1.0 (got %s)" % c.cling_fraction())


## A pogo hit between two clings refills it: the fraction is of the last refill, not the first.
func test_grace_refill_mid_drain() -> void:
	var c = ChainStateScript.new()
	c.refill_cling(1.0)
	c.drain_cling(0.5)
	c.refill_cling(1.0)
	check(c.cling_left == 1.0 and c.cling_fraction() == 1.0, "a refill mid-drain is full again (got %s left, fraction %s)" % [c.cling_left, c.cling_fraction()])
	c.drain_cling(0.5)
	c.refill_cling(2.0)
	c.drain_cling(0.5)
	check(c.cling_grace == 2.0 and c.cling_fraction() == 0.75, "a refill to another length measures the fraction against that length (got %s of %s)" % [c.cling_fraction(), c.cling_grace])


## `cling_grace` 0 (a tuning of 0 s, or no refill yet): the fraction never divides by it.
func test_grace_zero() -> void:
	var c = ChainStateScript.new()
	c.refill_cling(0.0)
	check(c.cling_fraction() == 0.0, "a grace of 0 s is the fraction 0.0, never a division by zero (got %s)" % c.cling_fraction())
	check(c.drain_cling(1.0 / 60.0), "a grace of 0 s is out on its first drain")
	check(c.cling_fraction() == 0.0, "...and still the fraction 0.0 (got %s)" % c.cling_fraction())
	var fresh = ChainStateScript.new()
	check(fresh.drain_cling(0.0), "a chain never refilled is out at once, even on a drain of 0 s")


## The grace is a timer its readers poll (D2): no signal, and nothing else in the chain moves it
## or is moved by it.
func test_grace_is_silent_and_apart() -> void:
	var seen := []
	var c = _chain_all(6, seen)
	var held: int = c.held
	c.refill_cling(1.0)
	c.drain_cling(0.25)
	c.cling_fraction()
	check(seen.is_empty(), "refill, drain and fraction emit nothing (got %s)" % [seen])
	check(c.count == 6 and c.held == held and not c.clinging and not c.snuffed, "...and leave the chain as it was")
	c.drain_cling(1.0)
	check(c.count == 6 and seen.is_empty(), "a grace that ran out does not break the chain by itself: the Player does (got count %d, %s)" % [c.count, seen])
	c.refill_cling(1.0)
	c.drain_cling(0.25)
	c.set_clinging(true)
	c.add_hit()
	c.toss_flare()
	c.break_chain()
	c.lose()
	check(c.cling_left == 0.75 and c.cling_grace == 1.0, "a cling, a hit, a toss, a break and a death leave the grace alone (got %s of %s)" % [c.cling_left, c.cling_grace])


## A chain with links always holds embers (a counted hit pays at least 1, a toss leaves the
## larger half), so every `ended` comes right after that break's own `banked`. Player._on_banked()
## rests on it: a toss's share it stored is always written over before an end reads it, and is
## never shown as a later end's bank (code review of Story 1.26).
func test_links_always_hold_embers() -> void:
	var bare := []  # "links / tosses" where the chain had links and no embers
	var unpaired := []  # "links / by_hit" where the break's signals were not banked, then ended
	for links in range(1, ChainStateScript.MAX_CHAIN + 4):
		for by_hit: bool in [false, true]:
			for tossed: bool in [false, true]:
				var c = ChainStateScript.new()
				var said: Array[String] = []
				c.banked.connect(func(n: int) -> void: said.append("banked %d" % n))
				c.ended.connect(func(_l: int, h: bool) -> void: said.append("ended %s" % h))
				for i in links:
					c.add_hit()
				var tosses := 0
				while tossed and c.count >= ChainStateScript.FLARE_MIN_LINKS:
					c.toss_flare()
					tosses += 1
					if c.held <= 0:
						bare.append("%d / %d" % [links, tosses])
				if c.count <= 0 or c.held <= 0:
					bare.append("%d / %d" % [links, tosses])
				said.clear()
				var held: int = c.held
				if by_hit:
					c.break_by_hit()
				else:
					c.break_chain()
				if said != ["banked %d" % held, "ended %s" % by_hit]:
					unpaired.append("%d / %s" % [links, by_hit])
	check(bare.is_empty(), "from 1 link to past the cap, tossed down to 1 link or not, a chain with links always holds at least 1 ember (bare at %s)" % [bare])
	check(unpaired.is_empty(), "...so every break of it emits `banked` with what was held and then `ended`, by a hit or not (wrong at %s)" % [unpaired])
