extends Node
## The right gutter's chain HUD and what a bank shows, on the real World (Story 1.26; FR36,
## UX-DR13, UX-DR34 to UX-DR37, UX-DR42, UX-DR135 to UX-DR137, UX-DR139): the chain number's
## digits, its pop and steps, the meter with the notch, the fall and the cling grace bar, the cue
## beside the player, the bank's popup, sparks and flying embers, and the snap rules. Read from
## HudDigits and each part's shapes() (pixels can't be read headless).
## Run: godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_hud_chain.gd
## Every size, cell, coordinate and time below is this test's own copy of the story's ACs, each
## with its DESIGN citation, and is never read back from HudDigits, HudArt, Fx or the parts. The
## digit grids themselves are the art (test_art holds them to their rules); every place, size,
## colour and tick is worked out here.
## Frame maths (probed on 4.7.2, Story 1.25): what the test does right after `await physics_frame`
## is on tick 0 of the HUD's own tick of that frame, and what it reads after the k-th further
## await is the picture of tick k - 1.
## Most cases stop the Player's tick: standing on a floor it banks the chain every tick.

const Respawn := preload("res://tests/respawn.gd")
const WorldScene := preload("res://scenes/world/world.tscn")
const Spec := preload("res://tests/spec.gd")
const TMP := "user://smoke_hud_chain_tmp"
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"attack", &"dash", &"light"]
const FALL := &"t_fast_fall"  ## violet; 22 columns, hoverers on the left, an open column on the right (columns 15-20), a long floor
const ZONE_A := &"t_zone_a"  ## dusk; P on a ledge, no enemy, no anchor
const ZONE_B := &"t_zone_b"  ## umber
const SWAP_A := &"t_swap_a"  ## dusk; a floor hole at columns 1-2 down to t_swap_b
const SWAP_B := &"t_swap_b"
const ANCHORS := &"t_anchors"  ## violet; a Lift Station two cells right of P
const STATION := &"station_t_anchors_top"
const ROOM_ZONE := {FALL: &"violet", ZONE_A: &"dusk", ZONE_B: &"umber", SWAP_A: &"dusk", SWAP_B: &"dusk", ANCHORS: &"violet"}
## DESIGN Colors: ui-hp-*, ui-label-*, ui-empty-* and zone-*-0 (the surface) per zone.
const ROLES := {
	&"dusk": {hp = "a5e8cf", label = "2a9087", empty = "3e6f6c", surface = "081c22"},
	&"umber": {hp = "a6e2e2", label = "2c8aa7", empty = "3f6a7c", surface = "081826"},
	&"violet": {hp = "a8dcf5", label = "3083c6", empty = "41668e", surface = "07142b"},
}
const AMBER := "ffd27a"  ## DESIGN chain-amber: the same in every zone
## DESIGN Components, Chain number: "the label colour at 0" (sonlm's pick, 2026-12-10; EMPTY
## until then). The one copy of the role in this test.
const ZERO_ROLE := "label"
const TICKS := 60  ## physics ticks a second
const CHAIN_X := 450  ## DESIGN Gutter HUD coordinates "Chain number: centred x 450"
const VALUE_TOP := 24  ## DESIGN spacing value-top: the number's cap top
const POP_PX := 1  ## DESIGN spacing chain-pop
const POP_TICKS := 4  ## DESIGN Typography, Chain number: "for 67 ms (4 frames at 60 fps)"
const USABLE := [421, 478]  ## UX-DR18: the right gutter inside its rules
const METER_X := 444  ## DESIGN Gutter HUD coordinates "Chain meter: x 444"
const SEG := Vector2i(12, 6)  ## DESIGN spacing meter-segment-width / -height
const PITCH := 9  ## DESIGN spacing meter-pitch
const BASE_Y := 258  ## DESIGN spacing meter-base-y: segment 1's top
const SEGMENTS := 20  ## DESIGN Components, Chain meter
const NOTCH := Rect2i(458, 249, 3, 6)  ## DESIGN "Flare notch: x 458, beside segment 2 (y 249-254)", notch-width 3 x notch-height 6
const FALL_TICKS := 18  ## AC7: ticks a broken chain's segments fall and fade
const FALL_DIV := 12  ## AC7: a fallen segment is t * t / 12 px lower at tick t
const GRACE_X := 440  ## DESIGN "Cling grace bar: x 440-441"
const GRACE_W := 2  ## DESIGN spacing grace-bar-width
const GRACE_END := 264  ## AC7: the bar's bottom is y 263
const CUE := Vector2i(2, 8)  ## DESIGN spacing cling-cue-width x cling-cue-height
const CUE_GAP := 2  ## DESIGN spacing cling-cue-gap, outside the 16 px sprite
const SPRITE_HALF := Vector2i(8, 12)  ## scenes/actors/player.tscn: a 16 x 24 sprite centred on the origin
const POPUP_LIFT := 6  ## DESIGN spacing popup-lift: the popup's bottom edge over the sprite's top
const CAP_TOP := 3  ## Story 1.17: a size-8 Label's cap top is 3 px under its top
const CAP := 6  ## DESIGN Typography: Fusion's cap at 8 px
const POPUP_S := 0.6  ## EXPERIENCE Game Feel, Bank: "rises and fades over 600 ms"
const BANK_SPARKS := 12  ## AC3: sparks in a bank's burst
const BANK_SPARKS_REDUCED := 6  ## AC3: under reduce flashing
const BLOOM_PX := 32.0  ## AC3: the bank's bloom is 32 px across
const KILL_SPARKS := 14  ## Fx.EFFECTS pogo_sparks: a kill's burst (M1's count)
const FLY_MAX := 5  ## AC9: embers at most in one bank's flight
const FLY_STAGGER := 3  ## AC9: ticks from one ember leaving to the next
const FLY_TICKS := 18  ## AC9: ticks an ember is in the air
const EMBER := [".XXX.", "XXXXX", "XXXXX", "XXXXX", ".XXX."]  ## DESIGN Shapes: the 5 x 5 ember
const CARRIED_CENTRE := Vector2(16.5, 110.5)  ## DESIGN "Carried row: icon x 14, y 108": the 5 x 5 icon's centre, side by side
const CARRIED_CENTRE_STACKED := Vector2(30.0, 159.0)  ## DESIGN Gutter HUD coordinates, the stacked block: the carried ember drawn x2 at x 25-34, y 154-163
const GUTTER := 60.0  ## DESIGN spacing gutter-width: the play area starts one gutter into the view
const WALL_R := 330.0  ## t_fast_fall: the body touching the right wall (column 21)
const WALL_L := 22.0  ## ...and the left one (column 0), below P's ledge
const FALL_X := 264.0  ## t_fast_fall: column 16's centre, open from row 1 to the floor
const STAND_Y := 356.0  ## t_fast_fall: standing on the floor (row 23's top, body centre 12 px above it)
const OVER := Vector2(0.0, -24.0)  ## the player over a hoverer: inside the pogo box, clear of the body
const RESPAWN_TICKS := 36  ## World.DEATH_LOCK_TICKS 36 (0.6 s): the earliest next life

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

## A body a swing can hit and nothing else (as smoke_burst's): on the pogo-able layer, freed by
## its one hit. A CharacterBody2D, as a crawler is.
class Dummy extends CharacterBody2D:
	var kills: Array[int]  # the test's list: the hit's physics frame goes in (the body is freed by then)

	func _init() -> void:
		collision_layer = 4
		collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(10, 10)
		shape.shape = rect
		add_child(shape)

	func take_hit() -> void:
		kills.append(Engine.get_physics_frames())
		queue_free()


## Records the ember part on every physics tick, after Gutters' own tick (it is added as the UI
## layer's last child): physics frame -> {air, flying}.
class AirWatch extends Node:
	var embers: HudEmbers
	var rows := {}

	func _physics_process(_delta: float) -> void:
		rows[Engine.get_physics_frames()] = {air = embers.in_flight(), flying = embers.flying().size()}


var _fail := 0
var _world: World
var _zone: StringName
var _spawned: Array[Player] = []
var _banks: Array[Dictionary] = []  # Player.chain_banked, as it fired
var _flown: Array[Dictionary] = []  # World.embers_banked, as it fired
var _bursts: Array[int] = []  # Player.hit_burst: its physics frames
var _hits: Array[int] = []  # Player.pogo_hit: its physics frames
var _draws := {}  # part name -> draw signals counted
var _seen := {}  # instance ids already counted by _new()
var _bad := 0  # shapes that were not whole-pixel rectangles
var _twice := 0  # pixels one read found drawn twice
var _gap := 0  # Spec.POGO_GAP_MIN in frames


func check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		_fail += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	_wipe_tmp()
	DirAccess.make_dir_recursive_absolute(TMP)
	Game.store.dir = TMP  # nothing here can reach the player's real files
	for folder: String in ["zones", "swap", "anchors", "moves"]:  # one by one: tests/rooms holds a duplicate id on purpose
		RoomLoader.add_root("res://tests/rooms/" + folder)
	_gap = ceili(Spec.POGO_GAP_MIN * TICKS - 0.001)
	test_art()
	await test_number()
	await test_pop()
	await test_meter()
	await test_fall()
	await test_grace()
	await test_cue_sides()
	await test_cling_redraws()
	await test_bank()
	await test_bank_gate()
	await test_landing_kill()
	await test_bank_on_death_tick()
	await test_flight()
	await test_snap()
	await test_no_bank()
	await test_binding()
	await test_zones()
	await test_redraws()
	await test_flight_stacked()
	_release_all()
	Game.reset_for_tests()
	_wipe_tmp()
	print("SMOKE %s" % ("PASS" if _fail == 0 else "FAILED (%d)" % _fail))


# --- Setup ----------------------------------------------------------------------------------------

func _wipe_tmp() -> void:
	if not DirAccess.dir_exists_absolute(TMP):
		return  # get_files_at() on a missing folder prints an engine ERROR
	for f in DirAccess.get_files_at(TMP):
		DirAccess.remove_absolute(TMP.path_join(f))
	DirAccess.remove_absolute(TMP)


func _boot(room: StringName, entry := &"spawn") -> void:
	_spawned.clear()
	_banks.clear()
	_flown.clear()
	_bursts.clear()
	_hits.clear()
	_seen.clear()
	_world = WorldScene.instantiate()
	_world.start_room = room
	_world.start_entry = entry
	_world.player_spawned.connect(_on_spawned)  # before add_child: the first spawn is inside it
	_world.embers_banked.connect(_on_embers_banked)
	_zone = ROOM_ZONE[room]
	add_child(_world)
	await frames(4)  # the room's warm-up items are gone (Fx.WARM_FRAMES)


func _free_world() -> void:
	_release_all()
	get_tree().paused = false
	Game.clock.clear()
	_world.queue_free()
	await frames(1)
	Game.reset_for_tests()
	Game.store.dir = TMP


func _on_spawned(player: Player) -> void:
	_spawned.append(player)
	player.chain_banked.connect(_on_chain_banked)
	player.hit_burst.connect(_on_hit_burst)
	player.pogo_hit.connect(_on_pogo_hit)


## Player.chain_banked: everything about the bank as it is on that very call (the popup has not
## risen yet, the player has not moved on).
func _on_chain_banked(links: int, embers: int, at: Vector2) -> void:
	var p := _p()
	var sprite := p.get_node("Sprite") as Sprite2D
	var labels := _room().get_children().filter(func(n: Node) -> bool: return n is Label)
	var label: Label = labels[-1] if not labels.is_empty() else null
	_banks.append({frame = Engine.get_physics_frames(), links = links, embers = embers, at = at, pos = p.global_position,
			sprite_top = sprite.global_position.y - sprite.texture.get_height() * 0.5, room = _room(),
			label = label, text = label.text if label != null else "", label_pos = label.global_position if label != null else Vector2.INF})


