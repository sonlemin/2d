class_name HudArt
## The gutter HUD's drawing data (Story 1.25 D4, D5; no node): the icon grids, DESIGN's layout
## tokens, and the helpers that turn a grid into whole-pixel rectangles. Icons are grids drawn in
## code, never PNGs (Q1, sonlm 2026-12-03): a UI icon takes a zone role's colour, which changes
## with the room, and the sprite palette has no key a role could tint.
## A HUD part (HudFrame, HudPips, HudEmbers, HudSaveIcon, HudChainNumber, HudMeter, and Story
## 1.27's HudAlert and HudEdgeCue) is a full-rect
## Control whose shapes() returns every rect it draws now as {rect, color} in screen pixels, and
## whose _draw() only plays that list back with play(). So a headless test reads what is drawn, and
## nothing in the HUD moves: with physics interpolation on, a Control whose position changes can
## smear between ticks, and an offset inside the draw can't (D5).
## Every position is built from the tokens below, never typed twice (AC9).

const VIEW_W := Display.BASE.x  ## DESIGN spacing native-width 480px
const VIEW_H := Display.BASE.y  ## DESIGN spacing native-height 270px
const GUTTER_W := int(CameraRig.GUTTER_WIDTH)  ## DESIGN spacing gutter-width 60px (UX-DR18)
const RULE := 1  ## DESIGN spacing rule 1px: each gutter's inner rule, on the play-area edge
const OUTER_RULE := 1  ## DESIGN spacing outer-rule 1px (O17): each gutter's rule on the letterbox edge
const ICON_TOP := 10  ## DESIGN spacing icon-top 10px: the chain icon's top
const VALUE_TOP := 24  ## DESIGN spacing value-top 24px: the first pip's top, and the chain number's cap top
const GUTTER_ICON := 7  ## DESIGN spacing gutter-icon 7px: the chain icon is 7 x 7
const EMBER_ICON := 5  ## DESIGN spacing ember-icon 5px: the ember's grid is 5 x 5
const PIP_SIZE := 7  ## DESIGN spacing pip-size 7px: a pip is a 7 x 7 heart
const PIP_PITCH := 10  ## DESIGN spacing pip-pitch 10px, top to top
const EMBER_ROW_PITCH := 12  ## DESIGN spacing ember-row-pitch 12px: held row to carried row, side by side
const EMBER_TEXT_OFFSET := 8  ## DESIGN spacing ember-text-offset 8px: a row's icon x to its text x, side by side
const BLOCK_SCALE := 2  ## DESIGN spacing ember-block-icon 10px: a stacked row's ember is the grid drawn x2
const BLOCK_TOP := 120  ## DESIGN spacing ember-block-top 120px: the stacked held icon's top
const BLOCK_PITCH := 34  ## DESIGN spacing ember-block-pitch 34px: stacked held icon top to carried icon top
const BLOCK_TEXT_DROP := 12  ## DESIGN spacing ember-text-drop 12px: a stacked row's icon top to its count's cap top
const BLOCK_SCALE_MAX := 2.0  ## DESIGN spacing ember-block-scale-max 2: the largest pixel scale that shows the stacked block
const AUTOSAVE_ICON := 7  ## DESIGN spacing autosave-icon 7px
const AUTOSAVE_TOP := 252  ## DESIGN spacing autosave-top 252px

