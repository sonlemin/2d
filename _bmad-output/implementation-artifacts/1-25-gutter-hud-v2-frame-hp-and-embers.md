---
baseline_commit: 4af6f11
---

# Story 1.25: Gutter HUD v2: frame, HP and embers

Status: in-progress

**Type:** dev, with a laptop look (Task 11): the Deck-size look at the carried count (a ledger item this story owns) and the first look at the pip crack, the held flicker and the autosave icon · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

## Story

As a player,
I want my HP and embers in the left gutter, readable at a glance,
so that the play area stays clear and I always know what I'm risking.

## Acceptance Criteria

All coordinates are screen pixels of the 480 × 270 view. "Role" means `Game.palette.color(Palettes.Role.X)`.

1. **`ChainState` says when the held pile changes.** (`scripts/rules/chain_state.gd`; D3)
   - New `signal held_changed(held: int)`. It is the last signal of every method that moved `held`, and it carries the new value: `add_hit()` (every hit that counts, **at the 20-link cap too**, where `changed` stays quiet), `break_chain()` / `break_by_hit()` (to 0), `toss_flare()` (what is left) and `lose()` (to 0).
   - It never fires when `held` did not move: a snuffed hit, a break with an empty pile, a toss under `FLARE_MIN_LINKS`, a `lose()` with nothing held.
   - Every field is set before any signal of the method is emitted, as today. The order and the arguments of `changed`, `banked` and `ended` do not change: every existing case of `test_chain_state` passes untouched.

2. **`Gutters` binds once to the session's state and again to every new player.** (`scripts/ui/gutters.gd`; FR36, AR39; D2)
   - In `_ready()`, once: `Game.dive.carried_changed`, `Game.save_succeeded`, `Game.palette.changed`, and `(owner as World).player_spawned` → `bind_player` when the owner is a World. `Gutters._ready()` runs before `World._ready()`, so this connection is in place before the first spawn, which World emits from inside its own `_ready()`. The group `world` is still empty at that moment: never look World up by group here.
   - `bind_player(player: Player)` (public, the handler): drops the connections to the last player's `chain` and `health`, connects the new `chain.held_changed`, `health.changed`, `health.damaged` and `player.died`, then shows the current values at once (`health.hp`, `chain.held`) with no crack and no blink left over.
   - Every connection is a method, never a lambda. Nothing in `ui/` keeps a `Player` node in a variable.
   - With no World as owner (a test that builds `Gutters` alone) nothing errors: it shows 4 full pips, `+0` and the live `Game.dive.carried`.
   - A rest keeps its Player and emits no `player_spawned`: the pips, the rows and the icon follow it through the signals alone.

3. **The frame: two rules per gutter and the two icons.** (new `scripts/ui/hud/hud_frame.gd`; UX-DR18, UX-DR30, UX-DR31, D4, D5, D9)
   - Four 1 px rules over the full height (y 0–269) in the RULE role: x 0 and x 59 (left gutter: outer, inner), x 420 and x 479 (right gutter: inner, outer). The strips stay the two `ColorRect`s they are, and stay the first two children of `Gutters`.
   - Heart: the 7 × 7 grid of UX-DR22 at x 26–32, y 10–16, in the LABEL role. It lines up with the pips (ledger: "The heart's x is open in DESIGN").
   - Chain link: the 7 × 7 grid of UX-DR22 at x 447–453, y 10–16, in the LABEL role. Nothing else is drawn in the right gutter by this story (1.26 and 1.27 fill it).
   - Rules and icons are static: they redraw only on `Game.palette.changed`.

