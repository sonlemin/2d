class_name ChainState
extends RefCounted
## Pure chain logic, with no scene or engine-node dependencies so headless tests can cover it.
##
## Pillar 1: Chain = Light = Danger. Each pogo hit without landing adds one link.
## The chain drives Blade Bloom (slash size) and Chain-Light (light radius).
## Landing and Snuff break it. All tuning constants live here.
##
## Embers (M1 reward test): every hit adds ember_value(link) to a HELD pile.
## Breaking the chain safely (landing, Snuff, a cling timeout, a room exit) BANKS the pile, and any
## hit banks it too, through break_by_hit() (GDD: "pain costs health, not embers"); dying LOSES it.
##
## Flare Toss (Story 1.23, FR14): toss_flare() spends half the links, rounded up, and banks that
## share of the held embers (whole embers; the rest stays held). The chain goes on at what is left,
## never under 1 link, and the flare burns at the radius the chain had before the toss. A toss is a
## partial bank, not a chain end: `banked` fires and `ended` never does, so it can't bank-heal.

signal changed(count: int)
signal banked(amount: int)
## A chain of `links` > 0 ended and banked: `by_hit` when a hit broke it (break_by_hit()), else a safe
## end (break_chain(): a landing, a Snuff, a cling timeout, a room exit). The player's bank-heal
## reads it (FR12, Story 1.19 D4). Never on a death (lose()), and never for a chain already at 0.
signal ended(links: int, by_hit: bool)
## The held pile moved, and holds `held` now (AR18; Story 1.25 D3): every counted hit, at the cap
## too, where `changed` stays quiet ("hits past the cap keep paying" is where a player watches the
## count); 0 on a break or a death; what is left after a Flare Toss. Always the last signal of its
## method, and never when the pile did not move. The gutter's held row binds here.
signal held_changed(held: int)

# --- Tuning constants (addendum: "tuning constants to set in the MVP") ---
const MAX_CHAIN := 20
const BASE_RADIUS := 40.0        ## px of light with no chain
const RADIUS_GAIN := 22.0        ## px per sqrt(link)
const SNUFF_RADIUS := 12.0       ## px of light while snuffed
const BASE_BLOOM := 1.0          ## slash scale with no chain
const BLOOM_GAIN := 0.18         ## scale per sqrt(link)
const FLARE_MIN_LINKS := 2       ## links a Flare Toss needs (GDD Flare Toss "Requirement: at least 2 links")

var count: int = 0
var snuffed: bool = false
var clinging: bool = false       ## wall cling: chain paused and hidden (base light), not broken
var held: int = 0                ## embers riding on the current chain, not yet safe
## The cling grace (GDD chain-end table "Wall cling: paused, 1.0 s per chain"; Story 1.26 D2): the
## seconds of cling this chain has left before it banks, and the seconds it was last refilled to.
## A timer its readers poll, as Health.invuln is, so no signal: the Player refills it (a new life,
## a landing, a pogo hit) and drains it on game time while it clings; the gutter's grace bar and
## the cue beside the player show cling_fraction() and keep no clock of their own.
var cling_left: float = 0.0
var cling_grace: float = 0.0


## Register a pogo hit. Snuffed hits still bounce the player but add no link,
## because there is no light to feed.
func add_hit() -> void:
	if snuffed:
		return
	var next := mini(count + 1, MAX_CHAIN)
	held += ember_value(next)  # still pays at the cap: the light stops growing, the haul doesn't
	if next != count:
		count = next
		changed.emit(count)
	held_changed.emit(held)  # ember_value() is at least 1, so a counted hit always moves the pile


## Safe end of a chain: the held embers are banked.
func break_chain() -> void:
	_end(false)


## A hit broke the chain (FR11): the held embers are banked all the same ("only death loses held
## embers"), and `ended` says it was a hit, so it never bank-heals (Story 1.19 D4).
func break_by_hit() -> void:
	_end(true)


func _end(by_hit: bool) -> void:
	var links := count
	var moved := held > 0
	if moved:
		var amount := held
		held = 0
		banked.emit(amount)
	_reset_count()
	if links > 0:
		ended.emit(links, by_hit)
	if moved:
		held_changed.emit(held)