const PIP_X := 26  ## DESIGN Gutter HUD coordinates "HP pips x 26" (x 26-32)
## D9: a 7 px icon can't centre in a 60 px gutter, so each gutter's centre column is the one nearer
## the screen's edge: x 29 on the left, which the pips fix. The lantern stands on the pips' column
## (the heart icon that stood over them went when the pips became hearts: sonlm, 2026-12-10).
const LEFT_ICON_X := PIP_X
const RIGHT_ICON_X := VIEW_W - LEFT_ICON_X - GUTTER_ICON  ## x 447: the left icons' mirror image, centre column x 450 (the meter's and the chain number's)
const USABLE_X := OUTER_RULE  ## x 1: the left gutter's first column inside its rules (UX-DR18)
const USABLE_W := GUTTER_W - OUTER_RULE - RULE  ## DESIGN spacing gutter-usable 58px
## The ember rows, side by side: each 5 px icon left of its 8 px count. The layout at a pixel
## scale of 3 or more, and with no window (stacked_at()).
const EMBER_X := 14  ## DESIGN Gutter HUD coordinates "Held row: icon x 14"
const HELD_Y := 96  ## DESIGN Gutter HUD coordinates "Held row: icon y 96"
const CARRIED_Y := HELD_Y + EMBER_ROW_PITCH  ## y 108 (DESIGN "Carried row: icon y 108")
const EMBER_TEXT_X := EMBER_X + EMBER_TEXT_OFFSET  ## x 22 (DESIGN "text x 22")
const EMBER_TEXT_RISE := 1  ## DESIGN "icon y 96; text y 95": a row's 6 px caps start 1 px above its 5 px icon
const EMBER_TEXT_W := USABLE_X + USABLE_W - EMBER_TEXT_X  ## 37 px: a side-by-side count's box, from its x to the usable gutter's last column
## The ember rows, stacked: each row an icon drawn x2, centred over its 16 px count, both centred in
## the usable gutter. The layout at a pixel scale of 2 or less (sonlm at the Story 1.25 looks:
## 2026-12-09, the 8 px counts could not be read at Deck size; 2026-12-10, the block is "a bit off"
## on a large screen, so only when the screen is small).
@warning_ignore("integer_division")
const BLOCK_X := USABLE_X + (USABLE_W - EMBER_ICON * BLOCK_SCALE) / 2  ## x 25 (DESIGN "Held icon (stacked): x 25-34")
const BLOCK_HELD_Y := BLOCK_TOP  ## y 120 (DESIGN "Held icon (stacked): top y 120")
const BLOCK_CARRIED_Y := BLOCK_HELD_Y + BLOCK_PITCH  ## y 154 (DESIGN "Carried icon (stacked): top y 154")

## The right gutter: the chain (Story 1.26; UX-DR13, UX-DR34 to UX-DR37).
const CHAIN_X := 450  ## DESIGN Gutter HUD coordinates "Chain number: centred x 450": the right gutter's centre column
const CHAIN_POP := 1  ## DESIGN spacing chain-pop 1px: how far the number moves up on each link
const METER_X := 444  ## DESIGN Gutter HUD coordinates "Chain meter: x 444" (x 444-455)
const METER_W := 12  ## DESIGN spacing meter-segment-width 12px
const METER_H := 6  ## DESIGN spacing meter-segment-height 6px
const METER_PITCH := 9  ## DESIGN spacing meter-pitch 9px, top to top
const METER_BASE_Y := 258  ## DESIGN spacing meter-base-y 258px: segment 1's top; segment n's is 258 - 9 * (n - 1)
const METER_SEGMENTS := ChainState.MAX_CHAIN  ## DESIGN Components, Chain meter: 20 segments, one per link
const NOTCH_W := 3  ## DESIGN spacing notch-width 3px
const NOTCH_H := 6  ## DESIGN spacing notch-height 6px
const NOTCH_OFFSET := 2  ## DESIGN spacing notch-offset 2px: the meter's right edge to the notch (x 458)
const NOTCH_SEGMENT := ChainState.FLARE_MIN_LINKS  ## DESIGN Components, Flare notch: beside segment 2, the links a toss needs
const GRACE_W := 2  ## DESIGN spacing grace-bar-width 2px
const GRACE_GAP := 2  ## DESIGN spacing grace-bar-gap 2px: the bar's right edge to the meter (x 440-441)
## DESIGN Components, Chain number: "the label colour at 0". sonlm's pick at Story 1.26's laptop
## look, 2026-12-10; EMPTY until then, which was hard to see at Deck size (Story 1.18's check).
## The one place the role is named.
const CHAIN_ZERO_ROLE := Palettes.Role.LABEL

