extends Node
## The palette tokens and their contrast (Story 1.18 AC1, AC2, AC4, AC5; UX-DR1–UX-DR9, UX-DR130,
## UX-DR131). Independent of the code (D4): its own WCAG 2.x contrast function, held to known
## answers, and its own copy of DESIGN.md's tables. It compares Palettes against those and never
## derives an expected value from Palettes. Colour maths is on 8-bit ints with half-up rounding
## (DESIGN's tokens reproduce exactly that way; banker's rounding gave the first Umber's gutter as #100d0b).
## Ratios compare as integer hundredths, DESIGN's two decimals.
## Headless checks colours, rects and signals; legibility at Deck size is sonlm's look (Task 9).
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/test_palettes.gd

const DeckMock := preload("res://tests/deck_mock.gd")
const RoomSweep := preload("res://tests/room_sweep.gd")

## DESIGN Colors > Contrast floors (log 2026-11-11): 4.5:1 for text, 3:1 for UI shapes. Local, not
## spec.gd: the GDD has no contrast line for spec_citation to cite (D4).
const TEXT_MIN := 4.5
const SHAPE_MIN := 3.0
const GUTTER_PCT := 55  ## DESIGN colors: "Gutter fill: zone index 0 darkened to 55%" (A2, UX-DR4)

const AMBER := "ffd27a"  ## DESIGN colors chain-amber (UX-DR1)
const RED := "d9473f"  ## DESIGN colors predator-red (UX-DR2)
## Story 1.27 AC4: M1's reds as patterns. DESIGN Colors: "The M1 code uses #ff594d for the alert"
## (also written Color(1, 0.35, 0.3)); the M1 lurker glow was Color(1, 0.25, 0.2). Anchored on
## `Color(` and closed after the third number, so 0.1, … and …, 0.25 are other colours.
const M1_REDS: Array[String] = [
	"(?i)ff594d",
	"Color\\(\\s*1(\\.0+)?\\s*,\\s*0?\\.350*\\s*,\\s*0?\\.30*\\s*[,)]",
	"Color\\(\\s*1(\\.0+)?\\s*,\\s*0?\\.250*\\s*,\\s*0?\\.20*\\s*[,)]",
]
## DESIGN.md per zone, in DESIGN order: the front-matter `colors` and `components.zone-roles`
## (world 0–3, gutter, the six roles), Colors > Contrast floors (every ratio as hundredths, on the
## gutter / on the play area; `was`: the base index before its override) and the edge-cue glow floor
## paragraph (glow hex, step toward predator-red, ratio on index 0). `*_step` is the override's
## "lightened N% toward index 3" (0: no override).
const DESIGN := {
	&"dusk": {
		world = ["081c22", "0e363d", "2a9087", "a5e8cf"],  # zone-dusk-0..3
		hp = "a5e8cf", label = "2a9087", empty = "3e6f6c", rule = "0e363d", surface = "081c22", gutter = "040f13",
		label_step = 0, empty_step = 32,  # ui-label-dusk "passes as is"; ui-empty-dusk "lightened 32%"
		ratios = {hp = [1389, 1254], label = [502, 453], empty = [341, 308], amber = [1362, 1230], red = [455, 410]},
		was = {empty = [149, 135]},  # "index 1 was 1.49 / 1.35"
		glow = "b13f39", glow_step = 81, glow_ratio = 303,  # "about 81% predator red in Dusk (#b13f39, 3.03:1)"
	},
	&"umber": {
		world = ["081826", "0e314c", "2a88a6", "a6e2e2"],  # zone-umber-0..3
		hp = "a6e2e2", label = "2c8aa7", empty = "3f6a7c", rule = "0e314c", surface = "081826", gutter = "040d15",
		label_step = 2, empty_step = 32,  # ui-label-umber "lightened 2%"; ui-empty-umber "lightened 32%"
		ratios = {hp = [1360, 1249], label = [494, 453], empty = [332, 305], amber = [1374, 1262], red = [459, 421]},
		was = {label = [482, 442], empty = [146, 134]},
		glow = "af3e3a", glow_step = 80, glow_ratio = 306,  # "80% in Umber (#af3e3a, 3.06:1)"
	},
	&"violet": {
		world = ["07142b", "0f2c5c", "2b7fc4", "a8dcf5"],  # zone-violet-0..3
		hp = "a8dcf5", label = "3083c6", empty = "41668e", rule = "0f2c5c", surface = "07142b", gutter = "040b18",
		label_step = 4, empty_step = 33,  # ui-label-violet "lightened 4%"; ui-empty-violet "lightened 33%"
		ratios = {hp = [1334, 1243], label = [487, 453], empty = [330, 307], amber = [1384, 1290], red = [462, 430]},
		was = {label = [463, 431], empty = [144, 134]},
		glow = "ab3c3b", glow_step = 78, glow_ratio = 301,  # "78% in Cold violet (#ab3c3b, 3.01:1)"
	},
}
## Role -> its DESIGN key; the base index of a role that may carry an override (DESIGN Zone-matched
## UI roles: Label 2, Empty 1); its floor (D5).
const ROLE_KEYS := {Palettes.Role.HP: "hp", Palettes.Role.LABEL: "label", Palettes.Role.EMPTY: "empty",
		Palettes.Role.RULE: "rule", Palettes.Role.SURFACE: "surface", Palettes.Role.GUTTER: "gutter"}
