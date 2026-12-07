class_name HudFrame
extends Control
## The gutter HUD's still parts (Story 1.25 AC3; UX-DR18, UX-DR30, UX-DR31): the two 1 px rules of
## each gutter over the full height, the heart over the pips and the chain link over where the
## chain number and the meter go (Story 1.26). A child of Gutters, after the strips: a parent's own
## _draw() lies under its children, so Gutters could not draw them itself.
## Static: it redraws only when the palette changes (refresh()).


func _ready() -> void:
	HudArt.place(self)


## Every rect drawn now, {rect, color} in screen pixels. Colours are read here, on every build, so
## a zone change needs only a redraw (AC9).
func shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rule := Game.palette.color(Palettes.Role.RULE)
	for i in HudArt.RULE_XS.size():
		out.append({rect = Rect2(HudArt.RULE_XS[i], 0, HudArt.RULE_WS[i], HudArt.VIEW_H), color = rule})
	var label := Game.palette.color(Palettes.Role.LABEL)
	HudArt.add(out, HudArt.runs(HudArt.HEART, Vector2i(HudArt.LEFT_ICON_X, HudArt.ICON_TOP)), label)
	HudArt.add(out, HudArt.runs(HudArt.LINK, Vector2i(HudArt.RIGHT_ICON_X, HudArt.ICON_TOP)), label)
	return out


## Game.palette.changed, through Gutters.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