## The warnings (Story 1.27; UX-DR38, UX-DR39, UX-DR43). No token for an alert eye: it was
## removed at the laptop look (sonlm, 2026-12-17).
const ALERT_FRAME := 1  ## DESIGN spacing alert-frame 1px: the alert frame's width, around each gutter
const EYE_W := 7  ## DESIGN spacing eye-width 7px
const EYE_H := 5  ## DESIGN spacing eye-height 5px: the open eye; the half eye is 3 rows on the same centre row
const EDGE_CUE_INSET := 2  ## DESIGN spacing edge-cue-inset 2px: the play-area edge to the edge eye (x 62 left, x 411 right)
const EDGE_CUE_MARGIN := 8  ## DESIGN spacing edge-cue-margin 8px: the open edge eye keeps this to the play area's top and bottom
const HATCH_PITCH := 3  ## DESIGN spacing hatch-pitch 3px: one hatch line to the next
const PLAY_X := GUTTER_W  ## x 60: the play area's first column (DESIGN Layout: the 360 px between the gutters)
const PLAY_END := VIEW_W - GUTTER_W  ## x 420: one past the play area's last column
## The two gutters, left and right: what the alert frame outlines (DESIGN Gutter HUD coordinates,
## Alert frame: "a 1 px predator-red border around each gutter's edges").
const GUTTER_RECTS: Array[Rect2] = [Rect2(0, 0, GUTTER_W, VIEW_H), Rect2(PLAY_END, 0, GUTTER_W, VIEW_H)]
## The edge cue's glow (Story 1.27 D11): a strip on the play-area columns between the gutter and
## the eye, so the eye stands on the play area and reads at the glow's weakest. Variant A of the
## art sheet: sonlm's pick over a 5-row and a 15-row core (2026-12-16, "a.A").
const GLOW_W := 2  ## px: the strip's width, the whole of EDGE_CUE_INSET
const GLOW_CORE := 9  ## rows of the opaque core, centred on the eye's centre row: this is what meets the 3:1 glow floor (UX-DR9)
const GLOW_TAIL := 2  ## rows of falloff above and below the core
const GLOW_TAIL_ALPHA := 0.5  ## the tails' alpha, in predator red
const CUE_SPACE := GLOW_CORE + 2 * GLOW_TAIL + 1  ## 14 rows: two cues on one side nearer than this would touch, so one is drawn

## The four 1 px rules' x, left to right: outer, inner, inner, outer (UX-DR18, UX-DR30).
const RULE_XS: Array[int] = [0, GUTTER_W - RULE, VIEW_W - GUTTER_W, VIEW_W - OUTER_RULE]
const RULE_WS: Array[int] = [OUTER_RULE, RULE, RULE, OUTER_RULE]  ## each rule's width, in RULE_XS' order