const OVERRIDE_BASE := {"label": 2, "empty": 1}
const OVERRIDE_FLOOR := {"label": TEXT_MIN, "empty": SHAPE_MIN}
## DeckMock's marked elements per region (D12), as in the shots sonlm signed off: one ColorRect per
## fill, outline side or icon pixel run, one Label per text. The right gutter was 58 with the
## upright ring's 12 runs; the two joined links sonlm picked (Story 1.26, 2026-12-10) are 14.
const MOCK_COUNTS := {&"left": 27, &"right": 60, &"play": 25}

var _fail := 0
var _changed := 0


func run() -> void:
	Game.reset_for_tests()
	_test_known_answers()
	_test_tokens()
	_test_derived()
	_test_floor_errors()
	_test_overrides()
	_test_glow_floor()
	_test_ratios()
	_test_game_palette()
	_test_zones()
	_test_spark()
	_test_m1_red()
	_test_world_colours()
	await _test_deck_mock()
	Game.reset_for_tests()
	print("PASS" if _fail == 0 else "FAILED (%d)" % _fail)


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


# --- The test's own colour maths (D4): never Palettes' -------------------------------------------

static func hex8(c: Color) -> Array[int]:
	return [c.r8, c.g8, c.b8]


static func of(hex: String) -> Array[int]:
	return hex8(Color("#" + hex))


## WCAG 2.x relative luminance of an 8-bit sRGB colour.
static func lum(c8: Array[int]) -> float:
	var lin := func(v8: int) -> float:
		var v := v8 / 255.0
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * lin.call(c8[0]) + 0.7152 * lin.call(c8[1]) + 0.0722 * lin.call(c8[2])


static func contrast(a: Array[int], b: Array[int]) -> float:
	var la := lum(a)
	var lb := lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## As DESIGN's two decimals, in hundredths, so a ratio is compared as an int.
static func hundredths(x: float) -> int:
	return roundi(x * 100.0)


## `a` moved `pct` percent toward `b`, per channel, rounded half up (roundi: 16.5 -> 17, probed).
static func blend8(a: Array[int], b: Array[int], pct: int) -> Array[int]:
	var out: Array[int] = []
	for i in 3:
		out.append(roundi(a[i] + (b[i] - a[i]) * pct / 100.0))
	return out


