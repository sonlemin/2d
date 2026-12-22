class_name DeathCard
extends Control
## What killed you, and how to avoid it (FR37, UX-DR81–85, Story 1.29): the play area dims and one
## to four centred rows say it (one for a death with no cause). The gutters are never covered;
## their ember rows count the loss.
## It shows World's wait and keeps no clock: World respawns the player at DEATH_CARD_TICKS with or
## without a card, and refuses a skip before its lock is over. ScreenRouter opens it on
## `World.player_died` and puts RespawnReveal in its place on `player_spawned`, so it covers the old
## room until the new one stands.

const FADE_TICKS := 12  ## ticks (0.2 s) the dim and the text fade in together (EXPERIENCE State Patterns, Death: "short fade"): together, so a death reads at once even when its hit flash was held back; tune after play.
const DIM := 0.7  ## alpha of the zone surface over the play area (UX-DR81 "70%").
const TEXT_W := 328  ## px of every row's box, 16 px inside the play area on each side (UX-DR81); strings_check.gd holds each DEATH_ row to it.
const CAP := 8  ## px, DESIGN's row of 8 px glyphs: the block is centred by its glyphs, not by its line pitch.

## Cause id -> its two keys (NR2). Whole literals: a composed key would pass no check. smoke_death_card
## holds this table to Health.CAUSES in both directions.
const LINES := {
	&"crawler_walker": ["DEATH_CRAWLER_WALKER_LINE", "DEATH_CRAWLER_WALKER_TIP"],
	&"crawler_hoverer": ["DEATH_CRAWLER_HOVERER_LINE", "DEATH_CRAWLER_HOVERER_TIP"],
	&"lurker": ["DEATH_LURKER_LINE", "DEATH_LURKER_TIP"],
	&"spikes": ["DEATH_SPIKES_LINE", "DEATH_SPIKES_TIP"],
}

var _world: World
var _press := FreshPress.new()


## Builds the card once: nothing on it changes but its alpha. `cost` is World.player_died's report.
## The colours are read here and never again: the zone changes only with a room, and no room is built
## while the card is up.
func setup(world: World, cause: StringName, cost: Dictionary) -> void:
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	var surface := Game.palette.color(Palettes.Role.SURFACE)
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(surface, DIM)
	dim.position = Vector2(HudArt.PLAY_X, 0)
	dim.size = Vector2(HudArt.PLAY_END - HudArt.PLAY_X, HudArt.VIEW_H)
	add_child(dim)
	var rows := keys(cause, cost)
	@warning_ignore("integer_division")
	var top := (HudArt.VIEW_H - (TextStyle.BODY_PITCH * (rows.size() - 1) + CAP)) / 2
	for i in rows.size():
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text = tr(rows[i])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.label_settings = TextStyle.play_text(Game.palette.color(Palettes.Role.HP if i == 0 else Palettes.Role.LABEL), surface)
		@warning_ignore("integer_division")
		l.position = Vector2((HudArt.VIEW_W - TEXT_W) / 2, top + TextStyle.BODY_PITCH * i - TextStyle.CAP_TOP)
		l.size = Vector2(TEXT_W, 0)
		add_child(l)


## The rows, top to bottom (UX-DR82, UX-DR83): the cause, the tip, what the tier left behind, the
## earlier cache this death destroyed. All from the death's own report, never from the slot's tier.
static func keys(cause: StringName, cost: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.assign(LINES.get(cause, ["DEATH_UNKNOWN_LINE"]))
	if cost.tier == &"hard":
		out.append("DEATH_TIER_HARD")
	elif cost.carried_cached > 0:
		# Only when embers were left: it sends the player back for them (sonlm, 2026-12-22).
		out.append("DEATH_TIER_NORMAL")
	if cost.cache_destroyed > 0:
		out.append("DEATH_CACHE_GONE")  # any tier (sonlm, 2026-11-26)
	return out


## The UI layer runs in a pause and World does not: a paused death neither fades nor takes a press
## (Story 1.34 pauses it on a focus loss). -1 is a respawn on its way: the picture stays as it is
## until ScreenRouter frees it.
func _physics_process(_delta: float) -> void:
	if get_tree().paused or _world.death_ticks() < 0:
		return
	modulate.a = clampf(float(_world.death_ticks()) / FADE_TICKS, 0.0, 1.0)
	if _press.poll():
		_world.skip_death()  # World refuses it before the lock is over