func _on_embers_banked(amount: int, at_view: Vector2) -> void:
	_flown.append({frame = Engine.get_physics_frames(), amount = amount, at_view = at_view, play = _world.play_rect().position})


func _on_hit_burst() -> void:
	_bursts.append(Engine.get_physics_frames())


func _on_pogo_hit() -> void:
	_hits.append(Engine.get_physics_frames())


func _count_draw(part: String) -> void:
	_draws[part] = _draws.get(part, 0) + 1


func _p() -> Player:
	return _spawned[-1]


func _room() -> Room:
	return _world.current_room()


func _gutters() -> Gutters:
	return _world.get_node("UI/Gutters") as Gutters


func _number() -> HudChainNumber:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudChainNumber)[0]


func _meter() -> HudMeter:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudMeter)[0]


func _embers() -> HudEmbers:
	return _gutters().get_children().filter(func(n: Node) -> bool: return n is HudEmbers)[0]


func _cue() -> ClingCue:
	return _p().get_node("ClingCue") as ClingCue


## The carried row's count: the lower of the two Labels under Gutters.
func _carried_text() -> String:
	var labels: Array = _gutters().find_children("*", "Label", true, false)
	labels.sort_custom(func(a: Label, b: Label) -> bool: return a.global_position.y < b.global_position.y)
	return (labels[-1] as Label).text if labels.size() == 2 else "?"


func _role(role: String) -> String:
	return ROLES[_zone][role]


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


## An in-room teleport, as the other smokes do it: still, and never a smear.
func _place(pos: Vector2) -> void:
	_p().global_position = pos
	_p().velocity = Vector2.ZERO
	_p().reset_physics_interpolation()


## Waits until `cond` is true, at most `limit` physics frames. True when it came true.
func _until(cond: Callable, limit := 180) -> bool:
	for i in limit:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


## Every crawler of the room gone: a hoverer's drift must not touch a case that needs none.
func _clear_crawlers() -> void:
	for n in _room().get_children():
		if n is Crawler:
			n.queue_free()
	await frames(2)


## Every hoverer of the room, held on its cell and on its last hit, by row, then column.
func _hoverers() -> Array[Crawler]:
	var all: Array[Crawler] = []
	for n in _room().get_children():
		if n is Crawler and n.hover:
			n.set_physics_process(false)
			n.position.x = n._home.x
			n.hp = 1
			all.append(n)
	all.sort_custom(func(a: Crawler, b: Crawler) -> bool:
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	return all


## The nodes of `type` under the room that are new since the last call (by instance: sparks and
## popups outlive the gaps measured here).
func _new(type: String) -> Array:
	var out := []
	for node in _room().find_children("*", type, true, false):
		var id := node.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			out.append(node)
	return out


## What the room shows that is new since the last call: {labels: texts, sparks: amounts, blooms}.
func _fx_new() -> Dictionary:
	var sparks := _new("CPUParticles2D").map(func(n: CPUParticles2D) -> int: return n.amount)
	var labels := _new("Label").map(func(n: Label) -> String: return n.text)
	var blooms := _new("Sprite2D").filter(func(n: Sprite2D) -> bool: return n.material == Fx.additive() and n.texture == preload("res://art/light.png") and n.get_parent() == _room()).size()
	return {labels = labels, sparks = sparks, blooms = blooms}


## The bank bursts under `room` now: {sparks, blooms}, counted by what a bank plays (12 sparks, a
## 32 px additive bloom), so a new room's warm-up items (one particle, a whole light sprite) are
## not among them.
func _bank_bursts(room: Node) -> Dictionary:
	var sparks := room.find_children("*", "CPUParticles2D", true, false).filter(func(n: CPUParticles2D) -> bool: return n.amount == BANK_SPARKS).size()
	var blooms := room.find_children("*", "Sprite2D", true, false).filter(func(n: Sprite2D) -> bool:
		return n.material == Fx.additive() and n.texture != null and is_equal_approx(n.texture.get_width() * n.scale.x, BLOOM_PX)).size()
	return {sparks = sparks, blooms = blooms}


# --- Reading what is drawn --------------------------------------------------------------------------

## A colour as the test compares it: rrggbb when opaque, rrggbbaa otherwise.
func _hex(c: Color) -> String:
	return c.to_html(false) if c.a == 1.0 else c.to_html(true)


## Every pixel `shapes` covers -> its colour (_hex). Counts shapes that are not whole-pixel
## rectangles (_bad) and pixels drawn twice (_twice) on the way.
func _px(shapes: Array) -> Dictionary:
	var out := {}
	for s: Dictionary in shapes:
		var r: Rect2 = s.rect
		if r.position != r.position.floor() or r.size != r.size.floor() or r.size.x < 1.0 or r.size.y < 1.0:
			_bad += 1
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				if out.has(Vector2i(x, y)):
					_twice += 1
				out[Vector2i(x, y)] = _hex(s.color)
	return out


## `set` (pixels) as a picture in one colour.
func _in(pixels: Dictionary, colour: String) -> Dictionary:
	var out := {}
	for at: Vector2i in pixels:
		out[at] = colour
	return out


## The pixels of the rect at (x, y), w x h: all of them, or its 1 px outline.
func _rect(x: int, y: int, w: int, h: int, outline := false) -> Dictionary:
	var out := {}
	for dy in h:
		for dx in w:
			if not outline or dx == 0 or dy == 0 or dx == w - 1 or dy == h - 1:
				out[Vector2i(x + dx, y + dy)] = true
	return out


func _eq(got: Dictionary, want: Dictionary) -> bool:
	if got.size() != want.size():
		return false
	for at: Vector2i in want:
		if got.get(at) != want[at]:
			return false
	return true


## DESIGN Typography, Chain number: the type size at `links`.
func _size_at(links: int) -> int:
	return 24 if links < 3 else 26 if links < 6 else 28 if links < 10 else 32


## AC6: the chain number `n` as it must be drawn with its cap top on `top`: each digit's grid, a
## cell and a gap apart, the whole centred on x 450 (x0 = 450 - width / 2), amber from 1 link up
## and in the zero role at 0.
func _want_number(n: int, top: int) -> Dictionary:
	var size := _size_at(n)
	var cell: Vector2i = CELLS[size]
	var digits := str(n)
	var width: int = digits.length() * cell.x + (digits.length() - 1) * GAPS[size]
	@warning_ignore("integer_division")
	var x0 := CHAIN_X - width / 2
	var out := {}
	for i in digits.length():
		out.merge(_grid(HudDigits.GRIDS[size][int(digits[i])], Vector2i(x0 + i * (cell.x + GAPS[size]), top)))
	return _in(out, AMBER if n > 0 else _role(ZERO_ROLE))


## The number as drawn: [top y, cap height, first x, last x] of its pixels.
func _number_box() -> Array:
	var px := _px(_number().shapes())
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-1, -1)
	for at: Vector2i in px:
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
		hi = Vector2i(maxi(hi.x, at.x), maxi(hi.y, at.y))
	return [lo.y, hi.y - lo.y + 1, lo.x, hi.x]


## Segment `n`'s top-left, n from 1 at the bottom (DESIGN: top at y = 258 - 9 * (n - 1)).
func _seg_at(n: int) -> Vector2i:
	return Vector2i(METER_X, BASE_Y - PITCH * (n - 1))


## AC7: the meter at `lit` links with nothing falling: segments 1 to `lit` filled amber, the others
## 1 px outlines in the EMPTY role, the notch in the LABEL role, and the grace bar `bar` px tall
## in the HP role (0: none).
func _want_meter(lit: int, bar := 0) -> Dictionary:
	var out := {}
	for n in range(1, SEGMENTS + 1):
		var at := _seg_at(n)
		out.merge(_in(_rect(at.x, at.y, SEG.x, SEG.y, n > lit), AMBER if n <= lit else _role("empty")))
	out.merge(_in(_rect(NOTCH.position.x, NOTCH.position.y, NOTCH.size.x, NOTCH.size.y), _role("label")))
	if bar > 0:
		out.merge(_in(_rect(GRACE_X, GRACE_END - bar, GRACE_W, bar), _role("hp")))
	return out


## The meter's picture in two: `still` (pixel -> colour) is everything that is not a falling
## segment, `falling` the amber rects that are, as [{rect, alpha}]: amber under alpha 1, or any
## amber rect while `lit` (what the test expects lit) is 0.
func _meter_read(lit: int) -> Dictionary:
	var still: Array = []
	var falling: Array = []
	for s: Dictionary in _meter().shapes():
		var c: Color = s.color
		if c.to_html(false) == AMBER and (c.a < 1.0 or lit == 0):
			falling.append({rect = s.rect, alpha = c.a})
		else:
			still.append(s)
	_twice = 0
	var px := _px(still)
	return {still = px, falling = falling, twice = _twice}


## The grace bar as the meter draws it: its height in px, 0 for none, -1 for anything that is not
## one 2 px rect at x 440-441 ending on y 263 in the HP role.
func _bar() -> int:
	var bars: Array = _meter().shapes().filter(func(s: Dictionary) -> bool: return (s.rect as Rect2).position.x < METER_X)
	if bars.is_empty():
		return 0
	var r: Rect2 = bars[0].rect
	if bars.size() != 1 or r.position.x != GRACE_X or r.size.x != GRACE_W or r.end.y != GRACE_END or _hex(bars[0].color) != _role("hp"):
		return -1
	return int(r.size.y)


## The cue as drawn for a wall on `side`: its fill's height in px, 0 while hidden, -1 for anything
## that is not AC8's three rects (the outline's two in the SURFACE role, the fill in the HP role),
## local to the player: 2 px outside the 16 px sprite on the side away from the wall, top level
## with the sprite's head.
func _cue_px(side: int) -> int:
	var cue := _cue()
	var shapes := cue.shapes()
	if shapes.is_empty():
		return 0 if not cue.visible else -1
	if shapes.size() != 3 or not cue.visible:
		return -1
	var x := -SPRITE_HALF.x - CUE_GAP - CUE.x if side > 0 else SPRITE_HALF.x + CUE_GAP
	var top := -SPRITE_HALF.y
	var fill: Rect2 = shapes[2].rect
	var px := int(fill.size.y)
	var ok: bool = shapes[0].rect == Rect2(x - 1, top, CUE.x + 2, CUE.y) and shapes[1].rect == Rect2(x, top - 1, CUE.x, CUE.y + 2) \
			and _hex(shapes[0].color) == _role("surface") and _hex(shapes[1].color) == _role("surface") \
			and fill == Rect2(x, top + CUE.y - px, CUE.x, px) and _hex(shapes[2].color) == _role("hp")
	return px if ok else -1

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


# --- AC6: the chain number ----------------------------------------------------------------------------

