class_name HudFrame
extends Control
## The gutter HUD's still parts (Story 1.25 AC3; UX-DR18, UX-DR30, UX-DR31): the two 1 px rules of
## each gutter over the full height. No icon since sonlm's look of 2026-12-10: the heart stood over
## the pips until they became hearts themselves, and the chain link, alone over where Story 1.26
## puts the chain number and the meter, read as a 0 ("Hide the link"; HudArt.LINK waits for 1.26).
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
	return out


## Game.palette.changed, through Gutters.
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	HudArt.play(self, shapes())
