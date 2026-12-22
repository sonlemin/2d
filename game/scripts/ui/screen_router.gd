class_name ScreenRouter
extends Control
## One full-screen UI screen at a time (UX-DR23): opening one replaces the current one, never
## stacks on it. It sits after the gutters under World's UI layer, so a screen draws over them.
## The death card is the first screen (Story 1.29): opened on `World.player_died`, replaced by
## RespawnReveal when the next life spawns, which closes itself. The UI kit's menus (1.31) and pause (1.34) open here too.

var _current: Control
var _world: World  # `owner`; null when the router is built alone (a test): then no card opens


func _ready() -> void:
	theme = ThemeBuilder.theme()  ## every screen opened here inherits the game font (AR40)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # an empty router must not eat clicks
	# Through `owner`, as Gutters does: the `world` group is still empty here.
	_world = owner as World
	if _world != null:
		_world.player_died.connect(_on_player_died)
		_world.player_spawned.connect(_on_player_spawned)


func _on_player_died(cause: StringName, cost: Dictionary) -> void:
	var card := DeathCard.new()
	card.setup(_world, cause, cost)
	open(card)


## Only the card: another screen is not the respawn's to replace.
func _on_player_spawned(_player: Player) -> void:
	if not _current is DeathCard:
		return
	var reveal := RespawnReveal.new()
	reveal.setup(_world)
	reveal.finished.connect(_on_reveal_finished.bind(reveal))
	open(reveal)


func _on_reveal_finished(reveal: RespawnReveal) -> void:
	if _current == reveal:
		close()


## The router owns `screen` from here: it must come unparented. Opening the current one again
## keeps it (replacing it with itself would free it).
func open(screen: Control) -> void:
	assert(screen != null, "open() needs a screen; use close() to clear")
	if screen == _current:
		return
	assert(screen.get_parent() == null, "a screen is opened unparented: the router owns it")
	close()
	_current = screen
	add_child(screen)


## Frees the screen only while it is still the router's: one moved elsewhere is not ours to free.
func close() -> void:
	if is_instance_valid(_current) and _current.get_parent() == self:
		remove_child(_current)  # out of the tree now, not at the end of the frame
		_current.queue_free()
	_current = null


func current() -> Control:
	return _current