## The links a Flare Toss spends at `links`: half, rounded up (GDD Flare Toss: 8 -> 4 left, 5 -> 2
## left); 0 under FLARE_MIN_LINKS, where no toss happens. The cost hatch reads it (Story 1.27).
static func flare_cost(links: int) -> int:
	if links < FLARE_MIN_LINKS:
		return 0
	@warning_ignore("integer_division")
	return (links + 1) / 2


## Flare Toss (FR14): spends flare_cost(count) links and banks the same share of the held embers,
## floored to whole embers. Returns the radius the flare burns at: the chain's own light before the
## toss (radius_for(), never light_radius(): a cling shields the light, it doesn't shrink the chain;
## Story 1.23 D3). Under FLARE_MIN_LINKS it returns 0.0 and changes nothing. That also refuses a
## snuffed toss with no check here: a Snuff breaks the chain and a snuffed hit adds no link, so the
## count is 0 for as long as it lasts (D4).
## A partial bank, never an end: it emits `banked` (when the share is > 0), `changed` and then
## `held_changed` (when the share is > 0), all after every field is set, and never `ended`, so a
## toss can't bank-heal (FR12).
func toss_flare() -> float:
	if count < FLARE_MIN_LINKS:
		return 0.0
	var radius := radius_for(count)
	var spent := flare_cost(count)
	@warning_ignore("integer_division")
	var share := held * spent / count
	held -= share
	count -= spent
	if share > 0:
		banked.emit(share)
	changed.emit(count)
	if share > 0:
		held_changed.emit(held)
	return radius


## Death: the held embers are gone. Returns how many were lost.
func lose() -> int:
	var lost := held
	held = 0
	_reset_count()
	if lost > 0:
		held_changed.emit(held)
	return lost


func _reset_count() -> void:
	if count != 0:
		count = 0
		changed.emit(count)


## Embers paid by the hit that makes link number `link` (1 = first hit of a chain).
## This curve IS the temptation: it decides how much one more pogo is worth.
## Default: linear per hit, so a chain of n pays n(n+1)/2 in total (quadratic).
static func ember_value(link: int) -> int:
	return maxi(link, 1)


## Snuff (hold Light): going dark breaks the chain (decision log, 2026-11-08).
func set_snuffed(value: bool) -> void:
	snuffed = value
	if value:
		break_chain()


## Wall cling pauses the chain: the count and held embers stay, the light drops to base.
func set_clinging(value: bool) -> void:
	clinging = value


## A full grace of `seconds` (the Player passes Tuning cling_grace in: rules/ never reads Game).
func refill_cling(seconds: float) -> void:
	cling_left = seconds
	cling_grace = seconds


## One clinging tick of `delta` s. True when the grace is out: the Player then ends the chain
## safely (break_chain()); this never does it itself. Not clamped: it is the subtraction the Player
## did before the grace lived here, so a chain banks on the same tick.
func drain_cling(delta: float) -> bool:
	cling_left -= delta
	return cling_left <= 0.0


## The grace that is left, 0.0 (out) to 1.0 (as refilled); 0.0 while nothing was refilled.
func cling_fraction() -> float:
	if cling_grace <= 0.0:
		return 0.0
	return clampf(cling_left / cling_grace, 0.0, 1.0)


## Chain-Light radius in px. Diminishing returns: early links matter most.
func light_radius() -> float:
	if snuffed:
		return SNUFF_RADIUS
	if clinging:
		return BASE_RADIUS  # pressed to the wall, the chain-light is shielded: lurkers lose you
	return radius_for(count)


static func radius_for(links: int) -> float:
	var n := clampi(links, 0, MAX_CHAIN)
	return BASE_RADIUS + RADIUS_GAIN * sqrt(float(n))


## Blade Bloom: a multiplier on slash and pogo hitbox size.
func bloom_scale() -> float:
	return bloom_for(count)


static func bloom_for(links: int) -> float:
	var n := clampi(links, 0, MAX_CHAIN)
	return BASE_BLOOM + BLOOM_GAIN * sqrt(float(n))
