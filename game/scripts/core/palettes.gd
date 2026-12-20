class_name Palettes
extends RefCounted
## The one home for UI colours (AR27, DESIGN Colors; Story 1.18 D1, D3): the two reserved colours,
## and per zone its four world colours, its six UI roles (UX-DR7 overrides applied) and its
## edge-cue glow floor. Every hex is DESIGN.md's token; test_palettes holds each to DESIGN's
## tables and contrast floors with its own copy, never reading them back from here.
## The statics read the tables. The one instance is `Game.palette`, the active zone: UI asks it
## `color(role)` and re-reads on `changed`, never caching a colour by zone id, because E4's 500 ms
## cross-fade will emit `changed` with blended colours (D2). Menus outside play (title, slot
## picker, gate) read `role_in(DEFAULT_ZONE, …)` (UX D13: they use Dusk).
## Presentation, not save data: no to_dict(). The hub and Layer 2 palettes (UX-DR10, E5/E6) are a
## new ZONES row, and the test checks it against the same floors.

signal changed  ## the active colours changed: a zone change now, a cross-fade step from E4

enum Role { HP, LABEL, EMPTY, RULE, SURFACE, GUTTER }

const AMBER := Color("#ffd27a")  ## chain-amber (UX-DR1): only the player's light, in every zone
const RED := Color("#d9473f")  ## predator-red (UX-DR2): only light-hunting danger, on shapes, never text
const DEFAULT_ZONE := &"dusk"  ## UX D13: menus outside play use Dusk; reset() comes back here

## The ids are kept from the first palettes and mean positions: dusk the top of the spine, umber
## the middle, violet the deep (sonlm's colours of 2026-12-21: teal, a blend, clear blue; GDD Art
## Style). Renaming them is Story 4.5's.
## Zone id -> {world: index 0-3 (UX-DR3), roles: in Role order (UX-DR5, UX-DR6), glow: the edge cue's
## glow floor (UX-DR9)}. In DESIGN order, which zones() keeps. An override names its base index and
## the smallest whole-percent blend toward index 3 that passes both floors (UX-DR7).
const ZONES := {
	&"dusk": {
		world = [
			Color("#081c22"),  # zone-dusk-0
			Color("#0e363d"),  # zone-dusk-1
			Color("#2a9087"),  # zone-dusk-2
			Color("#a5e8cf"),  # zone-dusk-3
		],
		roles = [
			Color("#a5e8cf"),  # HP: ui-hp-dusk, index 3
			Color("#2a9087"),  # LABEL: ui-label-dusk, index 2, passes as is (UX-DR7)
			Color("#3e6f6c"),  # EMPTY: ui-empty-dusk, index 1 +32% toward index 3 (UX-DR7)
			Color("#0e363d"),  # RULE: ui-rule-dusk, index 1, decorative (DESIGN A15)
			Color("#081c22"),  # SURFACE: zone-dusk-0
			Color("#040f13"),  # GUTTER: gutter-dusk, index 0 x 0.55 (DESIGN A2, UX-DR4)
		],
		glow = Color("#b13f39"),  # edge-cue glow floor: index 0 +81% toward predator-red, 3.03:1 (UX-DR9)
	},
	&"umber": {
		world = [
			Color("#081826"),  # zone-umber-0
			Color("#0e314c"),  # zone-umber-1
			Color("#2a88a6"),  # zone-umber-2
			Color("#a6e2e2"),  # zone-umber-3
		],
		roles = [
			Color("#a6e2e2"),  # HP: ui-hp-umber, index 3
			Color("#2c8aa7"),  # LABEL: ui-label-umber, index 2 +2% toward index 3 (UX-DR7)
			Color("#3f6a7c"),  # EMPTY: ui-empty-umber, index 1 +32% toward index 3 (UX-DR7)
			Color("#0e314c"),  # RULE: ui-rule-umber, index 1, decorative (DESIGN A15)
			Color("#081826"),  # SURFACE: zone-umber-0
			Color("#040d15"),  # GUTTER: gutter-umber, index 0 x 0.55 (DESIGN A2, UX-DR4)
		],
		glow = Color("#af3e3a"),  # edge-cue glow floor: index 0 +80% toward predator-red, 3.06:1 (UX-DR9)
	},
	&"violet": {
		world = [
			Color("#07142b"),  # zone-violet-0
			Color("#0f2c5c"),  # zone-violet-1
			Color("#2b7fc4"),  # zone-violet-2
			Color("#a8dcf5"),  # zone-violet-3
		],
		roles = [
			Color("#a8dcf5"),  # HP: ui-hp-violet, index 3
			Color("#3083c6"),  # LABEL: ui-label-violet, index 2 +4% toward index 3 (UX-DR7)
			Color("#41668e"),  # EMPTY: ui-empty-violet, index 1 +33% toward index 3 (UX-DR7)
			Color("#0f2c5c"),  # RULE: ui-rule-violet, index 1, decorative (DESIGN A15)
			Color("#07142b"),  # SURFACE: zone-violet-0
			Color("#040b18"),  # GUTTER: gutter-violet, index 0 x 0.55 (DESIGN A2, UX-DR4)
		],
		glow = Color("#ab3c3b"),  # edge-cue glow floor: index 0 +78% toward predator-red, 3.01:1 (UX-DR9)
	},
}

var _zone: StringName = DEFAULT_ZONE


## The colour of `role` in `zone`.
static func role_in(zone: StringName, role: Role) -> Color:
	assert(has_zone(zone), "Palettes: unknown zone '%s'" % zone)
	return ZONES[zone].roles[role]


## World colour `index` (0 darkest, 3 lightest) of `zone`.
static func world_in(zone: StringName, index: int) -> Color:
	assert(has_zone(zone), "Palettes: unknown zone '%s'" % zone)
	assert(index >= 0 and index < 4, "Palettes: world index %d is not 0-3" % index)
	return ZONES[zone].world[index]


## The weakest edge-cue glow that still reaches the 3:1 shape floor on `zone`'s index 0 (UX-DR9).
static func glow_floor(zone: StringName) -> Color:
	assert(has_zone(zone), "Palettes: unknown zone '%s'" % zone)
	return ZONES[zone].glow


## Every zone id, in DESIGN order. The room validator's list too (D9: zone ids have one home).
static func zones() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(ZONES.keys())
	return out


static func has_zone(zone: StringName) -> bool:
	return ZONES.has(zone)


func zone() -> StringName:
	return _zone


## The active zone's colour for `role`.
func color(role: Role) -> Color:
	return role_in(_zone, role)


## The active zone's edge-cue glow floor (Story 1.27 D7): the HUD reads it here and re-reads on
## `changed`, never glow_floor() by a zone id it kept (E4's cross-fade will blend it).
func glow() -> Color:
	return glow_floor(_zone)


## Snaps to `zone` (E1: a room cut; E4 adds the cross-fade). `changed` fires only on a real change,
## so a same-zone room swap redraws nothing.
func set_zone(zone: StringName) -> void:
	assert(has_zone(zone), "Palettes.set_zone: unknown zone '%s'" % zone)
	if zone == _zone:
		return
	_zone = zone
	changed.emit()


func reset() -> void:
	set_zone(DEFAULT_ZONE)
