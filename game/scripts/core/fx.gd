class_name Fx
## One-shot hit effects built in code (no art needed). Unshaded so they read in the dark. Popups
## draw TextStyle.play_text (Story 1.17), outlined in the active zone's surface (Game.palette,
## read when the popup is made: it lives 0.6 s and zones change only at a cut; Story 1.18 D8).
## Also the accessibility gate (AR57, Story 1.16 D1): the only script that reads reduce flashing,
## screen shake and reduced motion (lint a11y_gate). Camera shake, the invulnerability blink and the
## UI kit's easing ask the readers below; there are no per-effect toggles. EFFECTS declares each
## effect with its rate: test_fx holds the periodic ones to the caps, and the hit burst (sparks,
## light swell, camera kick) and a bank's sparks and bloom play at most once per BURST_GAP_TICKS
## between them, by burst_allowed() (NFR8, UX-DR125).

const SPARK := Palettes.AMBER  ## the reserved chain-amber, one home (Story 1.18 D8; was Color(1.0, 0.82, 0.48), #ffd17a)
const SPARK_COUNT := 14  ## particles per pogo spark burst; presentation (M1 value, was pop()'s default).
const INVULN_BLINK_HZ := 2.5  ## Hz the player blinks while invulnerable (GDD Combat damage table "blinking at 2.5 Hz"; UX-DR125 blinks are 2.5 Hz).
const INVULN_LIT := 0.625  ## fraction of each blink period drawn lit (M1: 0.25 s of 0.4 s), so the player is visible more than not.
const EYE_PULSE_HZ := 2.0  ## Hz of the lurker's telegraph eye pulse, a smooth sine (GDD Predators "pulse at 2 Hz"; the pulse cap is 2 Hz, so nothing may raise it; was lurker.EYE_PULSE_HZ).
const ALERT_PULSE_HZ := 2.0  ## Hz of the gutter alert frame's pulse, a smooth sine in real time (GDD Predators: Lurker "a pulsing red frame (≤ 2 Hz)"; the pulse cap is 2 Hz, so nothing may raise it; Story 1.27).
const ALERT_DIM := 0.4  ## alpha of the alert frame at the bottom of its pulse: still a clear red line, since the frame must never read as gone (DESIGN Components, Alert frame: "its alpha moves between 1.0 and 0.4"; Story 1.27 D5; kept by sonlm at the laptop look, 2026-12-17: "A. Ok"; reviewed with the frame on screen at Story 1.30).
const EDGE_GLOW_HZ := 2.0  ## Hz of the edge cue's glow, between its floor and full predator red (EXPERIENCE A12: "the glow pulses at 2 Hz, matching the lurker eye pulse"; within the pulse cap; Story 1.27).
const STEADY_ALPHA := 0.5  ## alpha a blink holds instead under reduce flashing (UX-DR126 "steady transparency"): still clearly visible.
const POPUP_RISE := 14.0  ## px a popup rises over its life; presentation (M1 value, was inline).
const POPUP_TIME := 0.6  ## s a popup lives (EXPERIENCE Game Feel, Bank: "rises and fades over 600 ms"; was 0.85 s: a 0.6 s fade after 0.25 s).
const POPUP_HOLD := 0.3  ## s of POPUP_TIME it is whole before it fades over the rest (Story 1.26 AC3): the text can be read first.
const POPUP_CAP := 6  ## px, Fusion's cap height at size 8 (DESIGN Typography): a popup's cap bottom is CAP_TOP + this under its Label's top.
## A bank's burst (Story 1.26 AC3, D7; EXPERIENCE Game Feel "Bank burst and bloom"; tune after
## play): sparks shaped as a kill's, fewer and shorter, and one soft additive glow.
const BANK_SPARKS := 12  ## particles in a bank's burst (a kill's is SPARK_COUNT 14); presentation.
const BANK_BURST_TIME := 0.3  ## s the bank's sparks live and its bloom fades over; presentation.
const BANK_BLOOM_SCALE := 0.25  ## scale of art/light.png (128 px) for the bloom: 32 px across; presentation.
const BANK_BLOOM_ALPHA := 0.5  ## the bloom's alpha on its first frame; it only falls from there.
const SHIVER_RATE := 40.0  ## rad/s of the lurker's telegraph body shiver, about 6.4 Hz at ±0.5 px; presentation (M1 value, was inline in lurker.gd).
## Warm-up draws at this alpha: the lowest the canvas renderer still draws. Probed on 4.7.2:
## RendererCanvasCull::_cull_canvas_item skips an item whose combined modulate alpha is < 0.007, so
## 1/255 would be culled and warm up nothing (Story 1.16 D10).
const WARM_ALPHA := 0.01
## Process frames the warm-up items live. Counted in frames, not seconds: a slow frame right after a
## load would end a timer before anything was drawn (code review 1.16). Three frame starts leave two
## drawn frames, whether the room loads in _ready, on a physics tick or in _process.
const WARM_FRAMES := 3
## The hit flash (Story 1.19 D9, epics 1.19, UX-DR126), counted in physics ticks: they run at 60 per
## real second even in a hitstop, and a hit can land in a pogo's. Reviewed at the CP2 gate (1.30).
const HIT_FLASH_TICKS := 4  ## ticks (67 ms) the sprite draws pure white from the hit tick (epics 1.19 "67 ms white"); reviewed at 1.30.
const HIT_DIM_TICKS := 6  ## ticks (100 ms) of the dim that replaces the white under reduce flashing (UX-DR126 "a short dim"); reviewed at 1.30.
const HIT_DIM := 0.6  ## self_modulate brightness of that dim (epics 1.19 "60%"; UX-DR126); reviewed at 1.30.
## Ticks from one white flash to the next (Q1, sonlm 2026-11-22: once per second). With the 2.5 Hz
## invulnerability blink, hits back to back at the 0.6 s invulnerability reach 4 flashes per second
## without it, and 3.0 with it (NFR8; simulated in test_fx). The dim and the blink always run.
## Reviewed at 1.30.
const HIT_FLASH_GAP_TICKS := 60
## Ticks from one hit burst to the next (NFR8: 3 flashes a second is one per 20 ticks, the number
## tests/spec.gd holds as POGO_GAP_MIN). The burst is what a swing's hit plays at the player: the
## sparks on each body it kills (sonlm, 2026-12-02: the kill's, not the hit's before it), and for
## a counted pogo hit the light swell and the camera kick (the popup over each hit is gone: Story
## 1.26 Q2, sonlm 2026-12-10). A bank's sparks and bloom share the gap and its one stamp (Story
## 1.26 D7): a Snuff can bank 8 ticks after a hit's burst. The attack cooldown allows a swing every 0.22 s, and the bounce does not always
## lift the pogo box out of a row: at a capped chain a late press and a step to a neighbour
## measured two counted hits 18 frames apart, and two ground slashes come 14 apart (2026-11-29).
## So the cap is on the burst, never on the hit (sonlm, 2026-11-29): a hit inside the gap counts in
## full (link, bounce, hitstop, the kill) and plays no burst. Ticks, so a hitstop cannot stretch it.
const BURST_GAP_TICKS := 20
## Ticks from one change of the held ember's shape to the next (Story 1.25 D7; NFR8, UX-DR125:
## "the HUD never flashes"; tune after play). 3 changes a second is one per 20 ticks, taken as a
## floor between any two changes, which a free-running phase can't promise: a bank and a new hit
## around a change would put four in one second. Ticks, so a hitstop cannot stretch it.
const FLICKER_TICKS := 20