func test_number() -> void:
	await _boot(FALL)
	var p := _p()
	p.set_physics_process(false)
	_bad = 0
	_twice = 0
	var wrong := []
	var outside := []
	var spans := {}
	for n in range(0, SEGMENTS + 1):
		if n > 0:
			p.chain.add_hit()
		await frames(POP_TICKS + 2)  # the pop is over
		var got := _px(_number().shapes())
		if p.chain.count != n or not _eq(got, _want_number(n, VALUE_TOP)):
			wrong.append(n)
		if got.keys().any(func(at: Vector2i) -> bool: return at.x < USABLE[0] or at.x > USABLE[1]):
			outside.append(n)
		spans[n] = _number_box()
	check(wrong.is_empty(), "for every count 0 to 20 the number is its digits' grids at its size (24 px to 2 links, 26 to 5, 28 to 9, 32 from 10), cap top on y 24, centred on x 450, amber from 1 link (wrong at %s)" % [wrong])
	check(outside.is_empty() and _bad == 0 and _twice == 0, "...every pixel inside x 421-478, whole-pixel rects, none drawn twice (outside at %s, %d bad, %d twice)" % [outside, _bad, _twice])
	check(spans[7].slice(2) == [443, 456] and spans[20].slice(2) == [432, 467], "...`7` covers x 443-456 and `20` x 432-467, 36 px wide (got %s, %s)" % [spans[7].slice(2), spans[20].slice(2)])
	check(spans[2][1] == 18 and spans[3][1] == 20 and spans[6][1] == 22 and spans[10][1] == 24, "...the cap is 18, 20, 22 and 24 px at 2, 3, 6 and 10 links: 2 px a step (got %d, %d, %d, %d)" % [spans[2][1], spans[3][1], spans[6][1], spans[10][1]])
	# At the cap a hit moves the held pile and not the count: nothing pops (ChainState emits no `changed`).
	await get_tree().physics_frame
	p.chain.add_hit()
	var top_at_cap: int = _number_box()[0]
	await frames(2)
	check(p.chain.count == SEGMENTS and top_at_cap == VALUE_TOP and _eq(_px(_number().shapes()), _want_number(SEGMENTS, VALUE_TOP)), "at 20 links a further hit does not pop the number (top y %d)" % top_at_cap)
	# The chain's end: 0, at the first size, in the zero role, and it stays.
	p.chain.break_chain()
	var zero := _px(_number().shapes())
	await frames(POP_TICKS + 2)
	check(_eq(zero, _want_number(0, VALUE_TOP)) and _eq(_px(_number().shapes()), zero) and zero.values().all(func(c: String) -> bool: return c == _role(ZERO_ROLE)),
			"a chain that ends shows 0 at once: the 24 px `0` on y 24 in the %s role #%s, no pop, and it stays" % [ZERO_ROLE.to_upper(), _role(ZERO_ROLE)])
	await _free_world()


## The pop, tick by tick: 1 px up for 4 ticks on a gain, the new size on its first tick; the same
## with reduced motion or reduce flashing on (EXPERIENCE Game Feel, Chain +1: "Same"), and through
## a pause and a x0.05 hitstop (the UI layer always processes; ticks are real time). A drop starts
## none and ends none.
func test_pop() -> void:
	await _boot(FALL)
	var p := _p()
	p.set_physics_process(false)
	var up := VALUE_TOP - POP_PX
	var want_tops := [up, up, up, up, up, VALUE_TOP, VALUE_TOP, VALUE_TOP, VALUE_TOP]
	for mode: String in ["at the defaults", "with reduced motion on", "with reduce flashing on", "while the tree is paused", "in a x0.05 hitstop"]:
		Game.settings.set_value(&"reduced_motion", mode == "with reduced motion on")
		Game.settings.set_value(&"reduce_flashing", mode == "with reduce flashing on")
		p.chain.lose()
		p.chain.add_hit()
		p.chain.add_hit()
		await frames(POP_TICKS + 2)
		var before := _number_box()
		get_tree().paused = mode == "while the tree is paused"
		if mode == "in a x0.05 hitstop":
			Game.clock.request(&"hitstop", 0.05, 1.0)
		await get_tree().physics_frame
		p.chain.add_hit()  # the third link: tick 0, and the step to 26 px
		var tops := [_number_box()[0]]
		var caps := [_number_box()[1]]
		for i in 8:
			await get_tree().physics_frame
			tops.append(_number_box()[0])
			caps.append(_number_box()[1])
		var slowed := mode != "in a x0.05 hitstop" or Engine.time_scale < 0.1
		get_tree().paused = false
		Game.clock.clear()
		check(before == [VALUE_TOP, 18, 444, 455] and p.chain.count == 3 and slowed, "(premise, %s) 2 links: the 24 px `2` at rest on y 24, then a third link (got %s)" % [mode, before])
		check(tops == want_tops, "%s a link moves the number up %d px for %d ticks, then back: its top on the hit and the 8 ticks after it %s (got %s)" % [mode, POP_PX, POP_TICKS, want_tops, tops])
		check(caps.all(func(h: int) -> bool: return h == 20), "...and the 26 px size is there from the pop's first tick (cap heights %s)" % [caps])
	Game.settings.set_value(&"reduced_motion", false)
	Game.settings.set_value(&"reduce_flashing", false)
	# A drop: a Flare Toss from 8 links to 4 crosses the step at 6 downward, with no pop.
	for i in 5:
		p.chain.add_hit()
	await frames(POP_TICKS + 2)
	check(p.chain.count == 8 and _eq(_px(_number().shapes()), _want_number(8, VALUE_TOP)), "(premise) 8 links at rest: the 28 px `8`")
	await get_tree().physics_frame
	p.chain.toss_flare()
	var drop_tops := [_number_box()[0]]
	for i in 6:
		await get_tree().physics_frame
		drop_tops.append(_number_box()[0])
	check(p.chain.count == 4 and drop_tops.all(func(y: int) -> bool: return y == VALUE_TOP) and _eq(_px(_number().shapes()), _want_number(4, VALUE_TOP)),
			"a Flare Toss from 8 shows 4 at once, at the smaller 26 px size, with no pop (tops %s)" % [drop_tops])
	# A drop during a pop ends none: a link, a toss on the next tick, and the pop still lasts its 4 ticks.
	await get_tree().physics_frame
	p.chain.add_hit()  # 5 links, tick 0
	var mixed := [_number_box()[0]]
	await get_tree().physics_frame
	mixed.append(_number_box()[0])  # tick 0's picture
	p.chain.toss_flare()  # tick 1: 5 -> 2
	mixed.append(_number_box()[0])
	for i in 5:
		await get_tree().physics_frame
		mixed.append(_number_box()[0])
	check(p.chain.count == 2 and mixed == [up, up, up, up, up, up, VALUE_TOP, VALUE_TOP] and _eq(_px(_number().shapes()), _want_number(2, VALUE_TOP)),
			"a drop during a pop does not end it: a link, a toss one tick later, and the number is back on y 24 four ticks after the link (tops %s)" % [mixed])
	await _free_world()


# --- AC7: the meter ---------------------------------------------------------------------------------

func test_meter() -> void:
	await _boot(FALL)
	var p := _p()
	p.set_physics_process(false)
	_bad = 0
	var wrong := []
	var outside := 0
	for n: int in [0, 1, 2, 12, 20]:
		while p.chain.count < n:
			p.chain.add_hit()
		var got := _meter_read(n)
		if p.chain.count != n or not _eq(got.still, _want_meter(n)) or not got.falling.is_empty() or got.twice != 0 or _meter().lit() != n:
			wrong.append(n)
		for s: Dictionary in _meter().shapes():
			var r: Rect2 = s.rect
			outside += 1 if r.position.x < USABLE[0] or r.end.x - 1 > USABLE[1] else 0
	check(wrong.is_empty(), "at 0, 1, 2, 12 and 20 links the meter is 20 segments of 12 x 6 at x 444-455, segment n's top at y 258 - 9 (n - 1): the first `count` filled amber, the others 1 px outlines in the EMPTY role #%s, lit() the count, no pixel twice (wrong at %s)" % [_role("empty"), wrong])
	check(HudMeter.segment(1) == Rect2(444, 258, 12, 6) and HudMeter.segment(20) == Rect2(444, 87, 12, 6), "HudMeter.segment(): segment 1 covers x 444-455, y 258-263 and segment 20 y 87-92 (got %s and %s)" % [HudMeter.segment(1), HudMeter.segment(20)])
	check(outside == 0 and _bad == 0, "...no rect outside x 421-478, every one a whole-pixel rect (%d outside, %d bad)" % [outside, _bad])
	var notch := _rect(NOTCH.position.x, NOTCH.position.y, NOTCH.size.x, NOTCH.size.y)
	var at_20 := _px(_meter().shapes())
	p.chain.lose()
	await frames(FALL_TICKS + 2)
	var at_0 := _px(_meter().shapes())
	check(notch.keys().all(func(at: Vector2i) -> bool: return at_20.get(at) == _role("label") and at_0.get(at) == _role("label")),
			"the flare notch: 3 x 6 at x 458-460, y 249-254, beside segment 2, in the LABEL role #%s at 20 links and at 0" % _role("label"))
	await _free_world()


