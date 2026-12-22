class_name Gutters
extends Control
## The two HUD gutters either side of the 360 px play area (UX-DR18), and the gutter HUD's binder
## (Story 1.25; FR36, AR39). Flat strips: their fill and the clear colour follow the active zone's
## gutter role (Story 1.18, UX-DR4). Over the strips, eight parts built in code (no .tscn, D15), in
## this order: HudFrame (rules, chain icon), HudPips, HudEmbers, HudSaveIcon, HudChainNumber,
## HudMeter (Story 1.26), HudAlert, HudEdgeCue (Story 1.27). A part draws; this script listens
## and routes.
## Bound once, in _ready(), to what lasts all session (Game.dive, Game.save_succeeded,
## Game.palette, Game.display) and to World.player_spawned, World.embers_banked,
## World.room_entered and World.player_died (Story 1.29: the ember rows count a death's cost, and
## bind_player() ends that picture for the next life); bound again by bind_player() to every new life's
## ChainState and Health (AR39: per-life objects are rebound on player_spawned, and nothing keeps
## a previous player). Every connection is a method, never a lambda (a captured RefCounted leaks),
## and no Player node is kept: only the two per-life state objects, to drop their connections.
## First colour: Gutters is World's child, so this _ready runs before World's. It paints the
## current zone (the default, or the last one), then World's first room build sets the room's
## zone and `changed` repaints before the first frame is drawn.
## Predators are read, never listened to (Story 1.27 D1): once per tick, every node of group
## `predator` is asked for the three readers of the HUD's contract (telegraphing(), hunting(),
## stir_level()), each through has_method(). No predator class is named here, so one without them
## (the Weaver, until E2 decides) raises no warning and no error.

var _strips: Array[ColorRect] = []
var _frame: HudFrame
var _pips: HudPips
var _embers: HudEmbers
var _save_icon: HudSaveIcon
var _number: HudChainNumber
var _meter: HudMeter
var _alert: HudAlert
var _cue: HudEdgeCue
var _world: World  # `owner`; null when the gutters are built alone (a test): then no predator is read
var _chain: ChainState  # the bound life's, kept only to disconnect it at the next bind
var _health: Health


func _ready() -> void:
	theme = ThemeBuilder.theme()  ## every HUD element added under the gutters inherits the game font (AR40)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view_w := CameraRig.GUTTER_WIDTH * 2.0 + CameraRig.PLAY_WIDTH
	for x: float in [0.0, view_w - CameraRig.GUTTER_WIDTH]:
		var strip := ColorRect.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.position = Vector2(x, 0.0)
		strip.size = Vector2(CameraRig.GUTTER_WIDTH, get_viewport_rect().size.y)
		add_child(strip)
		_strips.append(strip)
	# After the strips: a later child draws over an earlier one, and anything Gutters drew itself
	# would lie under them all.
	_frame = HudFrame.new()
	_pips = HudPips.new()
	_embers = HudEmbers.new()
	_save_icon = HudSaveIcon.new()
	_number = HudChainNumber.new()
	_meter = HudMeter.new()
	# After HudFrame, so the alert frame is drawn over its rules; the edge cue is last.
	_alert = HudAlert.new()
	_cue = HudEdgeCue.new()
	for part: Control in [_frame, _pips, _embers, _save_icon, _number, _meter, _alert, _cue]:
		add_child(part)
	_apply_palette()
	Game.palette.changed.connect(_apply_palette)
	# Game keeps the same dive all session (AR14), so one connection lasts; a load or a new dive
	# reaches the row through this signal (Game.boot() runs inside World._ready(), after this).
	Game.dive.carried_changed.connect(_embers.show_carried)
	_embers.show_carried(Game.dive.carried)
	Game.save_succeeded.connect(_on_save_succeeded)
	# The ember rows' layout follows the pixel scale (sonlm, 2026-12-10). Game.boot() starts the
	# display inside World._ready(), after this: the first scale arrives through the signal. A
	# World built later in the same session (a test) reads the scale that is already there.
	Game.display.scale_changed.connect(_on_scale_changed)
	_on_scale_changed(Game.display.scale)
	# D2: World is reached through `owner`, the scene's root for every node of world.tscn. The
	# first player_spawned is emitted inside World._ready(), which runs after this one, and the
	# group `world` is still empty here: never look World up by group. Built alone (a test), there
	# is no owner and the HUD shows a full life with nothing held.
	_world = owner as World
	if _world != null:
		_world.player_spawned.connect(bind_player)
		# The bank's seam (Story 1.26 D6): a safe end of the chain and a recovered Ember Cache both
		# arrive here, already as a point of the view. With no World nothing flies.
		_world.embers_banked.connect(_on_embers_banked)
		# The rows count a death's cost (Story 1.29). World's signal, never the Player's `died`: it
		# comes after the cost, with the report.
		_world.player_died.connect(_on_player_died)
		# Every room build (an exit, a respawn, a rest): the warnings of the room that was freed
		# go at once (Story 1.27 D13).
		_world.room_entered.connect(_on_room_entered)


