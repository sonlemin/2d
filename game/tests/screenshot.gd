extends Node
## Renders World and saves PNG screenshots. This needs a real renderer, not --headless:
##   xvfb-run -a godot --path game --rendering-driver opengl3 res://tests/runner.tscn -- res://tests/screenshot.gd <out_dir>
## Shot 1: spawn, chain 0 (small light). Shot 2: mid-shaft, chain 10, with a lurker telegraphing.
## It instances world.tscn (Story 1.6), so the shots show the real gutters, darkness and framing.
## Then the Deck-size mocks (Story 1.18 D12, UX-DR131): deck_<zone>_x2.png for every zone, the
## 480x270 render of tests/deck_mock.gd resized x2 with nearest to exactly 960x540, which is what an
## integer x2 window shows. sonlm views them at Deck size (the story's Task 9 procedure).
## Then the real gutter HUD (Story 1.25 D13), world.tscn at 3 HP, +1250 held, 386 carried and the
## autosave lantern, twice for every zone: hud_<zone>_x2.png, 960x540, what a x2 window shows (the
## Steam Deck, the web page: the stacked ember block), and hud_<zone>_x3.png, 1440x810, what a x3
## window shows (the side-by-side ember rows). The tool gives Game.display each window size itself
## (Display.apply(), its per-frame check of the real window stopped), so the shots don't depend on
## the size of the xvfb screen.
## Then Story 1.26's art sheet (AC14): digits_sheet_x2.png and digits_sheet_x3.png, the two
## 480x270 pages of DeckMock (the digits and the link candidates; the chain at 0 in two roles per
## zone) one above the other, 480x540, saved x2 and x3 with nearest.
## Then the real chain HUD (Story 1.26 AC14): hud_chain_<zone>_x2.png and _x3.png for every zone,
## the right 120 px of world.tscn's view (60 px of play area and the right gutter) at 0, 4, 7 and
## 12 links, the four strips side by side: 480x270, so the x2 file is 960x540 and shows the
## number at Deck size when it is viewed 11.3 cm wide. The hud_<zone> shots above hold 72 hits, so
## their right gutter shows 20 links.
## Then Story 1.27's art sheet (AC13): alert_sheet_<zone>_x2.png and _x3.png for every zone, two
## 480x270 pages one above the other. Top: the edge eye, half and open, with the glow's variants A,
## B and C, at the left and the right edge of the play area, each on the same piece of backdrop: in
## violet a piece of a real render of the shaft (the 4 px band beside the gutter and the wall, dark
## and lit by a chain of 20), in dusk and umber flat colours (no wall art before E4). Bottom: the
## right gutter with the alert frame at alpha 1.0 and at its dimmest and the cost hatch at 12 and
## 20 links, and the hatch alone at 2, 5 and 8.
## Then the real alert HUD (Story 1.27 AC13): hud_alert_<zone>_x2.png and _x3.png for every zone,
## two whole views of world.tscn one above the other, at 12 links. Top: a lurker telegraphing on
## screen (the frame at full strength, the hatch; no eye in the gutter since 2026-12-17). Bottom: a lurker stirring under
## the view (the open edge eye in the bottom corner with its glow at its weakest, the hatch). The
## lurker is spawned by the tool and its tick is stopped, so the state holds; the HUD's own tick
## is stopped on the tick the picture wants. The 1.25 and 1.26 shots above must show none of the
## three warnings, and each says FAILED if it does.
## With them the same telegraph view once more, on a tick the frame is at the bottom of its pulse
## (the CP2 gate, Story 1.30): hud_alert_dim_<zone>_x2.png and _x3.png, one whole view. The art
## sheet's "dim" strip is a mock of one gutter; this is the game, to judge whether the frame at its
## weakest is still one clear red line (ledger: "The dim alert frame is two colours").
## Last the death card (Story 1.29): death_card_<case>_x2.png and _x3.png, a real death in world.tscn
## for each of DEATH_CASES, shot with the fade, the ember count and the flicker's hold all over.