## A killed crawler's husk (experiment 2026-12-02, sonlm: "there should be more impact"): its
## sprite, knocked away from the hit and shrinking to nothing. Motion only, so it plays on every
## kill, the ones whose burst is quiet too.
const HUSK_TICKS := 14  ## ticks (0.23 s of real time) a husk lives; presentation, reviewed at the feel check.
const HUSK_SPEED := 130.0  ## px/s away from the hit; presentation.
const HUSK_HOP := -70.0  ## px/s added upward, so a slashed husk arcs instead of sliding; presentation.
const HUSK_GRAVITY := 600.0  ## px/s² on the husk; presentation.
const HUSK_SCALE := Vector2(1.4, 0.6)  ## the squash it starts from, as a hit's; presentation.

enum Kind { ONCE, PULSE, BLINK, MOTION }

## Everything in the game that flashes, blinks, pulses, shakes or eases (NFR8, UX-DR125, Story 1.16
## D3). A new effect adds its row here and draws through this gate.
## - hz is 0 for ONCE: a one-shot's rate is its trigger's. The cooldown alone does not hold the cap
##   (0.22 s apart is 4.5 per second), so the hit burst (sparks, camera kick, light kick) is
##   gated: the Player asks burst_allowed() once per tick and plays it at most once per
##   BURST_GAP_TICKS (smoke_burst holds it on a late press, an uncounted kill and two slashes).
##   A bank's burst asks the same gate after the tick's swing (smoke_hud_chain).
##   smoke_bot still measures the smallest gap between two pogo hits in every spine room against
##   Spec.POGO_GAP_MIN: on the bot's line no hit loses its burst.
## - MOTION moves or scales a sprite without changing its brightness: declared here, not rate-capped
##   (the cap is on flashes). Its hz is the rate it runs at, for the record.
## - `reduced` names the reduced variant in words; a row without one says why in `why`.
## - `fn` names the Fx function that draws it ("" when it lives elsewhere). test_fx checks that every
##   public effect function on Fx has a row; an effect drawn elsewhere is declared by hand.
const EFFECTS := {
	&"pogo_sparks": {kind = Kind.ONCE, hz = 0.0, fn = "pop", reduced = "reduce flashing: half the count, max size 2 -> 1 px (the 1 px floor, D5)",
			why = "part of the hit burst: the Player plays them on each body a swing kills (sonlm, 2026-12-02: the kill gets the sparks, not the hit before it), at most once per BURST_GAP_TICKS (burst_allowed()), a gap a bank's burst counts in too (bank_burst)"},
	&"popup": {kind = Kind.ONCE, hz = 0.0, fn = "popup", reduced = "reduced motion: fades in place, no rise",
			why = "the text primitive under bank_popup(), its one caller in play since Story 1.26 (the M1 bank and loss popups and the popup over each hit are gone): outlined 8 px text, whole for POPUP_HOLD and gone at POPUP_TIME"},
	&"bank_popup": {kind = Kind.ONCE, hz = 0.0, fn = "bank_popup", reduced = "reduced motion: fades in place, no rise",
			why = "one per safe end of a chain that held embers (a landing, a Snuff, a cling timeout, a room exit; never a hit break, a death or a Flare Toss): outlined 8 px text that appears once and only fades, so it has no gate, and a bank without it would say nothing (Story 1.26 D7)"},
	&"bank_burst": {kind = Kind.ONCE, hz = 0.0, fn = "bank_burst", reduced = "reduce flashing: 6 sparks at half alpha, no bloom",
			why = "shares the hit burst's gate and its stamp, Player.last_burst_frame: the Player asks burst_allowed() at the end of its tick, after the swing, so a bank inside BURST_GAP_TICKS of a burst has no sparks, a burst inside it after a bank's is quiet, and a kill on the landing tick keeps its sparks (Story 1.26 D7)"},
	&"chain_pop": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "the gutter's chain number is drawn 1 px higher for 4 ticks on each link (hud_chain_number.gd): a change of place in one colour, never of brightness, and the same under reduced motion (EXPERIENCE Game Feel, Chain +1: \"Same\")"},
	&"chain_step": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "the chain number takes its next size at 3, 6 and 10 links, 2 px of cap each, and a smaller one when a Flare Toss crosses a step (hud_chain_number.gd): a change of shape in one colour"},
	&"cling_drain": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "the gutter's grace bar and the cue beside the player shorten from the top as the cling grace runs out (hud_meter.gd, cling_cue.gd): a length that only falls while it shows, in one colour; it is the cling's only warning, so reduced motion keeps it"},
	&"meter_fall": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "once per chain broken by a hit or a death, and hits are at least the 0.6 s invulnerability apart: the lit segments fall and fade over 18 ticks (hud_meter.gd); the alpha only falls, so nothing brightens, and the outlines they leave are drawn at once"},
	&"ember_fly": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "reduced motion: no flight, the count is shown at once",
			why = "at most 5 embers of 5 x 5 px fly from a bank into the carried row over 30 ticks (hud_embers.gd): steady amber on the move, no change of brightness"},
	&"alert_frame": {kind = Kind.PULSE, hz = ALERT_PULSE_HZ, fn = "alert_alpha", reduced = "reduce flashing: solid, no pulse",
			why = "the 1 px predator-red frame around both gutters while a lurker telegraphs (hud_alert.gd, Story 1.27): its alpha moves between ALERT_DIM and 1.0 at 2 Hz, from full on the tick it appears, and never restarts while it shows; it shows at least 24 ticks, so it appears at most 3 times a second (UX-DR39, UX-DR126)"},
	&"edge_glow": {kind = Kind.PULSE, hz = EDGE_GLOW_HZ, fn = "glow_mix", reduced = "reduce flashing: steady at full strength",
			why = "the 2 px strip beside the off-screen edge eye (hud_edge_cue.gd, Story 1.27): its core moves between the zone's glow floor and full predator red at 2 Hz and is never weaker than the floor (UX-DR9), so the pulse is a small change of one colour, about 1.4 : 1"},
	&"edge_cue": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "the eye at the play-area edge for a lurker stirring off screen (hud_edge_cue.gd): its picture (none, half, open) changes at most once per 21 ticks (HudEdgeCue.STEP_TICKS), under 3 changes a second however the lurker flips across the edge; its height follows the lurker, which is motion"},
	&"cost_hatch": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "diagonal lines in the gutter colour over the lit meter segments a Flare Toss would spend (hud_meter.gd, Story 1.27): a change of shape, not of brightness; it shows while a lurker stirs, telegraphs or hunts and for 24 ticks from the last such tick (HudMeter.COST_HOLD: sonlm, 2026-12-22), so it appears at most 3 times a second whatever a predator's readers do; it also follows the player's own hits and tosses"},
	&"camera_shake": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "shake off: none (CameraRig asks shake_on())",
			why = "part of the hit burst: World kicks the rig on Player.hit_burst, never on pogo_hit (burst_allowed())"},
	&"light_kick": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "one 18 px swell of the player's light, eased back, per counted pogo hit that plays its burst (LightSource.kick(), from player.gd; burst_allowed()): a change of radius, never an on/off flash"},
	&"swing_arcs": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "the slash and pogo arcs (player.gd) show for the 0.12 s or 0.22 s a swing can hit, once per Attack press: the player's own action at their own pace, not a flash the game plays at them (sonlm's laptop look, 2026-11-21: reads as a normal attack)"},
	&"invuln_blink": {kind = Kind.BLINK, hz = INVULN_BLINK_HZ, fn = "blink_alpha", reduced = "reduce flashing: steady transparency (STEADY_ALPHA)"},
	&"lurker_eye_pulse": {kind = Kind.PULSE, hz = EYE_PULSE_HZ, fn = "pulse", reduced = "",
			why = "the telegraph must read by motion, not colour alone (UX-DR129), and 2 Hz is within the pulse cap"},
	&"lurker_eye_open": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "the eyes open from a slit over 0.2 s, once per telegraph (lurker.gd): part of the warning (UX-DR129)"},
	&"lurker_shiver": {kind = Kind.MOTION, hz = SHIVER_RATE / TAU, fn = "", reduced = "",
			why = "a ±0.5 px body shiver while a lurker telegraphs (lurker.gd): part of the warning, which must read by motion (UX-DR129); reduced motion covers UI easing and popups (UX-DR127)"},
	&"pogo_squash": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "the sprite stretches to (0.75, 1.3) on a pogo hit and eases back on the physics tick, one tick = 1/60 s of real time, so it shows through the hitstop (player.gd, Story 1.19): hit feedback on the player's own action; reduced motion covers UI easing and popups (UX-DR127)"},
	&"crawler_flinch": {kind = Kind.MOTION, hz = 0.0, fn = "", reduced = "",
			why = "a crawler that survives a hit squashes to (1.4, 0.5), its sprite jolts 6 px away from the hit, and it eases to a dented (1.15, 0.7) that it keeps (crawler.gd; experiment 2026-12-02): the enemy's own answer to a hit, which is all a hit that does not kill shows of the enemy, so it is a change of shape and place and never of brightness; once per crawler per attack cooldown at most; reduced motion covers UI easing and popups (UX-DR127)"},
	&"crawler_husk": {kind = Kind.MOTION, hz = 0.0, fn = "husk", reduced = "",
			why = "a killed crawler's sprite is knocked away from the hit and shrinks to nothing over HUSK_TICKS (experiment 2026-12-02): a copy of a sprite that was already on screen, moved and scaled with no change of brightness or alpha, so every kill shows it, the ones inside the burst gap too; reduced motion covers UI easing and popups (UX-DR127)"},
	&"hit_flash": {kind = Kind.ONCE, hz = 0.0, fn = "hit_flash", reduced = "reduce flashing: a 100 ms dim to 60% (self_modulate) instead of the white (UX-DR126 \"a short dim\")",
			why = "a white flash starts at most once per HIT_FLASH_GAP_TICKS (60): with the 2.5 Hz blink, hits back to back at the 0.6 s invulnerability would reach 4 flashes per second (Q1, sonlm 2026-11-22; NFR8)"},
	&"flare_fade": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "a flare's light and sprite fall in a straight line over its last 1.0 s and never rise (flare.gd, Flare.FADE_TIME); one per flare, and a fade is not a flash, so reduce flashing leaves it (GDD Flare Toss \"fades out smoothly, with no flashing\")"},
	&"flare_light": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "a toss adds one steady light at the pre-toss radius where the player's own light already is, while the player's eases down to the new chain (flare.gd, player.gd): brightness steps once and never blinks; the cap's swap removes one light as it adds one, and a toss needs a Light tap and 2 links, so four taps from a full chain are the most before the next pogo"},
	&"held_flicker": {kind = Kind.PULSE, hz = 60.0 / (2 * FLICKER_TICKS), fn = "flicker_next", reduced = "reduce flashing: the still ember",
			why = "two cells of the top edge of the gutter's held ember (2 px of the 5 x 5 grid side by side; 8 px of 10 x 10 in the stacked block; sonlm's looks of 2026-12-10) change at most every FLICKER_TICKS (20), 3 changes a second, in the same colour and alpha: a change of shape, never of brightness (hud_embers.gd, Story 1.25 D7)"},
	&"pip_crack": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "reduced motion: no shake",
			why = "one per hit on the player, and hits are at least the 0.6 s invulnerability apart: a 7 x 7 heart pip changes shape for 30 ticks, shaken 2 px then 1 px for the first 24, and empties to an outline; nothing flashes, and the row never blinks (hud_pips.gd, Story 1.25 D6; lengthened from 12 ticks and 1 px at sonlm's look, 2026-12-09; the row's blink removed at the look of 2026-12-10)"},
	&"autosave_icon": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "the gutter's lantern appears once per save and is steady for its whole 1000 ms hold (hud_save_icon.gd, Story 1.25; UX-DR41)"},
	&"ember_count": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "reduced motion: the new values at once",
			why = "once per death, and deaths are at least 36 ticks apart: the gutter's two ember counts run to their new values over 30 ticks, digits changing in one steady colour, and a row that lost everything ends as its icon's outline until the next life: two changes of shape a death, on the held ember's own clock (HudEmbers._tick_icons()): an outline comes or goes no sooner than FLICKER_TICKS after the icon's last change, whatever that was, and the flicker stands still through the count and under an outline. So after the earliest restart the outlines stay 14 ticks into the next life, and under reduced motion (no count) they come up to 19 ticks after the death; a number is never late (hud_embers.gd, Story 1.29; the one clock since its code review, which measured four changes of the icon inside a second without it)"},
	&"death_card": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "one per death, and a next life starts at least 36 ticks after it: the play area dims to the zone surface and the card's text comes with it over 12 ticks (death_card.gd, Story 1.29); the alpha only rises and the card goes with the room's rebuild, so nothing flashes, nothing moves, and reduced motion (UX-DR127: UI easing and popups) has nothing to take away"},
	&"respawn_reveal": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "reduced motion: the play area fades in whole, no circle",
			why = "once per death, and deaths are at least 36 ticks apart: the dark over the play area (the zone surface at 90%, a step darker than the death card's dim) opens as a circle from the diver over 30 ticks (respawn_reveal.gd, Story 1.29). The circle follows the diver, so for one who stands or walks every pixel turns from dark to the room once, and behind one who jumps away at once the dark comes back for a few ticks before the circle grows past it (measured in the code review: 536 of the 97,200 pixels, on ticks 2 to 5): once per death at most, an edge that moves, never a pulse"},
	&"anchor_light": {kind = Kind.ONCE, hz = 0.0, fn = "", reduced = "",
			why = "one small sprite turns from cold to amber, once per object per slot, and is steady afterwards (lantern_anchor.gd; a Lift Station is one too): a change of frame on a touch, nothing flashes or pulses, and a lantern is a sprite, never a light (Story 1.24 D10)"},
}

