extends Node
## The right gutter's chain HUD and what a bank shows (Story 1.26; FR36, UX-DR13, UX-DR34 to
## UX-DR37, UX-DR42, UX-DR135 to UX-DR137, UX-DR139): the chain number's digits, read from
## HudDigits and each part's shapes() (pixels can't be read headless).
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_hud_chain.gd
## Every size, cell, coordinate and time below is this test's own copy of the story's ACs, each
## with its DESIGN citation, and is never read back from HudDigits, HudArt or the parts.

## Fusion Pixel Font's digits 0 to 9 at size 8, printed from game/fonts/ with Pillow, no
## antialiasing (Story 1.26 Dev Notes; printed again at Task 2, 2026-12-10, and equal). Each is
## 4 x 6: the cap. X = a drawn pixel.
const FUSION: Array = [
	[".XX.", "X..X", "X.XX", "XX.X", "X..X", ".XX."],
	["..X.", ".XX.", "..X.", "..X.", "..X.", ".XXX"],
	[".XX.", "X..X", "...X", ".XX.", "X...", "XXXX"],
	[".XX.", "X..X", "..X.", "...X", "X..X", ".XX."],
	["..X.", ".XX.", "X.X.", "X.X.", "XXXX", "..X."],
	["XXXX", "X...", "XXX.", "...X", "...X", "XXX."],
	[".XX.", "X...", "XXX.", "X..X", "X..X", ".XX."],
	["XXXX", "...X", "..X.", "..X.", ".X..", ".X.."],
	[".XX.", "X..X", ".XX.", "X..X", "X..X", ".XX."],
	[".XX.", "X..X", "X..X", ".XXX", "...X", ".XX."],
]
const SIZES: Array[int] = [24, 26, 28, 32]  ## DESIGN typography chain-number 24, -step3 26, -step6 28, -peak 32
## AC5, D3: each size's cell, width x cap height. The ink is the cap: 6 of Fusion's 8 px, so 18 and
## 24 at 24 and 32; 20 and 22 between them, so every step is 2 px.
const CELLS := {24: Vector2i(12, 18), 26: Vector2i(14, 20), 28: Vector2i(14, 22), 32: Vector2i(16, 24)}
const GAPS := {24: 3, 26: 3, 28: 4, 32: 4}  ## AC5: px between two digits of a number
## DESIGN Typography, Chain number: 0-2 links 24 px, 3-5 26 px, 6-9 28 px, 10 and up 32 px.
const SIZE_AT := {0: 24, 2: 24, 3: 26, 5: 26, 6: 28, 9: 28, 10: 32, 20: 32}

var _fail := 0


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func run() -> void:
	test_art()
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


# --- Reading what is drawn --------------------------------------------------------------------------

## The pixels of `grid` with its top-left at `at`, as a set; each cell `scale` px square.
func _grid(grid: Array, at: Vector2i, scale := 1) -> Dictionary:
	var out := {}
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			if row[x] == "X":
				for dy in scale:
					for dx in scale:
						out[at + Vector2i(x * scale + dx, y * scale + dy)] = true
	return out


## Every pixel `rects` cover, as a set. `bad` counts rects that are not whole-pixel rectangles and
## pixels covered twice.
func _rect_pixels(rects: Array, bad: Array[int]) -> Dictionary:
	var out := {}
	for r: Rect2 in rects:
		if r.position != r.position.floor() or r.size != r.size.floor() or r.size.x < 1.0 or r.size.y < 1.0:
			bad[0] += 1
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				if out.has(Vector2i(x, y)):
					bad[0] += 1
				out[Vector2i(x, y)] = true
	return out


