extends RefCounted
## The ×2 Deck-size mock (Story 1.18 D12, UX-DR131, NFR12): a 480×270 picture of the gutter HUD
## and the play-area text at DESIGN's coordinates (Layout & Spacing, Shapes), in one zone's
## colours. screenshot.gd saves it ×2 for sonlm's Deck-size look; test_palettes checks every
## element sits in its region. A picture, not the HUD: Story 1.25 built the real one (ui/hud/, the
## same coordinates), and nothing under scripts/ may use this. It stays for 1.29's body lines.
## ColorRects and Labels only; every colour from Palettes. The chain number is drawn from
## HudDigits' grids since Story 1.26, never from the font (Fusion x3 and x4 stood in until then).
## It also builds the two pages of Story 1.26's art sheet (digits_page(), zero_page()): the forty
## digits, the link icon candidates and the chain at 0 in two roles, for sonlm's picks (all made
## 2026-12-10: the four sizes, icon A, the `0` in LABEL; the pages stay as the record).
## And Story 1.27's art sheet (cue_page(), alert_page(), cue_shapes()): the edge eye with three
## glow variants, the alert frame (with the gutter eye until sonlm's look of 2026-12-17, which
## removed it) and the cost hatch, one sheet per zone, for sonlm's
## picks at that story's Task 3.
## A helper, not a test (no test_/smoke_ prefix), and no class_name:
##   const DeckMock := preload("res://tests/deck_mock.gd")

