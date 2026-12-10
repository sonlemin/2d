class_name HudFrame
extends Control
## The gutter HUD's still parts (Story 1.25 AC3, Story 1.26 AC12; UX-DR18, UX-DR30, UX-DR31): the
## two 1 px rules of each gutter over the full height, and the chain icon at the top of the right
## gutter, over the chain number. The left gutter has no icon since sonlm's look of 2026-12-10:
## the heart stood over the pips until they became hearts themselves. The chain icon was hidden at
## the same look (an upright ring, alone there, read as a 0) and is back as two joined links,
## sonlm's pick at Story 1.26's art sheet.
## A child of Gutters, after the strips: a parent's own _draw() lies under
## its children, so Gutters could not draw them itself.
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
	HudArt.add(out, HudArt.runs(HudArt.LINK, Vector2i(HudArt.RIGHT_ICON_X, HudArt.ICON_TOP)), Game.palette.color(Palettes.Role.LABEL))
	return out


## Game.palette.changed, through Gutters.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