func _same(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.has_all(b.keys())


# --- AC5: the digits ----------------------------------------------------------------------------------

func test_art() -> void:
	check(HudDigits.SIZES == SIZES, "HudDigits.SIZES are DESIGN's four type sizes %s (got %s)" % [SIZES, HudDigits.SIZES])
	check(HudDigits.GRIDS.keys() == SIZES, "...and the grids are held for exactly those (got %s)" % [HudDigits.GRIDS.keys()])
	for size in SIZES:
		var cell: Vector2i = CELLS[size]
		var grids: Array = HudDigits.GRIDS.get(size, [])
		check(grids.size() == 10, "%d px: ten grids, 0 to 9 (got %d)" % [size, grids.size()])
		var ragged := []  # digits whose grid is not the size's cell, or holds another character
		var bare := []  # digits with no ink in the first or the last row
		var same := []  # pairs of equal grids
		for d in grids.size():
			var grid: Array = grids[d]
			var ok := grid.size() == cell.y
			for row: String in grid:
				ok = ok and row.length() == cell.x and row.replace("X", "").replace(".", "") == ""
			if not ok:
				ragged.append(d)
			if grid.is_empty() or not "X" in (grid[0] as String) or not "X" in (grid[-1] as String):
				bare.append(d)
			for e in d:
				if grids[e] == grid:
					same.append([e, d])
		check(ragged.is_empty(), "%d px: every digit is %d x %d of X and . (ragged: %s)" % [size, cell.x, cell.y, ragged])
		check(bare.is_empty(), "%d px: every digit has ink in its first and its last row, so the cap is the cell's height (bare: %s)" % [size, bare])
		check(same.is_empty(), "%d px: no two digits are equal (equal: %s)" % [size, same])
		check(HudDigits.cell(size) == cell, "%d px: cell() is %s (got %s)" % [size, cell, HudDigits.cell(size)])
		check(int(HudDigits.GAP.get(size, -1)) == GAPS[size], "%d px: %d px between two digits (got %s)" % [size, GAPS[size], HudDigits.GAP.get(size)])
	# The 24 and 32 sets are Fusion's own digits, every pixel x3 and x4.
	for size: int in [24, 32]:
		@warning_ignore("integer_division")
		var k := size / 8
		var off := []
		for d in 10:
			var want := _grid(FUSION[d], Vector2i.ZERO, k)
			if not _same(_grid(HudDigits.GRIDS[size][d], Vector2i.ZERO), want):
				off.append(d)
		check(off.is_empty(), "%d px: each digit is Fusion's 4 x 6 digit with every pixel x%d (differ: %s)" % [size, k, off])
	# The slash is what tells the 0 from a ring (sonlm, 2026-12-10): ink inside its counter.
	for size in SIZES:
		var cell: Vector2i = CELLS[size]
		var grid: Array = HudDigits.GRIDS[size][0]
		@warning_ignore("integer_division")
		var mid: String = grid[cell.y / 2]
		@warning_ignore("integer_division")
		var above: String = grid[cell.y / 2 - 1]
		@warning_ignore("integer_division")
		var c := cell.x / 2
		check(mid[c] == "X" or mid[c - 1] == "X" or above[c] == "X" or above[c - 1] == "X",
				"%d px: the 0 has ink at its centre, the slash (rows %s / %s)" % [size, above, mid])
	for links: int in SIZE_AT:
		check(HudDigits.size_for(links) == SIZE_AT[links], "size_for(%d) is %d px (got %d)" % [links, SIZE_AT[links], HudDigits.size_for(links)])
	var steps := []
	for links in range(1, 41):
		if HudDigits.size_for(links) != HudDigits.size_for(links - 1):
			steps.append(links)
	check(steps == [3, 6, 10], "the size steps up at 3, 6 and 10 links and nowhere else up to 40 (got %s)" % [steps])
	check(HudDigits.STEP_LINKS.size() < HudDigits.SIZES.size(), "there are fewer steps than sizes: size_for() can't index past the sizes")
	# Widths: one cell, or two cells and the gap. DESIGN: `20` at 32 px is 36 px wide.
	check(HudDigits.width(7, 28) == 14, "width(7, 28) is one cell, 14 px (got %d)" % HudDigits.width(7, 28))
	check(HudDigits.width(20, 32) == 36, "width(20, 32) is 16 + 4 + 16 = 36 px (got %d)" % HudDigits.width(20, 32))
	check(HudDigits.width(0, 24) == 12 and HudDigits.width(12, 24) == 27 and HudDigits.width(12, 26) == 31,
			"width(): 0 at 24 is 12, 12 at 24 is 27, 12 at 26 is 31 (got %d, %d, %d)" % [HudDigits.width(0, 24), HudDigits.width(12, 24), HudDigits.width(12, 26)])
	# number(): each digit's grid, one pixel per cell, a cell and a gap apart.
	for size in SIZES:
		var cell: Vector2i = CELLS[size]
		var at := Vector2i(100, 50)
		var bad: Array[int] = [0]
		var got := _rect_pixels(HudDigits.number(20, at, size), bad)
		var want := _grid(HudDigits.GRIDS[size][2], at)
		want.merge(_grid(HudDigits.GRIDS[size][0], at + Vector2i(cell.x + GAPS[size], 0)))
		check(_same(got, want) and bad[0] == 0, "%d px: number(20) is the 2's grid at `at` and the 0's a cell and %d px on, whole pixels, none twice (%d px of %d, %d bad)" % [size, GAPS[size], got.size(), want.size(), bad[0]])
		bad = [0]
		got = _rect_pixels(HudDigits.number(7, at, size), bad)
		check(_same(got, _grid(HudDigits.GRIDS[size][7], at)) and bad[0] == 0, "%d px: number(7) is the 7's grid at `at`" % size)