## World.player_spawned (boot and every respawn): drops the last life's ChainState and Health and
## follows the new one's, showing its values at once with no crack left over. A rest
## keeps its Player and emits no player_spawned: the HUD follows it through the signals alone.
func bind_player(player: Player) -> void:
	if _chain != null:
		_chain.held_changed.disconnect(_embers.show_held)
		_chain.changed.disconnect(_on_chain_changed)
		_chain.ended.disconnect(_on_chain_ended)
	if _health != null:
		_health.changed.disconnect(_pips.show_hp)
		_health.damaged.disconnect(_on_damaged)
	_chain = player.chain
	_health = player.health
	_chain.held_changed.connect(_embers.show_held)
	_chain.changed.connect(_on_chain_changed)
	_chain.ended.connect(_on_chain_ended)
	_health.changed.connect(_pips.show_hp)
	_health.damaged.connect(_on_damaged)
	_pips.clear_crack()
	_pips.show_hp(_health.hp)
	_embers.show_held(_chain.held)
	# No pop, no fall, no bar and no ember in the air from the last life.
	_number.reset(_chain.count)
	_meter.reset(_chain.count)
	_embers.clear_flights()
	_embers.clear_death()


## The crack, the flicker, the number's pop, the meter's fall, the embers' flight, the alert's pulse
## and hold and the edge cue's step count physics
## ticks (D7): the UI layer always processes, so they run 60 a real second through a hitstop and a
## pause. Nothing in the HUD keeps a clock on game time: the pip row blinked with the player's
## invulnerability until sonlm's look of 2026-12-10 ("the healthbar shouldn't disappear for a
## moment"), and is whole at all times since. The cling grace is the one value shown that game
## time moves: the Player counts it on its own tick (Story 1.26 D2), and the meter is handed it
## here every tick, so the bar stands still while the Player's tick does.
func _physics_process(_delta: float) -> void:
	var now := Engine.get_physics_frames()
	_pips.tick(now)
	_embers.tick(now)
	_number.tick(now)
	_meter.tick(now)
	if _chain != null:
		_meter.show_cling(_chain.clinging and _chain.count > 0, _chain.cling_fraction())
	if _world != null:
		_read_predators(now)