const WorldScene := preload("res://scenes/world/world.tscn")
const LurkerScene := preload("res://scenes/actors/lurker.tscn")
const DeckMock := preload("res://tests/deck_mock.gd")
## Zone -> [room, entry] for the HUD shots: the shipped shaft is violet; the other two zones have
## only test rooms until E4 (t_zone_b has no P: the player hangs in its top opening, tick stopped).
const HUD_ROOMS := {&"violet": [&"m1_shaft", &"spawn"], &"dusk": [&"t_zone_a", &"spawn"], &"umber": [&"t_zone_b", &"up"]}
const HUD_CARRIED := 386  ## the 1.18 look's number (ledger: "1240 easy, 386 harder")
const HUD_HITS := 72  ## counted hits for a four-digit held pile: 210 for the first 20 links, then 52 x 20 = +1250
const CHAIN_COUNTS: Array[int] = [0, 4, 7, 12]  ## Story 1.26 AC14: one count at each of the four digit sizes
const ALERT_LINKS := 12  ## Story 1.27 AC13: the chain in the hud_alert shots: a toss would spend 6, so segments 7 to 12 are hatched
const ALERT_HATCHED := 6  ## GDD Flare Toss: half of 12, rounded up
## Story 1.29: [case, zone, difficulty, cause, embers carried, an earlier cache to destroy, rows]. The
## last three are the fullest card in each zone; "none" is a World backstop's death, no hit.
const DEATH_CASES := [
	["normal_dropped", &"violet", &"normal", &"crawler_walker", 40, false, 3],
	["easy", &"violet", &"easy", &"crawler_hoverer", 40, false, 2],
	["hard", &"violet", &"hard", &"lurker", 40, false, 3],
	["none", &"violet", &"normal", &"", 0, false, 1],
	["full_violet", &"violet", &"normal", &"spikes", 40, true, 4],
	["full_dusk", &"dusk", &"normal", &"crawler_walker", 40, true, 4],
	["full_umber", &"umber", &"normal", &"lurker", 40, true, 4],
]
const DEATH_SHOT_TICK := 80  ## the fade (12), the count (30), the safe end's popup (36) and the flicker's hold are over; no skip comes, so the card stays to 300
const CHAIN_STRIP := 120  ## px of the view's right edge in each strip: the right gutter and as much play area beside it

var _hud_player: Player
var _lit_row := 135  # the player's row in the view when the shaft backdrop was shot