## DESIGN A2: index 0 at 55% per 8-bit channel, half up, in integers so 30 x 0.55 = 16.5 is exact.
static func gutter8(c8: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for v in c8:
		out.append((v * GUTTER_PCT + 50) / 100)
	return out


static func html(c8: Array[int]) -> String:
	return Color8(c8[0], c8[1], c8[2]).to_html(false)


## Pure (D4): each row {name, fg, min} is checked against every background in `bgs` ({name: c8});
## one error per miss, "<name> on <bg>: <ratio> < <min>". [] when every row passes.
static func floor_errors(rows: Array, bgs: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for row: Dictionary in rows:
		for bg: String in bgs:
			var r := contrast(row.fg, bgs[bg])
			if r < row.min:
				errors.append("%s on %s: %.2f < %.1f" % [row.name, bg, r, row.min])
	return errors


## Palettes' colours for `zone` as floor rows: the text and shape roles plus the two reserved
## colours (D5). RULE is exempt (decorative, DESIGN A15) and checked to be index 1 instead.
static func floor_rows(zone: StringName) -> Array:
	return [
		{name = "%s hp" % zone, fg = hex8(Palettes.role_in(zone, Palettes.Role.HP)), min = TEXT_MIN},
		{name = "%s label" % zone, fg = hex8(Palettes.role_in(zone, Palettes.Role.LABEL)), min = TEXT_MIN},
		{name = "%s empty" % zone, fg = hex8(Palettes.role_in(zone, Palettes.Role.EMPTY)), min = SHAPE_MIN},
		{name = "%s amber" % zone, fg = hex8(Palettes.AMBER), min = TEXT_MIN},
		{name = "%s red" % zone, fg = hex8(Palettes.RED), min = SHAPE_MIN},
	]


## The zone's two backgrounds from DESIGN: its gutter fill and its play area (index 0).
static func backgrounds(zone: StringName) -> Dictionary:
	return {gutter = of(DESIGN[zone].gutter), play = of(DESIGN[zone].world[0])}


# --- Checks ---------------------------------------------------------------------------------------

## AC4: the contrast function, on WCAG's known answers.
func _test_known_answers() -> void:
	var white := of("ffffff")
	check(hundredths(contrast(white, of("000000"))) == 2100, "contrast: white on black is 21.00 (got %.4f)" % contrast(white, of("000000")))
	check(hundredths(contrast(of("767676"), white)) == 454, "contrast: #767676 on white is 4.54, the lightest grey that passes 4.5 (got %.4f)" % contrast(of("767676"), white))
	check(hundredths(contrast(of("777777"), white)) == 448, "contrast: #777777 on white is 4.48, one step lighter fails (got %.4f)" % contrast(of("777777"), white))
	check(contrast(white, of("000000")) == contrast(of("000000"), white), "contrast is symmetric")
	check(html(gutter8([30, 23, 20])) == "11" + "0d0b", "gutter8 rounds 30 x 0.55 = 16.5 half up: the first Umber's gutter, 11 0d 0b (got #%s)" % html(gutter8([30, 23, 20])))


## AC1/AC4: every Palettes colour is DESIGN's hex.
func _test_tokens() -> void:
	check(Palettes.AMBER.to_html(false) == AMBER, "Palettes.AMBER is chain-amber #%s (got #%s)" % [AMBER, Palettes.AMBER.to_html(false)])
	check(Palettes.RED.to_html(false) == RED, "Palettes.RED is predator-red #%s (got #%s)" % [RED, Palettes.RED.to_html(false)])
	var want: Array[StringName] = [&"dusk", &"umber", &"violet"]
	check(Palettes.zones() == want, "zones() is DESIGN's order: dusk, umber, violet (got %s)" % [Palettes.zones()])
	check(Palettes.has_zone(&"umber") and not Palettes.has_zone(&"sepia"), "has_zone: umber yes, sepia no")
	check(Palettes.DEFAULT_ZONE == &"dusk", "DEFAULT_ZONE is dusk (UX D13: menus outside play use Dusk)")
	# A role added to the enum without a DESIGN key here would be read by nothing below.
	check(ROLE_KEYS.size() == Palettes.Role.size(), "the test's ROLE_KEYS names every Palettes.Role (%d of %d)" % [ROLE_KEYS.size(), Palettes.Role.size()])
	var short := []
	for zone: StringName in Palettes.ZONES:
		var z: Dictionary = Palettes.ZONES[zone]
		if z.roles.size() != Palettes.Role.size() or z.world.size() != 4:
			short.append("%s: %d roles, %d world" % [zone, z.roles.size(), z.world.size()])
	check(short.is_empty(), "every zone has a colour for each of the %d roles and four world colours (off: %s)" % [Palettes.Role.size(), short])
	for zone: StringName in DESIGN:
		var d: Dictionary = DESIGN[zone]
		var bad := []
		for i in 4:
			if Palettes.world_in(zone, i).to_html(false) != d.world[i]:
				bad.append("world %d #%s" % [i, Palettes.world_in(zone, i).to_html(false)])
		for role: Palettes.Role in ROLE_KEYS:
			var key: String = ROLE_KEYS[role]
			if Palettes.role_in(zone, role).to_html(false) != d[key]:
				bad.append("%s #%s, DESIGN #%s" % [key, Palettes.role_in(zone, role).to_html(false), d[key]])
		if Palettes.glow_floor(zone).to_html(false) != d.glow:
			bad.append("glow #%s" % Palettes.glow_floor(zone).to_html(false))
		check(bad.is_empty(), "%s: the four world colours, six roles and glow floor are DESIGN's tokens (wrong: %s)" % [zone, bad])


## AC4: the roles that are a world index are that index; the gutter is index 0 at 55%, half up.
func _test_derived() -> void:
	for zone: StringName in DESIGN:
		# The expected side is DESIGN's world row, the test's own copy (D4; code review of 1.18: it
		# was Palettes.world_in(), which compared Palettes with itself).
		var role := func(r: Palettes.Role) -> String: return Palettes.role_in(zone, r).to_html(false)
		var world: Array = DESIGN[zone].world
		check(role.call(Palettes.Role.HP) == world[3], "%s: HP is index 3 (#%s)" % [zone, role.call(Palettes.Role.HP)])
		check(role.call(Palettes.Role.RULE) == world[1], "%s: RULE is index 1, exempt from the floors as decorative (A15; #%s)" % [zone, role.call(Palettes.Role.RULE)])
		check(role.call(Palettes.Role.SURFACE) == world[0], "%s: SURFACE is index 0 (#%s)" % [zone, role.call(Palettes.Role.SURFACE)])
		var g := html(gutter8(of(world[0])))
		check(role.call(Palettes.Role.GUTTER) == g, "%s: GUTTER is index 0 x 0.55 per channel, half up: #%s (got #%s)" % [zone, g, role.call(Palettes.Role.GUTTER)])


## AC4: the floor validator, its firing sample and its near-miss, then every zone through it.
func _test_floor_errors() -> void:
	var bgs := backgrounds(&"umber")
	var firing := floor_errors([{name = "umber label at index 2", fg = of(DESIGN[&"umber"].world[2]), min = TEXT_MIN}], bgs)
	# Since the palettes of 2026-12-21 Umber's index 2 passes on the gutter (4.82) and misses only on the play area.
	var want_fire: Array[String] = ["umber label at index 2 on play: 4.42 < 4.5"]
	check(firing == want_fire, "floor_errors fires on Umber LABEL left at index 2, on the play area alone (got %s)" % [firing])
	# The gutter is the darker background, so nothing fires there alone: this sample misses on both.
	var both := floor_errors([{name = "umber rule as a shape", fg = of(DESIGN[&"umber"].world[1]), min = SHAPE_MIN}], bgs)
	var want_both: Array[String] = ["umber rule as a shape on gutter: 1.46 < 3.0", "umber rule as a shape on play: 1.34 < 3.0"]
	check(both == want_both, "...and on the gutter as well as the play area, for a colour that misses on both (got %s)" % [both])
	var near := floor_errors([{name = "umber label", fg = of(DESIGN[&"umber"].label), min = TEXT_MIN}], bgs)
	check(near.is_empty(), "...and is quiet on the real override #2c8aa7, 4.94 / 4.53 (got %s)" % [near])
	for zone: StringName in DESIGN:
		var errors := floor_errors(floor_rows(zone), backgrounds(zone))
		check(errors.is_empty(), "%s: HP, LABEL >= 4.5, EMPTY >= 3.0, amber >= 4.5, red >= 3.0 on the gutter and the play area (misses: %s)" % [zone, errors])


## AC4 (UX-DR7): LABEL and EMPTY are their base index blended toward index 3 by the smallest whole
## percent that passes both floors; that step is DESIGN's, it gives Palettes' colour, and one percent
## less fails.
func _test_overrides() -> void:
	for zone: StringName in DESIGN:
		var d: Dictionary = DESIGN[zone]
		var top := of(d.world[3])
		var bgs := backgrounds(zone)
		for key: String in OVERRIDE_BASE:
			var base := of(d.world[OVERRIDE_BASE[key]])
			var floor_min: float = OVERRIDE_FLOOR[key]
			var step := -1
			for pct in 101:
				if floor_errors([{name = key, fg = blend8(base, top, pct), min = floor_min}], bgs).is_empty():
					step = pct
					break
			var role: Palettes.Role = ROLE_KEYS.find_key(key)
			var got := Palettes.role_in(zone, role).to_html(false)
			check(step == d[key + "_step"], "%s %s: the smallest passing step toward index 3 is DESIGN's %d%% (got %d%%)" % [zone, key, d[key + "_step"], step])
			check(step >= 0 and html(blend8(base, top, step)) == got, "%s %s: index %d + %d%% is #%s, Palettes' colour (got #%s)" % [zone, key, OVERRIDE_BASE[key], step, html(blend8(base, top, maxi(step, 0))), got])
			if step > 0:
				var less := floor_errors([{name = key, fg = blend8(base, top, step - 1), min = floor_min}], bgs)
				check(not less.is_empty(), "%s %s: one percent less (%d%%) fails a floor (%s)" % [zone, key, step - 1, less])


## AC4 (UX-DR9): the glow floor is index 0 blended toward predator-red by the smallest whole percent
## that reaches 3.0 against index 0.
func _test_glow_floor() -> void:
	for zone: StringName in DESIGN:
		var d: Dictionary = DESIGN[zone]
		var base := of(d.world[0])
		var step := -1
		for pct in 101:
			if contrast(blend8(base, of(RED), pct), base) >= SHAPE_MIN:
				step = pct
				break
		var got := Palettes.glow_floor(zone).to_html(false)
		check(step == d.glow_step, "%s: the glow floor's smallest step toward red is DESIGN's %d%% (got %d%%)" % [zone, d.glow_step, step])
		check(html(blend8(base, of(RED), maxi(step, 0))) == got and got == d.glow, "%s: ...giving #%s, glow_floor() (got #%s)" % [zone, d.glow, got])
		check(step > 0 and contrast(blend8(base, of(RED), step - 1), base) < SHAPE_MIN, "%s: ...and %d%% stays under 3.0" % [zone, step - 1])
		var r := hundredths(contrast(of(got), base))
		check(r == d.glow_ratio, "%s: the glow floor is %.2f:1 on index 0 (got %.2f)" % [zone, d.glow_ratio / 100.0, r / 100.0])


## AC4: the function reproduces DESIGN's two-decimal table (a sanity check on the maths), the
## before-override ratios included.
func _test_ratios() -> void:
	for zone: StringName in DESIGN:
		var d: Dictionary = DESIGN[zone]
		var bgs := backgrounds(zone)
		var fg := {hp = of(d.hp), label = of(d.label), empty = of(d.empty), amber = of(AMBER), red = of(RED)}
		var bad := []
		for key: String in d.ratios:
			var got := [hundredths(contrast(fg[key], bgs.gutter)), hundredths(contrast(fg[key], bgs.play))]
			if got != d.ratios[key]:
				bad.append("%s %s, DESIGN %s" % [key, got, d.ratios[key]])
		for key: String in d.was:
			var c8 := of(d.world[OVERRIDE_BASE[key]])
			var got := [hundredths(contrast(c8, bgs.gutter)), hundredths(contrast(c8, bgs.play))]
			if got != d.was[key]:
				bad.append("%s before its override %s, DESIGN %s" % [key, got, d.was[key]])
		check(bad.is_empty(), "%s: every ratio matches DESIGN's Contrast floors tables to two decimals (wrong: %s)" % [zone, bad])


## AC2: Game.palette, the active zone.
func _test_game_palette() -> void:
	# A fresh instance: run() has already reset Game.palette, which would hide a wrong initialiser.
	check(Palettes.new().zone() == &"dusk", "a new Palettes starts on dusk, before any reset (got %s)" % Palettes.new().zone())
	var p := Game.palette
	check(p.zone() == &"dusk", "Game.palette is on dusk after Game.reset_for_tests() (got %s)" % p.zone())
	_changed = 0
	p.changed.connect(_on_changed)
	p.set_zone(&"umber")
	check(p.zone() == &"umber" and _changed == 1, "set_zone(umber) switches and emits changed once (got %s, %d)" % [p.zone(), _changed])
	p.set_zone(&"umber")
	check(_changed == 1, "set_zone() to the same zone emits nothing (got %d)" % _changed)
	var bad := []
	for role: Palettes.Role in ROLE_KEYS:
		var key: String = ROLE_KEYS[role]
		if p.color(role).to_html(false) != DESIGN[&"umber"][key]:
			bad.append("%s #%s, DESIGN #%s" % [key, p.color(role).to_html(false), DESIGN[&"umber"][key]])
	check(bad.is_empty(), "color(role) is DESIGN's umber colour for all six roles (wrong: %s)" % [bad])
	p.reset()
	check(p.zone() == &"dusk" and _changed == 2, "reset() goes back to dusk, emitting changed (got %s, %d)" % [p.zone(), _changed])
	# Story 1.27 AC4 (D7): the HUD reads the edge cue's glow floor through the instance, never by zone id.
	var glows := []
	for zone: StringName in DESIGN:
		p.set_zone(zone)
		glows.append(p.glow().to_html(false))
	p.reset()
	check(glows == [DESIGN[&"dusk"].glow, DESIGN[&"umber"].glow, DESIGN[&"violet"].glow],
			"glow() follows set_zone(): DESIGN's floor in dusk, umber and violet (#b13f39, #af3e3a, #ab3c3b; got %s)" % [glows])
	p.set_zone(&"violet")
	Game.reset_for_tests()
	check(p.zone() == &"dusk" and Game.palette == p, "Game.reset_for_tests() resets the same instance to dusk (got %s)" % p.zone())
	p.changed.disconnect(_on_changed)


func _on_changed() -> void:
	_changed += 1


## AC1 (D9): the room validator takes its zone list from Palettes; every room file uses one.
func _test_zones() -> void:
	var ok := FileAccess.get_file_as_string("res://tests/rooms/ok_min.txt")
	var path := "res://x/ok_min.txt"
	for zone: StringName in Palettes.zones():
		var errors := RoomLoader.validate(path, RoomLoader.parse(ok.replace("zone=dusk", "zone=%s" % zone)))
		check(errors.is_empty(), "RoomLoader accepts zone=%s (got %s)" % [zone, errors])
	var bad := RoomLoader.validate(path, RoomLoader.parse(ok.replace("zone=dusk", "zone=sepia")))
	var want: Array[String] = [path + ":3:1 zone 'sepia' is not one of dusk, umber, violet"]
	check(bad == want, "...and rejects zone=sepia with the unchanged text (got %s)" % [bad])
	var files := RoomSweep.room_files()
	var off := []
	for f in files:
		var zone := ""
		for h: Dictionary in RoomLoader.parse(FileAccess.get_file_as_string(f)).header:
			if h.key == "zone":
				zone = h.value
		if not Palettes.has_zone(StringName(zone)):
			off.append("%s: '%s'" % [f, zone])
	check(not files.is_empty() and off.is_empty(), "every one of the %d files under res://rooms names a zone in Palettes.zones() (off: %s)" % [files.size(), off])


## Story 1.27 AC4 (D8): every place of `text` that writes one of M1's two alert reds, as the matched
## text. Pure. The hex in any case; the two Color() literals with `1` or `1.0`, a leading zero or
## none, any spacing. A third number that goes on (0.25 for 0.2) is another colour.
static func m1_red_hits(text: String) -> Array:
	var out := []
	for pattern: String in M1_REDS:
		var re := RegEx.new()
		re.compile(pattern)
		for m in re.search_all(text):
			out.append(m.get_string())
	return out


## Every .gd and .tscn under `dir_path`, sorted.
static func code_files(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir_path.path_join(f))
	for d in dir.get_directories():
		code_files(dir_path.path_join(d), out)


## Story 1.27 AC4: predator red has one home, Palettes.RED. M1's alert red (the loss popup's hex and
## its Color() form) and M1's lurker glow colour are in no script and no scene, comments included.
func _test_m1_red() -> void:
	var firing := {
		"modulate = Color(\"#FF594D\")": 1,
		"c = Color(1, 0.35, 0.3)": 1,
		"c = Color( 1.0,.35 , 0.3, 1)": 1,
		"color = Color(1, 0.25, 0.2, 1)": 1,
		"color = Color(1.0, .25,0.20)": 1,
		"# was Color(1, 0.25, 0.2) and #ff594d": 2,
	}
	var near := ["c = Color(\"#ff594e\")", "c = Color(1, 0.36, 0.3)", "c = Color(1, 0.35, 0.35)", "c = Color(1, 0.25, 0.25, 1)",
			"c = Color(0.1, 0.25, 0.2)", "c = Color(11, 0.35, 0.3)", "c = Color(1, 0.35, 0.03)", "c = Color(1, 0.25, 2)"]
	var missed := []
	for sample: String in firing:
		if m1_red_hits(sample).size() != firing[sample]:
			missed.append("%s -> %s" % [sample, m1_red_hits(sample)])
	check(missed.is_empty(), "m1_red_hits fires on the hex in any case and on both Color() forms, with 1 or 1.0, .35 or 0.35, any spacing (missed: %s)" % [missed])
	var wrong := []
	for sample: String in near:
		if not m1_red_hits(sample).is_empty():
			wrong.append("%s -> %s" % [sample, m1_red_hits(sample)])
	check(wrong.is_empty(), "...and is quiet on the near-misses: #ff594e, Color(1, 0.36, 0.3), a longer third number, another first number (fired: %s)" % [wrong])
	var files: Array[String] = []
	code_files("res://scripts", files)
	code_files("res://scenes", files)
	var hits := []
	for f in files:
		for h: String in m1_red_hits(FileAccess.get_file_as_string(f)):
			hits.append("%s: %s" % [f, h])
	check(files.size() > 40 and hits.is_empty(), "no M1 red in the %d .gd and .tscn files under res://scripts and res://scenes: the three spellings of M1's two reds are gone (AC4; found: %s)" % [files.size(), hits])


## AC3 (D8): the spark is the reserved amber exactly, not M1's #ffd17a.
func _test_spark() -> void:
	check(Fx.SPARK.to_html(false) == AMBER, "Fx.SPARK is chain-amber #ffd27a (got #%s)" % Fx.SPARK.to_html(false))


## The world is drawn in the deep zone's colours in every zone until E4 (decision log, 2026-12-21), and
## nothing derives these constants from Palettes: a palette change that forgets one fails here
## (palettes' code review, 2026-12-22: all three set back to violet passed every test).
func _test_world_colours() -> void:
	var deep: Array = DESIGN[&"violet"].world
	check(RoomLoader.BACKDROP.to_html(false) == deep[1], "the backdrop is the deep zone's index 1, #%s (got #%s)" % [deep[1], RoomLoader.BACKDROP.to_html(false)])
	check(RoomLoader.LEDGE_RIM.to_html(false) == deep[3], "the ledge rim is the deep zone's index 3, #%s (got #%s)" % [deep[3], RoomLoader.LEDGE_RIM.to_html(false)])
	var tint := World.AMBIENT_TINT
	check(tint.is_equal_approx(Color(0.82, 0.93, 1.4)), "the dark's tint is the blue of 2026-12-21 (got %s)" % [tint])
	var weight := 0.2126 * tint.r + 0.7152 * tint.g + 0.0722 * tint.b
	check(absf(weight - 0.941) < 0.005, "...and weighs 0.94 on brightness, as the first tint did, so no level is darker (got %.3f)" % weight)


## AC5 (D12): each zone's Deck mock keeps every element inside its region: the left gutter's
## usable x 1–58, the right's x 421–478 (DESIGN spacing gutter-usable), or the play area x 60–420.
func _test_deck_mock() -> void:
	var regions := {&"left": Vector2(1, 59), &"right": Vector2(421, 479), &"play": Vector2(60, 420)}
	for zone: StringName in Palettes.zones():
		var mock := DeckMock.build(zone)
		add_child(mock)
		await get_tree().process_frame
		check(mock.size == Vector2(480, 270), "%s mock: 480x270 (got %s)" % [zone, mock.size])
		var counts := {&"left": 0, &"right": 0, &"play": 0}
		var outside := []
		var held: Label
		for n in mock.get_children():
			var c := n as Control
			if not c.has_meta(DeckMock.REGION):
				continue
			var region: StringName = c.get_meta(DeckMock.REGION)
			counts[region] += 1
			var r := c.get_rect()
			var span: Vector2 = regions[region]
			if r.position.x < span.x or r.end.x > span.y or r.position.y < 0 or r.end.y > 270 or r.size.x <= 0:
				outside.append("%s %s in %s" % [c.get_class(), r, region])
			if c is Label and (c as Label).text == "+1240":
				held = c
		check(outside.is_empty(), "%s mock: every element is inside its region (outside: %s)" % [zone, outside])
		# Exact: a floor would let the mock lose its empty segments or an icon and stay green.
		check(counts == MOCK_COUNTS, "%s mock: the check sees every HUD element and play line (left 27, right 60, play 25; got %s)" % [zone, counts])
		var start := held.position.x if held != null else -1.0
		var end := start + held.get_minimum_size().x if held != null else -1.0
		check(held != null and start == 22.0 and end <= 46, "%s mock: +1240 starts at x 22 and ends by x 46, DESIGN's measured width (starts %s, ends %s)" % [zone, start, end])
		mock.queue_free()
		await get_tree().process_frame
