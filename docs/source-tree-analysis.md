# The Unbroken Chain — Source Tree Analysis

**Date:** 2026-11-11 (updated through Story 1.13, 2026-11-19) · **Branch:** `feat/m1-prototype` · **Scan:** exhaustive

## Overview

A single repository holding one Godot 4.7 game (`game/`), the tools around it (`tools/`: the Python sprite pipeline that produces its art, and the export pipeline with its web boot smoke), and BMAD planning output (`_bmad-output/`). The code is the **M1 core-loop prototype**: one hand-built shaft, two enemy types and the chain/light/embers loop.

**Size:** 6 gameplay scripts (943 lines), 3 test scripts (502 lines), 4 scenes, 7 PNGs, 1 Python tool (99 lines) and 7 sprite text files.

## Complete Directory Structure

```
pixel_art_game/
├── game/                         # Godot 4.7 project root (open this folder in the editor)
│   ├── project.godot             # ★ Config: main scene, 480×270 viewport, input map, physics layer names
│   ├── export_presets.cfg        # The four export presets (Windows, Linux, Web, Web debug; Story 1.13), pinned by test_export_presets
│   ├── README.md                 # Controls, loop rules and how to run tests (player-facing)
│   ├── run_tests.sh              # ★ Test entry point: imports, then runs every tests/test_*.gd and tests/smoke_*.gd (glob)
│   ├── fonts/                    # Fusion Pixel Font 8px proportional latin .otf (+ .import: AA, hinting, subpixel off, no system fallback), OFL.txt, LICENSES/ (Story 1.17; docs/build.md)
│   ├── text/                     # strings.csv (keys,en) + its .import and the generated strings.en.translation (committed; Story 1.17)
│   ├── rooms/
│   │   ├── l1/m1_shaft.txt       # ★ The level: M1's shaft at 22 columns (header + --- + grid; docs/rooms.md); a Lift Station and two lantern anchors since Story 1.24
│   │   ├── dev/perf_worst.txt    # The worst-case perf scene (Story 1.12): 30 × 68, validated only, never a level (docs/perf.md)
│   │   ├── dev/spikes.txt        # A copy of tests/rooms/hazards/t_spikes.txt for the laptop look (Story 1.19): validated only
│   │   ├── dev/hit_row.txt       # A look room for the hit burst's rate cap: rows of hoverers and a floor of walkers (2026-11-29): validated only
│   │   ├── dev/cp2_eye.txt       # A look room for the edge eye in a corner: a death leaves a cache beside a lurker below the view (Story 1.30): validated only
│   │   └── dev/cp2_side.txt      # The same at a side edge, three lurkers at three distances for --tune=cache_radius (Story 1.30): validated only
│   ├── scenes/
│   │   ├── world/
│   │   │   └── world.tscn        # ★ ENTRY: main scene (run/main_scene). Darkness, RoomHolder, Camera, UI (gutters, router)
│   │   └── actors/
│   │       ├── player.tscn       # Player prefab: body, LightSource/Light, slash/pogo/hurt areas
│   │       ├── crawler.tscn      # Crawler prefab (CharacterBody2D + edge ray)
│   │       ├── flare.tscn        # Flare prefab (CharacterBody2D on layer 0 + unshaded sprite + LightSource/Light, rank ALWAYS; Story 1.23)
│   │       └── lurker.tscn       # Lurker prefab (Area2D + eyes + red glow light)
│   │   └── objects/
│   │       ├── ember_cache.tscn  # Ember Cache prefab (Area2D + unshaded sprite + LightSource/Light, rank CACHE; Story 1.22)
│   │       ├── lantern_anchor.tscn # Lantern anchor prefab (Area2D, 16 × 16 touch area + a two-frame unshaded sprite, no light; Story 1.24)
│   │       └── lift_station.tscn # Lift Station prefab (the anchor's shape with lift_station.png; Story 1.24)
│   ├── scripts/
│   │   ├── rules/
│   │   │   ├── chain_state.gd    # ★ Pure chain/light/bloom/embers rules + all chain tuning constants; toss_flare() (Story 1.23)
│   │   │   ├── health.gd         # ★ Health: per-life HP, the damage table, the cause registry, invulnerability, bank-heal (Story 1.19)
│   │   │   ├── sensing.gd        # ★ Sensing: the one light-sensing rule for every predator: notice, sense, stir, pick_target (Story 1.20)
│   │   │   ├── tuning.gd         # ★ Tuning: every gameplay number as a const in BASE; f(&"key"), apply_gear()
│   │   │   ├── gear.gd           # Gear: the {id, stat, op, value} table (empty until E5)
│   │   │   ├── settings.gd       # Settings: global settings (brightness so far), set_value() + changed
│   │   │   ├── slot_state.gd     # SlotState: per-slot records, difficulty, story flags, play time, depth, the resume point, deposited embers, the Ember Cache, the death cost (apply_death)
│   │   │   ├── dive_state.gd     # DiveState: carried embers (add_carried, take_carried), respawn point and the "deeper" rule (is_deeper, Story 1.24), killed enemies
│   │   │   └── migrations.gd     # Migrations: the slot format VERSION and its migration steps (pure)
│   │   ├── world/
│   │   │   ├── world.gd          # ★ World: the game scene; room, player spawn/respawn, play_rect(), light_rect(), the hazard poll and safe ground, offer_respawn() and rest() / rested (Story 1.24)
│   │   │   ├── light_budget.gd   # LightBudget: World's child that applies the ≤ 6 light budget each physics tick (priority 50); no class_name
│   │   │   ├── camera_rig.gd     # CameraRig: follow, downward lead, shake, limits, play_rect(), view_rect()
│   │   │   ├── room_legend.gd    # RoomLegend: the one definition of every grid char (A and S, the persistent entry kinds, since Story 1.24)
│   │   │   ├── room_loader.gd    # ★ RoomLoader: parse, pure validate (file:row:col errors; the obj= rules), load, build, inspect()
│   │   │   └── room.gd           # Room: a built room; spawn(), bounds(), entry_objects, entry_cell(), entry_position(), ground_below(), floor_spot(), touches_hazard()
│   │   ├── ui/
│   │   │   ├── gutters.gd        # Gutters: the two flat 60 px HUD strips; builds the HUD parts and binds them (once to Game and World, again to every new player; Stories 1.25, 1.26), and reads the predators once a tick for the lurker warnings (Story 1.27)
│   │   │   ├── hud/              # The gutter HUD's parts (Stories 1.25, 1.26 and 1.27): each a full-rect Control with shapes()
│   │   │   │   ├── hud_art.gd        # HudArt: DESIGN's tokens, the icon grids, runs() / outline() / play(), stacked_at()
│   │   │   │   ├── hud_frame.gd      # HudFrame: the four 1 px rules and the chain icon (two joined links)
│   │   │   │   ├── hud_pips.gd       # HudPips: 4 HP pips (hearts), the crack and its shake; never blinks
│   │   │   │   ├── hud_embers.gd     # HudEmbers: the held and carried rows in two layouts (set_stacked()), the held ember's flicker, banked embers flying in (bank()), a death's cost counted (show_death(), Story 1.29)
│   │   │   │   ├── hud_save_icon.gd  # HudSaveIcon: the lantern, 1000 ms of wall clock after a save
│   │   │   │   ├── hud_digits.gd     # HudDigits: the chain number's digit grids at 24 / 26 / 28 / 32 px, size_for(), number() (Story 1.26)
│   │   │   │   ├── hud_chain_number.gd # HudChainNumber: the chain count, its pop and size steps (Story 1.26)
│   │   │   │   ├── hud_meter.gd      # HudMeter: 20 segments, the flare notch, the fall, the cling grace bar (Story 1.26), the flare cost hatch (1.27)
│   │   │   │   ├── hud_alert.gd      # HudAlert: the red frame around both gutters while a predator telegraphs (Story 1.27)
│   │   │   │   └── hud_edge_cue.gd   # HudEdgeCue: the eye and glow at the play-area edge for a lurker stirring off screen (Story 1.27)
│   │   │   ├── kit/
│   │   │   │   └── fresh_press.gd    # FreshPress: a Jump or Attack the player means, for the death card (Story 1.29; menu_confirm from 1.31)
│   │   │   ├── screens/
│   │   │   │   ├── death_card.gd     # DeathCard: what killed you and how to avoid it, over the dimmed play area (Story 1.29)
│   │   │   │   └── respawn_reveal.gd # RespawnReveal: the circle of light that opens from the diver in the next life (Story 1.29)
│   │   │   ├── screen_router.gd  # ScreenRouter: one full-screen UI screen at a time; opens and closes the death card
│   │   │   └── theme_builder.gd  # ThemeBuilder: the one Theme in code (font, size 8, Label variations), play_text for UI over the play area
│   │   ├── actors/
│   │   │   ├── player.gd         # Movement, cling, attack/pogo, hitstop, light, ↓ interact (the nearest interactable, Story 1.24), Flare Toss on a Light tap, hurt() (the one damage path), the contact poll and death
│   │   │   ├── player_input.gd   # PlayerInput: the only Input reader; intents, Light tap/hold, real-time buffers, lock()
│   │   │   ├── cling_cue.gd      # ClingCue: the Player's child; the 2 x 8 bar that drains with the cling grace (Story 1.26)
│   │   │   ├── light_source.gd   # LightSource: a light predators sense (group light_source); radius() is the rule value; sizes its BudgetLight (Story 1.20)
│   │   │   ├── flare.gd          # Flare: a tossed light that flies, sticks to the first surface, burns flare_burn and fades; the cap's trim() (Story 1.23)
│   │   │   ├── crawler.gd        # "Chain fuel": walker or hoverer, dies to any hit
│   │   │   └── lurker.gd         # Predator FSM: IDLE → TELEGRAPH → HUNT → RETURN, through LightSource + Sensing; retargets; stirs off screen; the HUD's three readers and the wait after a cut telegraph (1.27)
│   │   ├── objects/
│   │   │   ├── ember_cache.gd    # EmberCache: the dropped carried embers; an amber light that lures, recovered by touch (Story 1.22)
│   │   │   ├── lantern_anchor.gd # LanternAnchor: lit by touch (the slot flag with its id), offers itself as the respawn point; a sprite, not a light (Story 1.24)
│   │   │   └── lift_station.gd   # LiftStation extends LanternAnchor: an interactable; ↓ asks World to rest (Story 1.24)
│   │   ├── core/
│   │   │   ├── game.gd           # The Game autoload: refs to session state (`settings`, `slot`, `dive`, `tuning`, `clock`, `display`, `palette`, `store`), boot(), no rules
│   │   │   ├── clock.gd          # Clock: the only writer of Engine.time_scale (hitstop requests)
│   │   │   ├── display.gd        # Display: the scale rule, the sub-×1 fit, the PC window; the only code touching the stretch or window (Story 1.14)
│   │   │   ├── log.gd            # Static Log: `[category] message`, silent in release
│   │   │   ├── save_store.gd     # SaveStore: the only reader/writer of the player's files (settings.json, slot_N.json + .bak)
│   │   │   ├── budget_light.gd   # BudgetLight: every PointLight2D (rank ALWAYS/CACHE/GLOW), the budget rule, the relight hold (1.23), the sprite fallback
│   │   │   ├── palettes.gd       # Palettes: the one home for UI colours (zone tables, roles, glow floors); Game.palette is the active zone
│   │   │   ├── text_style.gd     # TextStyle: font, sizes, line metrics, CAP_TOP, the play-area outline (play_text LabelSettings, cached)
│   │   │   └── fx.gd             # Static code-built juice: spark burst, the bank's popup and burst, floating text; the shared unshaded/additive materials
│   │   ├── dev/                  # Debug builds only: World's one guarded load() adds DevTools; the release presets exclude it (export.sh checks)
│   │   │   ├── dev_tools.gd      # DevTools: entry args (--room, --chain, --hp, --difficulty, --log, --set, --tune, --glow, --perf; ?… on web), the overlay key
│   │   │   ├── overlays.gd       # The four overlays (play rect, light/notice with the HP and ember lines, exits/entries/ids, FPS/light budget/frames/perf/Clock); no class_name
│   │   │   └── perf_run.gd       # PerfRun: the --perf autopilot, a real Flare (1.23) and a real Ember Cache riding along, frame stats and summary (docs/perf.md); no class_name
│   │   └── **/*.gd.uid           # Godot 4.4+ resource UIDs (committed; keep next to their script)
│   ├── tests/
│   │   ├── runner.gd / runner.tscn # Runs one test as a scene; fails on no PASS, a timeout or any engine error
│   │   ├── test_chain_state.gd   # Unit tests for ChainState (the cling grace since Story 1.26)
│   │   ├── test_health.gd        # Health: the damage table and causes against Spec, invulnerability, heals, bank-heal (Story 1.19)
│   │   ├── test_log.gd           # Unit tests for Log
│   │   ├── test_clock.gd         # Clock: stacking, refresh, real-time expiry, pause, clear on death
│   │   ├── test_display.gd       # Display: the scale table, window_scale_for, project display settings, inert until start() (Story 1.14)
│   │   ├── test_tuning.gd        # Tuning API, gear order, floors under every gear combination, the 44 M1 exports fixture
│   │   ├── test_state.gd         # Settings/SlotState/DiveState (is_deeper, RESUME_KEYS), Game refs, settings.json fallbacks
│   │   ├── test_migrations.gd    # Migrations.migrate() with fake steps; one step per version below VERSION
│   │   ├── test_saves.gd         # Slot saves on a temp folder: .tmp/.bak, damaged/newer slots, resume vs progress saves, a deposit after a failed resume save
│   │   ├── test_room_loader.gd   # Room validator (the obj= rules from 1.24), build, Room API (floor_spot() from 1.22, entry objects from 1.24), and the real m1_shaft
│   │   ├── test_embers.gd        # The three ember stages, the death cost per tier, the cache's save shape, FR25 by source
│   │   ├── test_room_sweep.gd    # The pure room sweeps on inline grids (fires + near-miss per rule)
│   │   ├── test_deferred_owners.gd # Fails while an item in deferred-work.md has no owner
│   │   ├── test_lint.gd          # Architecture lint over scripts/ (FAIL lint <file>:<line> <rule>)
│   │   ├── test_export_presets.gd # The export presets and their filters, through the exporter's own matcher (Story 1.13)
│   │   ├── test_dev_args.gd      # DevTools' pure parts: URL query, arg grammar, validators, entry pick, Clock rows, --glow/--perf, perf stats
│   │   ├── test_fx.gd            # Fx: the shared materials built once; effects free themselves; the gate, the EFFECTS table, the sampled rates
│   │   ├── test_light_budget.gd  # BudgetLight: the rule, jitter, apply() on nodes, sprite fallback, scene audit
│   │   ├── test_sensing.gd       # Sensing: the floor, the reach, the notice rect's edges, stir, pick_target (Story 1.20)
│   │   ├── test_strings.gd       # The string table: shape, registered and current, en fallback, key scan, dead keys, copy rules, scene text
│   │   ├── test_palettes.gd      # Palettes against DESIGN: tokens, derived gutter, contrast floors, minimal overrides, ratios, mock regions
│   │   ├── test_theme.gd         # Font import pins, coverage, widths, Theme variations and pitches, CAP_TOP, play_text, popups at 8 px
│   │   ├── spec.gd               # Helper: the GDD's guarantees as constants, preloaded by tests
│   │   ├── strings_check.gd      # Helper: the pure string-table checks (table, glyphs, registered, copy, key refs, scene text, death row widths)
│   │   ├── respawn.gd            # Helper: skip(world), the next life as soon as World allows it (Story 1.29)
│   │   ├── room_sweep.gd         # Helper: the pure room sweeps (falls, stretches, hazards, ids, links, arrival, respawn points)
│   │   ├── rate.gd               # Helper: a rate in Hz from values sampled once per tick (turns, the span between events)
│   │   ├── smoke_rooms.gd        # Every room file: validation, cross-file checks, sweeps, lurker guarantees
│   │   ├── smoke_bot.gd          # The descent bot in every spine room: chain ≥ 5, no live chain at an exit
│   │   ├── smoke_moves.gd        # The M1 move checks on m1_shaft: pogo, landing, jump, cling, Snuff release
│   │   ├── smoke_fast_fall.gd    # ↓ in the air on tests/rooms/moves/t_fast_fall.txt: fast fall, release, the same pogo bounce, the flash gap
│   │   ├── smoke_world.gd        # World: tree, framing, state wiring, respawn without a reload, play rect, R16 loop
│   │   ├── smoke_room_swap.gd    # Room swaps on tests/rooms/swap/ (t_swap_a, t_swap_b): backstop, arrival, killed cells
│   │   ├── smoke_embers.gd       # The Ember Cache on world.tscn: drop, rebuild, recovery, drop spots, tiers, saves, a harmless hunt
│   │   ├── smoke_anchors.gd      # Anchors, ↓ interact and the Lift Station rest on world.tscn (tests/rooms/anchors/), the real and failed save, the loop on m1_shaft (Story 1.24)
│   │   ├── smoke_burst.gd        # The hit burst's cap (NFR8, 2026-11-29): a hit inside 20 ticks of the last burst is whole and quiet
│   │   ├── smoke_crawler.gd      # Crawler health (since 2026-12-02): two hits, the flinch, one hit per attack cooldown
│   │   ├── smoke_flare.gd        # Flare Toss with a real tap and a real flare: toss, flight, burn, lure, cling toss, cap, a real World (Story 1.23)
│   │   ├── smoke_player_input.gd # Movement pinned from M1 + PlayerInput intents on tests/rooms/input/t_input.txt
│   │   ├── smoke_lurker.gd       # Light sensing on tests/rooms/sensing/: the M1 trace, LightSource, retargeting, stirring, Q1/Q2 (Story 1.20)
│   │   ├── smoke_hud.gd          # The gutter HUD on world.tscn: frame, pips, ember rows, flicker, lantern, the rebind after a death (Story 1.25)
│   │   ├── smoke_hud_chain.gd    # The chain HUD and the bank on world.tscn: digits, number and pop, meter and fall, grace bar and cue, popup, sparks, flying embers (Story 1.26)
│   │   ├── smoke_hud_alert.gd    # The lurker warnings on world.tscn: the alert frame, the edge eye and glow, the cost hatch, lifetimes, the predator contract (Story 1.27)
│   │   ├── smoke_death_card.gd   # The death card on world.tscn: World's wait and lock, the rows, presses, pause, the respawn's circle of light, the ember count, the death log (Story 1.29)
│   │   ├── smoke_health.gd       # HP on world.tscn with tests/rooms/hazards/: contact, spikes, safe ground, bank-heal, death, flash, squash
│   │   ├── smoke_dev_boot.gd     # A real boot with --room and a planted slot: DevTools applies before Game.boot() (own process)
│   │   ├── smoke_dev_tools.gd    # DevTools in world.tscn: inert without args, the SMOKE boot marker, each arg, the overlay cycle, no F-key
│   │   ├── smoke_a11y.gd         # The accessibility gate on m1_shaft: shake off, blink and steady variant, look-ahead on a pogo
│   │   ├── smoke_palettes.gd     # The active zone in world.tscn on tests/rooms/zones/: boot, exit, respawn, same zone; gutters and popup
│   │   ├── smoke_perf.gd         # The perf kit in world.tscn: --perf=3 in perf_worst, budget held every tick, the summary
│   │   ├── screenshot.gd         # Renders 2 PNG screenshots + the ×2 Deck mock per zone + the real HUD ×2 per zone (needs a real renderer: xvfb-run)
│   │   ├── deck_mock.gd          # Helper (not a test): the 480×270 gutter-HUD mock for the Deck-size check, one zone's colours
│   │   ├── room_harness.gd       # Helper (not a test): a room standalone + test player + CameraRig + stub World
│   │   ├── fixtures/             # Test data: lurker_trace_m1.json (the M1 lurker trace, recorded before Story 1.20; smoke_lurker replays it)
│   │   └── rooms/                # Test-only room fixtures (ok_min, bad_*, swap/, input/, zones/, dev_tools/t_dev_room.txt, hazards/t_spikes.txt, sensing/t_sensing.txt, embers/t_cache_drop.txt, anchors/t_anchors.txt, moves/t_fast_fall.txt); never exported
│   └── art/                      # ⚠ GENERATED by tools/build_sprites.py — do not hand-edit
│       ├── player.png  crawler.png  lurker.png  lurker_eyes.png  slash.png  tile.png  spike.png
│       ├── ember_cache.png  flare.png   # Stories 1.22, 1.23
│       ├── lantern_anchor.png  lift_station.png   # Story 1.24: two frames each (cold, lit); placeholders until Story 4.6
│       ├── light.png             # 128×128 radial gradient used by every PointLight2D
│       └── *.png.import          # Godot import settings (committed)
│
├── tools/                        # Run outside the game: never exported, never linted
│   ├── build_sprites.py          # ★ Text pixel grids + palette → game/art/*.png (needs Pillow); blank line = next frame of a strip
│   ├── import_sprite.py          # PNG (Aseprite export) → text grid, exact palette match; --gpl writes the palette for Aseprite
│   ├── test_sprites.py           # unittest for both: python3 -m unittest discover -s tools -p 'test_*.py'
│   ├── sprites/
│   │   ├── palette_edge.txt      # "Edge of the Abyss" palette: one `char #hex` per line
│   │   ├── palette_edge.gpl      # the same palette for Aseprite (generated by import_sprite.py --gpl; test_sprites keeps it in sync)
│   │   └── player.txt crawler.txt lurker.txt lurker_eyes.txt slash.txt tile.txt spike.txt (Story 1.19) ember_cache.txt (1.22) flare.txt (1.23) lantern_anchor.txt lift_station.txt (1.24)
│   │                             # One char = one pixel; '.' = transparent
│   ├── export.sh                 # ★ Builds every target into builds/<version>/ and checks each one (Story 1.13; docs/build.md)
│   ├── godot_licenses.gd         # Writes GODOT_LICENSES.txt (Godot's licence, third-party components, licence texts) for export.sh (Story 1.17)
│   ├── pck_list.gd               # Lists a PCK's files through the engine's own reader (export.sh's release check)
│   └── web_smoke/                # The web boot smoke: Playwright 1.65.1 (exact pin), Chromium headless
│       ├── embed.html            # An itch-style host page with the game in a 960×540 iframe (Story 1.14's Web input test)
│       ├── package.json  package-lock.json   # node_modules/ is ignored; npm ci
│       ├── playwright.config.js  # Chromium only, serve.js as the webServer on 127.0.0.1:8061
│       ├── serve.js              # Dependency-free static server for a build folder, plus /embed.html (also the laptop tunnel's, on 8060)
│       └── smoke.spec.js         # Both web builds boot; the debug one prints SMOKE boot ok, also with ?room=perf_worst; Display scale, Web input (1.14)
│
├── builds/                       # tools/export.sh output, one folder per version (gitignored)
│
├── docs/                         # Generated project documentation (this folder)
│
├── _bmad-output/                 # Planning and implementation artifacts (BMAD)
│   ├── brainstorming-session-2026-11-07.md
│   ├── planning-artifacts/
│   │   ├── briefs/brief-pixel_art_game-2026-11-08/     # Game brief + addendum + decision log
│   │   ├── research/                                    # Domain research (pogo-descent platformers)
│   │   ├── gdds/gdd-pixel_art_game-2026-11-10/          # ★ GDD v1.0 (M2 target) + epics + decision log
│   │   └── ux-designs/ux-pixel_art_game-2026-11-10/     # ★ DESIGN.md, EXPERIENCE.md, mockups, reviews
│   ├── implementation-artifacts/
│   │   ├── spec-m1-core-loop-prototype.md               # The spec the M1 code implements
│   │   ├── m1-playtest-findings.md                      # Verdict + design deltas + tuning snapshot
│   │   └── deferred-work.md                             # Deferred features and post-M1 mechanic ideas
│   └── test-artifacts/                                  # (empty)
│
├── _bmad/                        # BMAD framework install (skills config, scripts) — not game code
└── .claude/                      # Claude Code skills for this repo — not game code
```

★ = start here. Ignored by git: `game/.godot/` (import cache), `game/export/`, `/builds/` and the web smoke's `node_modules/`, `test-results/` and `playwright-report/`.

## Critical Directories

### `game/scripts/`

All gameplay code. Every script declares a `class_name` (`ChainState`, `Player`, `Crawler`, `Lurker`, `Fx`, `Room`, `RoomLoader`, `RoomLegend`, …) except the `Game` autoload, `dev/overlays.gd` and `dev/perf_run.gd` (DevTools preloads them) and `world/light_budget.gd` (World preloads it), so other scripts and tests use the types directly. `dev/` is debug-only: nothing outside `dev/` and `tests/` names it, except `world.gd`'s one guarded line (the lint's `dev_ref`).

- **Entry point:** `world/world.gd` runs on the main scene and loads the room through `world/room_loader.gd`.
- **Key file:** `chain_state.gd` — the one place the core rules and their constants live.

### `game/scenes/`

Thin prefabs: node trees, collision shapes and textures. Behaviour lives in the scripts. `world.tscn` holds no player (World spawns it) and no room; the room (walls, rims, crawlers and lurkers) is built at runtime by `RoomLoader` from `rooms/l1/m1_shaft.txt`.

### `game/rooms/`

Levels as text, `rooms/<layer>/<room_id>.txt`: a header, `---`, then the grid (one char per 16 px tile). Read with `FileAccess`, not imported. See [rooms.md](./rooms.md).

### `game/tests/`

`extends Node` scripts, each run as a scene by `tests/runner.tscn` (`godot --headless --path game res://tests/runner.tscn -- res://tests/<test>.gd`), so the `Game` autoload works in tests. There is no test framework (no GUT, no gdUnit). See [Development Guide](./development-guide.md#testing).