func _shoot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print(("saved " if err == OK else "FAILED ") + path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _on_hud_spawned(player: Player) -> void:
	_hud_player = player


## The viewport, x`n` with nearest to exactly 480n x 270n. Never saved when the render is not
## 480x270: resized, it would carry the `_x<n>` name without being an exact multiple.
func _shoot_scaled(path: String, n: int) -> bool:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_size() != Vector2i(480, 270):
		print("FAILED %s: the render is %s, not 480x270" % [path.get_file(), img.get_size()])
		return false
	img.resize(480 * n, 270 * n, Image.INTERPOLATE_NEAREST)
	var err := img.save_png(path)
	print(("saved " if err == OK else "FAILED ") + path)
	return err == OK


## Story 1.25 AC15: one zone's HUD shot as a x`n` window shows it.
func _shoot_hud(out: String, zone: StringName, n: int) -> bool:
	Game.reset_for_tests()
	var world: World = WorldScene.instantiate()
	world.start_room = HUD_ROOMS[zone][0]
	world.start_entry = HUD_ROOMS[zone][1]
	world.player_spawned.connect(_on_hud_spawned)  # before add_child: the first spawn is inside it
	add_child(world)
	var player := _hud_player
	player.set_physics_process(false)
	# 3 HP with the crack and the blink over: Health.hit() with no invulnerability, since the
	# stopped player would never count one down.
	player.health.hit(&"spikes", 0.0)
	for i in HUD_HITS:
		player.chain.add_hit()
	Game.dive.add_carried(HUD_CARRIED)
	# World's boot started the display on the real window; from here this tool is the window.
	Game.display.set_process(false)
	Game.display.apply(Vector2i(480 * n, 270 * n))
	if not is_equal_approx(Game.display.scale, float(n)):
		print("FAILED hud_%s_x%d: Game.display.scale is %s" % [zone, n, Game.display.scale])
		return false
	for i in 40:  # physics ticks, not frames: the crack lasts 30 of them (HudPips.CRACK_TICKS)
		await get_tree().physics_frame
	Game.save_succeeded.emit(1)  # last: the lantern holds for 1000 ms of wall clock
	await _frames(3)
	var ok: bool = await _shoot_scaled(out.path_join("hud_%s_x%d.png" % [zone, n]), n)
	var labels := world.get_node("UI/Gutters").find_children("*", "Label", true, false)
	labels.sort_custom(func(a: Label, b: Label) -> bool: return a.global_position.y < b.global_position.y)
	if labels.size() != 2 or (labels[0] as Label).text != "+1250" or (labels[1] as Label).text != str(HUD_CARRIED):
		print("FAILED hud_%s: the HUD's two counts are not +1250 and %d (got %s)" % [zone, HUD_CARRIED, labels.map(func(l: Label) -> String: return l.text)])
		ok = false
	if not _no_warning(world):
		print("FAILED hud_%s_x%d: a frame, a cue or a hatch is drawn in a room with no stirring lurker" % [zone, n])
		ok = false
	world.queue_free()
	await _frames(1)
	return ok


## Story 1.26 AC14: one zone's chain HUD at CHAIN_COUNTS links, the right CHAIN_STRIP px of each
## render side by side, saved x2 and x3 with nearest.
func _shoot_chain(out: String, zone: StringName) -> bool:
	Game.reset_for_tests()
	var world: World = WorldScene.instantiate()
	world.start_room = HUD_ROOMS[zone][0]
	world.start_entry = HUD_ROOMS[zone][1]
	world.player_spawned.connect(_on_hud_spawned)  # before add_child: the first spawn is inside it
	add_child(world)
	var player := _hud_player
	player.set_physics_process(false)
	Game.display.set_process(false)
	Game.display.apply(Vector2i(960, 540))
	var sheet := Image.create(CHAIN_STRIP * CHAIN_COUNTS.size(), 270, false, Image.FORMAT_RGBA8)
	var ok := true
	for i in CHAIN_COUNTS.size():
		player.chain.lose()
		for hit in CHAIN_COUNTS[i]:
			player.chain.add_hit()
		for tick in 30:  # physics ticks: the pop (4) and a fall left by lose() (18) are over
			await get_tree().physics_frame
		await _frames(3)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.get_size() != Vector2i(480, 270) or player.chain.count != CHAIN_COUNTS[i]:
			print("FAILED hud_chain_%s: count %d rendered %s at chain %d" % [zone, CHAIN_COUNTS[i], img.get_size(), player.chain.count])
			ok = false
			continue
		if not _no_warning(world):
			print("FAILED hud_chain_%s: a frame, a cue or a hatch is drawn in a room with no stirring lurker" % zone)
			ok = false
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(480 - CHAIN_STRIP, 0, CHAIN_STRIP, 270), Vector2i(CHAIN_STRIP * i, 0))
	for n: int in [2, 3]:
		var scaled := sheet.duplicate() as Image
		scaled.resize(sheet.get_width() * n, sheet.get_height() * n, Image.INTERPOLATE_NEAREST)
		var path := out.path_join("hud_chain_%s_x%d.png" % [zone, n])
		var err := scaled.save_png(path)
		print(("saved " if err == OK else "FAILED ") + path)
		ok = ok and err == OK
	world.queue_free()
	await _frames(1)
	return ok


## The three parts Story 1.27's warnings are drawn by, under `world`'s gutters.
func _alert_parts(world: World) -> Dictionary:
	var out := {}
	for part in world.get_node("UI/Gutters").get_children():
		if part is HudAlert:
			out.alert = part
		elif part is HudEdgeCue:
			out.cue = part
		elif part is HudMeter:
			out.meter = part
	return out


## The alpha the alert frame is drawn with now, from its own shapes; -1.0 while it is hidden.
func _alert_alpha(alert: HudAlert) -> float:
	var shapes := alert.shapes()
	return (shapes[0].color as Color).a if not shapes.is_empty() else -1.0