static var _unshaded_material: CanvasItemMaterial
static var _additive_material: CanvasItemMaterial
static var _flash_material: ShaderMaterial


## Shared by every code-built effect, built once (project-context: cache materials as statics, never
## one per effect; AR46). Unshaded, so it reads in the dark.
static func unshaded() -> CanvasItemMaterial:
	if _unshaded_material == null:
		_unshaded_material = CanvasItemMaterial.new()
		_unshaded_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded_material


## Sprite glows (BudgetLight's fallback, Story 1.12): added onto the dark and unshaded, so a
## demoted light still shows as a glow instead of vanishing under the darkness.
static func additive() -> CanvasItemMaterial:
	if _additive_material == null:
		_additive_material = CanvasItemMaterial.new()
		_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_additive_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _additive_material


## The hit flash's look (Story 1.19 D9): every opaque texel pure white, unshaded so the darkness
## can't dim it, transparent texels untouched. `modulate` can't make a sprite white (it multiplies),
## so the flash swaps this in for its ticks only; the normal draw path is unchanged. Probed on 4.7.2:
## #ffffff under the dark CanvasModulate, and it composes with the blink's modulate.a. Built in code
## and cached (no .tres; AR46), and drawn once by warm_up().
static func flash_material() -> ShaderMaterial:
	if _flash_material == null:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nrender_mode unshaded;\nvoid fragment() {\n\tCOLOR.rgb = vec3(1.0);\n}\n"
		_flash_material = ShaderMaterial.new()
		_flash_material.shader = shader
	return _flash_material