### `game/art/` and `tools/sprites/`

Source of truth for art is `tools/sprites/*.txt`; `game/art/*.png` is build output that is committed so the project opens without Python. See [Architecture → Asset pipeline](./architecture.md#asset-pipeline).

## Entry Points

| What | Where |
|---|---|
| Game | `game/scenes/world/world.tscn` (`run/main_scene`) → `scripts/world/world.gd::_ready()` |
| Dev args (debug builds) | `godot --path game -- --room=m1_shaft --chain=8 --set=brightness:0` → `scripts/dev/dev_tools.gd` |
| Perf run (debug builds) | `godot --path game -- --room=perf_worst --perf` (add `--glow=on`) → `scripts/dev/perf_run.gd`; procedure in [perf.md](./perf.md) |
| Tests | `game/run_tests.sh` → `tests/runner.tscn` → every `tests/test_*.gd`, then `tests/smoke_*.gd` |
| Screenshots | `tests/screenshot.gd` (manual, needs a display or xvfb) |
| Sprites | `python3 tools/build_sprites.py` (from the repo root) |
| Builds (server) | `tools/export.sh` → `builds/<yyyymmdd>-<sha7>[-dirty]/`; the web smoke alone: `cd tools/web_smoke && BUILD_DIR=<abs build folder> npx playwright test` ([build.md](./build.md)) |

## File Organization Patterns

- **Script per scene:** `scenes/<domain>/X.tscn` ↔ `scripts/<domain>/X.gd`. Both trees use the same domain folder names; scripts live under `scripts/`, not next to their scene, and `scenes/` has only the domains that have scenes.
- **Enemies** live with the player in `scenes/actors/` and `scripts/actors/`.
- **One autoload (`Game`), no addons, no resources (`.tres`).** Tilesets and materials are built in code. `Audio` is the only other autoload the architecture allows (E3).
- **Tuning lives in code:** gameplay numbers are `const`s in `rules/tuning.gd`, read through `Game.tuning.f(&"key")` (Story 1.3; no `@export` remains). The chain-curve consts stay in `ChainState`, presentation consts stay on their actors, and `Shaft` keeps its own `const`s until 1.7.

## Configuration Files

| File | Purpose |
|---|---|
| `game/project.godot` | Main scene, window/stretch, input actions, physics layer names, renderer, pixel snap, the project font (`gui/theme/custom_font`) and the registered string table (`internationalization/locale/translations`) |
| `game/art/*.png.import` | Per-texture import settings |
| `game/fonts/*.otf.import` | The font's import settings: antialiasing, hinting and subpixel positioning off, no system fallback (pinned; `test_theme` reads them) |
| `game/text/strings.csv.import` | The string table's import settings (`compress=1`, `unescape_keys=false`, `unescape_translations=true`) |
| `tools/sprites/palette_edge.txt` | The colour palette for the sprite pipeline |
| `game/export_presets.cfg` | The four export presets `tools/export.sh` calls by name (Story 1.13); `test_export_presets` pins them |
| `tools/web_smoke/package.json` + `package-lock.json` | The web smoke's one dependency, `@playwright/test` pinned exactly; Node ≥ 24 |
| `.gitignore` | Ignores `game/.godot/`, `game/export/`, `/builds/`, the web smoke's `node_modules/` and Playwright output, BMAD loop caches, `__pycache__/` |

There is no CI configuration or `.env`. The string table is `game/text/` (Story 1.17); M2 ships English only.