## What the meter does when links go (D4): a hit that breaks the chain and a death make the lit
## segments fall and fade for 18 ticks; a landing and a Snuff empty it at once with no fall; a
## Flare Toss drops it at once.
func test_fall() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	p.set_physics_process(false)
	for cause: String in ["a hit that breaks a chain of 6", "a death at 6 links"]:
		p = _p()
		p.set_physics_process(false)
		for i in 6:
			p.chain.add_hit()
		check(p.chain.count == 6 and _eq(_meter_read(6).still, _want_meter(6)), "(premise, %s) 6 segments lit" % cause)
		var lives := _spawned.size()
		await get_tree().physics_frame
		if cause.begins_with("a hit"):
			p.chain.break_by_hit()
		else:
			p.die()
		var bad_ticks := []
		var alphas := []
		var still_ok := _eq(_meter_read(0).still, _want_meter(0))  # on the very call: 20 outlines
		for k in range(1, FALL_TICKS + 4):
			await get_tree().physics_frame
			var t := k - 1  # the picture read now is tick t's
			var got := _meter_read(0)
			still_ok = still_ok and _eq(got.still, _want_meter(0))
			if t >= FALL_TICKS:
				if not got.falling.is_empty():
					bad_ticks.append(t)
				continue
			@warning_ignore("integer_division")
			var drop := t * t / FALL_DIV
			var rects: Array = got.falling.map(func(f: Dictionary) -> Rect2: return f.rect)
			var want: Array = range(1, 7).map(func(n: int) -> Rect2: return Rect2(_seg_at(n).x, _seg_at(n).y + drop, SEG.x, SEG.y))
			var alpha: float = got.falling[0].alpha if not got.falling.is_empty() else -1.0
			alphas.append(alpha)
			if rects != want or not got.falling.all(func(f: Dictionary) -> bool: return is_equal_approx(f.alpha, 1.0 - float(t) / FALL_TICKS)):
				bad_ticks.append(t)
		var rises := 0
		for i in range(1, alphas.size()):
			rises += 1 if alphas[i] >= alphas[i - 1] else 0
		check(bad_ticks.is_empty() and alphas.size() == FALL_TICKS, "%s: its 6 segments are drawn again as filled amber rects t * t / 12 px lower at alpha 1 - t / 18 on each of the %d ticks, and gone on the next (wrong ticks %s)" % [cause, FALL_TICKS, bad_ticks])
		check(rises == 0 and is_equal_approx(alphas[0], 1.0) and alphas[-1] > 0.0, "...the alpha only falls, from 1.0 (alphas %s)" % [alphas.map(func(a: float) -> String: return "%.2f" % a)])
		check(still_ok, "...and under them the meter is 20 outlines from the break's own tick on")
		if not cause.begins_with("a hit"):
			check(await Respawn.skip(_world) and _spawned.size() > lives, "(premise) the respawn came")
			await frames(2)
	# A new chain during a fall lights its segments under the falling ones; a second break starts
	# the fall again with the new ones.
	p = _p()
	p.set_physics_process(false)
	for i in 6:
		p.chain.add_hit()
	await get_tree().physics_frame
	p.chain.break_by_hit()
	await frames(7)  # tick 6's picture
	p.chain.add_hit()
	p.chain.add_hit()
	var under := _meter_read(2)
	check(_eq(under.still, _want_meter(2)) and under.falling.size() == 6, "two new links during a fall are lit at once under the 6 falling segments (falling %d)" % under.falling.size())
	p.chain.break_by_hit()
	var again := _meter_read(0)
	check(_eq(again.still, _want_meter(0)) and again.falling.map(func(f: Dictionary) -> Rect2: return f.rect) == [Rect2(444, 258, 12, 6), Rect2(444, 249, 12, 6)] and again.falling.all(func(f: Dictionary) -> bool: return f.alpha == 1.0),
			"...and a second break restarts the fall with those 2, at their own places and full alpha (falling %s)" % [again.falling])
	await frames(FALL_TICKS + 2)
	# A safe end inside a hit's fall (code review of 1.26): a hit breaks 6, one new link, then a
	# safe end 5 ticks in (a landing, a Snuff). The safe end has no fall of its own, and the hit's
	# goes on: DESIGN, "a new chain during a fall lights its segments under the falling ones".
	for i in 6:
		p.chain.add_hit()
	await get_tree().physics_frame
	p.chain.break_by_hit()
	await frames(5)  # tick 4's picture
	p.chain.add_hit()
	p.chain.break_chain()
	var kept := _meter_read(0)
	var kept_rects: Array = kept.falling.map(func(f: Dictionary) -> Rect2: return f.rect)
	var want_kept: Array = range(1, 7).map(func(n: int) -> Rect2: return Rect2(_seg_at(n).x, _seg_at(n).y + 1, SEG.x, SEG.y))  # 4 * 4 / 12 = 1 px
	check(_eq(kept.still, _want_meter(0)) and kept_rects == want_kept, "a safe end 5 ticks into a hit's fall leaves it falling: the hit's 6 segments where tick 4 drew them, and no seventh (falling %s)" % [kept_rects])
	await frames(1)
	var kept_next := _meter_read(0)
	check(kept_next.falling.size() == 6 and kept_next.falling[0].rect == Rect2(_seg_at(1).x, _seg_at(1).y + 2, SEG.x, SEG.y) and kept_next.falling.all(func(f: Dictionary) -> bool: return is_equal_approx(f.alpha, 1.0 - 5.0 / FALL_TICKS)),
			"...it goes on from its own tick, the 5th: 2 px lower at alpha 1 - 5 / 18 (falling %s)" % [kept_next.falling])
	await frames(FALL_TICKS - 5)
	check(_meter_read(0).falling.is_empty(), "...and is gone after its own 18 ticks")
	# Safe ends: no fall. A real landing, then a Snuff.
	for i in 6:
		p.chain.add_hit()
	p.set_physics_process(true)  # standing on P's ledge: the floor tick banks
	await frames(1)
	var landed := _meter_read(0)
	check(p.is_on_floor() and p.chain.count == 0 and _eq(landed.still, _want_meter(0)) and landed.falling.is_empty(), "a landing with 6 links empties the meter at once: 20 outlines on that tick and nothing falls (falling %d)" % landed.falling.size())
	p.set_physics_process(false)
	for i in 6:
		p.chain.add_hit()
	p.chain.set_snuffed(true)
	var snuffed := _meter_read(0)
	p.chain.set_snuffed(false)
	check(p.chain.count == 0 and _eq(snuffed.still, _want_meter(0)) and snuffed.falling.is_empty(), "a Snuff with 6 links does the same: 20 outlines, nothing falls (falling %d)" % snuffed.falling.size())
	# A Flare Toss from 8: the spent segments are outlines at once.
	for i in 8:
		p.chain.add_hit()
	p.chain.toss_flare()
	var tossed := _meter_read(4)
	check(p.chain.count == 4 and _eq(tossed.still, _want_meter(4)) and tossed.falling.is_empty() and _meter().lit() == 4, "a Flare Toss from 8 leaves 4 lit at once, and nothing falls")
	await _free_world()


# --- AC7, AC8: the cling grace bar and the cue --------------------------------------------------------

## A landing (the grace refills on the floor), then a fall beside the wall at `x` with `links`
## links and Jump held. True once the player clings.
func _start_cling(x: float, links: int) -> bool:
	_release_all()
	await frames(2)  # a cling still held from the case before ends here, with its kick off the wall
	_place(Vector2(FALL_X, STAND_Y))
	var landed: bool = await _until(func() -> bool: return _p().is_on_floor(), 20)
	await frames(1)
	check(landed and _p().chain.cling_fraction() == 1.0, "(premise) a landing refills the grace: fraction 1.0 (got %.2f)" % _p().chain.cling_fraction())
	_place(Vector2(x, 80.0))
	await frames(8)  # falling, coyote spent: the Jump below can only cling
	for i in links:
		_p().chain.add_hit()
	Input.action_press("jump")
	return await _until(func() -> bool: return _p().cling_side() != 0, 20)


## One tick of a cling as the HUD shows it: the grace's fraction, the bar and the cue.
func _cling_row(side: int) -> Dictionary:
	return {fraction = _p().chain.cling_fraction(), count = _p().chain.count, bar = _bar(), cue = _cue_px(side), clinging = _p().cling_side() == side}


## The rows that break D9's one rounding rule: the bar is ceil(full x fraction) with full =
## 9 x links - 3, the cue ceil(8 x fraction).
func _off_rule(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool:
		return r.bar != ceili((PITCH * r.count - (PITCH - SEG.y)) * r.fraction) or r.cue != ceili(CUE.y * r.fraction))


func test_grace() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	check(_bar() == 0 and _cue_px(1) == 0 and not _cue().visible, "standing with no chain: no grace bar and no cue")
	# 1. A cling with 6 links, held until the grace runs out and the chain banks.
	var clung: bool = await _start_cling(WALL_R, 6)
	check(clung and p.cling_side() == 1 and p.chain.count == 6 and p.chain.clinging, "(premise) clinging to the right wall with 6 links")
	var rows: Array = []
	var paused_rows: Array = []
	var zone_ok := false
	for tick in 120:
		rows.append(_cling_row(1))
		if p.chain.count == 0:
			break
		if tick == 10:
			# A change of zone mid-cling: the bar and the cue take the new zone's roles.
			Game.palette.set_zone(&"umber")
			_zone = &"umber"
			var r := _cling_row(1)
			zone_ok = r.bar > 0 and r.cue > 0 and _eq(_meter_read(6).still, _want_meter(6, r.bar))
			Game.palette.set_zone(&"violet")
			_zone = &"violet"
		if tick == 20:
			# A pause: the Player's tick stops, so the grace and the bar stand still.
			get_tree().paused = true
			for i in 10:
				await get_tree().physics_frame
				paused_rows.append(_cling_row(1))
			get_tree().paused = false
		await get_tree().physics_frame
	var live := rows.filter(func(r: Dictionary) -> bool: return r.count == 6)
	var falls := 0
	for i in range(1, live.size()):
		falls += 1 if live[i].fraction < live[i - 1].fraction else 0
	check(live.size() >= 55 and live.size() <= 62 and falls == live.size() - 1, "(premise) the cling drains the grace on every tick for about a second, %d ticks, then the chain banks" % live.size())
	check(_off_rule(live).is_empty() and live.all(func(r: Dictionary) -> bool: return r.clinging and r.bar >= 1 and r.cue >= 1),
			"on every tick of the cling the bar is ceil(51 x fraction) px (x 440-441, bottom y 263, HP role) and the cue ceil(8 x fraction) px, each at least 1 px to the end (off the rule on %d ticks)" % _off_rule(live).size())
	check(live[0].bar == 51 and live[0].cue == 8 and live[-1].bar == 1 and live[-1].cue == 1, "...from the lit stack's full 51 px and the cue's 8 px on its first tick down to 1 px each on its last (got %d and %d, then %d and %d)" % [live[0].bar, live[0].cue, live[-1].bar, live[-1].cue])
	check(_eq(_meter_read(0).still, _want_meter(0)) and rows[-1].count == 0 and rows[-1].bar == 0 and rows[-1].cue == 0 and not _cue().visible,
			"on the tick the chain banks both are gone: the meter is 20 outlines and no bar, the cue hidden")
	check(zone_ok, "a change of zone mid-cling: the bar and the cue are drawn in the new zone's HP and SURFACE roles at once")
	check(paused_rows.size() == 10 and paused_rows.all(func(r: Dictionary) -> bool: return r.fraction == paused_rows[0].fraction and r.bar == paused_rows[0].bar and r.cue == paused_rows[0].cue and r.bar > 0),
			"while the tree is paused the bar and the cue stand still: the grace is counted on the Player's tick (10 ticks at %d px)" % (paused_rows[0].bar if not paused_rows.is_empty() else -1))
	# 2. The cling goes on with no chain: nothing shows.
	var bare: Array = []
	for i in 6:
		await get_tree().physics_frame
		bare.append(_cling_row(1))
	check(bare.all(func(r: Dictionary) -> bool: return r.clinging and r.count == 0 and r.bar == 0 and r.cue == 0) and not _cue().visible,
			"after the grace runs out the cling goes on with nothing shown: no bar, no cue (chain 0: nothing to lose)")
	# 3. A cling with no chain from its start shows nothing either.
	clung = await _start_cling(WALL_R, 0)
	var none: Array = []
	for i in 10:
		none.append(_cling_row(1))
		await get_tree().physics_frame
	check(clung and none.all(func(r: Dictionary) -> bool: return r.clinging and r.fraction > 0.0 and r.bar == 0 and r.cue == 0),
			"a cling at chain 0 shows neither, with the grace still draining (fraction %.2f)" % none[-1].fraction)
	# 4. A second cling on the same chain starts below full: 1.0 s per chain, not per cling.
	clung = await _start_cling(WALL_R, 6)
	await frames(20)
	var first_end := _cling_row(1)
	Input.action_press("move_down")  # Down drops off the wall, and no cling starts while it is held
	await frames(2)
	var dropped := p.cling_side() == 0 and p.chain.count == 6 and _bar() == 0 and _cue_px(1) == 0
	Input.action_release("move_down")
	var again: bool = await _until(func() -> bool: return p.cling_side() == 1, 10)
	var second := _cling_row(1)
	check(clung and dropped and again and second.count == 6, "(premise) a cling of 20 ticks, a drop with Down (no bar, no cue while off the wall), and a second cling on the same 6 links")
	check(second.fraction < first_end.fraction and second.fraction < 0.7 and second.bar < 51 and _off_rule([second]).is_empty(),
			"the second cling starts with the grace that is left, not full: %d px of 51 at fraction %.2f (the first ended at %.2f)" % [second.bar, second.fraction, first_end.fraction])
	# 5. A pogo hit refills it: the next cling starts full, on the longer chain.
	_release_all()
	await frames(1)
	p._on_pogo_hit(false)  # as a counted swing calls it; quiet: this case is not about the burst
	Game.clock.clear()
	_place(Vector2(WALL_R, p.global_position.y))
	Input.action_press("jump")
	var third: bool = await _until(func() -> bool: return p.cling_side() == 1, 20)
	var full := _cling_row(1)
	check(third and full.count == 7 and full.fraction > 0.95 and full.bar >= PITCH * 7 - 3 - 1 and full.cue == CUE.y and _off_rule([full]).is_empty(),
			"after a pogo hit the next cling starts full, on the longer chain: one tick in, 59 of the 60 px beside 7 lit segments, the cue 8 px (got %d px, %d px, fraction %.3f)" % [full.bar, full.cue, full.fraction])
	await _free_world()