## Q1 (sonlm, 2026-11-22): a new white flash only when the last one started at least
## HIT_FLASH_GAP_TICKS ago. Ticks are Engine.get_physics_frames() values; `last` < 0 is never.
static func white_flash_allowed(last: int, now: int) -> bool:
	return last < 0 or now - last >= HIT_FLASH_GAP_TICKS


## NFR8 (sonlm, 2026-11-29): a new hit burst only when the last one played at least
## BURST_GAP_TICKS ago. Ticks are Engine.get_physics_frames() values; `last` < 0 is never. The
## caller asks once per tick and records `now` only when the burst plays: a hit that stayed quiet
## must not push the next burst back.
static func burst_allowed(last: int, now: int) -> bool:
	return last < 0 or now - last >= BURST_GAP_TICKS


## Draws the hit flash on `item` at `tick` ticks after the hit (0 = the hit tick), and restores it
## once it is over (`material` null, `self_modulate` white). Returns true while it still draws, so the
## caller keeps ticking it, and false once it has restored. White for HIT_FLASH_TICKS when `white`
## (the gap allowed one, white_flash_allowed()); under reduce flashing, a dim to HIT_DIM for
## HIT_DIM_TICKS instead, on every hit (UX-DR126). The gate is read on every tick, so a setting
## flipped mid-flash restores cleanly. The caller owns `material` and `self_modulate` meanwhile.
static func hit_flash(item: CanvasItem, tick: int, white := true) -> bool:
	var reduced := reduce_flashing()
	var length := HIT_DIM_TICKS if reduced else (HIT_FLASH_TICKS if white else 0)
	if tick < 0 or tick >= length:
		item.material = null
		item.self_modulate = Color.WHITE
		return false
	if reduced:
		item.material = null
		item.self_modulate = Color(HIT_DIM, HIT_DIM, HIT_DIM, 1.0)
	else:
		item.material = flash_material()
		item.self_modulate = Color.WHITE
	return true


