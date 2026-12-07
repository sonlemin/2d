class_name Gutters
extends Control
## The two HUD gutters either side of the 360 px play area (UX-DR18), and the gutter HUD's binder
## (Story 1.25; FR36, AR39). Flat strips: their fill and the clear colour follow the active zone's
## gutter role (Story 1.18, UX-DR4). Over the strips, four parts built in code (no .tscn, D15), in
## this order: HudFrame (rules, heart, chain link), HudPips, HudEmbers, HudSaveIcon; Stories 1.26
## and 1.27 add theirs after them. A part draws; this script listens and routes.
## Bound once, in _ready(), to what lasts all session (Game.dive, Game.save_succeeded,
## Game.palette) and to World.player_spawned; bound again by bind_player() to every new life's
## ChainState and Health (AR39: per-life objects are rebound on player_spawned, and nothing keeps
## a previous player). Every connection is a method, never a lambda (a captured RefCounted leaks),
## and no Player node is kept: only the two per-life state objects, to drop their connections.
## First colour: Gutters is World's child, so this _ready runs before World's. It paints the
## current zone (the default, or the last one), then World's first room build sets the room's
## zone and `changed` repaints before the first frame is drawn.

var _strips: Array[ColorRect] = []
var _frame: HudFrame
var _pips: HudPips
var _embers: HudEmbers
var _save_icon: HudSaveIcon
var _chain: ChainState  # the bound life's, kept only to disconnect it at the next bind
var _health: Health
var _dead := false  # the bound life ended: its pips never blink (a dead player's invuln stops counting down)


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
	for part: Control in [_frame, _pips, _embers, _save_icon]:
		add_child(part)
	_apply_palette()
	Game.palette.changed.connect(_apply_palette)
	# Game keeps the same dive all session (AR14), so one connection lasts; a load or a new dive
	# reaches the row through this signal (Game.boot() runs inside World._ready(), after this).
	Game.dive.carried_changed.connect(_embers.show_carried)
	_embers.show_carried(Game.dive.carried)
	Game.save_succeeded.connect(_on_save_succeeded)
	# D2: World is reached through `owner`, the scene's root for every node of world.tscn. The
	# first player_spawned is emitted inside World._ready(), which runs after this one, and the
	# group `world` is still empty here: never look World up by group. Built alone (a test), there
	# is no owner and the HUD shows a full life with nothing held.
	var world := owner as World
	if world != null:
		world.player_spawned.connect(bind_player)


## World.player_spawned (boot and every respawn): drops the last life's ChainState and Health and
## follows the new one's, showing its values at once with no crack and no blink left over. A rest
## keeps its Player and emits no player_spawned: the HUD follows it through the signals alone.
func bind_player(player: Player) -> void:
	if _chain != null:
		_chain.held_changed.disconnect(_embers.show_held)
	if _health != null:
		_health.changed.disconnect(_pips.show_hp)
		_health.damaged.disconnect(_on_damaged)
	_chain = player.chain
	_health = player.health
	_dead = player.is_dead
	_chain.held_changed.connect(_embers.show_held)
	_health.changed.connect(_pips.show_hp)
	_health.damaged.connect(_on_damaged)
	# The old Player is freed with its own connections; this one is new, so never connected twice.
	if not player.died.is_connected(_on_player_died):
		player.died.connect(_on_player_died)
	_pips.clear_crack()
	_pips.show_hp(_health.hp)
	_pips.blink(_blink_alpha())
	_embers.show_held(_chain.held)


## The crack and the flicker count physics ticks (D7): the UI layer always processes, so they run
## 60 a real second through a hitstop and a pause. The blink alone follows game time, on purpose:
## it is the player's own health.invuln, read after the Player's tick (the UI layer comes after
## the Player in the tree), so the pips and the sprite blink as one.
func _physics_process(_delta: float) -> void:
	var now := Engine.get_physics_frames()
	_pips.tick(now)
	_pips.blink(_blink_alpha())
	_embers.tick(now)


## Whole while the tree is paused: game time stops there, so a pause that landed in the blink's
## dark run would hide the pips for as long as it lasted, which is when a player who was just hit
## reads their HP (code review of 1.25; sonlm, 2026-12-07). The blink picks up again on resume.
func _blink_alpha() -> float:
	if _health == null or _dead or get_tree().paused:
		return 1.0
	return Fx.blink_alpha(_health.invuln)


## Health.damaged comes before Health.changed, with the HP already lowered: the pips learn both
## here, and the `changed` that follows carries the same HP.
func _on_damaged(amount: int, _cause: StringName) -> void:
	_pips.crack(_health.hp, amount, Engine.get_physics_frames())


## A lethal hit also starts invulnerability, and a dead player never counts it down: without this
## the pips of a dead life would blink, or sit half-transparent, until the respawn.
func _on_player_died() -> void:
	_dead = true
	_pips.blink(1.0)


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