## AC8: the cue's rects for a wall on each side, and what it is in the tree.
func test_cue_sides() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	var cue := _cue()
	check(cue.get_parent() == p and cue.get_index() == p.get_node("Sprite").get_index() + 1 and cue.position == Vector2.ZERO and cue.material == Fx.unshaded(),
			"the cue is the Player's child right after Sprite, at the origin, drawn with Fx.unshaded() (it must read in the dark)")
	check(cue.find_children("*", "PointLight2D", true, false).is_empty() and not cue.is_in_group(&"light_source") and cue.get_child_count() == 0,
			"...not a light and no LightSource: a predator senses nothing of it")
	check(Game.palette.changed.get_connections().any(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == cue), "...and it redraws on Game.palette.changed")
	var sprite := p.get_node("Sprite") as Sprite2D
	check(sprite.position == Vector2.ZERO and sprite.get_rect() == Rect2(-SPRITE_HALF.x, -SPRITE_HALF.y, 2 * SPRITE_HALF.x, 2 * SPRITE_HALF.y),
			"(premise) the sprite the cue stands beside is %d x %d, centred on the player: the rects below are measured from the scene's sprite, not from a copy of the cue's numbers (got %s)" % [2 * SPRITE_HALF.x, 2 * SPRITE_HALF.y, sprite.get_rect()])
	for side: int in [1, -1]:
		var clung: bool = await _start_cling(WALL_R if side > 0 else WALL_L, 4)
		await frames(3)
		var px := _cue_px(side)
		var shapes := cue.shapes()
		var x := -12 if side > 0 else 10
		var where := "x -12 to -11, left of the sprite" if side > 0 else "x 10 to 11, right of the sprite"
		check(clung and p.cling_side() == side and px > 0 and px == ceili(CUE.y * p.chain.cling_fraction()), "(premise) clinging to the %s wall with 4 links, the cue %d px" % ["right" if side > 0 else "left", px])
		check(shapes.size() == 3 and shapes[0].rect == Rect2(x - 1, -12, 4, 8) and shapes[1].rect == Rect2(x, -13, 2, 10) and shapes[2].rect == Rect2(x, -4 - px, 2, px),
				"a wall on the %s: the outline is two rects around %s (four sides, no corners), top level with the sprite's head (y -12), and the fill drains from the top down to y -5 (got %s)" % ["right" if side > 0 else "left", where, shapes.map(func(s: Dictionary) -> Rect2: return s.rect)])
		check(_cue_px(-side) == -1, "...and it is not on the wall's side (the same picture read for a wall on the other side does not match)")
		_release_all()
		await frames(2)
		check(p.cling_side() == 0 and not cue.visible and cue.shapes().is_empty(), "...and off the wall it is hidden")
	await _free_world()


# --- AC2, AC3, AC4: a safe end shows the bank ---------------------------------------------------------

## A real landing with 4 links: the popup, the sparks and the bloom, chain_banked and World's relay.
## AC7, AC8: the grace bar and the cue redraw only when their picture changes. A cling with one
## link: at a full grace the bar is 6 px and the cue 8 px, so over the cling's 60 ticks the meter
## redraws once per height of the bar and the cue once per height of its own, never every tick;
## with the chain banked and the cling going on bare, neither redraws at all.
func test_cling_redraws() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	_meter().draw.connect(_count_draw.bind("meter"))
	_cue().draw.connect(_count_draw.bind("cue"))
	var clung: bool = await _start_cling(WALL_R, 1)
	_draws.clear()
	var bars := {}
	var cues := {}
	var ticks := 0
	while p.chain.count == 1 and ticks < 120:
		var r := _cling_row(1)
		bars[r.bar] = true
		cues[r.cue] = true
		await get_tree().physics_frame
		ticks += 1
	await frames(2)
	var meter_draws: int = _draws.get("meter", 0)
	var cue_draws: int = _draws.get("cue", 0)
	check(clung and ticks >= 50 and bars.size() == 6 and cues.size() == 8, "(premise) a cling with 1 link drains for about a second: the bar passes 6 heights and the cue 8 (%d ticks, %d and %d)" % [ticks, bars.size(), cues.size()])
	# The first height may have been drawn before the count began; the bank's tick redraws the meter once more.
	check(meter_draws >= bars.size() - 1 and meter_draws <= bars.size() + 1, "over that cling the meter redraws once per height of the grace bar and once for the bank, not every tick (%d redraws over %d ticks)" % [meter_draws, ticks])
	check(cue_draws >= cues.size() - 1 and cue_draws <= cues.size(), "...and the cue once per height of its own (%d redraws)" % cue_draws)
	_draws.clear()
	await frames(30)
	check(p.cling_side() == 1 and p.chain.count == 0 and _draws.is_empty(), "...and with the chain banked and the cling going on, neither redraws (got %s)" % [_draws])
	await _free_world()


func test_bank() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	var watch := AirWatch.new()
	watch.embers = _embers()
	_world.get_node("UI").add_child(watch)  # the last child: it ticks after Gutters
	_place(Vector2(FALL_X, 300.0))
	await frames(2)
	for i in 4:
		p.chain.add_hit()
	_fx_new()
	check(not p.is_on_floor() and p.chain.count == 4 and p.chain.held == 10 and _banks.is_empty(), "(premise) falling with 4 links holding 10, no bank yet")
	var banked: bool = await _until(func() -> bool: return not _banks.is_empty(), 60)
	await frames(1)
	var fx := _fx_new()
	check(banked and _banks.size() == 1 and p.is_on_floor(), "(premise) the landing banks once")
	if not banked:
		await _free_world()
		return
	var b: Dictionary = _banks[0]
	check(b.links == 4 and b.embers == 10 and b.text == "x4 +10" and fx.labels == ["x4 +10"], "a landing with 4 links holding 10 emits chain_banked(4, 10, at) and shows one Label reading 'x4 +10' (DESIGN: x{links} +{embers}; got %d, %d, labels %s)" % [b.links, b.embers, fx.labels])
	var width: float = TextStyle.font().get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	check(b.at == Vector2(b.pos.x, b.sprite_top - POPUP_LIFT) and b.label_pos == b.label_pos.round() and absf(b.label_pos.x + width * 0.5 - b.pos.x) <= 1.0 and b.label_pos.y + CAP_TOP + CAP == roundf(b.sprite_top - POPUP_LIFT),
			"...its cap bottom %d px over the sprite's top and its %d px of text centred on the player, on whole pixels (Label at %s, player at %s, sprite top y %.1f)" % [POPUP_LIFT, width, b.label_pos, b.pos, b.sprite_top])
	check((b.label as Label).label_settings == TextStyle.play_text(Color(AMBER), Color(_role("surface"))) and (b.label as Label).get_parent() == _room(),
			"...in chain-amber play_text outlined in the zone's surface, a child of the room (AR23)")
	check(fx.sparks == [BANK_SPARKS] and fx.blooms == 1 and p.last_burst_frame == b.frame, "...with %d sparks and one bloom, asked at the end of that tick, which is the burst's stamp (sparks %s, blooms %d, last_burst_frame %d, bank at %d)" % [BANK_SPARKS, fx.sparks, fx.blooms, p.last_burst_frame, b.frame])
	var f: Dictionary = _flown[0] if _flown.size() == 1 else {}
	check(not f.is_empty() and f.amount == 10 and f.frame == b.frame and f.at_view == Vector2(GUTTER, 0) + b.at - f.play,
			"...and World.embers_banked(10, at_view) fires once on the same tick, at_view the popup's place in the 480 x 270 view: one gutter in from the play area's corner (got %s)" % [_flown])
	# Probed on 4.7.2 (Risks, a): the Player's signal, relayed by World, reaches Gutters before the
	# UI layer's tick of the same frame, so the flight's first ember is in the air on the bank's tick.
	var at_bank: Dictionary = watch.rows.get(b.frame, {})
	check(at_bank.get("air") == 10 and at_bank.get("flying") == EMBER.size(), "...which Gutters has heard before its own tick of that frame: 10 in the air and the first ember drawn on the bank's tick (got %s)" % [at_bank])
	# The popup lives 0.6 s.
	await frames(roundi(0.4 * TICKS))
	var mid_alive := is_instance_valid(b.label)
	await frames(roundi(0.35 * TICKS))
	check(mid_alive and not is_instance_valid(b.label), "...and the popup is gone %.1f s later (there 0.4 s in, freed by 0.75 s)" % POPUP_S)
	watch.queue_free()
	# A toss, then a landing: the popup shows the landing's own amount, never the toss's share.
	_place(Vector2(FALL_X, 300.0))
	await frames(2)
	_banks.clear()
	for i in 5:
		p.chain.add_hit()
	_fx_new()
	var carried_was := Game.dive.carried
	p.chain.toss_flare()
	var after_toss := _fx_new()
	# From 5 links holding 15 the toss spends 3 and banks 9, and 2 links holding 6 are left: the
	# two amounts differ, so a popup showing the toss's share would read +9 (code review of 1.26:
	# a toss from 8 banked 18 and left 18).
	check(p.chain.count == 2 and p.chain.held == 6 and Game.dive.carried - carried_was == 9 and after_toss.labels.is_empty() and _banks.is_empty(), "(premise) a toss from 5 banks its share of 9 with no popup and leaves 2 links holding 6")
	banked = await _until(func() -> bool: return not _banks.is_empty(), 60)
	check(banked and _banks[0].links == 2 and _banks[0].embers == 6 and _banks[0].text == "x2 +6", "the landing after a toss shows its own bank, 'x2 +6', never the toss's 9 (got '%s')" % (_banks[0].text if banked else ""))
	# Reduce flashing: 6 sparks at half alpha, no bloom. The gate is open again by now.
	await frames(_gap + 2)
	Game.settings.set_value(&"reduce_flashing", true)
	_place(Vector2(FALL_X, 300.0))
	await frames(2)
	_banks.clear()
	p.chain.add_hit()
	_fx_new()
	banked = await _until(func() -> bool: return not _banks.is_empty(), 60)
	await frames(1)
	var sparks: Array = _room().find_children("*", "CPUParticles2D", true, false).filter(func(n: CPUParticles2D) -> bool: return not _seen.has(n.get_instance_id()))
	fx = _fx_new()
	check(banked and fx.sparks == [BANK_SPARKS_REDUCED] and fx.blooms == 0 and fx.labels == ["x1 +1"] and sparks.size() == 1 and (sparks[0] as CPUParticles2D).color.a == 0.5,
			"under reduce flashing a bank plays %d sparks at half alpha and no bloom, and its popup is whole (sparks %s, blooms %d, labels %s)" % [BANK_SPARKS_REDUCED, fx.sparks, fx.blooms, fx.labels])
	Game.settings.set_value(&"reduce_flashing", false)
	await _free_world()


## One counted pogo hit that kills `target`: the player is put over it and Attack pressed. The
## hit's physics frame, or -1.
func _pogo_kill(target: Crawler) -> int:
	var had := _hits.size()
	_place(target.global_position + OVER)
	await frames(2)
	Input.action_press("attack")
	await _until(func() -> bool: return _hits.size() > had, 12)
	Input.action_release("attack")
	return _hits[-1] if _hits.size() > had else -1