4. **HP pips.** (new `scripts/ui/hud/hud_pips.gd`; UX-DR32, UX-DR21, D6)
   - Four 7 × 7 pips at x 26, y 24 + 10·n for n = 0–3 (the last ends at y 60). Pip n is full while n < HP: HP is lost from the bottom pip up, as in the HUD mock.
   - Full = a filled square in the HP role. Empty = a 1 px outline of the full square in the EMPTY role, never a dim fill.
   - `health.changed(hp)` shows the new HP at once (a heal, a rest, a respawn, DevTools' `--hp`): no crack, no animation.

5. **A lost pip cracks, shakes and outlines; then the row blinks.** (`hud_pips.gd`, `core/fx.gd`; UX-DR138, UX-DR126, UX-DR127, D6, D7)
   - On `health.damaged(amount, cause)` the `amount` pips that just emptied play the crack for `HudPips.CRACK_TICKS` = 12 physics ticks (200 ms). Ticks are counted as the hit flash counts them: `Engine.get_physics_frames()` now, minus its value when `damaged` fired, so tick 0 is the hit's own physics tick whoever dealt it (World's spike poll and the Player's contact poll both run before the HUD's tick of that frame). During the crack each of them is drawn as the cracked square (`HudArt.PIP_CRACK`, in the HP role) and shaken ±1 px in x (`+1` for ticks 0–2, `−1` for 3–5, `+1` for 6–8, `0` for 9–11). From tick 12 it is the empty outline. A 2 HP hit cracks two pips together.
   - Under reduced motion (`Fx.reduced_motion()`) there is no shake: the cracked square sits still for the same 12 ticks.
   - The shake is an offset inside the draw, never a change of a node's `position` (D5).
   - While the life is invulnerable the whole pip row's `modulate.a` is `Fx.blink_alpha(health.invuln)`: 2.5 Hz for the 0.6 s, in step with the player's sprite, and a steady 0.5 under reduce flashing. It is read on the HUD's physics tick, which runs after the Player's.
   - After `player.died` the row never blinks and never sits half-transparent: alpha 1.0 until the next `bind_player()`. (A dead player's `health.invuln` stops counting down.) A lethal hit still cracks the pips it emptied for the 12 ticks, at alpha 1.0; then all four are outlines.
   - A pip that is full by the current HP never shows a crack; `bind_player()` clears any crack in flight.

6. **The ember rows.** (new `scripts/ui/hud/hud_embers.gd`; UX-DR33, UX-DR14, UX-DR28, UX-DR129, D8)
   - Held row: the 5 × 5 ember (rows 3-5-5-5-3) at x 14–18, y 96–100 in `Palettes.AMBER`; the text `+N` in amber with its cap top at x 22, y 95.
   - Carried row: the same ember at x 14–18, y 108–112 in the HP role, solid and still; the count `N` in the HP role with its cap top at x 22, y 107.
   - Both texts are `Label`s with `theme_type_variation = ThemeBuilder.HUD_VALUE`, placed at y − `TextStyle.CAP_TOP` (92 and 104), coloured with `add_theme_color_override(&"font_color", …)` and coloured again on `Game.palette.changed`. Their text is `"+%d" % held` and `str(carried)`: numbers only, no `tr()`, no string key.
   - The held row follows `chain.held_changed`; the carried row follows `Game.dive.carried_changed`. Both show the new value in the same frame (no count-up, no fly-in: 1.26, 1.29 and 1.32 own those).
   - At zero the rows stay: held shows `+0` with a still ember, carried shows `0` (D8).
   - Fit, measured by the test with `Label.get_minimum_size()`: `+999` ends by x 42 and `+1240` by x 46 (DESIGN's measured widths). The test also finds and pins the largest held and carried values that still end by x 58 (expected: 6 digits after the `+`, and 7 digits).
   - Deposited embers appear nowhere under `Gutters`.

7. **The held ember flickers by shape, never by brightness, and never more than 3 times a second.** (`core/fx.gd`, `hud_embers.gd`; NFR8, UX-DR125, UX-DR126, D7)
   - `Fx.FLICKER_TICKS := 20` and `static func flicker_next(frame: int, ticks_since_change: int, on: bool) -> int`: under `FLICKER_TICKS` since the last change it returns `frame`; else `1 - frame` when `on` and not `Fx.reduce_flashing()`; else `0`.
   - `HudEmbers` asks it once per physics tick with `on` = held > 0, and counts the ticks since its last change itself, as differences of `Engine.get_physics_frames()` like the crack. Frame 0 is the ember; frame 1 is `HudArt.EMBER_FLICKER`, which differs from it by one pixel. Colour and alpha never change.
   - So two changes of the icon are never under 20 ticks apart, in any case: a bank followed at once by a new hit, reduce flashing switched on mid-flicker, a respawn.
   - Under reduce flashing the icon is the still ember; with held at 0 too.

8. **The autosave icon.** (new `scripts/ui/hud/hud_save_icon.gd`; UX-DR41, UX-DR24, D10)
   - On `Game.save_succeeded` the 7 × 7 lantern of UX-DR22 shows at x 26–32, y 252–258 in the HP role, steady, for `HudSaveIcon.HOLD_MS` = 1000 ms of real time. Hidden otherwise.
   - The 1000 ms run on the wall clock (`Time.get_ticks_msec()`), starting at the first frame the icon is processed after it was shown, never at the signal: the save follows a room rebuild in the same frame, and a clock started there, or a count of physics ticks, would spend part of the hold before the first draw.
   - A second success while it shows starts the hold again.
   - The slot number is ignored. `Game.save_failed` is not connected here: the crossed lantern and "Not saved" are Story 1.39's.
   - The show / hide rule is one method that takes the time as an argument, so a test drives it to the millisecond.

9. **Shapes, colours and what may cover the play area.** (UX-DR14, UX-DR19, UX-DR21, UX-DR26, UX-DR27, UX-DR29)
   - Every shape is whole-pixel rectangles with square corners, drawn with `draw_rect()` at whole coordinates. No texture, no gradient, no shadow.
   - Every colour is a `Palettes` role read when the shapes are built, or `Palettes.AMBER`. No part keeps a colour in a variable across a `Game.palette.changed`; on `changed` every part redraws and both `Label`s are coloured again.
   - Every DESIGN spacing token this story uses is a named const in `ui/hud/hud_art.gd` with its token in the `##` comment (`icon-top` 10, `value-top` 24, `gutter-icon` 7, `ember-icon` 5, `pip-size` 7, `pip-pitch` 10, `ember-row-pitch` 12, `ember-text-offset` 8, `autosave-icon` 7, `autosave-top` 252, `rule` 1, `outer-rule` 1); positions are built from them, never typed twice.
   - Every HUD shape and `Label` lies inside x 0–59 or x 420–479, and everything but the rules inside the usable x 1–58 or x 421–478.
   - The only `Label`s under World's `UI` layer are the two ember counts, and their text matches `^\+?\d+$`: no controls bar, no debug label, no word in a gutter.
   - No HUD value changes colour for any event.

10. **What is drawn is data a headless test can read.** (D5)
    - `HudArt` (new `scripts/ui/hud/hud_art.gd`, no node): the grids `HEART`, `LINK`, `EMBER`, `EMBER_FLICKER`, `LANTERN`, `PIP_CRACK` (rows of `X` and `.`, exactly UX-DR22's for the heart, the link and the lantern); `static func runs(grid, at: Vector2i) -> Array[Rect2]` (one rect per run of `X` in a row); `static func outline(r: Rect2) -> Array[Rect2]` (the four 1 px sides, corners drawn once).
    - `HudFrame`, `HudPips`, `HudEmbers` and `HudSaveIcon` each have `func shapes() -> Array[Dictionary]`: every rect they draw now as `{rect: Rect2, color: Color}`, in screen pixels. `_draw()` only plays that list back. Each part is a full-rect `Control` at (0, 0) with `mouse_filter = MOUSE_FILTER_IGNORE`, added by `Gutters._ready()` after the strips, in the order frame, pips, embers, save icon. No `.tscn`.
    - A part calls `queue_redraw()` only when its list changes (a value, a crack tick, a flicker frame, the palette), never every frame.

11. **`Fx.EFFECTS` declares the four new effects**, by hand except the flicker's `fn`. (`core/fx.gd`; NFR8)
    - `held_flicker`: `Kind.PULSE`, `hz = 60.0 / (2 * FLICKER_TICKS)` (1.5), `fn = "flicker_next"`, `reduced = "reduce flashing: the still ember"`, with a `why`: one pixel of a 5 × 5 icon changes at most every 20 ticks.
    - `pip_crack`: `Kind.ONCE`, `hz = 0.0`, `fn = ""`, `reduced = "reduced motion: no shake"`, with a `why`: one per hit, hits are at least the 0.6 s invulnerability apart, a 7 × 7 square changes shape and empties, nothing flashes.
    - `pip_blink`: `Kind.BLINK`, `hz = INVULN_BLINK_HZ`, `fn = ""`, `reduced = "reduce flashing: steady transparency (STEADY_ALPHA)"`, with a `why`: the pip row draws `blink_alpha()` of the same `health.invuln` as the player's sprite, so the two blink as one.
    - `autosave_icon`: `Kind.ONCE`, `hz = 0.0`, `fn = ""`, `reduced = ""`, with a `why`: it appears once per save and is steady for its whole hold.
    - `blink_alpha()`'s comment "Pips reuse it (Story 1.25)" becomes what is built.

12. **Lint `raw_colour`: no colour literal under `ui/`.** (`tests/test_lint.gd`; ledger "No lint holds 'never a colour literal for UI'"; D11)
    - A `RULES` row with `only = ["ui/"]` that fires on: `Color(` followed by a number or a string, `Color8(`, a named constant `Color.<UPPER_NAME>`, and the building statics `Color.html(`, `Color.hex(`, `Color.from_hsv(`, `Color.from_string(`, `Color.from_rgba8(`.
    - Quiet on: `Color(c, 0.5)` and `Color(c.r, c.g, c.b, a)` (built from a palette colour), a type (`var c: Color`, `-> Color`, `Array[Color]`), `Palettes.AMBER`, a comment, a string, and any file outside `ui/`.
    - `SAMPLES` gains a firing sample for each pattern and each near-miss above, written as lines of this story's own files (`ui/hud/hud_pips.gd`, …).
    - `scripts/ui/` passes it as built.

13. **`tests/smoke_hud.gd`: the HUD in `world.tscn`.** (new; "HUD after a death" is AR39's named smoke test)
    - It keeps its own copy of every coordinate and time of AC3–AC8 as consts, each with its UX-DR or DESIGN citation, and never reads them back from `HudArt` or the parts. `tests/spec.gd` gains nothing: it holds GDD lines only. HP and blink numbers compare with `Spec.MAX_HP`, `Spec.INVULN_S`, `Spec.BLINK_HZ`.
    - **Geometry and colours** from each part's `shapes()` and the two `Label`s: AC3, AC4, AC6, AC8 and AC9, in the start zone and again after a change of zone (`tests/rooms/zones/`, as `smoke_palettes` loads them): every role colour is the new zone's, amber is unchanged.
    - **HUD after a death:** hurt the player (3 pips full), kill it, wait out the respawn: 4 full pips, alpha 1.0, no crack; then a hit on the new player moves the pips and a hit counted on the new chain moves the held row; then the old life's `Health` and `ChainState` objects (kept by the test) are driven directly and the HUD does not change.
    - **Pips:** a 1 HP hit: the bottom full pip is cracked and offset by the AC5 sequence, tick by tick, then an outline at tick 12; the same with `reduced_motion` on (offset 0 throughout); a lurker hit cracks two; the row's alpha equals `Fx.blink_alpha(health.invuln)` on each tick of the 0.6 s and is 1.0 after; with `reduce_flashing` on it is 0.5 throughout; a lethal hit cracks the pips it emptied for the 12 ticks at alpha 1.0 (no blink), then shows 4 outlines, steady, until the respawn; `health.heal(1)` fills a pip in the same frame; `health.reset(2)` shows 2 with no crack.
    - **Embers:** hits count the held row up (`+1`, `+3`, `+6`); **at 20 links a further hit still moves it**; a landing shows `+0` and the carried row up by the same amount in one frame; a Flare Toss moves both rows; a death shows `+0` at once and the carried row as the tier leaves it, on Easy, Normal and Hard; a rest shows `0`; `Game.dive.from_dict()` and `reset()` move the carried row with no player involved.
    - **A room cut** (`tests/rooms/swap/`): cross the exit with a live chain: after the swap the held row is `+0` and the carried row holds the bank. That is the whole cue at a cut (D12).
    - **Flicker:** with held > 0 the icon's shape list alternates between the two frames with 20 ticks between changes; with `reduce_flashing` on, and with held at 0, it is the still ember; the AC7 worst case (a change, a bank on the next tick, a hit on the tick after) shows no two changes under 20 ticks apart.
    - **Autosave icon:** hidden at the start; a `Game.save_now()` on an unarmed slot shows nothing; with saves armed (`Game.store.dir` on a temp folder, then `Game.load_slot(1)`) a rest shows the lantern; the rule method is driven with times: shown at 999 ms, hidden at 1000 ms, and a second success at 600 ms keeps it to 1600 ms; one real-time check with margins (shown after 0.8 s, hidden after 1.3 s).
    - **No stray UI:** AC9's two checks (inside the gutters; the only Labels are numbers).
    - A premise is asserted before the check that depends on it (a `(premise)` line), targets are picked by position, and the file ends with `Game.reset_for_tests()` and its temp folder removed.

14. **The other tests.**
    - `test_chain_state.gd` gains cases for AC1 (the cap; the four methods; the four silent cases; `held_changed` is the last signal of each method) and its existing cases are not edited.
    - `test_fx.gd`: the four rows pass the table checks; a new case holds `Fx.flicker_next()`: driven for 10 s with `on` true it changes exactly every `FLICKER_TICKS`; driven with `on` switching every 1 to 60 ticks (as the burst gate's case does) no two changes are under 20 ticks apart (60 ticks a second ÷ `Spec.FLASH_HZ_MAX`); under reduce flashing it returns to 0 and stays; from frame 1 with `on` false it returns to 0 only once the gap has passed.
    - `test_lint.gd`: AC12's samples; the rule count in its own messages if it prints one.
    - `smoke_world.gd` `test_framing`: "Gutters' children are exactly the two strips" becomes "its `ColorRect` children are exactly the two strips, at x 0 and x 420", and a line checks the four HUD parts follow them in AC10's order. `test_tree`'s UI check (`Gutters`, then `ScreenRouter`) is unchanged.
    - `smoke_palettes.gd` is not edited and stays green: it finds the strips as `ColorRect`s at x 0 and x 420, and this story adds no `ColorRect`.
    - `tests/deck_mock.gd`: the heart moves from x 27 to x 26, so the mock and the HUD agree; `test_palettes`' `MOCK_COUNTS` does not change.
    - Red-checks, in a scratch copy of `game/`, each recorded in the Debug Log with the mutant and the checks that fail: no rebind on `player_spawned`; `held_changed` not emitted at the cap; the flicker toggling with no gap rule; the pip blink read after a death; the hold counted from the signal; a `Color("#ffd27a")` in `hud_embers.gd`.

15. **Screenshots for the laptop look.** (`tests/screenshot.gd`; ledger "Deck-size check: the carried count…"; D13)
    - For each zone (violet `m1_shaft`, dusk and umber from `tests/rooms/zones/`) one shot of `world.tscn` with the real HUD, saved as `hud_<zone>_x2.png`: the 480 × 270 render resized ×2 with `Image.INTERPOLATE_NEAREST` to exactly 960 × 540 (never saved when the render is not 480 × 270, as the Deck mock's are). State for the shot: 3 HP with the crack and the blink over (`health.hit(&"spikes", 0.0)`: the tool stops the player's tick, so invulnerability would never run out), a held pile of four digits (72 counted hits: `+1250`), carried 386 (the 1.18 look's number), the lantern showing (the tool emits `Game.save_succeeded`).
    - Beside each, `hud_<zone>_carried16_x2.png`: the same shot with the carried count's `Label` set to `ThemeBuilder.HUD_VALUE_LARGE` by the tool (cap top still y 107, so it ends by y 118 and touches nothing). It is a picture for the look, made by the tool poking the node: no game code path draws it.
    - The five existing shots still save, and the run prints `PASS`.

16. **Docs, ledger and green.** (D14)
    - `deferred-work.md`: the four items this story owns are closed with a `→ **Closed (Story 1.25): …**` line each: "No bank popup at a room cut" (D12), "Deck-size check: the carried count…" (with sonlm's verdict from Task 11), "The heart's x is open in DESIGN" (x 26), "No lint holds 'never a colour literal for UI'" (`raw_colour`). New item, with its owner: ember counts wider than the gutter (the values AC6 pinned) → **Owner: Story 5.16** (the price pass sets how large a haul gets). Anything else the dev defers gets an owner line. `test_deferred_owners` stays green.
    - `DESIGN.md`: the Gutter HUD table states the heart at x 26–32, the chain link at x 447–453 and the autosave icon at x 26–32 as numbers; the HP pip and Ember counter rows state what was built (the bottom pip empties first; the crack and its 200 ms; the 1 px flicker and its rate; `+0` at zero), tagged `[ASSUMPTION — default, review]` until Task 11, then dated with sonlm's verdict. `EXPERIENCE.md` Game Feel "HP lost" gains the length. DESIGN Typography's note on the carried count gains the Task 11 verdict.
    - `project-context.md` (the Current State paragraph for 1.25, the lint id lists, the footer), `game-architecture.md` (the tree gains `ui/hud/`; UI "as built"), `docs/architecture.md`, `docs/component-inventory.md`, `docs/source-tree-analysis.md`, `docs/development-guide.md` (the lint table, and how to add a HUD part) say what is built.
    - `cd game && ./run_tests.sh` → `== ALL GREEN`; `tools/export.sh` → `BUILD OK`; the debug web smoke still prints `SMOKE boot ok` with no `console.error`, and its `Display scale` block still passes with the outer rules on the edge columns (`smoke.spec.js`'s "Note for 1.25" is rewritten to say what is there now).

## Tasks / Subtasks

- [x] Task 1: `ChainState.held_changed` (AC1)
  - [x] read `tests/test_chain_state.gd` first; add the signal and its four emissions; add the new cases without editing an old one
- [x] Task 2: `HudArt` and `HudFrame` (AC3, AC9, AC10)
  - [x] `scripts/ui/hud/hud_art.gd`: the grids, the DESIGN tokens as consts, `runs()`, `outline()`
  - [x] `scripts/ui/hud/hud_frame.gd`: the four rules, the heart, the chain link
- [x] Task 3: `Fx`: `FLICKER_TICKS`, `flicker_next()`, the four `EFFECTS` rows (AC7, AC11)
- [x] Task 4: `HudPips` (AC4, AC5)
- [x] Task 5: `HudEmbers` (AC6, AC7)
- [x] Task 6: `HudSaveIcon` (AC8)
- [x] Task 7: `Gutters`: build the parts, bind once, `bind_player()`, route the signals, the blink on its physics tick (AC2, AC5, AC10)
- [x] Task 8: lint `raw_colour` with its samples (AC12)
- [x] Task 9: tests (AC13, AC14)
  - [x] `tests/smoke_hud.gd`
  - [x] `test_chain_state`, `test_fx`, `test_lint`, `smoke_world`, `deck_mock.gd`
  - [x] the six red-checks in a scratch copy, recorded
  - [x] the three probes of Risks and traps, recorded
- [x] Task 10: screenshots, docs, ledger, green, export (AC15, AC16)
  - [x] `tests/screenshot.gd`: the six HUD shots; run it under `xvfb-run` into `builds/shots-1.25/`
  - [x] DESIGN / EXPERIENCE first, then the code docs and `project-context.md`
  - [x] `deferred-work.md`: three closures now (the fourth waits for Task 11) and the new item
  - [x] `./run_tests.sh` → `== ALL GREEN`; `tools/export.sh` → `BUILD OK`
- [ ] Task 11: **laptop look (sonlm). HALT and ask; never fill in a verdict.** Recorded in the Debug Log with the date and the build.
  - [ ] hand over the shots and the build with the exact laptop lines (the jump-server form): the shots from `builds/shots-1.25/`, the web debug build and the Windows build of this story's version
  - [ ] **Deck-size look** (the 1.18 procedure): open each `hud_<zone>_x2.png` in a viewer that scales with nearest neighbour, zoom until the image is 11.3 cm wide, never 100 %. Is the carried count (`386`) readable beside the held count? Then the `_carried16_` shot of the same zone: better, worse, or no need?
  - [ ] **In the build:** take a hit from a crawler (the pip cracks and shakes, the row blinks with the player), take a lurker's hit (two pips), pogo a chain (the held count climbs, its ember flickers), land (held to `+0`, carried up), fall through the floor hole with a live chain (the bank shows in the gutter), rest at the station (pips full, carried 0, the lantern for a second), die on Normal (rows empty at once)
  - [ ] the same hit and chain with `--set=reduce_flashing:true` (steady pips, a still ember) and with `--set=reduced_motion:true` (no shake); neither arg detaches the slot, so the lantern still shows at a rest (`--hp`, `--chain` and `--room` do detach it: no save, no lantern)
  - [ ] verdicts, each keep or change: the carried count (keep 8 px, take 16 px, or name another fix; a font change is sonlm's call alone); the crack's look and length; the flicker's look and rate; `+0` at zero; the icons' places
  - [ ] apply what sonlm changes (DESIGN first, then code and tests), run the suite again, close the fourth ledger item with the verdict

### Review Findings

Code review 2026-12-03 of `4af6f11..1d3513f` plus the two uncommitted record edits (35 paths, 3,074 diff lines). **Only one of the three layers ran as an independent reviewer.** The Blind Hunter read the code half (`game/` + `tools/`, 2,326 lines) and returned 19 findings and 10 things it could not settle from the diff. The Edge Case Hunter and the Acceptance Auditor were stopped before they reported and could not be resumed; their passes were done in the reviewing session instead (the new files and the changed hunks read whole, AC1 to AC16 walked against code and tests, the docs and ledger hunks read), which is not an un-anchored read. 21 raw findings, 20 after merging. Outcome: 1 decision (sonlm, 2026-12-07: fix now), 11 patches applied (sonlm: apply every patch), 0 deferred, 8 dismissed. The suite before any patch: `== ALL GREEN (42 tests)`, 3,595 `ok`; after: `== ALL GREEN (42 tests)`, 3,606 `ok`. `tools/export.sh` on the patched tree, before any commit: `BUILD OK builds/20261207-1d3513f-dirty` (web download 11.1 MB gzip, the web smoke 7 passed). The review's one red-check is the pause case, written before the fix: on the unpatched code it failed with the row at alpha 0 for all 30 ticks of the pause. It ran no screenshot run; no patch changes a pixel of the shots.

The in-session acceptance pass found no AC built differently from its text and no project-context rule broken. The findings are one case the story's own notes half-saw (the blink through a pause), test checks that cannot fail, two guards for values Task 11 may tune, and stale text.

Settled from the code, for the Blind Hunter's open questions: `Health.damaged`'s `amount` is the HP really lost, clamped (`health.gd:43`), so a pip that was already an outline never cracks; `held` has no writer outside the four methods; `Player.die()` returns early on a second call and World frees the old Player, so `died` fires once per life; `reset_for_tests()` puts `store.dir` back; the pip shake asks only reduced motion because EXPERIENCE's reduced motion "stops … UI shake" and its Screen shake is the camera's. Probe on 4.7.2: under `(?m)` the scan's `^\s*` starts a match on the blank line above a local, so the indentation filter misses it (patch 2).

- [x] [Review][Decision] The pip row can stay dark for a whole pause — `Gutters._blink_alpha()` draws `Fx.blink_alpha(health.invuln)`. `health.invuln` counts down on game time in the Player's tick, which stops while the tree is paused; the UI layer keeps ticking. A pause that lands in the blink's dark run (0.15 s of the 0.6 s after a hit) leaves all four pips at alpha 0 until the game resumes, which is when a player who just got hit looks at their HP. Under reduce flashing the row is a steady 0.5, so this is the default setting only. Nothing pauses the tree yet (the Pause tab is Story 1.34, the focus-loss and pad pauses come later), so no build shows it today; "What the rules already imply" says the blink does not run while paused and stops there. Options: draw alpha 1.0 while `get_tree().paused`, with a test (the blink picks up where it was on resume); or add a ledger item owned by Story 1.34; or leave it. [`game/scripts/ui/gutters.gd:98`] — **sonlm, 2026-12-07: fix now.** `Gutters._blink_alpha()` returns 1.0 while the tree is paused; `smoke_hud` `test_pause` holds it (whole from the next tick and for the pause, dark again on resume, and the whole 0.6 s after a pause on the hit's tick). This adds a clause to AC5's "while the life is invulnerable the row's `modulate.a` is `Fx.blink_alpha(health.invuln)`": except while the tree is paused. EXPERIENCE's Invulnerability row, the `pip_blink` row's `why`, `project-context.md`, `game-architecture.md` and `docs/component-inventory.md` say so.

- [x] [Review][Patch] `_shake_at()` indexes `SHAKE_X` with no bound: it holds only while `CRACK_TICKS / SHAKE_STEP` is at most 4, and `CRACK_TICKS` is a "tune after play" value Task 11 may raise. At 13 ticks or more every hit is a script error on the crack's tick 12 [`game/scripts/ui/hud/hud_pips.gd:88`] — fixed: the index stops at the table's last entry (still), and `test_pips` asks `_shake_at()` past the table
- [x] [Review][Patch] The scan for a `Player` member reports a legal local that follows a blank line (probed: the match starts on the blank line, so it does not begin with a tab), and its near-miss holds no `Player`, so it never tests the filter [`game/tests/smoke_hud.gd:1045`] — fixed: the pattern is anchored at the line's first column (a member), with 3 firing samples (typed, cast, `Array[Player]`) and 4 near-misses (a local after a blank line, a cast local, a parameter, a World member)
- [x] [Review][Patch] The old chain's leak check hides itself: `add_hit()`, `add_hit()`, `lose()` ends at `+0`, which is the text before, so a leaked `held_changed` would pass; only the connection count on the next line holds the rule [`game/tests/smoke_hud.gd:615`] — fixed: the held row is read with the old chain at 2 links, before `lose()`
- [x] [Review][Patch] `test_flicker`: the two `_until()` waits for the flicker frame are not asserted, so the reduce-flashing and respawn cases can pass on an ember that was already still; and "the two frames differ by one pixel" compares the test's own two constants [`game/tests/smoke_hud.gd:912`, `:919`, `:900`] — fixed: both waits are `(premise)` checks, and the two frames are read from `shapes()` (the flicker frame is the ember less one pixel, 21 and 20 px)
- [x] [Review][Patch] The "a minute late" lantern case reads the clock again for each `advance()` with 1 ms to spare: a tick of the clock between two calls hides the icon and fails the check [`game/tests/smoke_hud.gd:963`] — fixed: the clock is read once
- [x] [Review][Patch] "No lantern: nothing saved" after a death cannot fail: `test_tiers` runs in an unarmed World, where no save can succeed whatever a death does [`game/tests/smoke_hud.gd:833`] — fixed: the check left `test_tiers` and is asked in `test_real_save`, with saves armed: a death after the rest leaves one `save_succeeded` and no lantern
- [x] [Review][Patch] `_test_pulse_sampled` now skips every PULSE row whose `fn` is not `""` or `"pulse"` without a word: a later pulse drawn by a new `Fx` function would escape the sampled 2 Hz cap [`game/tests/test_fx.gd:226`] — fixed: `PULSE_MEASURED` names the case that measures each such function, and a PULSE row in neither list fails
- [x] [Review][Patch] "The crack and the flicker run 60 a real second through a hitstop and a pause" is stated in `gutters.gd`, this story and `project-context.md`, and held only by a probe: no test pauses the tree or requests a hitstop during a crack or a flicker [`game/scripts/ui/gutters.gd:88`, `game/tests/smoke_hud.gd`] — fixed: `smoke_hud` `test_pause`: the crack tick by tick through a pause and through a ×0.05 hitstop, the flicker's 20-tick gaps through a pause
- [x] [Review][Patch] `HudEmbers.held_label()` and `carried_label()` have no caller in `scripts/` or `tests/`; `docs/component-inventory.md` lists them [`game/scripts/ui/hud/hud_embers.gd:50`, `docs/component-inventory.md:241`] — fixed: both removed, and the doc row
- [x] [Review][Patch] The outer rules are drawn `HudArt.RULE` wide while `OUTER_RULE` sets only their x: a change of that token would move a rule and not widen it [`game/scripts/ui/hud/hud_frame.gd:20`, `game/scripts/ui/hud/hud_art.gd:42`] — fixed: `HudArt.RULE_WS` gives each rule its own token's width
- [x] [Review][Patch] Two comments in overlay 2 still say there is no HUD: "no HP HUD exists until the pips (1.25)" and "until the HUD's ember rows (1.25) … this line is the only way to see a rest" (the deposited total is still only there; the HP and carried count are not) [`game/scripts/dev/overlays.gd:390`, `:394`] — fixed: both comments say what the gutter shows now and what only the overlay shows (the seconds of invulnerability, the deposited total)

Dismissed (8): a hit larger than the HP left cracking an outline (`amount` is clamped); the old player's `died` connection (one `died` per life, the node is freed); the flicker tests pinning exactly 20 (AC7 pins `FLICKER_TICKS := 20`; a tuned value changes DESIGN, code and tests together, as Task 11 says); the real-time lantern margins (AC13 asks for that one check, 0.8 s and 1.3 s); redraw counts depending on rendered frames (the lower bounds are 3 of 5 and 2 of 3 changes, and the upper bounds are the rule); the screenshot tool's unguarded zone table and lantern timing (a tool for one look, and it checks the two counts); `raw_colour`'s missing constructors (already a ledger item, Owner: Story 1.31); the web smoke sampling the 1 px outer rules (it passes, AC9 keeps every part off the rules, and the note says what to do if a part ever draws there).

## Dev Notes

### What this story is (and isn't)

After it the left gutter is a HUD: a heart over four pips that crack, empty and blink, the held embers counting up beside a flickering ember, the carried embers under them, and a lantern that shows for a second when the game saves. The right gutter gets its rules and its chain-link icon and waits for 1.26. It is also the first code under `ui/` that draws anything, so it sets how every later HUD part is built, tested and coloured.

**Not here, each with its owner:** the chain number, the meter, the flare notch, the cling bar and cue, the bank popup `x{links} +{embers}`, embers flying into the counter and the count-up (1.26); the alert frame and eye, the edge cue, the cost hatch, the red loss popup (1.27); the death card, the ember rows counting down over 500 ms and a row's icon as an outline when it lost everything (1.29); the rest sequence and the deposited total (1.32); the crossed lantern, "Not saved" and `save_failed` (1.39); Options (1.36: until then the three accessibility keys are DevTools' `--set=`); the zone cross-fade (4.5: the HUD only has to redraw on every `changed`); the Large HUD (7.4). **The M1 popups stay as they are** (`popup_banked()`, `popup_lost()`, the chain popup): 1.26 and 1.27 remove them.

### What exists today (read before editing)

- **`ui/gutters.gd` (`Gutters`, 36 lines):** a `Control` in `world.tscn` at `UI/Gutters` (`UI` is a `CanvasLayer`, layer 10, `PROCESS_MODE_ALWAYS`). `_ready()` sets `ThemeBuilder.theme()`, builds two `ColorRect` strips (x 0 and x 420, 60 wide) and connects `Game.palette.changed` → `_apply_palette()`, which fills the strips and sets the clear colour from the GUTTER role. Its header comment promises this story.
- **`world/world.gd`:** `signal player_spawned(player: Player)` fires at the end of every `_swap_room(…, respawn = true)`: the boot build inside `World._ready()` and every respawn. A rest (`_finish_rest()`) and an exit carry the living player over and emit none. `_spawn_player()` connects `chain.banked` → `Game.dive.add_carried` and `chain.changed` → `Game.slot.record_chain`. `_on_player_died()` applies the tier's cost (`Game.slot.apply_death()`), then waits `RESPAWN_DELAY` 0.6 s. World, the room, then the Player tick in that order; the `UI` layer comes after the Player in the tree.
- **`rules/health.gd` (`Health`, per life):** `signal changed(hp)` (every HP change), `signal damaged(amount, cause)` (emitted **before** `changed`, with `hp` already lowered; `amount` is the HP really lost). `MAX` 4, `hp`, `invuln` (seconds left, counted down on game time by the Player's tick, so a hitstop pauses it), `invulnerable()`, `is_empty()`, `heal(n)` (emits only when HP moved), `reset(to)` (always emits; DevTools' `--hp`). A lethal `hit()` also sets `invuln`, and a dead player never ticks it down.
- **`rules/chain_state.gd` (`ChainState`, per life):** `changed(count)`, `banked(amount)`, `ended(links, by_hit)`; `count`, `held`. **`held` has no signal:** `add_hit()` raises it on every counted hit and emits `changed` only when `count` moved, so at 20 links nothing fires. `_end()` zeroes `held`, emits `banked`, then `_reset_count()`, then `ended`. `toss_flare()` emits `banked` (the share) then `changed`. `lose()` zeroes `held` and emits `changed` only.
- **`rules/dive_state.gd`:** `signal carried_changed(carried)`; `add_carried()`, `take_carried()`, and `reset()` / `from_dict()`, which always emit. `Game.dive` is the same object all session, so one connection in `_ready()` lasts; `Game.boot()` runs inside `World._ready()` (after `Gutters._ready()`) and its load reaches the HUD through that signal.
- **`core/game.gd`:** `signal save_succeeded(n: int)` (its comment names this story), `save_failed(n, err)`. Slot saves are armed only after `boot()`, `load_slot()` or `new_game()`; a World added by a test never boots, so `save_now()` returns `ERR_UNCONFIGURED` and emits nothing. In E1 the only save in play is the rest's (`World._finish_rest()`); `set_difficulty()` and `new_game()` save too.
- **`core/fx.gd` (`Fx`):** the gate (`reduce_flashing()`, `shake_on()`, `reduced_motion()`), `blink_alpha(remaining)` (lit for 0.25 s of each 0.4 s; over 0.6 s that is lit 0.2 s, dark 0.15 s, lit 0.25 s; `STEADY_ALPHA` 0.5 under reduce flashing; 1.0 at 0), `EFFECTS` and `enum Kind { ONCE, PULSE, BLINK, MOTION }`. `test_fx` holds: every row has `kind`, `hz`, `fn`, `reduced`; `reduced` or `why` is not empty; a non-MOTION row is ≤ 3 Hz; BLINK is exactly 2.5 Hz; PULSE is > 0 and ≤ 2 Hz; ONCE is 0 Hz; **a MOTION row must have `reduced == ""`**; and every public static function on `Fx` is some row's `fn` or listed in the test's `NOT_EFFECTS`.
- **`core/palettes.gd`:** `Role { HP, LABEL, EMPTY, RULE, SURFACE, GUTTER }`, `AMBER`, `RED`; `Game.palette.color(role)`, `changed`. **`core/text_style.gd`:** `SIZE` 8, `CAP_TOP` 3 (a size-8 Label's cap top is 3 px under its top). **`ui/theme_builder.gd`:** `HUD_VALUE`, `HUD_VALUE_LARGE` Label variations; the Theme carries no colour.
- **`tests/deck_mock.gd`:** the picture sonlm signed off in 1.18: the same coordinates as this story, drawn with `ColorRect`s, with the grids `HEART`, `LINK`, `EMBER` as string rows. It lives in `tests/`, so game code may not load it (lint `tests_ref`): copy the grids' rows into `HudArt`, don't reference them.
- **`tests/screenshot.gd`:** two shots of `world.tscn`, then the Deck mock ×2 per zone; needs a renderer (`xvfb-run -a godot --path game --rendering-driver opengl3 res://tests/runner.tscn -- res://tests/screenshot.gd <out>`).
- **`dev/overlays.gd`:** overlay 2 already prints an HP line and `carried N  deposited M`: debug text, never the HUD, and it stays.
- **Sprite pipeline:** `tools/sprites/palette_edge.txt` holds the Edge ramp, `L`, `E` and `e`: no key a zone role could tint. This story draws no sprite (D4).

### Decisions

Story-author decisions; sonlm can veto any before dev. Q1 and Q2 below were answered by sonlm on 2026-12-03 with the defaults the story uses. The two looks the UX spines leave open (D6, D7: the HUD mock lists the pip crack and the held flicker under "not rendered") are defaults that sonlm keeps or changes after seeing them, at Task 11.

- **D1: Scope.** In: the held signal, the frame, the pips, the ember rows, the autosave icon, the binding, the four `Fx` rows, the `raw_colour` lint, the tests, the shots, the four ledger items, docs. Out: see "What this story is (and isn't)".
- **D2: `Gutters` reaches World through `owner`, and connects before World is ready.** World may not name `ui/` (dependencies point `world ← ui`), the group `world` is filled only inside `World._ready()`, and the first `player_spawned` is emitted there. `owner` is the scene's root for every node of `world.tscn`, set at `instantiate()`: no node path, no group, and it is null when `Gutters` is built alone.
- **D3: `held_changed` on `ChainState`, not a poll.** AR18: every state write emits. `held` was the one field that moved in silence, and the cap is exactly where a player watches the count ("hits past the cap keep paying"). A poll would also work, but the next reader (1.26's count-up, the Pause tab's bank summary) would have to poll too.
- **D4 (Q1): icons are grids drawn in code, not PNGs.** A UI icon takes a zone role's colour, which changes with the room and will cross-fade in E4; the sprite palette has no tintable key; the grids are five to seven rows of text either way. `HudArt` holds them beside the layout tokens. No file under `game/art/`, no `.import`. **This sets a precedent for Story 1.26:** its AC puts the chain digits in `tools/sprites/` through `build_sprites.py`, and its `0` is drawn in the EMPTY role, so the digits need a tint as well. Either 1.26 follows this route (its AC is then changed first), or the two routes live side by side: icons in code, digits as white-key sprites.
- **D5: what a part draws is a list it builds, and nothing in the HUD moves.** `shapes()` makes geometry and colour readable in a headless test (pixels can't be read there). And with 2D physics interpolation on, a `Control` whose `position` changes can smear between ticks; an offset inside the draw can't. The shake is the only motion in this story, and it is such an offset.
- **D6 (tune after play, Task 11): the crack.** HP empties from the bottom pip up (the HUD mock's HP 3 / 4). The crack lasts 12 ticks because that is the blink's first lit run: the pip cracks and shakes while the row is lit, the row goes dark as the crack ends, and it comes back with the pip as an outline, which is the spine's "cracks and shakes, then becomes an outline, then the pips blink" with one clock. `PIP_CRACK` is the full square with a one-pixel zigzag gap from top to bottom (rows `XXX.XXX`, `XXX.XXX`, `XXXX.XX`, `XXX.XXX`, `XX.XXXX`, `XXX.XXX`, `XXX.XXX`); the gutter shows through the gap.
- **D7 (the flicker: tune after play, Task 11): the flicker is one pixel of shape at 3 changes a second; time in the HUD is physics ticks.** UX-DR125: "the HUD never flashes"; DESIGN's ember cursor "flickers by 1 px". So frame 1 is the ember with its top row one pixel shorter (`..XX.`), in the same colour. 20 ticks is the AC's "≤ 3 changes per second" taken as a floor between any two changes, which a free-running phase can't promise (a bank and a new hit around a change would put four in one second), hence `flicker_next()`'s gap. Crack and flicker count physics ticks in `_physics_process`: they run 60 a real second through a hitstop, and `delta / Engine.time_scale` misreads on a hit's frame (project rule). The blink alone follows game time, on purpose: it is the player's own `health.invuln`.
- **D8 (Q2): a row at zero stays, with its number.** `+0` and a still amber ember; `0` and a solid ember. DESIGN's death card already shows "a held row at zero" as `+0`, and a row that comes and goes would move the eye's landmark. The outlined ember is the death card's "lost everything" state (1.29).
- **D9: each gutter's centre column is the one nearer the screen's edge:** x 29 on the left (the pips' x 26–32 fix it), x 450 on the right (the meter's and the chain number's). So the heart and the lantern sit at x 26 and the chain link at x 447, mirror images of each other. DESIGN's "centred x 30" could not say which of two columns; its table now gives the numbers.
- **D10: the autosave hold runs on the wall clock from the first processed frame.** A rest rebuilds the room and saves in one frame; the engine then runs up to 8 physics ticks at once to catch up, before anything is drawn. Ticks or a clock started at the signal would show the lantern for less than the 1000 ms UX-DR41 asks. World's play time uses the same clock for the same reason.
- **D11: `raw_colour` covers `ui/` only.** That is where the rule lives ("UI colours come only from `Palettes`"). `core/fx.gd`, `world/world.gd`'s ambient tint, `dev/` and `player.gd`'s two M1 popup colours (removed by 1.26 and 1.27) are outside it. Alpha goes through `modulate.a`, so `ui/` needs no `Color.WHITE`.
- **D12: a room cut gets no cue of its own.** The gutter survives the swap: the held row drops to `+0` and the carried row rises in the frame of the cut, which the M1 popup (freed with the old room) never showed. 1.26 rebuilds the bank feedback and decides what of it plays at a cut.
- **D13: the Deck-size look uses the real HUD, and the 16 px variant is ready beside it.** One round trip to the laptop instead of two. `deck_mock.gd` stays for 1.26's digits and 1.29's body lines.
- **D14: docs move with the code** (the 1.19–1.24 practice), DESIGN before the code that reads it.
- **D15: no `.tscn` for the HUD.** `Gutters` already builds its strips in code; four parts with no art are four `new()` calls.

### What the rules already imply (so the dev doesn't "fix" them)

- **A death empties the held row at once and moves the carried row by the tier:** `die()` → `chain.lose()` → `held_changed(0)`, then World's `apply_death()` → `carried_changed`. Easy: carried rises by the held amount. Normal: both 0 (the cache holds them). Hard: both 0. The 500 ms count-down is 1.29's.
- **The pips of a dead life are four outlines, steady,** until the respawn's `bind_player()` fills them.
- **A bank-heal fills a pip with no cue.** `ended` → `health.bank_heal()` → `changed`. UX gives a heal no animation.
- **The blink starts on the hit tick, with the crack,** because both hang on the same hit; a hitstop inside the 0.6 s stretches the blink by a few ticks and not the crack. Harmless.
- **The lantern shows for a progress save too** (`set_difficulty()`), and for `new_game()`: any written slot is a save.
- **The flicker and the crack run while the tree is paused** (the UI layer always processes); the blink does not (game time). Since the code review (2026-12-07) the pip row is drawn whole while the tree is paused, so a pause in the blink's dark run can't hide the pips.
- **Until 1.26 the right gutter is a chain link over nothing,** and the chain's count is still the popup over the hit.

### Risks and traps

- **`smoke_palettes._gutter_colours()` reads every `ColorRect` child of `Gutters` at x 0 or x 420 as a strip.** A rule drawn as a `ColorRect` at x 0 would be read as the left strip. Rules are shapes of `HudFrame` (AC3), and this story adds no `ColorRect`.
- **A parent's `_draw()` is under its children.** Anything `Gutters` itself drew would lie under the strips. That is why the rules and icons are a child part, after the strips.
- **`damaged` comes before `changed`.** `HudPips` learns of the crack while it still shows the old HP; the `changed` that follows with the same value must not cancel the crack.
- **`Health.reset()` always emits `changed`, and DevTools' `--hp` handler is connected after `Gutters`'**, so it runs after `bind_player()` on the same spawn: the pips must follow a bare `changed` (no crack).
- **Never hold the old life.** After a respawn the old `ChainState` and `Health` must be disconnected (the test drives them on purpose). A captured `RefCounted` in a lambda leaks: methods only.
- **A `Label` with a colour override keeps it across a zone change:** set it again on `changed`. Read colours when building `shapes()`, never in `_ready()`.
- **Lint:** no `Input`, no `print(`, no `Game.settings.…` flags (ask `Fx`), no `res://tests/`, and from this story no colour literal. `"+%d" % n` passes `raw_text` (one letter-free format); a word would not.
- **`a11y_gate`:** `Fx.reduced_motion()` and `Fx.reduce_flashing()` are the only way to read the two keys; tests set them with `Game.settings.set_value()` and end with `Game.reset_for_tests()`.
- **A test that wants the lantern must arm the saves** (temp `Game.store.dir`, `Game.load_slot(1)`, again after every `reset_for_tests()`); `smoke_world` asserts that an unarmed World saves nothing, and that must stay true.
- **`m1_shaft`'s station and anchors are live in `world.tscn`:** a test player standing on their cells lights them and moves the respawn point (1.24). Pick test spots away from (5, 5), (20, 23), (20, 71).
- **The web smoke samples the outermost gutter columns** (`tools/web_smoke/smoke.spec.js`, `measure()` / `judge()`: the left and right edge of the drawn box at mid-height must show the same colour, not black; its comment has a "Note for 1.25"). From this story those two columns are the outer rules, x 0 and x 479: the same RULE colour at integer scales. At the fractional step (400 × 225, ×0.833, nearest) a 1 px column may be sampled on one side and skipped on the other. `tools/export.sh` runs the smoke: if the `Display scale` block fails on `edges`, sample two columns inside each edge (the gutter fill) instead, and rewrite that note either way.
- **Headless frames are real time:** `await` of N physics frames takes about N / 60 s, which is why the lantern's exact edges are tested through the rule method and only loosely in real time.
- **Probe on 4.7.2, don't assume; record each in the Debug Log:** (a) `owner` of `UI/Gutters` is the World in `Gutters._ready()`, for `world.tscn` instanced by a test and as the main scene; (b) `_physics_process` of a node under the always-processing `UI` layer runs while `SceneTree.paused` and through a hitstop at 60 ticks a second; (c) under a renderer, the pip shake and a `Label` whose text changes draw on whole pixels with no smear (one `xvfb` shot mid-shake is enough).

### From Story 1.24 and the recent commits

- **The review's patches are this story's checklist:** a step that can fail comes before the state changes; a stated behaviour with no assertion is a finding; a test's premise is asserted, not assumed; a rule protected in one place gets a pure function with a firing sample and a near-miss; docs that still say the old thing are a finding (AC16's list).
- **Engine claims are probed in a scratch copy of `game/`** before they are built on or patched (the 1.20–1.24 reviews); the three in Risks are this story's.
- **Red-checks are recorded** with the mutant and the failing checks (AC14's six).
- **Since 1.24, three experiments merged with no code review of their own:** "Down in the air", the hit burst's rate cap and "crawlers take two hits" (`b779c5e..4af6f11`). Two matter here: every counted pogo hit is a link, so one two-hit crawler pays twice and the held row climbs fast in `m1_shaft` (the bot reaches the cap of 20); and anything a hit plays **at the player** goes inside the Player's `if loud`. The pip crack is not that: it answers `health.damaged`, a hit **on** the player, at most once per 0.6 s.
- **Where the suite stands:** `== ALL GREEN`, 3,380 `ok`, `BUILD OK` at `4af6f11`; this story adds one test file.
- **Commits on `feat/m2-e1`:** `feat: story 1.25 …` for the implementation, `fix: story 1.25 code review, …` after the review. The export needs nvm's Node 24 on PATH (`$HOME/.nvm/versions/node/v24.22.3/bin`).

### Project Structure Notes

- New: `game/scripts/ui/hud/hud_art.gd`, `hud_frame.gd`, `hud_pips.gd`, `hud_embers.gd`, `hud_save_icon.gd` (+ `.gd.uid`); `game/tests/smoke_hud.gd` (+ `.gd.uid`). `ui/hud/` is a new folder: the architecture's tree lists `ui/gutters.gd`, `kit/` and `screens/`, and gains it (AC16). 1.26 and 1.27 add their parts there.
- Changed: `ui/gutters.gd`, `rules/chain_state.gd` (one signal, four emissions), `core/fx.gd` (one const, one function, four rows, one comment); tests `test_chain_state`, `test_fx`, `test_lint`, `smoke_world`, `deck_mock.gd`, `screenshot.gd`; `tools/web_smoke/smoke.spec.js` (its note, and its edge sample only if the smoke needs it).
- Not changed: `world/world.gd` and `world.tscn` (World never names the HUD), `actors/player.gd` (the M1 popups stay), `rules/health.gd`, `rules/dive_state.gd`, `core/game.gd`, `core/palettes.gd`, `ui/theme_builder.gd`, `text/strings.csv` (no text is added, so no `.translation` change), `tools/sprites/` and `game/art/` (no sprite), `export_presets.cfg` (scripts export by default; `tests/*` stays out of release), `tests/spec.gd`, the slot format.
- Dependencies point one way: `ui/hud/` uses `core/` (`Fx`, `Palettes`, `TextStyle`), `rules/` types (`Health`, `ChainState`) and `ui/theme_builder.gd`; `Gutters` names `World` and `Player` only as types of a signal and its argument; nothing below `ui/` names a HUD class.
- snake_case files, PascalCase `class_name`, one class per file; commit every `.gd.uid` with its script.

### Project Context Rules

- State lives in pure objects and is written only through rule methods that emit (lint `state_write`); `Game` keeps the same `dive` all session; per-life objects are rebound on `World.player_spawned`, and nothing keeps a previous player.
- UI colours come only from `Palettes`, by role, read from `Game.palette` and re-read on `changed`; amber is `Palettes.AMBER`; never a colour literal, and the Theme carries none.
- All flashing, shaking, pulsing and easing ask `Fx`'s gate; every new effect adds an `Fx.EFFECTS` row; nothing exceeds 3 flashes a second, pulses ≤ 2 Hz, blinks 2.5 Hz.
- On the physics tick, real time is one tick, 1 / 60 s; never `delta / Engine.time_scale` for a visual that starts on a hit tick; anything that adds real time up reads the wall clock.
- With physics interpolation on, nothing moves outside `_physics_process`, and a teleport calls `reset_physics_interpolation()`; this story moves no node at all.
- Player-facing text goes through `tr()`; numbers need no key; no text in the gutters but numbers; UI under `Gutters` inherits `ThemeBuilder.theme()`.
- The HUD is the gutters + `ScreenRouter`; there is no debug label HUD; debug text lives in `dev/` only.
- Only `Game` commands save or load; the HUD only listens to `save_succeeded`.
- Cache shared resources as statics; no new `Material`; no logging in a hot path; no `print(`, no `free()`.
- Tests: `test_*` / `smoke_*` names, `ok` / `FAIL` lines, no `ERROR:` line; guarantees compare with `tests/spec.gd` or the test's own cited copy, never the value under test; targets by position; "tests green; needs a laptop look", never "looks right".
- Every deferred item gets an owner line from the agent that defers it.
- A human gate (Task 11) is never filled in by the agent.
- Godot 4.7.2, GDScript, GL Compatibility, no addon, no `.tres`; for an API in doubt use Context7 or a probe, not memory.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.25] (FR36, AR39; UX-DR14, UX-DR19, UX-DR21, UX-DR22, UX-DR24, UX-DR26–UX-DR28, UX-DR30–UX-DR33, UX-DR41, UX-DR126, UX-DR138); UX-DR5–UX-DR9 (roles and floors), UX-DR18, UX-DR29, UX-DR125, UX-DR127, UX-DR129; NFR8, NFR9, NFR12, NFR17; neighbours 1.26, 1.27, 1.29, 1.30, 1.32, 1.39
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md#Layout & Spacing (Gutter HUD coordinates), #Shapes, #Components (Gutter, Gutter icon, HP pip, Ember counter, Autosave icon), #Typography (Measured widths), #Do's and Don'ts]; front-matter `spacing` and `components`
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md#HUD & Diegetic UI, #Component Patterns, #State Patterns (Invulnerability, Autosave), #Game Feel & Juice, #Accessibility Floor]; `mockups/key-hud.html` (frames a, e, g; its "Not rendered" list: flicker, pip crack and blink have no spec)
- [Source: _bmad-output/game-architecture.md#UI, #Communication, #3. Safe-Cut Room Flow (per-life rebinding), #Project Structure, the consistency table ("Per-life objects … smoke test (HUD after a death)")]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] "No bank popup at a room cut"; "Deck-size check: the carried count is harder to read than the held count"; "The heart's x is open in DESIGN…"; "No lint holds 'never a colour literal for UI'"
- [Source: _bmad-output/implementation-artifacts/1-18-palette-tokens-contrast-and-the-deck-size-check.md] D12 (the Deck mock), D13 (a font change is sonlm's call), Task 9 (the Deck-size procedure)
- [Source: _bmad-output/implementation-artifacts/1-16-effects-accessibility-gate-and-flash-cap.md] the gate, `EFFECTS`, `blink_alpha()`; [Source: _bmad-output/implementation-artifacts/1-19-health-4-hp-and-the-damage-table.md] `Health`'s signals
- [Source: game/tests/deck_mock.gd] the signed-off coordinates and grids; [Source: game/tests/test_fx.gd] the row checks; [Source: game/tests/test_lint.gd] `RULES` and `SAMPLES`

## Questions for sonlm (answered 2026-12-03)

Each has the default the story is written with.

- **Q1: how the HUD icons are drawn.** Default (D4): grids in code (`HudArt`), tinted by the zone's role at draw time. Alternative: the sprite pipeline, with a white key added to the palette and each PNG tinted by `modulate`. The choice is also the starting point for Story 1.26's chain digits.
  **sonlm 2026-12-03: grids in code** (D4 stands). Story 1.26's story file decides, with sonlm, whether its digits follow or stay sprites.
- **Q2: a row at zero.** Default (D8): it stays, as `+0` with a still ember and `0`. Alternative: the held row is hidden until there is something held.
  **sonlm 2026-12-03: it stays as `+0`** (D8 stands).

**Tune after play (sonlm, Task 11):** the pip crack's look and length (D6) and the held ember's flicker (D7). Both ship as the defaults above; sonlm keeps or changes each after seeing it in the build.

## Dev Agent Record

### Agent Model Used

Claude Fable 5.2 (claude-fable-5-2), 2026-12-03.

### Debug Log References

**Probes on 4.7.2 (scratch copy of `game/`, 2026-12-03):**

- **(a) `owner`:** inside `Gutters._ready()` `owner` is the `World` (`owner is World` true) both when a test instances `world.tscn` and when it runs as the main scene (`--quit-after 5`); the group `world` holds 0 nodes at that moment in both.
- **(b) the UI layer's physics tick:** a counter node under `World/UI` got 60 `_physics_process` calls for 60 `physics_frame` signals while `SceneTree.paused` was true, and 31 in 513 ms of a `Game.clock.request(&"hitstop", 0.05, 0.5)`: 60 a real second through both.
- **Frame numbering (asked for by the tick-by-tick tests):** `Engine.get_physics_frames()` read 9 at a `physics_frame` signal, 9 inside that iteration's `_physics_process`, and 10 at the next signal. So a hit dealt right after `await physics_frame` is on the HUD's tick 0 of that frame, as a hit from World's spike poll or the Player's contact poll is.
- **(c) under a renderer** (`xvfb-run`, `opengl3`): on each of the crack's 12 ticks the 15 x 11 px box around the bottom pip held exactly two colours (HP `a9b4c2`, gutter `07060b`) and matched the cracked grid at a whole-pixel offset (8 grabs matched the tick's own offset with 0 wrong pixels of 165; the other 4, at ticks 2, 5, 8 and 11, were grabbed one rendered frame late and matched the next tick's picture, the outline in EMPTY `5c5c73` for tick 11): no in-between pixel, no smear. The held Label after `+1250` -> `+0`: one frame later x 22-30 held amber and gutter only, and x 31-58 was all gutter: nothing left behind.
- **A `CanvasItem`'s `draw` signal fires under `--headless`,** once per `queue_redraw()`: `smoke_hud` `test_redraws` counts redraws with it (premise asserted there).

**Red-checks (scratch copy; each mutant, then the checks that fail):**

1. *No rebind on `player_spawned`* (`bind_player()` returns when a life is already bound): `smoke_hud` 8 FAIL: "after the respawn: 4 full pips at alpha 1.0, no crack", "a hit on the new player moves the pips", "...a hit counted on the new chain moves the held row", "the old life's Health and ChainState ... change nothing in the HUD", "...they hold no connection of the HUD's any more", "...the next life starts at 4 full pips", "...and the respawn fills them" (twice).
2. *`held_changed` not emitted at the cap* (the emit moved under `if next != count`): `test_chain_state` "at the 20-link cap a hit emits held_changed (210 + 20, then + 20) and no changed (got [])"; `smoke_hud` "at 20 links a further hit still moves the held row: +230 (got '+210')".
3. *The flicker toggling with no gap rule* (`flicker_next()` alternates on every ask while embers are held): `test_fx` 8 FAIL, among them "flicker_next() with embers held for 10 s changes the frame exactly every 20 ticks (600 changes, ... gaps [1])" and "...30.00 pulses a second ... 60.0 changes a second (cap 3.0)"; `smoke_hud` 4 FAIL: "with embers held the icon changes every 20 ticks exactly (125 changes, gaps [1])", "a change, a bank on the next tick and a hit on the tick after ...", "through all of it ... (closest 1, 230 changes)", "a held pile redraws only the embers, once per flicker frame (60 redraws in a second ...)". And the subtler one, *no gap rule on the way back only* (`flicker_next()` returns 0 at once when nothing is held or under reduce flashing): `test_fx` 5 FAIL: "embers held and banked every 1 to 60 ticks ... (closest 1 ...)", "a change at tick 20, a bank at 21 and a new hit at 22 ... (got [20, 21, 41])", "from frame 1 with nothing held ...", "reduce flashing switched on mid-flicker ..." (two lines); `smoke_hud` "through all of it ... no two changes were under 20 ticks apart (closest 1, 17 changes)".
4. *The pip blink read after a death* (`_dead` ignored): `smoke_hud` "after player.died the row never blinks and never sits half-transparent ..." (the death in a dark phase) and "...at alpha 1.0 throughout: a dead life's pips never blink (alphas seen [[0.5, 26]])" (the lethal hit under reduce flashing). Under the defaults a lethal hit alone does not show it: the stuck `invuln` of 0.6 s falls on a lit phase, which is why both cases are there.
5. *The hold counted from the signal* (`show_saved()` sets `_since_ms` to the wall clock): `smoke_hud` "the hold: shown at 999 ms, hidden at 1000 ms", "a second success at 600 ms starts the hold again ...", "the hold runs from the first frame the icon is processed, not from the signal ...".
6. *A `Color("#ffd27a")` in `hud_embers.gd`:* `test_lint` "FAIL lint ui/hud/hud_embers.gd:72 raw_colour: UI colours come only from Palettes, by role ..."; `smoke_hud` stays green (the colour is the same), which is why the lint is the guard.

**Runs:** `cd game && ./run_tests.sh` -> `== ALL GREEN (42 tests)`, 3,595 `ok` (3,380 before the story; one new file, `smoke_hud`, 153 `ok`). `tools/export.sh` at the commit `1d3513f` (clean tree) -> `== BUILD OK builds/20261203-1d3513f`, web download 11.1 MB (gzip; raw 40.8 MB), PCK files windows 130 / linux 130 / web 130 / web_debug 139, 102 s, web smoke 7 passed (a first run on the uncommitted tree, `20261203-3dabe43-dirty`, gave the same numbers): `SMOKE boot ok` with no `console.error`, and `Display scale` passes unchanged with the outer rules on the edge columns (at the fractional step, x0.833 nearest, output column 0 reads source column 0 and column 399 reads 479, so both show the rule; the sample was not moved, the note in `smoke.spec.js` says what is there now). Screenshots: `xvfb-run ... tests/screenshot.gd builds/shots-1.25` -> 11 PNGs saved, `PASS`.

**Task 11 (laptop look, sonlm):** not done yet; it comes after the code review (sonlm, 2026-12-03). Handed over on 2026-12-03 with build `20261203-1d3513f` and `builds/shots-1.25/`; since the code review the build to look at is the patched one, `20261207-145a9de` (the review's commit, clean tree; the shots still hold, no patch changes a pixel of them). No verdict is recorded here until sonlm gives one.

### Completion Notes List

- **Tasks 1-10 are done; Task 11 is sonlm's laptop look and is open.** sonlm chose to run the code review before the look (2026-12-03), so the status is `review` with Task 11 unchecked; the look follows the review, and anything it changes lands after it. Until the look: the fourth ledger item ("Deck-size check: the carried count…"), DESIGN's `[ASSUMPTION — default, review]` tags on the HP pip and Ember counter rows, and DESIGN Typography's note on the carried count all wait for the verdicts.
- **AC1:** `ChainState.held_changed(held)`: the last signal of `add_hit()` (every counted hit, the cap too), `break_chain()` / `break_by_hit()`, `toss_flare()` and `lose()`, only when the pile moved. `changed`, `banked` and `ended` keep their order and arguments; the 24 existing cases of `test_chain_state` are untouched (113 checks then, 132 now with 6 new cases).
- **AC2, AC10:** `Gutters` adds `HudFrame`, `HudPips`, `HudEmbers`, `HudSaveIcon` after the strips, connects once to `Game.dive.carried_changed`, `Game.save_succeeded`, `Game.palette.changed` and (through `owner`) `World.player_spawned`, and `bind_player()` rebinds the per-life signals. It keeps the bound life's `ChainState` and `Health` (RefCounted, to disconnect them) and a `_dead` flag set on `player.died`; no `Player` variable anywhere under `ui/` (`smoke_hud` `test_sources` scans for one).
- **AC3-AC9:** as specified; every position is built from `HudArt` consts. `HudArt` also carries `add()`, `place()` and `play()` beside the two functions the AC names, so the four parts share one draw path. `EMBER_ICON` and `AUTOSAVE_ICON` are held to their grids by `smoke_hud` `test_art` (the grids define the size).
- **AC5, one tick of detail:** a hit dealt before the Player's own tick (World's spike poll; the test's hits) has spent one tick of invulnerability by the HUD's first picture, so the blink's first lit run is 11 ticks there and 12 for a hit from the Player's contact poll (a crawler, a lurker). The crack is 12 ticks either way. `smoke_hud` holds the run to the crack's length within a tick.
- **AC6 fit, as measured** (the last column a count covers, the convention the ledger item uses): `+999` ends at x 40 (DESIGN's "to x 42" allows x 41), `+1240` at x 45 (DESIGN: x 45); the largest counts that end by x 58 are 6 digits after the `+` (x 55) and 7 carried digits (x 56), as expected. Pinned in `smoke_hud` `_fit()`; the ledger item is owned by Story 5.16.
- **AC7:** `Fx.flicker_next()` as specified; `HudEmbers` resets its tick count only on a change of frame, never on a new value, a new life or a redraw.
- **AC8:** `HudSaveIcon.advance(now_ms)` is the whole rule; `_process` runs only while the lantern shows.
- **AC11:** the four rows as specified; `test_fx` `_test_pulse_sampled` now samples only PULSE rows drawn by `pulse()` (or by no `Fx` function), since `held_flicker` is a PULSE drawn by `flicker_next()`, measured by the new `_test_flicker` (1.5 Hz, 3 changes a second).
- **AC12:** `raw_colour` holds exactly the AC's patterns. Gaps seen and not put in the rule (ledger, Owner: Story 1.31): `Color()` with no argument, `Color.hex64(` / `from_ok_hsl(` / `from_rgbe9995(`, arithmetic on a palette colour, a literal passed in from outside `ui/`.
- **AC13:** `tests/smoke_hud.gd`, 16 cases. Beyond the AC's list it also holds: `Gutters` alone leaves no connection behind when freed; one method connection per signal (`test_binding`); `bind_player()` clears a crack in flight; a pip healed mid-crack is full at once; a death in the blink's dark phase; redraw counts through the `draw` signal (AC10's last line).
- **AC14:** `smoke_world` `test_framing` reads the strips as the `ColorRect` children and checks the parts' order; `smoke_palettes` not edited; `deck_mock.gd` heart at x 26 (`MOCK_COUNTS` unchanged).
- **AC15:** six HUD shots, each checked to be a 480 x 270 render before the x2 resize; the tool also refuses to shoot the 16 px twin unless the two counts read `+1250` and `386`.
- **AC16:** three ledger items closed, two added with owners (Story 5.16: counts wider than the gutter; Story 1.31: what `raw_colour` can't see). Docs: DESIGN (the three icon x ranges, the centre-column note, the HP pip and Ember counter rows), EXPERIENCE ("HP lost"), `project-context.md` (the 1.25 paragraph, the HUD part rule, the lint lists, the footer), `game-architecture.md` (UI as built, the tree's `ui/hud/`, the consistency row), `docs/architecture.md`, `component-inventory.md`, `source-tree-analysis.md`, `development-guide.md` (the lint row, "Add a HUD part"), `build.md` (the edge columns) and `game/README.md` (it said "There is no HUD for now").
- **Not judged here:** how the crack, the blink, the flicker and the carried count look. Tests are green; it needs the laptop look (Task 11).

### File List

New:

- `game/scripts/ui/hud/hud_art.gd`, `hud_frame.gd`, `hud_pips.gd`, `hud_embers.gd`, `hud_save_icon.gd` (each with its `.gd.uid`)
- `game/tests/smoke_hud.gd` (+ `.gd.uid`)

Changed:

- `game/scripts/ui/gutters.gd`
- `game/scripts/rules/chain_state.gd`
- `game/scripts/core/fx.gd`
- `game/scripts/dev/overlays.gd` (two comments, code review)
- `game/tests/test_chain_state.gd`, `test_fx.gd`, `test_lint.gd`, `smoke_world.gd`, `deck_mock.gd`, `screenshot.gd`
- `game/README.md`
- `tools/web_smoke/smoke.spec.js` (the note only)
- `docs/architecture.md`, `docs/component-inventory.md`, `docs/source-tree-analysis.md`, `docs/development-guide.md`, `docs/build.md`
- `_bmad-output/project-context.md`, `_bmad-output/game-architecture.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md`, `EXPERIENCE.md`
- `_bmad-output/implementation-artifacts/deferred-work.md`, `sprint-status.yaml`, this story file

Not in git (ignored `builds/`): `builds/shots-1.25/*.png`, `builds/20261203-1d3513f/`, `builds/20261207-1d3513f-dirty/` (the review's run), `builds/20261207-145a9de/` (the build for Task 11).

## Change Log

- 2026-12-03: Tasks 1-10 implemented: `ChainState.held_changed`, the gutter HUD's left side (`ui/hud/`, `Gutters` as the binder), `Fx.flicker_next()` and four `EFFECTS` rows, the lint `raw_colour`, `smoke_hud`, the HUD shots, docs and ledger. Suite green, `BUILD OK`. Waiting for sonlm's laptop look (Task 11).
- 2026-12-03: Status set to `review` with Task 11 open: sonlm reviews first, then does the laptop look.
- 2026-12-07: Code review (Review Findings above): one independent layer (the Blind Hunter) and two passes done in the reviewing session. 1 decision by sonlm (the pip row is drawn whole while the tree is paused) and 11 patches, all applied: the shake's index is bounded, `HudArt.RULE_WS`, `HudEmbers`' two unused accessors removed, two overlay comments, `PULSE_MEASURED` in `test_fx`, and in `smoke_hud` the new `test_pause` (a pause and a hitstop) and six stronger or repaired checks (164 checks; 153 before). Changed in the review: `game/scripts/ui/gutters.gd`, `game/scripts/ui/hud/hud_art.gd`, `hud_frame.gd`, `hud_pips.gd`, `hud_embers.gd`, `game/scripts/core/fx.gd`, `game/scripts/dev/overlays.gd`, `game/tests/smoke_hud.gd`, `game/tests/test_fx.gd`, `docs/architecture.md`, `docs/component-inventory.md`, `_bmad-output/game-architecture.md`, `_bmad-output/project-context.md`, EXPERIENCE.md. `./run_tests.sh`: `== ALL GREEN (42 tests)`, 3,606 `ok`; `tools/export.sh`: `BUILD OK builds/20261207-1d3513f-dirty`. Status → `in-progress`, not `done`: Task 11, sonlm's laptop look, is still open.
- 2026-12-07: The review committed as `145a9de`; `tools/export.sh` from the clean tree: `BUILD OK builds/20261207-145a9de` (web download 11.1 MB gzip, PCK files 130 / 130 / 130 / 139, the web smoke 7 passed). That is the build for Task 11.