## AR57: true when blinks hold steady and sparks shrink (UX-DR126). Read live, so a DevTools --set
## or an Options change applies at once.
static func reduce_flashing() -> bool:
	return Game.settings.reduce_flashing


## FR38, UX-DR128: false means the camera never shakes; freeze frames and sparks stay.
static func shake_on() -> bool:
	return Game.settings.shake


## UX-DR127: true when popups stay put and UI easing snaps (the menu kit reads it when it lands).
static func reduced_motion() -> bool:
	return Game.settings.reduced_motion


## The invulnerability blink's alpha with `remaining` s of it left: lit for INVULN_LIT of each
## 1 / INVULN_BLINK_HZ period, dark for the rest (M1's 0.25 s of 0.4 s), or STEADY_ALPHA throughout
## under reduce flashing (UX-DR126). 1.0 once it is over. The player's sprite alone: the gutter's
## pip row drew it too until sonlm's look of 2026-12-10, and is whole at all times since.
static func blink_alpha(remaining: float) -> float:
	if remaining <= 0.0:
		return 1.0
	if reduce_flashing():
		return STEADY_ALPHA
	var period := 1.0 / INVULN_BLINK_HZ
	return 1.0 if fmod(remaining, period) < INVULN_LIT * period else 0.0


## The held ember's next frame (0 the ember, 1 its flicker frame; Story 1.25 D7), asked once per
## physics tick with the ticks since the frame last changed: no change inside FLICKER_TICKS,
## whatever else happened; past it the frame alternates while `on` (embers are held) and rests on 0
## otherwise, and under reduce flashing (UX-DR126). So two changes are never under FLICKER_TICKS
## apart: the caller counts the ticks since its last change and resets them only on a change.
static func flicker_next(frame: int, ticks_since_change: int, on: bool) -> int:
	if ticks_since_change < FLICKER_TICKS:
		return frame
	if on and not reduce_flashing():
		return 1 - frame
	return 0