## D7: the bank's sparks share the hit burst's gate and its one stamp, in both directions.
func test_bank_gate() -> void:
	await _boot(FALL)
	var p := _p()
	var singles := _hoverers()
	check(singles.size() == 9, "(premise) nine hoverers held still (got %d)" % singles.size())
	if singles.size() != 9:
		await _free_world()
		return
	# 1. A bank inside 20 ticks of a hit's burst: the popup, and no sparks.
	_place(Vector2(FALL_X, 40.0))
	await frames(_gap + 4)
	_fx_new()
	var hit: int = await _pogo_kill(singles[2])
	var hit_fx := _fx_new()
	check(hit > 0 and _bursts == [hit] and hit_fx.sparks == [KILL_SPARKS] and hit_fx.labels.is_empty() and p.last_burst_frame == hit and p.chain.count == 1,
			"(premise) a counted pogo hit that kills plays its burst: %d sparks and hit_burst, and no popup over the hit (Q2; sparks %s, labels %s)" % [KILL_SPARKS, hit_fx.sparks, hit_fx.labels])
	await frames(8)
	p.chain.set_snuffed(true)  # a Snuff 8 ticks after the hit: a safe end
	p.chain.set_snuffed(false)
	await frames(3)
	var bank_fx := _fx_new()
	var b: Dictionary = _banks[-1] if not _banks.is_empty() else {}
	check(not b.is_empty() and b.frame - hit < _gap and b.frame - hit > 0 and bank_fx.labels == ["x1 +1"], "(premise) the bank comes %d ticks after the hit's burst, under the gap's %d, and shows its popup" % [b.get("frame", 0) - hit, _gap])
	check(bank_fx.sparks.is_empty() and bank_fx.blooms == 0 and p.last_burst_frame == hit, "a bank inside %d ticks of a hit's burst is whole and has no sparks and no bloom, and does not move the stamp (sparks %s, blooms %d)" % [_gap, bank_fx.sparks, bank_fx.blooms])
	# 2. The other way: a kill 10 ticks after a bank's sparks is whole and quiet.
	_place(Vector2(FALL_X, 40.0))
	await frames(_gap + 4)
	p.chain.add_hit()
	p.chain.add_hit()
	_banks.clear()
	_bursts.clear()
	_fx_new()
	await get_tree().physics_frame
	p.chain.break_chain()  # a safe end from outside the Player's tick: its sparks play at the end of the next one
	await frames(2)
	bank_fx = _fx_new()
	var spark_frame := p.last_burst_frame
	check(_banks.size() == 1 and bank_fx.sparks == [BANK_SPARKS] and bank_fx.blooms == 1 and spark_frame >= _banks[0].frame, "(premise) a bank with the gate open plays its %d sparks and stamps the gate (sparks %s)" % [BANK_SPARKS, bank_fx.sparks])
	await frames(5)
	var target: Crawler = singles[5]
	var target_id := target.get_instance_id()
	hit = await _pogo_kill(target)
	await frames(1)
	hit_fx = _fx_new()
	check(hit > 0 and hit - spark_frame < _gap and hit - spark_frame > 0 and p.chain.count == 1 and (not is_instance_id_valid(target_id) or (instance_from_id(target_id) as Node).is_queued_for_deletion()),
			"(premise) a counted pogo hit kills %d ticks after the bank's sparks, under the gap's %d, and is whole: a link, the hoverer gone" % [hit - spark_frame, _gap])
	check(hit_fx.sparks.is_empty() and _bursts.is_empty() and p.last_burst_frame == spark_frame, "a kill inside %d ticks after a bank's sparks plays none, and hit_burst stays quiet: one gate, one stamp (sparks %s, hit_burst at %s)" % [_gap, hit_fx.sparks, _bursts])
	await _free_world()


## D7: on the tick a swing kills as the player lands, the kill is asked first and keeps its
## sparks, and that tick's bank has none. The swing starts on the landing tick itself: a pogo by
## the tick's start (still airborne), a slash by its end (on the floor), so nothing counts and
## nothing bounces. The body it kills lies under the floor's surface, inside the pogo box's reach.
func test_landing_kill() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	# A dry run of the same fall: after how many ticks does it land?
	_place(Vector2(FALL_X, 300.0))
	var ticks := 0
	for i in 60:
		await get_tree().physics_frame
		ticks += 1
		if p.is_on_floor():
			break
	check(p.is_on_floor() and ticks > 4, "(premise) the fall from y 300 lands in %d ticks" % ticks)
	await frames(_gap + 4)
	var kills: Array[int] = []
	var dummy := Dummy.new()
	dummy.kills = kills
	dummy.position = Vector2(FALL_X, 378.0)  # 10 px under the floor's top (y 368): no crawler could stand there
	_room().add_child(dummy)
	_banks.clear()
	_place(Vector2(FALL_X, 300.0))
	for i in 3:
		p.chain.add_hit()
	_fx_new()
	# What the dry run read after its `ticks`-th await was the picture of tick `ticks - 1`: the
	# landing tick. Input.action_press() is "just pressed" on the tick after the one it is made
	# in (probed on 4.7.2: Input.is_action_just_pressed() is false right after it, in the same
	# physics frame), so the press is made one tick before the landing's.
	await frames(ticks - 2)
	Input.action_press("attack")
	await frames(1)
	var airborne := not p.is_on_floor() and _banks.is_empty() and p._swing_left <= 0.0
	await frames(1)
	Input.action_release("attack")
	await frames(1)
	var fx := _fx_new()
	var b: Dictionary = _banks[0] if _banks.size() == 1 else {}
	check(airborne and not b.is_empty() and kills == [b.frame] and p.is_on_floor() and _hits.is_empty(),
			"(premise) one tick before the landing the player is still falling with no swing; the swing starts and kills on the very tick the player lands and banks, with no counted hit (bank at %s, kill at %s)" % [b.get("frame"), kills])
	check(fx.sparks == [KILL_SPARKS] and fx.blooms == 0 and fx.labels == ["x3 +6"] and p.last_burst_frame == b.get("frame"),
			"the kill plays its %d sparks and the bank plays none: no second burst and no bloom on that tick, and the bank's popup is whole (sparks %s, blooms %d, labels %s)" % [KILL_SPARKS, fx.sparks, fx.blooms, fx.labels])
	await _free_world()


## Code review of 1.26 (sonlm, 2026-12-10): a bank on the tick the player dies shows nothing. The
## landing banks the chain, and a lethal touch later in that same tick kills (the contact poll runs
## after the landing break): no popup, no chain_banked, no flight, no sparks. The embers did bank
## (Story 1.19 D3: a hit on an escape tick finds the chain already banked), so the death's cost
## takes them as carried embers. AC2's "a dead player plays none", for the whole bank.
func test_bank_on_death_tick() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	var p := _p()
	_place(Vector2(FALL_X, 300.0))
	await frames(2)
	for i in 4:
		p.chain.add_hit()
	_banks.clear()
	_flown.clear()
	_fx_new()
	# The Player's own handler is connected first (in its _ready()), so this one runs after it and
	# still inside the landing's break_chain(): the place in the tick where a contact hit kills.
	var ended_at: Array[int] = []
	var kill := func(_links: int, _by_hit: bool) -> void:
		ended_at.append(Engine.get_physics_frames())
		p.die()
	p.chain.ended.connect(kill, CONNECT_ONE_SHOT)
	var died: bool = await _until(func() -> bool: return p.is_dead, 60)
	var row := _carried_text()
	var air := _embers().in_flight()
	await frames(3)
	var fx := _fx_new()
	check(died and ended_at.size() == 1 and Game.slot.has_cache() and Game.slot.cache_amount == 10 and Game.dive.carried == 0,
			"(premise) the landing banked the 10 and the player died later in that tick: on Normal the 10 lie in the cache")
	check(_banks.is_empty() and _flown.is_empty() and fx.labels.is_empty() and fx.sparks.is_empty() and fx.blooms == 0,
			"a bank on the tick the player dies shows nothing: no popup, no sparks, no bloom, no chain_banked, no embers_banked (labels %s, sparks %s, banks %d)" % [fx.labels, fx.sparks, _banks.size()])
	check(air == 0 and row == "0", "...nothing flies, and the carried row is the true 0 on that tick (got '%s', %d in the air)" % [row, air])
	await _free_world()


# --- AC9: banked embers fly into the carried row ------------------------------------------------------

## Every pixel the flying embers must cover at tick `t` of a bank of `k` embers that left `from`:
## ember i leaves at tick 3 i and is in the air for 18 ticks, drawn as the 5 x 5 ember centred on
## from.lerp(target, u x u), u = ticks in the air / 18, on whole pixels.
func _want_flying(from: Vector2, t: int, k: int, target := CARRIED_CENTRE) -> Dictionary:
	var out := {}
	for i in k:
		var left := FLY_STAGGER * i
		if t < left or t >= left + FLY_TICKS:
			continue
		var u := float(t - left) / FLY_TICKS
		var at := (from.lerp(target, u * u) - Vector2(EMBER.size(), EMBER.size()) * 0.5).round()
		out.merge(_in(_grid(EMBER, Vector2i(at)), AMBER))
	return out


## The embers a bank's flights carry at tick `t`: `amount` in `k` equal shares, the last one with
## the remainder; ember i has landed from tick 3 i + 18 on.
func _want_air(amount: int, t: int) -> int:
	var k := mini(amount, FLY_MAX)
	@warning_ignore("integer_division")
	var share := amount / k
	var air := 0
	for i in k:
		if t < FLY_STAGGER * i + FLY_TICKS:
			air += share + (amount - share * k if i == k - 1 else 0)
	return air