## True when `world`'s HUD draws no alert frame, no edge cue and no cost hatch.
func _no_warning(world: World) -> bool:
	var parts := _alert_parts(world)
	return not (parts.alert as HudAlert).shown() and (parts.cue as HudEdgeCue).shapes().is_empty() and (parts.meter as HudMeter).hatched() == 0


## Story 1.27 AC13: one zone's alert HUD on the real World, two whole views one above the other
## (480x540), saved x2 and x3 with nearest.
func _shoot_alert(out: String, zone: StringName) -> bool:
	Game.reset_for_tests()
	var world: World = WorldScene.instantiate()
	world.start_room = HUD_ROOMS[zone][0]
	world.start_entry = HUD_ROOMS[zone][1]
	world.player_spawned.connect(_on_hud_spawned)  # before add_child: the first spawn is inside it
	add_child(world)
	var player := _hud_player
	player.set_physics_process(false)
	Game.display.set_process(false)
	Game.display.apply(Vector2i(960, 540))
	for i in ALERT_LINKS:
		player.chain.add_hit()
	var room := world.current_room()
	var gutters := world.get_node("UI/Gutters")
	var parts := _alert_parts(world)
	var alert := parts.alert as HudAlert
	var cue := parts.cue as HudEdgeCue
	var meter := parts.meter as HudMeter
	var sheet := Image.create(480, 540, false, Image.FORMAT_RGBA8)
	var ok := true
	# Top: a lurker in the left wall, level with the player, telegraphing. Its tick is stopped, so
	# its look is set by hand: eyes open, casting their glow.
	var near := room.spawn(LurkerScene, Vector2(8.0, player.global_position.y - 16.0)) as Lurker
	near.set_physics_process(false)
	near.force(Lurker.State.TELEGRAPH, player.light_source)
	var eyes := near.get_node("Eyes") as Sprite2D
	eyes.modulate.a = 1.0
	near.call(&"_update_look")  # the glow's energy, from the eyes' alpha
	# force() leaves the telegraph's timer full, so _update_look() draws its first tick, a slit:
	# the picture wants the eyes open (code review, 2026-12-22).
	eyes.scale.y = 1.0
	for i in 10:
		await get_tree().physics_frame
		if alert.shown():
			break
	for i in 30:  # one whole pulse: the frame is at full strength again
		await get_tree().physics_frame
	gutters.set_physics_process(false)
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.get_size() != Vector2i(480, 270) or not alert.shown() or meter.hatched() != ALERT_HATCHED or not cue.shapes().is_empty():
		print("FAILED hud_alert_%s: the telegraph view rendered %s with the frame %s, %d hatched, %d cue shapes" % [zone, img.get_size(), alert.shown(), meter.hatched(), cue.shapes().size()])
		ok = false
	else:
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i.ZERO)
	# Story 1.30: the same view with the frame at the bottom of its pulse, a picture of its own.
	# The HUD's tick runs on until the frame's own alpha is Fx.ALERT_DIM, then stops again.
	gutters.set_physics_process(true)
	for i in 60:
		await get_tree().physics_frame
		if _alert_alpha(alert) <= Fx.ALERT_DIM + 0.0005:
			break
	gutters.set_physics_process(false)
	await _frames(3)
	await RenderingServer.frame_post_draw
	var dim := get_viewport().get_texture().get_image()
	if dim.get_size() != Vector2i(480, 270) or not alert.shown() or absf(_alert_alpha(alert) - Fx.ALERT_DIM) > 0.0005 or meter.hatched() != ALERT_HATCHED or not cue.shapes().is_empty():
		print("FAILED hud_alert_dim_%s: the dim view rendered %s with the frame %s at alpha %.3f, %d hatched, %d cue shapes" % [zone, dim.get_size(), alert.shown(), _alert_alpha(alert), meter.hatched(), cue.shapes().size()])
		ok = false
	else:
		dim.convert(Image.FORMAT_RGBA8)
		for n: int in [2, 3]:
			var dim_scaled := dim.duplicate() as Image
			dim_scaled.resize(dim.get_width() * n, dim.get_height() * n, Image.INTERPOLATE_NEAREST)
			var dim_path := out.path_join("hud_alert_dim_%s_x%d.png" % [zone, n])
			var dim_err := dim_scaled.save_png(dim_path)
			print(("saved " if dim_err == OK else "FAILED ") + dim_path)
			ok = ok and dim_err == OK
	# Bottom: that lurker gone, another one under the view, stirring with its eye open.
	gutters.set_physics_process(true)
	near.queue_free()
	var under := room.spawn(LurkerScene, Vector2(8.0, world.play_rect().end.y + 30.0)) as Lurker
	under.set_physics_process(false)
	under.stir = 2
	for i in 120:
		await get_tree().physics_frame
		# The frame's minimum is over, the cue is up, and the tick just drawn has the glow at its
		# weakest (frame 23 of the glow's 30): the hardest picture to read.
		if not alert.shown() and not cue.shapes().is_empty() and (Engine.get_physics_frames() - 1) % 30 == 23:
			break
	gutters.set_physics_process(false)
	await _frames(3)
	await RenderingServer.frame_post_draw
	img = get_viewport().get_texture().get_image()
	if img.get_size() != Vector2i(480, 270) or alert.shown() or meter.hatched() != ALERT_HATCHED or cue.shapes().is_empty():
		print("FAILED hud_alert_%s: the stirring view rendered %s with the frame %s, %d hatched, %d cue shapes" % [zone, img.get_size(), alert.shown(), meter.hatched(), cue.shapes().size()])
		ok = false
	else:
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i(0, 270))
	for n: int in [2, 3]:
		var scaled := sheet.duplicate() as Image
		scaled.resize(sheet.get_width() * n, sheet.get_height() * n, Image.INTERPOLATE_NEAREST)
		var path := out.path_join("hud_alert_%s_x%d.png" % [zone, n])
		var err := scaled.save_png(path)
		print(("saved " if err == OK else "FAILED ") + path)
		ok = ok and err == OK
	world.queue_free()
	await _frames(1)
	return ok