## 0..1 sine at `hz`, the shape of every smooth pulse (the lurker's eyes; the alert frame and the
## edge cue's glow, Story 1.27, through alert_alpha() and glow_mix()).
static func pulse(t: float, hz: float) -> float:
	return 0.5 + 0.5 * sin(t * TAU * hz)


## The gutter alert frame's alpha `ticks` physics ticks after it appeared (Story 1.27 D5): 1.0 on
## tick 0, so the frame is at its strongest on the tick it appears, then a sine down to ALERT_DIM
## and back at ALERT_PULSE_HZ. Never outside [ALERT_DIM, 1.0]. 1.0 throughout under reduce
## flashing (UX-DR126: "solid, no pulse"). HUD ticks are real time: 60 a second through a hitstop
## and a pause, which is the time NFR8's cap is counted in.
static func alert_alpha(ticks: int) -> float:
	if reduce_flashing():
		return 1.0
	var t := float(ticks) / Engine.physics_ticks_per_second
	# A quarter period ahead: the sine starts at its peak.
	return ALERT_DIM + (1.0 - ALERT_DIM) * pulse(t + 0.25 / ALERT_PULSE_HZ, ALERT_PULSE_HZ)


## How far the edge cue's glow is from its floor (0.0) toward full predator red (1.0) on physics
## frame `now` (Story 1.27 D6, D12). The floor is the weakest the glow may be (UX-DR9), so the
## mix only ever adds to it. 1.0 under reduce flashing: the strongest steady signal.
static func glow_mix(now: int) -> float:
	if reduce_flashing():
		return 1.0
	return pulse(float(now) / Engine.physics_ticks_per_second, EDGE_GLOW_HZ)