func test_flight() -> void:
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)
	_embers().draw.connect(_count_draw.bind("embers"))
	var carried := 0
	for links: int in [6, 2, 1]:  # holding 21 (five embers: 4, 4, 4, 4 and 5), 3 (three of 1) and 1
		for i in links:
			p.chain.add_hit()
		var amount := p.chain.held
		var k := mini(amount, FLY_MAX)
		_flown.clear()
		await get_tree().physics_frame
		p.chain.break_chain()  # tick 0
		carried += amount
		var from: Vector2 = _flown[0].at_view if _flown.size() == 1 else Vector2.INF
		var off := []  # ticks whose picture or numbers are wrong
		var last_air := -1
		var landed_at := -1
		_draws.clear()
		var now_shown := int(_carried_text())
		if now_shown + _embers().in_flight() != carried or _embers().in_flight() != amount:
			off.append(-1)
		for kk in range(1, FLY_STAGGER * (FLY_MAX - 1) + FLY_TICKS + 4):
			await get_tree().physics_frame
			var t := kk - 1
			var air := _embers().in_flight()
			var shown := int(_carried_text())
			if shown + air != carried or Game.dive.carried != carried or air != _want_air(amount, t) or not _eq(_px(_embers().flying()), _want_flying(from, t, k)):
				off.append(t)
			if air == 0 and last_air > 0:
				landed_at = t
			last_air = air
		var last_tick := FLY_STAGGER * (k - 1) + FLY_TICKS
		check(_flown.size() == 1 and _flown[0].amount == amount and from.x >= GUTTER and from.x < 480.0 - GUTTER, "(premise) a safe break holding %d: World.embers_banked(%d) from a point of the play area (got %s)" % [amount, amount, _flown])
		check(off.is_empty(), "a bank of %d flies as %d ember%s: on every tick the shares still in the air are right, shown + in the air = carried (%d), and each ember is the 5 x 5 grid in amber on its eased line to the carried icon (wrong ticks %s)" % [amount, k, "" if k == 1 else "s", carried, off])
		check(landed_at == last_tick and _carried_text() == str(carried) and _embers().flying().is_empty(), "...the last one lands %d ticks after the bank, and the row is the true %d (landed at %d, row '%s')" % [last_tick, carried, landed_at, _carried_text()])
		check(_draws.get("embers", 0) >= last_tick and _draws.get("embers", 0) <= last_tick + 3, "...the part redraws on every tick of the flight (%d redraws over %d ticks)" % [_draws.get("embers", 0), last_tick])
		_draws.clear()
		await frames(20)
		check(_draws.is_empty(), "...and not after it (got %s)" % [_draws])
	# Reduced motion: no flight, the count at once (UX-DR127).
	Game.settings.set_value(&"reduced_motion", true)
	for i in 6:
		p.chain.add_hit()
	_flown.clear()
	p.chain.break_chain()
	carried += 21
	check(_flown.size() == 1 and _embers().in_flight() == 0 and _embers().flying().is_empty() and _carried_text() == str(carried), "with reduced motion on nothing flies and the carried row is right at once: %d (got '%s', %d in the air)" % [carried, _carried_text(), _embers().in_flight()])
	Game.settings.set_value(&"reduced_motion", false)
	# `from` is clamped into the view: a bank World places outside it starts on the view's edge.
	await get_tree().physics_frame
	_embers().bank(5, Vector2(-50, 400), Engine.get_physics_frames())
	check(_eq(_px(_embers().flying()), _want_flying(Vector2(0, 269), 0, 5)) and _embers().in_flight() == 5, "a bank from outside the view starts on the view's edge, its `from` clamped to (0, 269)")
	await frames(FLY_STAGGER * (FLY_MAX - 1) + FLY_TICKS + 2)
	check(_embers().in_flight() == 0 and _carried_text() == str(carried), "(premise) ...and lands; the row is the true count again")
	await _free_world()


## AC9: the flight ends on "the centre of the carried icon in the layout in force, read every
## tick". The stacked block is the layout at a pixel scale of x2 and smaller (the Steam Deck, the
## 960 x 540 web page). Last in run(): it leaves a window size behind in Game.display.
func test_flight_stacked() -> void:
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)
	Game.display.apply(Vector2i(960, 540))
	var last := FLY_STAGGER * (FLY_MAX - 1) + FLY_TICKS
	for i in 6:
		p.chain.add_hit()
	_flown.clear()
	await get_tree().physics_frame
	p.chain.break_chain()  # tick 0
	var from: Vector2 = _flown[0].at_view if _flown.size() == 1 else Vector2.INF
	var off := []
	var apart := 0  # ticks on which the side-by-side line would have been wrong (the first ticks of a flight barely move)
	for kk in range(1, last + 2):
		await get_tree().physics_frame
		var t := kk - 1
		var got := _px(_embers().flying())
		if not _eq(got, _want_flying(from, t, FLY_MAX, CARRIED_CENTRE_STACKED)):
			off.append(t)
		apart += 0 if _eq(got, _want_flying(from, t, FLY_MAX)) else 1
	check(Game.display.scale == 2.0 and _flown.size() == 1 and apart >= last / 2, "(premise) a 960 x 540 window is the stacked block, and the two layouts' lines differ on most ticks of this flight (%d of %d)" % [apart, last])
	check(off.is_empty() and _embers().flying().is_empty() and _carried_text() == "21", "in the stacked block a bank of 21 flies to the x2 carried ember's centre, (30, 159), on every tick, and the row reads 21 (wrong ticks %s)" % [off])
	# A change of layout mid-flight: the embers in the air bend to the new icon from that tick on.
	for i in 6:
		p.chain.add_hit()
	_flown.clear()
	await get_tree().physics_frame
	p.chain.break_chain()
	from = _flown[0].at_view if _flown.size() == 1 else Vector2.INF
	await frames(7)  # tick 6's picture
	var before := _eq(_px(_embers().flying()), _want_flying(from, 6, FLY_MAX, CARRIED_CENTRE_STACKED))
	Game.display.apply(Vector2i(1440, 810))  # x3: the side-by-side rows
	var bent := _eq(_px(_embers().flying()), _want_flying(from, 6, FLY_MAX))
	await frames(1)
	check(before and Game.display.scale == 3.0 and bent and _eq(_px(_embers().flying()), _want_flying(from, 7, FLY_MAX)),
			"a change of layout mid-flight (x2 to x3 at tick 6): the embers in the air head for the side-by-side icon at once and on the next tick")
	await frames(last)
	check(_embers().in_flight() == 0 and _carried_text() == "42", "(premise) ...and land: the row reads 42")
	await _free_world()


# --- AC9, AC13: the snap rules -----------------------------------------------------------------------

func test_snap() -> void:
	# 1. A death during a flight (Normal: the carried embers drop as a cache), then the next life
	# takes the cache it wakes on: the recovery flies from the cache, with no text.
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)
	for i in 6:
		p.chain.add_hit()
	await get_tree().physics_frame
	p.chain.break_chain()
	await frames(3)
	check(_embers().in_flight() == 21 and _carried_text() == "0" and Game.dive.carried == 21, "(premise) 21 banked and in the air, the row still 0")
	p.die()
	var cache_at := Game.slot.cache_pos
	check(Game.slot.has_cache() and Game.dive.carried == 0 and _embers().in_flight() == 0 and _embers().flying().is_empty() and _carried_text() == "0",
			"a death during a flight ends it at once with the true count: the 21 are in the cache, 0 carried, nothing in the air")
	_flown.clear()
	check(await Respawn.skip(_world) and _spawned.size() == 2, "(premise) the respawn came")
	_seen.clear()
	_fx_new()
	var took: bool = await _until(func() -> bool: return not _flown.is_empty(), 20)
	var f: Dictionary = _flown[0] if took else {}
	check(took and not Game.slot.has_cache() and Game.dive.carried == 21 and f.amount == 21 and f.at_view == Vector2(GUTTER, 0) + cache_at - f.play,
			"a recovered Ember Cache: World.embers_banked(21) from the cache's place in the view (got %s, cache at %s)" % [_flown, cache_at])
	check(took and _embers().in_flight() == 21 and int(_carried_text()) == 0 and _eq(_px(_embers().flying()), _want_flying(f.at_view, Engine.get_physics_frames() - 1 - int(f.frame), 5)),
			"...its 21 fly from the cache: in the air, drawn on the line from there to the carried icon")
	await frames(FLY_STAGGER * (FLY_MAX - 1) + FLY_TICKS + 2)
	check(_carried_text() == "21" and _fx_new().labels.is_empty(), "...the row counts up to 21, and the recovery shows no text (D12)")
	await _free_world()
	# 2. A respawn during a flight: the new life starts with nothing in the air. On Easy a death
	# keeps the carried embers; the bank is World's own seam, as an Ember Cache calls it.
	await _boot(ZONE_A)
	Game.slot.set_difficulty(&"easy")
	p = _p()
	p.set_physics_process(false)
	await get_tree().physics_frame
	p.die()
	await frames(20)
	Game.dive.add_carried(7)
	_world.show_banked(7, p.global_position)
	var before_spawn := -1
	for i in RESPAWN_TICKS:
		before_spawn = _embers().in_flight()
		var skipped := _world.skip_death()
		await get_tree().physics_frame
		if skipped:
			break
	check(_spawned.size() == 2 and before_spawn > 0, "(premise) embers were still in the air on the tick before the respawn (%d)" % before_spawn)
	check(_embers().in_flight() == 0 and _embers().flying().is_empty() and _carried_text() == "7", "a respawn during a flight ends it with the true count: 7 carried, nothing in the air (got '%s')" % _carried_text())
	await _free_world()
	# 3. A rest with a live chain: the chain banks and its flight starts, then the deposit lowers
	# carried and ends it.
	await _boot(ANCHORS)
	p = _p()
	p.set_physics_process(false)
	for i in 6:
		p.chain.add_hit()
	_flown.clear()
	_world.rest(STATION)
	await frames(3)
	check(_flown.size() == 1 and _flown[0].amount == 21 and Game.slot.deposited == 21 and Game.dive.carried == 0, "(premise) a rest with 6 links banks the 21 (embers_banked fired) and deposits them")
	check(_embers().in_flight() == 0 and _embers().flying().is_empty() and _carried_text() == "0", "a rest during a flight ends it with the true count: 0 carried, nothing in the air (got '%s', %d in the air)" % [_carried_text(), _embers().in_flight()])
	await _free_world()
	# 4. A room cut with a live chain flies (D11): the popup and the sparks are the old room's and go
	# with it; the embers are the gutter's.
	await _boot(SWAP_A)
	p = _p()
	p.set_physics_process(false)
	for i in 3:
		p.chain.add_hit()
	var old_room := _room()
	_banks.clear()
	_flown.clear()
	p.position = Vector2(32.0, old_room.bounds().end.y + 2.0)  # through the floor hole at columns 1-2
	p.reset_physics_interpolation()
	await frames(3)
	var b: Dictionary = _banks[0] if _banks.size() == 1 else {}
	check(_room().id == SWAP_B and not b.is_empty() and b.links == 3 and b.embers == 6 and b.text == "x3 +6" and b.room == old_room, "(premise) the cut banked the chain: 'x3 +6', its popup a child of the old room")
	check(not is_instance_valid(old_room) or old_room.is_queued_for_deletion(), "...which is freed with its popup")
	check(not _room().get_children().any(func(n: Node) -> bool: return n is Label and n.text == "x3 +6"), "...so the new room holds no popup")
	check(_flown.size() == 1 and _flown[0].amount == 6 and _embers().in_flight() > 0 and int(_carried_text()) + _embers().in_flight() == 6 and not _embers().flying().is_empty(),
			"...and the 6 embers fly through the cut: in the air in the new room, shown + in the air = 6 (got '%s', %d in the air)" % [_carried_text(), _embers().in_flight()])
	await _free_world()
	# 5. The same cut with the Player ticking (code review of 1.26). World banks the chain in its
	# own tick, before the Player's tick of that frame, and the swap frees the old room before a
	# frame is drawn: a burst played there is seen by no one. It is dropped and leaves the burst's
	# gate as it was, so a kill right after the arrival keeps its sparks.
	await _boot(SWAP_A)
	p = _p()
	old_room = _room()
	_banks.clear()
	_flown.clear()
	_place(Vector2(32.0, old_room.bounds().end.y - 40.0))  # in the air over the floor hole at columns 1-2
	for i in 3:
		p.chain.add_hit()
	var stamp := p.last_burst_frame
	var crossed: bool = await _until(func() -> bool: return _room().id == SWAP_B, 60)
	await frames(2)
	b = _banks[0] if _banks.size() == 1 else {}
	check(crossed and stamp < 0 and not b.is_empty() and b.text == "x3 +6" and b.room == old_room and _flown.size() == 1,
			"(premise) the falling player crossed the exit with 3 links and the burst's gate open: the chain banked, its popup the old room's, the embers flying (bank %s)" % [b.get("text")])
	var cut_fx := _bank_bursts(_room())
	check(p.last_burst_frame == stamp and Fx.burst_allowed(p.last_burst_frame, Engine.get_physics_frames()) and cut_fx.sparks == 0 and cut_fx.blooms == 0,
			"a room exit's bank plays no sparks and no bloom anywhere and does not stamp the burst's gate: nothing of it was seen (last_burst_frame %d, was %d; in the new room %s)" % [p.last_burst_frame, stamp, cut_fx])
	await _free_world()
	# 6. A rest with a live chain and the Player ticking (AC2). The bank is made in the rest's
	# deferred finish, outside the Player's tick: its popup goes with the old room, the deposit
	# ends its flight, and its sparks and bloom play at the end of the Player's next tick, in the
	# rebuilt room, where the player now stands.
	await _boot(ANCHORS)
	p = _p()
	p.set_physics_process(false)
	for i in 6:
		p.chain.add_hit()
	_banks.clear()
	_world.rest(STATION)
	await frames(1)  # the rest finished after the last frame's ticks
	var rested_room := _room()
	var before_tick := _bank_bursts(rested_room)
	p.set_physics_process(true)
	await frames(2)
	var rest_fx := _bank_bursts(rested_room)
	check(_banks.size() == 1 and _banks[0].room != rested_room and Game.slot.deposited == 21 and p.chain.count == 0 and before_tick.sparks == 0 and before_tick.blooms == 0,
			"(premise) the rest banked the 6 links in the old room and deposited the 21; nothing plays before the Player's next tick")
	check(rest_fx.sparks == 1 and rest_fx.blooms == 1 and p.last_burst_frame > 0 and not rested_room.get_children().any(func(n: Node) -> bool: return n is Label and n.text == "x6 +21"),
			"a rest's bank plays its %d sparks and its bloom at the end of the Player's next tick, in the rebuilt room, with no popup there (got %s)" % [BANK_SPARKS, rest_fx])
	await _free_world()