## Story 1.26 AC14: the art sheet. Each page is rendered at 480x270 like every other shot, the two
## are stacked, and the 480x540 picture is saved x2 (960 wide, what the Deck-size look needs) and x3.
func _shoot_sheet(out: String) -> bool:
	var sheet := Image.create(480, 540, false, Image.FORMAT_RGBA8)
	var pages: Array[Control] = [DeckMock.digits_page(), DeckMock.zero_page()]
	for i in pages.size():
		add_child(pages[i])
		await _frames(3)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		remove_child(pages[i])
		pages[i].queue_free()
		await _frames(1)
		if img.get_size() != Vector2i(480, 270):
			print("FAILED digits_sheet: page %d rendered %s, not 480x270" % [i + 1, img.get_size()])
			for page in pages.slice(i + 1):  # built up front and never added: freed here, or they are left as orphans
				page.queue_free()
			return false
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i(0, 270 * i))
	var ok := true
	for n: int in [2, 3]:
		var scaled := sheet.duplicate() as Image
		scaled.resize(480 * n, 540 * n, Image.INTERPOLATE_NEAREST)
		var path := out.path_join("digits_sheet_x%d.png" % n)
		var err := scaled.save_png(path)
		print(("saved " if err == OK else "FAILED ") + path)
		ok = ok and err == OK
	return ok