## The three warnings of Story 1.27, from one pass over group `predator` (D1). This runs after the
## room's lurkers and the camera rig in the same physics frame (the UI layer comes after the room
## holder, the Player and the rig in World's tree, at the same priority: probed, Story 1.27), so
## it reads this tick's states and this tick's play rect.
## - The alert frame: some predator is telegraphing.
## - The edge cue: one entry per predator that has stir_level() and a place (a Node2D);
##   HudEdgeCue.cue_for() says whether it is off screen, on which side and at which row.
## - The flare cost hatch (D3): a lurker is a threat while one stirs (on screen or off),
##   telegraphs or hunts any light. telegraphing() and hunting() are read as they are, every tick:
##   the meter holds the hatch itself (HudMeter.COST_HOLD), as the frame and the cue each hold
##   their own picture, so no reader has to be paced for it (code review, sonlm 2026-12-22).
## Each reader is asked on its own through has_method() (AC1): a predator with only one of them
## raises only that warning.
func _read_predators(now: int) -> void:
	var alert := false
	var hunt := false
	var stir := false
	var entries: Array[Dictionary] = []
	var play := _world.play_rect()
	for node in get_tree().get_nodes_in_group(&"predator"):
		if node.has_method(&"telegraphing") and node.call(&"telegraphing"):
			alert = true
		if node.has_method(&"hunting") and node.call(&"hunting"):
			hunt = true
		if node.has_method(&"stir_level"):
			var level: int = node.call(&"stir_level")
			stir = stir or level > 0
			if node is Node2D:  # a cue needs a place; the hatch does not
				var entry := HudEdgeCue.cue_for(play, (node as Node2D).global_position, level)
				entry.id = node.get_instance_id()
				entries.append(entry)
	_alert.show_alert(alert, now)
	_cue.show_cues(entries, now)
	_meter.show_cost(alert or stir or hunt, now)


## World.room_entered: no frame, cue or hatch of the last room is left, and no minimum, step or
## hold of theirs. The next tick reads the new room's predators. (The cost is cleared for a swap
## that arrives with its chain still held: a scripted cut, once one is built, and a test's
## direct enter_room(). An exit and a rest bank the chain first and a death loses it.)
func _on_room_entered(_room_id: StringName) -> void:
	_alert.reset()
	_cue.reset()
	_meter.clear_cost()


## ChainState.changed: a link, a toss, or the chain's end (0).
func _on_chain_changed(count: int) -> void:
	var now := Engine.get_physics_frames()
	_number.show_count(count, now)
	_meter.show_count(count, now)


## ChainState.ended comes right after changed(0), in the same call: a safe end clears the fall
## that 0 started before anything is drawn (D4). A hit's break keeps it; a death emits no `ended`.
func _on_chain_ended(_links: int, by_hit: bool) -> void:
	if not by_hit:
		_meter.clear_fall()


## World.embers_banked: the embers fly into the carried row from where they were banked.
func _on_embers_banked(amount: int, at_view: Vector2) -> void:
	_embers.bank(amount, at_view, Engine.get_physics_frames())


## World.player_died: the ember rows count from what they showed to what is left.
func _on_player_died(_cause: StringName, cost: Dictionary) -> void:
	_embers.show_death(cost, Engine.get_physics_frames())


## Health.damaged comes before Health.changed, with the HP already lowered: the pips learn both
## here, and the `changed` that follows carries the same HP.
func _on_damaged(amount: int, _cause: StringName) -> void:
	_pips.crack(_health.hp, amount, Engine.get_physics_frames())


## Game.display.scale_changed (a resize, the first window): the ember rows' layout, DESIGN's rule
## in HudArt.stacked_at().
func _on_scale_changed(pixel_scale: float) -> void:
	_embers.set_stacked(HudArt.stacked_at(pixel_scale))


## The slot number is ignored: any written slot is a save (UX-DR41).
func _on_save_succeeded(_slot: int) -> void:
	_save_icon.show_saved()


## The fill, and the clear colour with it: a 352 px room leaves 4 px of clear colour either side
## of it inside the play area, and matching the gutter makes them one band. CanvasModulate never
## tints the clear colour. Set here so the colour has one home (D7). Every HUD part reads its
## colours when it builds its shapes, so a redraw is all a zone change needs (the two ember Labels
## are coloured again by HudEmbers.refresh()).
func _apply_palette() -> void:
	var c := Game.palette.color(Palettes.Role.GUTTER)
	for strip in _strips:
		strip.color = c
	RenderingServer.set_default_clear_color(c)
	_frame.refresh()
	_pips.refresh()
	_embers.refresh()
	_save_icon.refresh()
	_number.refresh()
	_meter.refresh()
	_alert.refresh()
	_cue.refresh()