## DESIGN Shapes, X = a drawn pixel (UX-DR22). The rows are copied from DESIGN: tests/deck_mock.gd
## holds the same ones, and game code may not load a test file (lint tests_ref).
## The HP pip (sonlm, 2026-12-10: hearts instead of squares): full, empty (the heart's 1 px
## outline; DESIGN Shapes: an empty state is an outline, never a dim fill) and as it breaks (D6:
## the heart with a one-pixel zigzag gap down its middle; the gutter shows through the gap).
const HEART: Array[String] = [".XX.XX.", "XXXXXXX", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
const HEART_EMPTY: Array[String] = [".XX.XX.", "X..X..X", "X.....X", "X.....X", ".X...X.", "..X.X..", "...X..."]
const HEART_CRACK: Array[String] = [".XX.XX.", "XXX.XXX", "XXXX.XX", "XXX.XXX", ".X.XXX.", "..X.X..", "...X..."]
## Two joined links: sonlm's pick at Story 1.26's art sheet (2026-12-10, "2a"), over a link on
## its side and over no icon. The upright ring that stood here read as the digit 0 while it was
## alone at the top of the right gutter (sonlm's look of 2026-12-10: "Hide the link").
const LINK: Array[String] = [".XXX...", "X...X..", "X..XXX.", "X.X.X.X", ".XXX..X", "..X...X", "...XXX."]
const LANTERN: Array[String] = ["..XXX..", ".X...X.", ".X.X.X.", ".X.X.X.", ".X...X.", ".XXXXX.", "..X.X.."]
const EMBER: Array[String] = [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## the 5 x 5 blob, rows 3-5-5-5-3 (DESIGN Shapes)
## The held ember's second frame (D7; DESIGN Shapes): its top edge one cell wide instead of three,
## two cells fewer (2 px side by side, 8 px stacked). A change of shape, never of brightness
## (UX-DR125: the HUD never flashes). Tuned at sonlm's looks of 2026-12-10: one cell fewer went
## unnoticed, four (a pointed top) were "a little distracting", and sonlm picked this one between
## them. The rate never changed: 3 changes a second is the cap (Fx.FLICKER_TICKS).
const EMBER_FLICKER: Array[String] = ["..X..", "XXXXX", "XXXXX", "XXXXX", ".XXX."]
## The empty ember (DESIGN Shapes: empty states are outlines): a row a death took everything from
## (Story 1.29). The ember's own 1 px edge, so the row keeps its place and its size.
const EMBER_EMPTY: Array[String] = [".XXX.", "X...X", "X...X", "X...X", ".XXX."]

## The predator's eye (DESIGN Shapes), open and half-open: the edge cue steps half -> open as a
## lurker stirs. Each is its own mirror image, so one
## grid serves both edges, and both have the pupil on their middle row. DESIGN's 7 x 1
## closed eye is not here: a lurker with `stir` 0 warns of nothing and draws nothing (Story 1.27 D10).
const EYE_OPEN: Array[String] = ["..XXX..", ".X...X.", "X..X..X", ".X...X.", "..XXX.."]
const EYE_HALF: Array[String] = [".XXXXX.", "X..X..X", ".XXXXX."]
## The flare cost hatch (DESIGN Components: "1 px lines from top-left to bottom-right every
## hatch-pitch, in the zone gutter colour over the amber fill"): the cells of a 12 x 6 segment
## drawn in the gutter colour, cell (dx, dy) where dx - dy is a multiple of HATCH_PITCH. 24 of 72.
const HATCH: Array[String] = ["X..X..X..X..", ".X..X..X..X.", "..X..X..X..X", "X..X..X..X..", ".X..X..X..X.", "..X..X..X..X"]


## True when the ember rows are the stacked block at `pixel_scale`, a `Game.display.scale` (DESIGN Gutter HUD
## coordinates): x2 and smaller, which is the Steam Deck, the 960 x 540 web page, x1 and the fit
## below it. 0.0 is "no window" (headless), which keeps the side-by-side rows. The game knows
## pixels, not the screen's size in the hand: Story 7.4's Large HUD option is the way to force it.
static func stacked_at(pixel_scale: float) -> bool:
	return pixel_scale > 0.0 and pixel_scale <= BLOCK_SCALE_MAX


## `grid` with its top-left pixel at `at`: one rect per run of X in a row. `scale` draws every
## cell that many px square (the stacked embers are the 5 px grid at 2: DESIGN ember-block-icon).
## `cell` is the character whose runs are drawn: "." gives the rest of the grid, so a hatched
## meter segment draws its lines and its fill with no pixel twice (Story 1.27).
static func runs(grid: Array, at: Vector2i, scale := 1, cell := "X") -> Array[Rect2]:
	var out: Array[Rect2] = []
	for y in grid.size():
		var row: String = grid[y]
		var x := 0
		while x < row.length():
			if row[x] != cell:
				x += 1
				continue
			var start := x
			while x < row.length() and row[x] == cell:
				x += 1
			out.append(Rect2(at.x + start * scale, at.y + y * scale, (x - start) * scale, scale))
	return out


## The four 1 px sides of `r`, each corner drawn once (DESIGN Shapes: an empty meter segment is a
## 1 px outline of its full size, never a dim fill; Story 1.26's meter. The pips drew it until they
## became hearts, whose outline is the grid HEART_EMPTY).
static func outline(r: Rect2) -> Array[Rect2]:
	return [
		Rect2(r.position.x, r.position.y, r.size.x, 1),
		Rect2(r.position.x, r.end.y - 1, r.size.x, 1),
		Rect2(r.position.x, r.position.y + 1, 1, r.size.y - 2),
		Rect2(r.end.x - 1, r.position.y + 1, 1, r.size.y - 2),
	]


## `rects` as shapes() entries in `color`, appended to `out`.
static func add(out: Array[Dictionary], rects: Array[Rect2], color: Color) -> void:
	for r in rects:
		out.append({rect = r, color = color})


## What every part does first: fill the view, from (0, 0), and never take the mouse.
static func place(part: Control) -> void:
	part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A part's whole _draw(): filled whole-pixel rectangles, no texture, no gradient (UX-DR19).
static func play(item: CanvasItem, shapes: Array[Dictionary]) -> void:
	for s in shapes:
		item.draw_rect(s.rect, s.color)