## A 480x270 render of `page`, which is freed; null when the render is another size.
func _render_page(page: Control, what: String) -> Image:
	add_child(page)
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	remove_child(page)
	page.queue_free()
	await _frames(1)
	if img.get_size() != Vector2i(480, 270):
		print("FAILED %s rendered %s, not 480x270" % [what, img.get_size()])
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## The shaft as the game draws it, the player beside the left wall with a chain of 20: the wall
## is lit level with the player and dark at the bottom of the view and on the right.
func _shoot_shaft_backdrop() -> Image:
	Game.reset_for_tests()
	var world: World = WorldScene.instantiate()
	world.player_spawned.connect(_on_hud_spawned)  # before add_child: the first spawn is inside it
	add_child(world)
	var player := _hud_player
	player.set_physics_process(false)
	for i in ChainState.MAX_CHAIN:
		player.chain.add_hit()
	for tick in 30:  # the light eases to the chain's radius
		await get_tree().physics_frame
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_lit_row = int(world.view_position(player.global_position).y)
	var quiet := _no_warning(world)  # the sheet draws its own frame, cues and hatch over this picture
	world.queue_free()
	await _frames(1)  # World's CanvasModulate is gone before a page draws
	if img.get_size() != Vector2i(480, 270):
		print("FAILED alert_sheet: the shaft rendered %s, not 480x270" % img.get_size())
		return null
	if not quiet:
		print("FAILED alert_sheet: the shaft's backdrop shows a warning of its own (a frame, a cue or a hatch)")
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## A zone with no wall art yet: the gutters and the 4 px band in the gutter colour, the play area
## in zone index 0 (`lit` false) or with index 2 for a lit wall tile at each edge.
func _flat_backdrop(zone: StringName, lit: bool) -> Image:
	var img := Image.create(480, 270, false, Image.FORMAT_RGBA8)
	img.fill(Palettes.role_in(zone, Palettes.Role.GUTTER))
	img.fill_rect(Rect2i(64, 0, 352, 270), Palettes.world_in(zone, 0))
	if lit:
		for x: int in [64, 400]:
			img.fill_rect(Rect2i(x, 0, 16, 270), Palettes.world_in(zone, 2))
	for x: int in [59, 420]:
		img.fill_rect(Rect2i(x, 0, 1, 270), Palettes.role_in(zone, Palettes.Role.RULE))
	return img


## `color` over every pixel of `rect`, by its alpha.
static func _paint(img: Image, rect: Rect2i, color: Color) -> void:
	var solid := Color(color, 1.0)
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(solid, color.a))


## Story 1.27 AC13: one zone's art sheet. `shaft` is the real render (violet's backdrop).
func _shoot_alert_sheet(out: String, zone: StringName, shaft: Image) -> bool:
	var real := zone == &"violet" and shaft != null
	var top: Image = await _render_page(DeckMock.cue_page(zone, real), "alert_sheet_%s: the cue page" % zone)
	var bottom: Image = await _render_page(DeckMock.alert_page(zone), "alert_sheet_%s: the alert page" % zone)
	if top == null or bottom == null:
		return false
	var backdrops := {"dark": shaft if real else _flat_backdrop(zone, false), "lit": shaft if real else _flat_backdrop(zone, true)}
	# The dark piece is cut at the bottom of the view, the lit one level with the player.
	var rows := {"dark": 240, "lit": _lit_row if real else 135}
	for cell: Dictionary in DeckMock.cue_cells():
		var row: int = rows[cell.wall]
		var from := Rect2i(DeckMock.CUE_CELL_X[cell.side], row - DeckMock.CUE_CELL.y / 2, DeckMock.CUE_CELL.x, DeckMock.CUE_CELL.y)
		top.blit_rect(backdrops[cell.wall], from, cell.at)
		var core: Color = Palettes.RED if cell.full else Palettes.glow_floor(zone)
		for shape: Dictionary in DeckMock.cue_shapes(cell.side, row, cell.shown, cell.variant, core):
			var r := Rect2i(shape.rect)
			_paint(top, Rect2i(r.position - from.position + cell.at, r.size), shape.color)
	var sheet := Image.create(480, 540, false, Image.FORMAT_RGBA8)
	sheet.blit_rect(top, Rect2i(0, 0, 480, 270), Vector2i.ZERO)
	sheet.blit_rect(bottom, Rect2i(0, 0, 480, 270), Vector2i(0, 270))
	var ok := true
	for n: int in [2, 3]:
		var scaled := sheet.duplicate() as Image
		scaled.resize(480 * n, 540 * n, Image.INTERPOLATE_NEAREST)
		var path := out.path_join("alert_sheet_%s_x%d.png" % [zone, n])
		var err := scaled.save_png(path)
		print(("saved " if err == OK else "FAILED ") + path)
		ok = ok and err == OK
	return ok


