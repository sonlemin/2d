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

const WorldScene := preload("res://scenes/world/world.tscn")
const DeckMock := preload("res://tests/deck_mock.gd")
## Zone -> [room, entry] for the HUD shots: the shipped shaft is violet; the other two zones have
## only test rooms until E4 (t_zone_b has no P: the player hangs in its top opening, tick stopped).
const HUD_ROOMS := {&"violet": [&"m1_shaft", &"spawn"], &"dusk": [&"t_zone_a", &"spawn"], &"umber": [&"t_zone_b", &"up"]}
const HUD_CARRIED := 386  ## the 1.18 look's number (ledger: "1240 easy, 386 harder")
const HUD_HITS := 72  ## counted hits for a four-digit held pile: 210 for the first 20 links, then 52 x 20 = +1250
const CHAIN_COUNTS: Array[int] = [0, 4, 7, 12]  ## Story 1.26 AC14: one count at each of the four digit sizes
const CHAIN_STRIP := 120  ## px of the view's right edge in each strip: the right gutter and as much play area beside it

var _hud_player: Player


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
	var labels := world.get_node("UI").find_children("*", "Label", true, false)
	labels.sort_custom(func(a: Label, b: Label) -> bool: return a.global_position.y < b.global_position.y)
	if labels.size() != 2 or (labels[0] as Label).text != "+1250" or (labels[1] as Label).text != str(HUD_CARRIED):
		print("FAILED hud_%s: the HUD's two counts are not +1250 and %d (got %s)" % [zone, HUD_CARRIED, labels.map(func(l: Label) -> String: return l.text)])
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
	RoomLoader.add_root("res://tests/rooms/zones")
	for zone: StringName in Palettes.zones():
		for n: int in [2, 3]:
			ok = await _shoot_hud(out, zone, n) and ok
	for zone: StringName in Palettes.zones():
		ok = await _shoot_chain(out, zone) and ok
	Game.reset_for_tests()  # the chains above recorded a best chain on Game.slot
	print("PASS" if ok else "FAILED")