## The meta key each element carries: &"left", &"right" or &"play". Fills and rules carry none:
## they draw the regions themselves.
const REGION := &"region"
const CHAIN_PEAK_SIZE := 32  ## DESIGN chain-number-peak (10 links and up)
const CHAIN_X := 450  ## DESIGN Gutter HUD coordinates "Chain number: centred x 450"
const VALUE_TOP := 24  ## DESIGN spacing value-top
const SHEET_ZONE := &"violet"  ## the art sheet's first page: the zone of the shipped shaft, the one a build shows today
## DESIGN Shapes default icon art, X = drawn pixel.
const HEART := [".XX.XX.", "XXXXXXX", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
const LINK := [".XXX...", "X...X..", "X..XXX.", "X.X.X.X", ".XXX..X", "..X...X", "...XXX."]  ## two joined links: sonlm's pick, 2026-12-10 ("2a")
const EMBER := [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## the 5×5 blob, rows 3-5-5-5-3
const LANTERN := ["..XXX..", ".X...X.", ".X.X.X.", ".X.X.X.", ".X...X.", ".XXXXX.", "..X.X.."]
## Story 1.26 Task 2: the two candidates for the chain icon on the art sheet, 7 × 7 (the upright
## ring they replace read as the digit 0: sonlm, 2026-12-10). sonlm picked A; B stays for the sheet.
const LINK_A := LINK  ## A: two joined links
const LINK_B := [".......", ".XXXXX.", "X.....X", "X.....X", "X.....X", ".XXXXX.", "......."]  ## B: a link on its side
## Story 1.27 Task 2: the sheet's own copies (the sheet was drawn before the parts were built).
## DESIGN Shapes: the open and the half-open eye; the hatch is DESIGN Components' "1 px lines from
## top-left to bottom-right every 3 px" on a 12 x 6 segment.
const EYE_OPEN := ["..XXX..", ".X...X.", "X..X..X", ".X...X.", "..XXX.."]
const EYE_HALF := [".XXXXX.", "X..X..X", ".XXXXX."]
const HATCH := ["X..X..X..X..", ".X..X..X..X.", "..X..X..X..X", "X..X..X..X..", ".X..X..X..X.", "..X..X..X..X"]
const ALERT_DIM := 0.4  ## the alert frame's alpha at the bottom of its pulse (DESIGN Components, Alert frame; kept by sonlm at the laptop look, 2026-12-17, and reviewed with the frame on screen at Story 1.30)
## The glow's three candidates (Story 1.27 D11): variant -> [core rows, tail rows at each end]. A
## 2 px strip between the gutter and the eye; the core is opaque, the tails predator red at
## GLOW_TAIL_ALPHA.
const GLOWS := {"A": [9, 2], "B": [5, 2], "C": [15, 3]}
const GLOW_TAIL_ALPHA := 0.5
const EDGE_EYE_X := {-1: 62, 1: 411}  ## DESIGN In-world UI positions: "x 62 left, x 411 right"
const EDGE_GLOW_X := {-1: 60, 1: 418}  ## the two play-area columns between the gutter and the eye
## The cue page's cells: 48 x 36 px of the view at one edge of the play area, each with one cue on
## its middle row. Six columns (a variant's half and open eye), four rows (CUE_ROWS).
const CUE_CELL := Vector2i(48, 36)
const CUE_CELL_X := {-1: 48, 1: 384}  ## a cell's left edge in the view: 12 px of gutter, the 4 px band, the wall and 16 px of the room
const CUE_COLS := [["A", 1], ["A", 2], ["B", 1], ["B", 2], ["C", 1], ["C", 2]]  ## [variant, shown: 1 half, 2 open]
## [caption, side (-1 left, 1 right), backdrop ("dark" or "lit"), the glow's core at full red].
const CUE_ROWS := [
	["left edge, dark wall, glow weakest", -1, "dark", false],
	["left edge, dark wall, glow strongest", -1, "dark", true],
	["left edge, lit wall, glow weakest", -1, "lit", false],
	["right edge, dark wall, glow weakest", 1, "dark", false],
]
const CUE_ORIGIN := Vector2i(24, 40)  ## the first cell's top-left on the page
const CUE_PITCH := Vector2i(76, 56)  ## cell to cell
## The alert page's strips, 8 px of play surface and one right gutter each: [links, the frame's
## alpha or -1 for no alert, caption]. The hatch is on every one, as play would show it.
const ALERT_STRIPS := [
	[12, 1.0, "full"], [12, ALERT_DIM, "dim"], [20, 1.0, "full"], [20, ALERT_DIM, "dim"],
	[2, -1.0, "hatch"], [5, -1.0, "hatch"], [8, -1.0, "hatch"],
]
const STRIP_W := 68

## A test literal, never in strings.csv and never story copy (NR2): two pangrams, DESIGN's
## slot-detail format at a real line length, and the digits with Latin-1.
const BODY_LINES := [
	"Sphinx of black quartz, judge my vow.",
	"The five boxing wizards jump quickly.",
	"Depth S3 · Best chain 17 · 2:14 · Normal",
	"0123456789 +1240 x12 +24 ÆØÅ éèê ñ ß",
]


static func build(zone: StringName) -> Control:
	var root := Control.new()
	root.name = "DeckMock_%s" % zone
	root.theme = ThemeBuilder.theme()
	root.size = Vector2(480, 270)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var role := func(r: Palettes.Role) -> Color: return Palettes.role_in(zone, r)
	var surface: Color = role.call(Palettes.Role.SURFACE)
	var gutter: Color = role.call(Palettes.Role.GUTTER)
	var hp: Color = role.call(Palettes.Role.HP)
	var label: Color = role.call(Palettes.Role.LABEL)
	var empty: Color = role.call(Palettes.Role.EMPTY)
	var rule: Color = role.call(Palettes.Role.RULE)

	# Regions: the play area is zone index 0 (SURFACE), the floor test's play area.
	_rect(root, Rect2(60, 0, 360, 270), surface, &"")
	_rect(root, Rect2(0, 0, 60, 270), gutter, &"")
	_rect(root, Rect2(420, 0, 60, 270), gutter, &"")
	for x: int in [0, 59, 420, 479]:  # the inner and outer 1 px rules (O17)
		_rect(root, Rect2(x, 0, 1, 270), rule, &"")

	# Left gutter: heart at x 26, over the pips, at icon-top 10 (Story 1.25 D9: the mock had x 27, one
	# pixel off them); pips x 26, y 24 + 10·n; held and carried rows. This is Story 1.18's mock: in
	# the game the pips are hearts and no heart icon stands over them (sonlm's look of Story 1.25,
	# 2026-12-10); the real HUD's shots are hud_<zone>_x2.png and hud_<zone>_x3.png.
	_bitmap(root, Vector2(26, 10), HEART, label, &"left")
	for n in 4:
		var pip := Rect2(26, 24 + 10 * n, 7, 7)
		if n < 3:
			_rect(root, pip, hp, &"left")
		else:
			_outline(root, pip, empty, &"left")
	# The ember rows as Story 1.18 mocked them (8 px, beside their icons): the game's layout at a
	# pixel scale of 3 or more. At x2 and smaller it stacks them at 16 px (sonlm's looks of Story
	# 1.25, 2026-12-09 and 2026-12-10).
	_bitmap(root, Vector2(14, 96), EMBER, Palettes.AMBER, &"left")
	_text(root, "+1240", Vector2(22, 95), Palettes.AMBER, &"left")
	_bitmap(root, Vector2(14, 108), EMBER, hp, &"left")
	_text(root, "386", Vector2(22, 107), hp, &"left")

	# Right gutter: chain link centred x 450; the chain number centred x 450 at value-top 24; the
	# meter at x 444, segment n top y 258 − 9·(n − 1), 12 lit; the flare notch beside segment 2.
	_bitmap(root, Vector2(447, 10), LINK, label, &"right")
	_number(root, 20, Vector2i(_chain_x0(20, CHAIN_PEAK_SIZE, CHAIN_X), VALUE_TOP), CHAIN_PEAK_SIZE, Palettes.AMBER, &"right")
	for n in range(1, 21):
		var seg := Rect2(444, 258 - 9 * (n - 1), 12, 6)
		if n <= 12:
			_rect(root, seg, Palettes.AMBER, &"right")
		else:
			_outline(root, seg, empty, &"right")
	_rect(root, Rect2(458, 249, 3, 6), label, &"right")

	# Play area: every chain count at the size the game draws it (0–2 at 24 px, 3–5 at 26, 6–9 at
	# 28, 10–20 at 32), the 0 in LABEL, as the chain at 0 (sonlm's pick, 2026-12-10).
	for i in 10:
		_number(root, i, Vector2i(76 + 32 * i, 16), HudDigits.size_for(i), label if i == 0 else Palettes.AMBER, &"play")
	for i in range(10, 21):
		var k := i - 10 if i <= 15 else i - 16
		var top := 56 if i <= 15 else 96
		_number(root, i, Vector2i(76 + 56 * k, top), HudDigits.size_for(i), Palettes.AMBER, &"play")

	# A body-line block (death-text-width 328 px, x 76–404, 12 px pitch) outlined in the surface,
	# as text over the play area is (UX-DR15); lines alternate HP / LABEL.
	for i in BODY_LINES.size():
		var l := Label.new()
		l.text = BODY_LINES[i]
		l.label_settings = TextStyle.play_text(hp if i % 2 == 0 else label, surface)
		l.position = Vector2(76, 144 + TextStyle.BODY_PITCH * i - TextStyle.CAP_TOP)
		l.size = Vector2(328, 0)
		l.set_meta(REGION, &"play")
		root.add_child(l)
	return root


## Story 1.26's art sheet, page 1 (Task 2, AC14), on SHEET_ZONE's gutter fill: the forty
## digits by size; 10 to 20 as the game draws them, for the gap; the lantern beside the two link
## candidates, at 1:1; and the right gutter three times at 12 links, under icon A, under icon B and
## under no icon. Captions are test literals, never in strings.csv.
static func digits_page() -> Control:
	var zone := SHEET_ZONE
	var label := Palettes.role_in(zone, Palettes.Role.LABEL)
	var root := _page(Palettes.role_in(zone, Palettes.Role.GUTTER))
	var y := 8
	for size: int in HudDigits.SIZES:
		_text(root, str(size), Vector2(6, y + HudDigits.cell(size).y - 6), label, &"")
		for d in 10:
			_number(root, d, Vector2i(30 + 22 * d, y), size, Palettes.AMBER, &"")
		y += HudDigits.cell(size).y + 8
	for i in range(10, 21):
		var k := i - 10 if i <= 15 else i - 16
		_number(root, i, Vector2i(30 + 44 * k, 126 if i <= 15 else 158), HudDigits.size_for(i), Palettes.AMBER, &"")
	var icons := [["lantern", LANTERN], ["A", LINK_A], ["B", LINK_B]]
	for i in icons.size():
		_bitmap(root, Vector2(30 + 44 * i, 200), icons[i][1], label, &"")
		_text(root, icons[i][0], Vector2(30 + 44 * i, 212), label, &"")
	var strips := [["A", LINK_A], ["B", LINK_B], ["none", []]]
	for i in strips.size():
		_right_gutter(root, 300 + 60 * i, zone, 12, Palettes.AMBER, strips[i][1], strips[i][0])
	return root


## Page 2: the chain at 0 as the right gutter shows it, in the EMPTY role and in the LABEL role, on
## each zone's gutter fill, with 40 px of that zone's play surface beside each pair.
static func zero_page() -> Control:
	var root := _page(Palettes.role_in(SHEET_ZONE, Palettes.Role.GUTTER))
	var zones := Palettes.zones()
	for i in zones.size():
		var zone: StringName = zones[i]
		var x := 160 * i
		_rect(root, Rect2(x, 0, 40, 270), Palettes.role_in(zone, Palettes.Role.SURFACE), &"")
		_text(root, str(zone), Vector2(x + 4, 8), Palettes.role_in(zone, Palettes.Role.LABEL), &"")
		_right_gutter(root, x + 40, zone, 0, Palettes.role_in(zone, Palettes.Role.EMPTY), [], "empty")
		_right_gutter(root, x + 100, zone, 0, Palettes.role_in(zone, Palettes.Role.LABEL), [], "label")
		# A line across the top: screenshot.gd stacks this page under the first one, whose strips
		# stand at the same x as the last zone's.
		_rect(root, Rect2(x, 0, 160, 1), Palettes.role_in(zone, Palettes.Role.HP), &"")
	return root


## Story 1.27's art sheet, the edge cue (Task 2, AC13): one cue as {rect, color} in view pixels.
## `side` -1 left or 1 right, `row` the eye's centre row, `shown` 1 (half) or 2 (open), `variant`
## a GLOWS key, `core` the glow core's colour (the zone's floor at its weakest, predator red at
## its strongest). The eye is solid predator red and shares no pixel with the glow.
static func cue_shapes(side: int, row: int, shown: int, variant: String, core: Color) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: int = GLOWS[variant][0]
	var tail: int = GLOWS[variant][1]
	@warning_ignore("integer_division")
	var top := row - rows / 2
	var gx: int = EDGE_GLOW_X[side]
	out.append({rect = Rect2(gx, top, 2, rows), color = core})
	out.append({rect = Rect2(gx, top - tail, 2, tail), color = Color(Palettes.RED, GLOW_TAIL_ALPHA)})
	out.append({rect = Rect2(gx, top + rows, 2, tail), color = Color(Palettes.RED, GLOW_TAIL_ALPHA)})
	var grid: Array = EYE_OPEN if shown == 2 else EYE_HALF
	@warning_ignore("integer_division")
	var at := Vector2i(EDGE_EYE_X[side], row - grid.size() / 2)
	for y in grid.size():
		var line: String = grid[y]
		for x in line.length():
			if line[x] == "X":
				out.append({rect = Rect2(at.x + x, at.y + y, 1, 1), color = Palettes.RED})
	return out


## Every cell of the cue page: {at (its top-left on the page), side, wall, full, variant, shown}.
## screenshot.gd fills each with its backdrop (a piece of a real render of the shaft in violet; flat
## colours in the zones that have no wall art before E4) and paints cue_shapes() over it.
static func cue_cells() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for j in CUE_ROWS.size():
		for i in CUE_COLS.size():
			out.append({at = CUE_ORIGIN + Vector2i(CUE_PITCH.x * i, CUE_PITCH.y * j), side = CUE_ROWS[j][1], wall = CUE_ROWS[j][2],
					full = CUE_ROWS[j][3], variant = CUE_COLS[i][0], shown = CUE_COLS[i][1]})
	return out


## The cue page without its cells: the fill and the captions. Captions are test literals.
static func cue_page(zone: StringName, real_walls: bool) -> Control:
	var label := Palettes.role_in(zone, Palettes.Role.LABEL)
	var hp := Palettes.role_in(zone, Palettes.Role.HP)
	var root := _page(Palettes.role_in(zone, Palettes.Role.GUTTER))
	_text(root, "%s: the eye at the edge, glow A, B, C" % zone, Vector2(4, 6), hp, &"")
	_text(root, "walls from the game" if real_walls else "flat colours: no wall art in this zone before E4", Vector2(240, 6), label, &"")
	for i in CUE_COLS.size():
		_text(root, "%s %s" % [CUE_COLS[i][0], "half" if CUE_COLS[i][1] == 1 else "open"], Vector2(CUE_ORIGIN.x + CUE_PITCH.x * i, 22), hp, &"")
	for j in CUE_ROWS.size():
		_text(root, CUE_ROWS[j][0], Vector2(CUE_ORIGIN.x, CUE_ORIGIN.y + CUE_PITCH.y * j + CUE_CELL.y + 4), label, &"")
	return root


## Story 1.27's art sheet, the gutter (Task 2, AC13): the right gutter with the alert frame at
## full strength and at its dimmest and the cost hatch at 12 and 20 links (no alert eye since
## sonlm's laptop look, 2026-12-17: the sheet draws what the game draws), then the
## hatch alone at 2, 5 and 8 links (20 is on the fourth strip).
static func alert_page(zone: StringName) -> Control:
	var root := _page(Palettes.role_in(zone, Palettes.Role.SURFACE))
	for i in ALERT_STRIPS.size():
		var strip: Array = ALERT_STRIPS[i]
		_alert_gutter(root, STRIP_W * i + 8, zone, strip[0], strip[1], strip[2])
	return root


## One right gutter at `x` as an alert shows it: `count` links with the top flare_cost(count)
## lit segments hatched in the gutter colour; with `frame_alpha` >= 0 the 1 px predator-red frame
## at that alpha.
static func _alert_gutter(root: Control, x: int, zone: StringName, count: int, frame_alpha: float, caption: String) -> void:
	var dx := x - 420
	_right_gutter(root, x, zone, count, Palettes.AMBER, LINK, caption)
	var cost := ChainState.flare_cost(count)
	for n in range(count - cost + 1, count + 1):
		_bitmap(root, Vector2(444 + dx, 258 - 9 * (n - 1)), HATCH, Palettes.role_in(zone, Palettes.Role.GUTTER), &"")
	if frame_alpha < 0.0:
		return
	_outline(root, Rect2(x, 0, 60, 270), Color(Palettes.RED, frame_alpha), &"")


static func _page(fill: Color) -> Control:
	var root := Control.new()
	root.theme = ThemeBuilder.theme()
	root.size = Vector2(480, 270)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(root, Rect2(0, 0, 480, 270), fill, &"")
	return root


## One right gutter with its left edge at `x`, in `zone`'s colours, at DESIGN's coordinates moved
## by x − 420: both rules, `icon` (7 × 7, or [] for none) at icon-top, `count` in `number_color`
## centred as the game centres it, the meter with `count` segments lit, the flare notch, and
## `caption` between the number and the meter's top.
static func _right_gutter(root: Control, x: int, zone: StringName, count: int, number_color: Color, icon: Array, caption: String) -> void:
	var dx := x - 420
	var label := Palettes.role_in(zone, Palettes.Role.LABEL)
	var empty := Palettes.role_in(zone, Palettes.Role.EMPTY)
	_rect(root, Rect2(x, 0, 60, 270), Palettes.role_in(zone, Palettes.Role.GUTTER), &"")
	for rule_x: int in [420, 479]:
		_rect(root, Rect2(rule_x + dx, 0, 1, 270), Palettes.role_in(zone, Palettes.Role.RULE), &"")
	if not icon.is_empty():
		_bitmap(root, Vector2(447 + dx, 10), icon, label, &"")
	var size := HudDigits.size_for(count)
	_number(root, count, Vector2i(_chain_x0(count, size, CHAIN_X + dx), VALUE_TOP), size, number_color, &"")
	for n in range(1, 21):
		var seg := Rect2(444 + dx, 258 - 9 * (n - 1), 12, 6)
		if n <= count:
			_rect(root, seg, Palettes.AMBER, &"")
		else:
			_outline(root, seg, empty, &"")
	_rect(root, Rect2(458 + dx, 249, 3, 6), label, &"")
	_text(root, caption, Vector2(x + 4, 66), label, &"")


## The x of a chain number's first cell when it is centred on `centre` (Story 1.26 AC6).
static func _chain_x0(value: int, size: int, centre: int) -> int:
	@warning_ignore("integer_division")
	return centre - HudDigits.width(value, size) / 2


## A chain number as the game draws it: HudDigits' grids, one ColorRect per run of X, under one
## Control that spans the number and carries the region (so a redrawn digit changes no count).
static func _number(root: Control, value: int, at: Vector2i, size: int, c: Color, region: StringName) -> Control:
	var box := Control.new()
	box.position = at
	box.size = Vector2(HudDigits.width(value, size), HudDigits.cell(size).y)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if region != &"":
		box.set_meta(REGION, region)
	for r in HudDigits.number(value, Vector2i.ZERO, size):
		_rect(box, r, c, &"")
	root.add_child(box)
	return box


## Cap top for a Fusion Label at `font_size`: ascent − cap, where cap is 6/8 of the size (DESIGN
## typography: cap 6 at 8). Probed on 4.7.2: ascent is 9/8 of the size at 8, 16, 24 and 32, so 3,
## 6, 9 and 12 (TextStyle.CAP_TOP and CAP_TOP_LARGE at 8 and 16).
static func cap_top(font_size: int) -> int:
	return roundi(TextStyle.font().get_ascent(font_size)) - font_size * 3 / 4


static func _rect(root: Control, r: Rect2, c: Color, region: StringName) -> ColorRect:
	var cr := ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	cr.color = c
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if region != &"":
		cr.set_meta(REGION, region)
	root.add_child(cr)
	return cr


## DESIGN Shapes: an empty pip or segment is a 1 px outline of its full size, never a dim fill.
static func _outline(root: Control, r: Rect2, c: Color, region: StringName) -> void:
	_rect(root, Rect2(r.position, Vector2(r.size.x, 1)), c, region)
	_rect(root, Rect2(r.position.x, r.end.y - 1, r.size.x, 1), c, region)
	_rect(root, Rect2(r.position.x, r.position.y + 1, 1, r.size.y - 2), c, region)
	_rect(root, Rect2(r.end.x - 1, r.position.y + 1, 1, r.size.y - 2), c, region)


## Icon art as one ColorRect per run of X in a row.
static func _bitmap(root: Control, at: Vector2, rows: Array, c: Color, region: StringName) -> void:
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			if row[x] != "X":
				x += 1
				continue
			var start := x
			while x < row.length() and row[x] == "X":
				x += 1
			_rect(root, Rect2(at.x + start, at.y + y, x - start, 1), c, region)


## A Label whose cap top lands on `cap_at` (Story 1.17: Labels sit at y − CAP_TOP), in the
## HudValue variation (DESIGN hud-value). The chain number is drawn from HudDigits, never as text
## (Story 1.26; _number()).
static func _text(root: Control, s: String, cap_at: Vector2, c: Color, region: StringName) -> Label:
	var l := Label.new()
	l.text = s
	l.theme_type_variation = ThemeBuilder.HUD_VALUE
	l.add_theme_color_override(&"font_color", c)
	l.position = Vector2(cap_at.x, cap_at.y - cap_top(TextStyle.SIZE))
	if region != &"":
		l.set_meta(REGION, region)
	root.add_child(l)
	return l