## Story 1.29: one of DEATH_CASES as a x`n` window shows it, with 5 links held at the death.
func _shoot_death(out: String, c: Array, n: int) -> bool:
	Game.reset_for_tests()
	Game.slot.set_difficulty(c[2])
	var world: World = WorldScene.instantiate()
	world.start_room = HUD_ROOMS[c[1]][0]
	world.start_entry = HUD_ROOMS[c[1]][1]
	world.player_spawned.connect(_on_hud_spawned)  # before add_child: the first spawn is inside it
	add_child(world)
	var player := _hud_player
	player.set_physics_process(false)
	Game.display.set_process(false)
	Game.display.apply(Vector2i(480 * n, 270 * n))
	if c[5]:
		Game.dive.add_carried(7)
		Game.slot.apply_death(Game.dive, 0, world.current_room().id, Vector2(40, 40))
	Game.dive.add_carried(c[4])
	for i in 5:
		player.chain.add_hit()
	for i in 5:
		await get_tree().physics_frame
	player.die(c[3])
	while world.death_ticks() >= 0 and world.death_ticks() < DEATH_SHOT_TICK:
		await get_tree().physics_frame
	await _frames(2)
	var name := "death_card_%s_x%d" % [c[0], n]
	var rows := world.get_node("UI/ScreenRouter").find_children("*", "Label", true, false).size()
	var ok: bool = await _shoot_scaled(out.path_join(name + ".png"), n)
	if rows != c[6] or world.death_ticks() < DEATH_SHOT_TICK:
		print("FAILED %s: %d rows on the card, not %d (tick %d)" % [name, rows, c[6], world.death_ticks()])
		ok = false
	world.queue_free()
	await _frames(1)
	return ok


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1] if args.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	var world: World = WorldScene.instantiate()
	add_child(world)
	var player := get_tree().get_first_node_in_group("player") as Player
	var cam := world.get_node("Camera") as CameraRig
	await _frames(30)
	await _shoot(out.path_join("shaft_spawn_chain0.png"))

	# Hang the player near a lurker with a long chain and let the telegraph start.
	# The second-highest lurker, picked by position (M1 took group index [1]).
	var lurkers := get_tree().get_nodes_in_group("predator")
	lurkers.sort_custom(func(a, b): return a.global_position.y < b.global_position.y)
	var lurker: Lurker = lurkers[1]
	player.set_physics_process(false)
	player.global_position = lurker.global_position + Vector2(-120, 10)
	player.velocity = Vector2.ZERO
	for i in 10:
		player.chain.add_hit()
	cam.snap()
	await _frames(25)
	await _shoot(out.path_join("shaft_chain10_telegraph.png"))
	world.queue_free()
	await _frames(1)  # World's CanvasModulate is gone before the mock draws: it would darken it
	var ok := true
	for zone: StringName in Palettes.zones():
		var mock := DeckMock.build(zone)
		add_child(mock)
		await _frames(3)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.get_size() != Vector2i(480, 270):
			# Never saved: resized, it would carry the `_x2` name without being an exact x2.
			print("FAILED deck_%s: the render is %s, not 480x270" % [zone, img.get_size()])
			ok = false
			mock.queue_free()
			await _frames(1)
			continue
		img.resize(960, 540, Image.INTERPOLATE_NEAREST)
		var path := out.path_join("deck_%s_x2.png" % zone)
		var err := img.save_png(path)
		print(("saved " if err == OK else "FAILED ") + path)
		ok = ok and err == OK
		mock.queue_free()
		await _frames(1)
	ok = await _shoot_sheet(out) and ok
	var shaft: Image = await _shoot_shaft_backdrop()
	ok = shaft != null and ok
	for zone: StringName in Palettes.zones():
		ok = await _shoot_alert_sheet(out, zone, shaft) and ok
	RoomLoader.add_root("res://tests/rooms/zones")
	for zone: StringName in Palettes.zones():
		for n: int in [2, 3]:
			ok = await _shoot_hud(out, zone, n) and ok
	for zone: StringName in Palettes.zones():
		ok = await _shoot_chain(out, zone) and ok
	for zone: StringName in Palettes.zones():
		ok = await _shoot_alert(out, zone) and ok
	for c: Array in DEATH_CASES:
		for n: int in [2, 3]:
			ok = await _shoot_death(out, c, n) and ok
	Game.reset_for_tests()  # the chains above recorded a best chain on Game.slot
	print("PASS" if ok else "FAILED")