# --- AC2: no bank for these ----------------------------------------------------------------------------

## A hit that breaks the chain, a death and a Flare Toss: no popup, no sparks, no chain_banked, no
## flight, and the carried row right on that tick. A death's row is counted from what it showed
## (Story 1.29), so there it is right 30 ticks later.
func test_no_bank() -> void:
	await _boot(FALL)
	await _clear_crawlers()
	for event: String in ["a hit that breaks the chain", "a Flare Toss", "a death"]:
		var p := _p()
		_place(Vector2(FALL_X, 120.0))
		await frames(2)
		for i in 8:
			p.chain.add_hit()
		_banks.clear()
		_flown.clear()
		_fx_new()
		await get_tree().physics_frame
		var want := 0
		var row_want := ""
		match event:
			"a hit that breaks the chain":
				want = Game.dive.carried + 36
				p.hurt(&"crawler_walker")
			"a Flare Toss":
				want = Game.dive.carried + 18
				p.chain.toss_flare()
			"a death":
				want = 0  # Normal: the carried embers drop as a cache, the held ones are lost
				row_want = _carried_text()
				check(row_want != str(want), "(premise) the carried row read %s before the death, not the %d it counts down to" % [row_want, want])
				p.die()
		var row := _carried_text()
		var air := _embers().in_flight()
		await frames(3)  # the Player's tick has run: a bank's sparks would be there by now
		var fx := _fx_new()
		check(_banks.is_empty() and _flown.is_empty() and fx.labels.is_empty() and fx.sparks.filter(func(n: int) -> bool: return n == BANK_SPARKS).is_empty() and fx.blooms == 0,
				"%s shows no bank: no popup, no sparks, no bloom, no chain_banked, no embers_banked (labels %s, sparks %s)" % [event, fx.labels, fx.sparks])
		check(air == 0 and row == (row_want if event == "a death" else str(want)) and Game.dive.carried == want, "...nothing flies, and the carried row on that tick reads %s, with %d carried (got '%s')" % ["what was on screen, %s" % row_want if event == "a death" else "that", want, row])
		if event == "a death":
			await frames(28)  # 31 with the 3 above
			check(_carried_text() == str(want), "...and the count is over 30 ticks after the death: %d (got '%s')" % [want, _carried_text()])
			check(await Respawn.skip(_world) and _spawned.size() == 2, "(premise) the respawn came")
		else:
			p.chain.lose()
			_place(Vector2(FALL_X, STAND_Y))
			await frames(40)  # past the invulnerability
	await _free_world()


# --- AC10: binding -----------------------------------------------------------------------------------

func _ui_targets(sig: Signal) -> Array:
	var out := []
	for c: Dictionary in sig.get_connections():
		var target: Object = (c.callable as Callable).get_object()
		if target == _gutters() or (target is Node and _gutters().is_ancestor_of(target as Node)):
			out.append(c.callable)
	return out


func test_binding() -> void:
	await _boot(ZONE_A)
	var old := _p()
	var old_chain := old.chain  # the Player node is freed at the respawn; its ChainState lives while this test holds it
	var sigs := {"chain.changed": old_chain.changed, "chain.ended": old_chain.ended, "World.embers_banked": _world.embers_banked}
	var wrong := []
	for name: String in sigs:
		var targets := _ui_targets(sigs[name])
		if targets.size() != 1 or not (targets[0] as Callable).is_standard():
			wrong.append(name)
	check(wrong.is_empty(), "Gutters is connected exactly once, by a method, to the life's chain.changed and chain.ended and to World.embers_banked (wrong: %s)" % [wrong])
	old.set_physics_process(false)
	for i in 4:
		old_chain.add_hit()
	await get_tree().physics_frame
	old.die()
	check(await Respawn.skip(_world) and _spawned.size() == 2, "(premise) a death and a respawn")
	await frames(2)
	check(_ui_targets(old_chain.changed).is_empty() and _ui_targets(old_chain.ended).is_empty() and _ui_targets(_p().chain.changed).size() == 1 and _ui_targets(_p().chain.ended).size() == 1 and _ui_targets(_world.embers_banked).size() == 1,
			"after a respawn the old life's chain signals reach nothing in the HUD, the new life's are connected once, and World.embers_banked still once")
	var number := _px(_number().shapes())
	var meter := _px(_meter().shapes())
	check(_eq(number, _want_number(0, VALUE_TOP)) and _eq(meter, _want_meter(0)), "the new life starts at 0: the number in the zero role, 20 outlines, no fall left over from the death")
	for i in 5:
		old_chain.add_hit()
	old_chain.break_by_hit()
	old_chain.add_hit()
	old_chain.break_chain()
	await frames(2)
	check(_eq(_px(_number().shapes()), number) and _eq(_px(_meter().shapes()), meter) and _embers().in_flight() == 0, "...and the old life's ChainState, driven directly (links, a hit break, a safe break), moves nothing in the right gutter and flies nothing")
	# What a bind clears (HudMeter.reset(), HudChainNumber.reset()). The respawn above cannot show
	# it: it comes 36 ticks after the death and the fall is over after 18 (code review of 1.26).
	# So the bind is made by hand, 5 ticks into a hit's fall and on the first tick of a pop.
	var cur := _p()
	cur.set_physics_process(false)
	for i in 6:
		cur.chain.add_hit()
	await get_tree().physics_frame
	cur.chain.break_by_hit()
	await frames(5)
	var falling_before: int = _meter_read(0).falling.size()
	_gutters().bind_player(cur)
	var bound := _meter_read(0)
	check(falling_before == 6 and bound.falling.is_empty() and _eq(bound.still, _want_meter(0)), "a bind 5 ticks into a hit's fall leaves no fall: 20 outlines and nothing falling (was falling %d, now %d)" % [falling_before, bound.falling.size()])
	await get_tree().physics_frame
	cur.chain.add_hit()
	var popped := _eq(_px(_number().shapes()), _want_number(1, VALUE_TOP - POP_PX))
	_gutters().bind_player(cur)
	check(popped and _eq(_px(_number().shapes()), _want_number(1, VALUE_TOP)) and _meter().lit() == 1, "...and a bind on the first tick of a pop leaves no pop: the 1 on y %d, one segment lit" % VALUE_TOP)
	await _free_world()


# --- Zones and redraws ------------------------------------------------------------------------------

## The zero, the empty segments and the notch take the new zone's roles on Game.palette.changed
## (the bar and the cue mid-cling: test_grace).
func test_zones() -> void:
	await _boot(ZONE_A)
	_p().set_physics_process(false)
	check(Game.palette.zone() == &"dusk" and _eq(_px(_number().shapes()), _want_number(0, VALUE_TOP)) and _eq(_px(_meter().shapes()), _want_meter(0)),
			"in dusk at chain 0: the `0` in dusk's %s role #%s, the 20 outlines in its EMPTY role #%s, the notch in its LABEL role #%s" % [ZERO_ROLE.to_upper(), _role(ZERO_ROLE), _role("empty"), _role("label")])
	_number().draw.connect(_count_draw.bind("number"))
	_meter().draw.connect(_count_draw.bind("meter"))
	_draws.clear()
	_world.enter_room(ZONE_B, &"up")
	await frames(3)
	_zone = &"umber"
	check(_room().id == ZONE_B and Game.palette.zone() == &"umber", "(premise) enter_room(t_zone_b): the zone is umber")
	check(_eq(_px(_number().shapes()), _want_number(0, VALUE_TOP)) and _eq(_px(_meter().shapes()), _want_meter(0)),
			"after the change of zone: the `0` in umber's %s role #%s, the outlines #%s, the notch #%s" % [ZERO_ROLE.to_upper(), _role(ZERO_ROLE), _role("empty"), _role("label")])
	check(_draws.get("number", 0) >= 1 and _draws.get("meter", 0) >= 1, "...and both parts redrew for it (got %s)" % [_draws])
	_p().set_physics_process(false)
	for i in 4:
		_p().chain.add_hit()
	var lit := _px(_meter().shapes())
	var amber := lit.values().filter(func(c: String) -> bool: return c == AMBER).size()
	check(_eq(_px(_number().shapes()), _want_number(4, VALUE_TOP - POP_PX)) and amber == 4 * SEG.x * SEG.y, "...amber is amber in every zone: the number and 4 lit segments #%s" % AMBER)
	await _free_world()


## With a still chain nothing redraws; a link redraws the number twice (the pop, its end) and the
## meter once.
func test_redraws() -> void:
	await _boot(ZONE_A)
	var p := _p()
	p.set_physics_process(false)
	for i in 5:
		p.chain.add_hit()
	await frames(POP_TICKS + 3)
	_number().draw.connect(_count_draw.bind("number"))
	_meter().draw.connect(_count_draw.bind("meter"))
	_draws.clear()
	_number().queue_redraw()
	await frames(2)
	check(_draws.get("number", 0) == 1 and not _draws.has("meter"), "(premise) the draw signal counts a redraw headless (got %s)" % [_draws])
	_draws.clear()
	await frames(TICKS)
	check(_draws.is_empty(), "with a still chain of 5, 60 ticks redraw neither the number nor the meter (got %s)" % [_draws])
	await get_tree().physics_frame
	p.chain.add_hit()
	await frames(POP_TICKS + 4)
	check(_draws.get("number", 0) == 2 and _draws.get("meter", 0) == 1, "a link redraws the number twice (the pop, then its end) and the meter once, never every tick (got %s)" % [_draws])
	_draws.clear()
	await get_tree().physics_frame
	p.chain.break_by_hit()
	await frames(FALL_TICKS + 4)
	check(_draws.get("meter", 0) >= FALL_TICKS and _draws.get("meter", 0) <= FALL_TICKS + 2 and _draws.get("number", 0) == 1, "a hit's break redraws the meter on each tick of the fall and its end, and the number once (got %s)" % [_draws])
	_draws.clear()
	await frames(TICKS)
	check(_draws.is_empty(), "...and nothing after it (got %s)" % [_draws])
	await _free_world()