## The hit spark (Story 1.16 D6): the Player plays it on each body a swing kills, when the hit
## burst is allowed (burst_allowed(); this function itself never asks, so the caller must). Under
## reduce flashing, half the count and a 1 px max size (UX-DR126). "Half the size" keeps the 1 px
## floor (D5): a 0.5 px quad at nearest filter drops in and out between pixel centres, a flicker of
## its own.
static func pop(parent: Node, pos: Vector2, amount := SPARK_COUNT) -> void:
	_sparks(parent, pos, amount, 0.35, SPARK)


## A bank's burst (Story 1.26 AC3, D7): BANK_SPARKS sparks shaped as a kill's, living
## BANK_BURST_TIME, and the bloom, one additive sprite of the light texture that fades from
## BANK_BLOOM_ALPHA to nothing over the same time and frees itself. Under reduce flashing: half
## the sparks, at half alpha and 1 px, and no bloom (UX-DR126; EXPERIENCE "toned down"). It never
## asks the gate: the Player does, at the end of its tick, and records last_burst_frame.
static func bank_burst(parent: Node, pos: Vector2) -> void:
	var reduced := reduce_flashing()
	_sparks(parent, pos, BANK_SPARKS, BANK_BURST_TIME, Color(SPARK, 0.5) if reduced else SPARK)
	if reduced:
		return
	var b := Sprite2D.new()
	b.material = additive()
	b.texture = preload("res://art/light.png")
	b.scale = Vector2(BANK_BLOOM_SCALE, BANK_BLOOM_SCALE)
	b.modulate = Color(SPARK, BANK_BLOOM_ALPHA)
	parent.add_child(b)
	b.global_position = pos
	b.reset_physics_interpolation()
	var tw := b.create_tween()
	tw.tween_property(b, "modulate:a", 0.0, BANK_BURST_TIME)
	tw.tween_callback(b.queue_free)


