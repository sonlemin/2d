class_name HudArt
## The gutter HUD's drawing data (Story 1.25 D4, D5; no node): the icon grids, DESIGN's layout
## tokens, and the helpers that turn a grid into whole-pixel rectangles. Icons are grids drawn in
## code, never PNGs (Q1, sonlm 2026-12-03): a UI icon takes a zone role's colour, which changes
## with the room, and the sprite palette has no key a role could tint.
## A HUD part (HudFrame, HudPips, HudEmbers, HudSaveIcon; 1.26 and 1.27 add theirs) is a full-rect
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
const ICON_TOP := 10  ## DESIGN spacing icon-top 10px: the heart's and the chain link's top
const VALUE_TOP := 24  ## DESIGN spacing value-top 24px: the first pip's top (and the chain number's, 1.26)
const GUTTER_ICON := 7  ## DESIGN spacing gutter-icon 7px: the heart and the chain link are 7 x 7
const EMBER_ICON := 5  ## DESIGN spacing ember-icon 5px: the row embers are 5 x 5
const PIP_SIZE := 7  ## DESIGN spacing pip-size 7px
const PIP_PITCH := 10  ## DESIGN spacing pip-pitch 10px, top to top
const EMBER_ROW_PITCH := 12  ## DESIGN spacing ember-row-pitch 12px: held row to carried row
const EMBER_TEXT_OFFSET := 8  ## DESIGN spacing ember-text-offset 8px: a row's icon x to its text x
const AUTOSAVE_ICON := 7  ## DESIGN spacing autosave-icon 7px
const AUTOSAVE_TOP := 252  ## DESIGN spacing autosave-top 252px

const PIP_X := 26  ## DESIGN Gutter HUD coordinates "HP pips x 26" (x 26-32)
## D9: a 7 px icon can't centre in a 60 px gutter, so each gutter's centre column is the one nearer
## the screen's edge: x 29 on the left, which the pips fix. The heart and the lantern stand on the
## pips' column (ledger "The heart's x is open in DESIGN": x 26, sonlm's mock had 27).
const LEFT_ICON_X := PIP_X
const RIGHT_ICON_X := VIEW_W - LEFT_ICON_X - GUTTER_ICON  ## x 447: the left icons' mirror image, centre column x 450 (the meter's and the chain number's)
const EMBER_X := 14  ## DESIGN Gutter HUD coordinates "Held row: icon x 14"
const HELD_Y := 96  ## DESIGN Gutter HUD coordinates "Held row: icon y 96"
const CARRIED_Y := HELD_Y + EMBER_ROW_PITCH  ## y 108 (DESIGN "Carried row: icon y 108")
const EMBER_TEXT_X := EMBER_X + EMBER_TEXT_OFFSET  ## x 22 (DESIGN "text x 22")
const EMBER_TEXT_RISE := 1  ## DESIGN "icon y 96; text y 95": a row's 6 px caps start 1 px above its 5 px icon

## The four 1 px rules' x, left to right: outer, inner, inner, outer (UX-DR18, UX-DR30).
const RULE_XS: Array[int] = [0, GUTTER_W - RULE, VIEW_W - GUTTER_W, VIEW_W - OUTER_RULE]
const RULE_WS: Array[int] = [OUTER_RULE, RULE, RULE, OUTER_RULE]  ## each rule's width, in RULE_XS' order

## DESIGN Shapes, X = a drawn pixel (UX-DR22). The rows are copied from DESIGN: tests/deck_mock.gd
## holds the same ones, and game code may not load a test file (lint tests_ref).
const HEART: Array[String] = [".XX.XX.", "XXXXXXX", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]
const LINK: Array[String] = ["..XXX..", ".X...X.", ".X...X.", ".X...X.", ".X...X.", ".X...X.", "..XXX.."]
const LANTERN: Array[String] = ["..XXX..", ".X...X.", ".X.X.X.", ".X.X.X.", ".X...X.", ".XXXXX.", "..X.X.."]
const EMBER: Array[String] = [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## the 5 x 5 blob, rows 3-5-5-5-3 (DESIGN Shapes)
## The held ember's second frame (D7, tune after play): its top row one pixel shorter, so the
## flicker is one pixel of shape and never a change of brightness (UX-DR125: the HUD never flashes;
## DESIGN's ember "flickers by 1 px").
const EMBER_FLICKER: Array[String] = ["..XX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]
## A pip as it breaks (D6, tune after play): the full square with a one-pixel zigzag gap from top
## to bottom; the gutter shows through the gap.
const PIP_CRACK: Array[String] = ["XXX.XXX", "XXX.XXX", "XXXX.XX", "XXX.XXX", "XX.XXXX", "XXX.XXX", "XXX.XXX"]


## `grid` with its top-left pixel at `at`: one rect per run of X in a row.
static func runs(grid: Array, at: Vector2i) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for y in grid.size():
		var row: String = grid[y]
		var x := 0
		while x < row.length():
			if row[x] != "X":
				x += 1
				continue
			var start := x
			while x < row.length() and row[x] == "X":
				x += 1
			out.append(Rect2(at.x + start, at.y + y, x - start, 1))
	return out


## The four 1 px sides of `r`, each corner drawn once (DESIGN Shapes: an empty pip or segment is a
## 1 px outline of its full size, never a dim fill).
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