## One burst of sparks, the shape pop() and bank_burst() share: thrown every way from `pos`,
## falling, freed when they finish. Reduce flashing halves the count and holds the size at 1 px.
static func _sparks(parent: Node, pos: Vector2, amount: int, lifetime: float, color: Color) -> void:
	var reduced := reduce_flashing()
	var p := CPUParticles2D.new()
	p.material = unshaded()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(int(amount * 0.5) if reduced else amount, 1)  # CPUParticles2D rejects an amount below 1
	p.lifetime = lifetime
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0 if reduced else 2.0
	p.color = color
	p.global_position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A killed body's husk: `source`'s sprite as it is drawn now, thrown `away` (a direction, or
## zero for none) and shrunk to nothing. The body itself is freed by its owner at once; this is
## only what is left to look at. It frees itself.
static func husk(parent: Node, source: Sprite2D, away: Vector2) -> void:
	var h := Husk.new()
	h.texture = source.texture
	h.hframes = source.hframes
	h.vframes = source.vframes
	h.frame = source.frame
	h.flip_h = source.flip_h
	h.material = source.material
	h.velocity = away.normalized() * HUSK_SPEED + Vector2(0.0, HUSK_HOP)
	parent.add_child(h)
	h.global_position = source.global_position
	h.scale = HUSK_SCALE
	h.reset_physics_interpolation()


## Moved on the physics tick at one tick = 1/60 s of real time, as the pogo squash is, so it
## plays through the hitstop of the hit that made it.
class Husk extends Sprite2D:
	var velocity := Vector2.ZERO
	var _age := 0

	func _physics_process(_delta: float) -> void:
		var real := 1.0 / Engine.physics_ticks_per_second
		_age += 1
		velocity.y += Fx.HUSK_GRAVITY * real
		position += velocity * real
		var k := float(_age) / Fx.HUSK_TICKS
		scale = Fx.HUSK_SCALE * (1.0 - k * k)
		if _age >= Fx.HUSK_TICKS:
			queue_free()


## The bank popup (Story 1.26 AC3, D8; DESIGN Components, Bank popup): `x{links} +{embers}` in
## chain-amber where a chain ended safely. `at` is the text's bottom centre. 8 px at every count
## (Story 1.17 D7, sonlm): the gutter's chain number carries the long-chain read. It has a letter,
## so it is a string key (UX-DR14). No gate: one per safe end, text that appears once and fades.
static func bank_popup(parent: Node, at: Vector2, links: int, embers: int) -> void:
	popup(parent, at, TranslationServer.translate(&"POPUP_BANK") % [links, embers], SPARK)


## Floating text that rises POPUP_RISE and is gone at POPUP_TIME, whole for POPUP_HOLD and fading
## over the rest; under reduced motion it fades in place (UX-DR127). `at` is the text's bottom
## centre: the Label stands on whole pixels with the text centred on at.x (its width asked of the
## font: a Label's own size is not known before it is in the tree) and its cap bottom on at.y.
## Drawn in TextStyle.play_text: the game font at size 8 with the 1 px four-side outline (UX-DR15).
static func popup(parent: Node, at: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.material = unshaded()
	l.text = text
	l.label_settings = TextStyle.play_text(color, Game.palette.color(Palettes.Role.SURFACE))
	l.z_index = 5
	parent.add_child(l)
	var width := TextStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TextStyle.SIZE).x
	l.global_position = Vector2(roundf(at.x - width * 0.5), roundf(at.y) - TextStyle.CAP_TOP - POPUP_CAP)
	l.reset_physics_interpolation()
	var tw := l.create_tween().set_parallel()
	if not reduced_motion():
		tw.tween_property(l, "position:y", l.position.y - POPUP_RISE, POPUP_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, POPUP_TIME - POPUP_HOLD).set_delay(POPUP_HOLD)
	tw.chain().tween_callback(l.queue_free)


## AR46, Story 1.16 D10: GL Compatibility compiles a shader variant on an item's first draw. So each
## cached material is drawn once at room load: sparks and a label with unshaded(), a light sprite
## with additive(), and the player's sprite with flash_material() (Story 1.19). Children of the room
## (AR23), at `pos` (inside the first view: off-screen items are culled), at WARM_ALPHA (no one sees
## it, and the renderer still draws it), freed after WARM_FRAMES. The room must be in the tree.
## Measured on the laptop (docs/perf.md): no change to the web first-frame stall, which is the load
## itself. Kept for the first use of a material later in a session; the stall is Story 7.13's.
static func warm_up(room: Node, pos: Vector2) -> void:
	assert(room.is_inside_tree(), "Fx.warm_up(): the room must be in the tree, or nothing is drawn")
	var p := CPUParticles2D.new()
	p.material = unshaded()
	p.amount = 1
	p.lifetime = 1.0  # outlives WARM_FRAMES: it is freed with the others, never by finishing first
	p.modulate.a = WARM_ALPHA
	p.position = pos
	room.add_child(p)
	p.emitting = true
	var l := Label.new()
	l.material = unshaded()
	l.text = "x"
	l.label_settings = TextStyle.play_text(SPARK, Game.palette.color(Palettes.Role.SURFACE))  # a real popup's font, size and outline
	l.modulate.a = WARM_ALPHA
	l.position = pos
	room.add_child(l)
	var s := Sprite2D.new()
	s.material = additive()
	s.texture = preload("res://art/light.png")
	s.modulate.a = WARM_ALPHA
	s.position = pos
	room.add_child(s)
	var f := Sprite2D.new()
	f.material = flash_material()
	f.texture = preload("res://art/player.png")  # what the real flash draws
	f.modulate.a = WARM_ALPHA
	f.position = pos
	room.add_child(f)
	_free_after_frames([p, l, s, f], room.get_tree(), WARM_FRAMES)


## Frees `items` once `frames` process frames have started. process_frame fires before that frame's
## _process and draw, and under --headless too (RenderingServer.frame_post_draw does not), so the
## items are drawn on every frame before the last one counted. Items freed with their room first are
## skipped.
static func _free_after_frames(items: Array[Node], tree: SceneTree, frames: int) -> void:
	for i in frames:
		await tree.process_frame
	for item in items:
		if is_instance_valid(item):
			item.queue_free()
