# Decision Log — The Unbroken Chain GDD

## 2026-11-10 — v0.1 workspace created (Create mode)

- **Intent:** Create the GDD. Immediate goal: plan Milestone 2 (the vertical slice).
- **Inputs:** the game brief plus addendum and decision log (2026-11-08); the M1 playtest findings (2026-11-10), which supersede the brief on controls, wall cling and embers.
- **Plan style:** the user chose "Full GDD first" over a lean M2 plan or a brainstorm.

## 2026-11-10 — Situational read

- **Game type:** Metroidvania (descent) as the primary genre. Action-platformer feel conventions (movement-feel table, hit/hurt boxes, coyote/buffer, checkpoint cadence) fold into the genre section. `needs_narrative` = true (the guide recommends it); offer `gds-create-narrative` at Finalize.
- **Contradictions resolved by precedence (M1 findings supersede the brief):**
  1. Pogo = any Attack in the air. Down+Attack is dropped.
  2. Snuff = hold Light for at least 0.12 s; tap Light is reserved for Flare Toss.
  3. Cling = 1 s grace per chain (a pogo refills it); the light drops to base radius; release = kick, Down = drop; slide only.
  4. The last-ledge respawn is interim. Lift Stations replace it in M2.
- **Still open (to walk):** embers vs the brief's currency and haul, and the death-drop tiers; the Weaver's scope inside M2 ("The Fall" to Layer 2?); crafting is parked, but the Weaver's reward is Silk; the Flare Toss cost; which hub NPCs come first; what a Lift Station does; the boss-lesson wording; Dive Boons cut vs deferred.

## 2026-11-10 — Economy (walked)

- **Embers are the single currency** and replace the brief's "haul" and "currency".
- **Risk stages (user's choice):** held, then carried, then deposited.
  - Held: lost on death.
  - Carried: dropped as a cache that can be recovered once.
  - Deposited (at a Lift Station or the hub): safe.
- **Difficulty tiers** map the brief's Easy / Normal / Hard onto these stages.
- **Sinks (user picked all four):**
  - maps and hints (Cartographer);
  - Lift Station repairs (Guild);
  - gear (Smith), with the rule "bends a rule, never raw power";
  - journal and cosmetics (Naturalist).
- **Prices** are starting values, tagged [ASSUMPTION] until the M2 playtest.
- **Deferred to the designer:** the idea that a cache glows and draws lurkers.

## 2026-11-10 — Weaver scope, Silk, health, Flare Toss (walked)

- **Weaver:** the full fight is in M2. "The Fall" at half health is the finale: you fall into one landing arena at the top of Layer 2, and the rest of Layer 2 is not built.
- **Silk:** unlocks **Swing** (hold Dash near a silk anchor). It works as a direct ability unlock, so crafting stays parked.
- **Player health:** 4 HP.
  - Damage: crawler or boss 1, hunting lurker 2.
  - Healing: full at a Lift Station; +1 for banking a chain of 10+ [ASSUMPTION].
  - This replaces M1's one-touch death.
- **Flare Toss:** tap Light, needs at least 2 links, costs half the chain (rounded up). A share of the held embers moves to carried.
  - The flare burns 4 s with the pre-toss light radius, and predators treat it as the player.
- **Mechanics written with numbers:** movement, pogo, chain (M1 values), cling, Flare Toss, Swing, health, lurker. Controls table updated; no chords.

## 2026-11-10 — Weaver fight loop (walked)

- **Flare vs Weaver:** a flare **repels** the light-shy Weaver, so you can herd it. A flee onto a weakened strand plus cutting its anchor drops the strand: 2 damage and a stun. The Weaver is the exception to "predators treat a flare as the player".
- **Loop:** bright → it retreats and drops spiderlings; dark → it descends and bites; a burst to chain 3 within 96 px → stun 2.5 s, up to 3 damage.
- **HP 12; Re-Weave at 9 HP; The Fall at 6 HP.** The Fall includes about 6 s of free-fall chain section, then phase 2 in the Layer 2 landing arena.
  - Phase 2: 2 strands, 0.75 s telegraph, Re-Weave at 3 HP.
- **Phase checkpoint:** dying in phase 2 resumes at phase 2.
- **Reward:** Silk (Swing), plus a free Lift Station back to the hub. The way down into Layer 2 stays sealed in M2.
- **Spiderling** added as a Weaver-fight enemy.
- **Open:** whether Layer 1 needs a third regular enemy (deferred to Level Design).

## 2026-11-10 — Layer 1 map (walked)

- **Shape:** a spine (main descent) with side branches.
- **Length:** 45–60 min to the Weaver; about 23 spine screens plus 3 optional side areas (A Rope Works, B Old Mine, C Sky Ledge).
- **Chain gates:** 2.
  - Gate 1 (≥ 4) is on the main path in S3.
  - Gate 2 (≥ 8) guards Sky Ledge's **shortcut to the hub**, the only mid-layer deposit (user's change from "big cache").
- **Flare Toss is in the starting kit** (user's change from an S4 pickup); it is taught in S2.
- **Midway Station is cut** (user's change): the stations are Lip, Hollow and the landing-arena station. As a result, M2 has no Layer 1 station repair; the repair sink starts in Layer 2.
- **Respawn:** lantern anchors every 4–6 screens give respawn only. Lift Stations give respawn, full heal, deposit and fast travel. Chosen to avoid the restart tedium from M1.
- **Swing secrets:** 3 (in A, S2 and C), holding the Silk Grip gear (+0.25 s cling), a Memorial clue and a cache.
- **Chain-gate rule:** a gate that fails does not break your chain.

## 2026-11-10 — Hub and Lift Station (walked)

- **M2 NPCs (user picked all four):** Cartographer, Smith, Naturalist, Guild + Memorial Wall.
- **Hub:** a small walkable village 2 screens wide on flat ground. Arriving home deposits embers and heals.
- **Smith gear in M2** (always on, no slots):
  - Quick Wick: Snuff hold 0.08 s, 200 embers.
  - Long Wick: flare 6 s, 250 embers.
  - Steady Grip: cling slide 10 px/s, 300 embers.
  - Silk Grip is found, not sold.
- **Naturalist:** 10 embers per new journal entry; 2 palettes (75, 150).
- **Lift Station:** touch lights it (respawn point). Rest heals, deposits, opens fast travel and **respawns enemies**.
- **Correction:** the user chose "press ↑ to rest", but ↑ is Jump (an M1 request). Interact is **↓ on the ground** instead; flagged to the user.
- **The Watching Departure** is kept as the lift-up moment.

## 2026-11-10 — Derived sections drafted (for review)

- **Drafted from earlier decisions:** win/loss, progression, difficulty curve, level types and progression, tech specs, assets, metrics, out of scope, assumptions.
- **New proposals in the drafts (to confirm):**
  - Difficulty settings change only the cost of death, never damage or telegraphs.
  - 60 FPS on a 2016-era integrated GPU; a web build under 30 MB.
  - Autosave at a station rest.
  - Keep the reachability bot as a level-validation rule.
  - Metrics are based on about 5 testers.
  - Dive Boons are listed as cut [NOTE].
- **Still to walk:** Art and Audio; Development Epics.

## 2026-11-10 — Art and audio (walked)

- **Layer 1 palette:** warm at the top, cold below. Dusk brown (S1) → muted umber (S2–S3) → the M1 cold violet (S4–S5). Resolves the conflict between the brainstorm's warm palette and the M1 violet.
- **Reserved colours:** amber `#ffd27a` = the player's light; predator red `#d9473f` = danger. Every telegraph also has a shape, motion and sound cue.
- **Sound style:** an organic world with synthetic light.
- **Music is chain-reactive:** pulse at 3 links, melody at 6, full theme at 10. A bank resolves the music; a death cuts it. The hub, the Weaver and The Fall have their own themes.
- **Pogo pitch:** +1 semitone per link, up to +12.
- **Lurker telegraph sound:** always above the music (6 dB ducking).
- **Pipeline:** SFX from a script (params → Python → WAV). Music is composed on the laptop as stems.
- **[ASSUMPTION] tags:** the Layer 2 landing and hub palettes.

## 2026-11-10 — Epics (walked)

- **Order:** risk-first (user's choice). E1 Kit v2 → E2 Weaver prototype → E3 Audio → E4 Layer 1 → E5 Hub → E6 Weaver final → E7 Polish and ship.
- Each epic ends in something playable and has one playtest question. A "no" is fixed before the next epic.
- **Size estimate:** M2 ≈ 9–18 months at 5–10 h/week [ASSUMPTION].
- **Files:** `epics.md` holds the details and a coverage table; `gdd.md` holds the summary.
- **Status:** the draft is complete. Next is Finalize (log audit, input reconciliation, validation, open items).

## 2026-11-10 — Finalize: reconciliation and validation (autofixes applied)

- **Checks run:** 3 input reconciliations (brief, brainstorm, research) and 1 checklist validator. Verdict: PASS WITH FIXES.
- **Autofixes:**
  - Hit and hurt boxes (M1 values).
  - Removed `ember_value` (an engine-style name).
  - Contradictions fixed: Swing gating, defense list, Naturalist and Smith rows and prices, lurker "senses", palette count, asset enemies, S2 secret, backtracking via the Lip, epic sum (8–17 months).
  - Vague quantifiers replaced with numbers; the GPU is named; memory and web budgets added.
  - Assumption index renumbered to A1–A7.
  - World caches renamed **Ember Hoard**; **Ember Cache** is the death drop only. Sky Ledge gets a hoard (≈ 100).
  - Pillar 4 reworded ("new abilities reuse the same buttons").
  - Feel rules added: slow motion only at boss climaxes, deaths dissolve without blood.
  - Snuff rationale added (cash-out, not a toggle) with playtest watch items.
  - The Bright Moon rule is off in the Weaver landing arena.
- **Added from the inputs:**
  - The 7-layer table and the sanctuary base rule.
  - Narrative and Tone: three reveals, originality rule, the Anchor lore, the Last Explorer's record, *The Last Entry* in S4.
  - Risks section and Open Questions section; Expedition Loadout replaced by gear; relic kept as a story motif.
- **epics.md:**
  - Flash-safety cap, reduce-flashing toggle and the Field Journal death line moved to **E1**, because the brief says "from day one" and Pillar 2 needs them.
  - Journal entry count fixed.
  - A devlog after each epic.

## 2026-11-10 — Finalize: designer decisions (batch 1)

- **Any hit** breaks the chain and moves held embers to carried. Only death loses held embers.
- **Dash/Swing:** within 56 px of a silk anchor, Dash grabs the rope; otherwise it is the air dash. No hold threshold, so dashes have no delay.
- **Gamepad in M2:** the default mapping ships in E1; a Steam Deck pass in E7 (×2 scaling, HUD readability). Reverses the brief's "controller later", following the research.
- **Off-screen stirring:** a lurker that would wake just off screen gives a panned stirring sound and an edge glow, but it can't hunt until it is on screen and has telegraphed.

## 2026-11-10 — Finalize: designer decisions (batch 2)

- **Session length:** quitting at a lit lantern anchor saves your position, so the 45–60 min first descent can span two sessions.
- **Price target:** $15–20 premium.
- **Marketing:** no section and no marketing work before M2 (designer's call). Decided in E7.
- **Dive Boons:** parked, not cut.

## 2026-11-10 — v1.0 FINAL

- **Open-items triage:** there are no phase blockers left. These 3 notes are deliberately deferred:
  - a third Layer 1 enemy, decided in E4;
  - the glowing Ember Cache that draws lurkers, an E1 playtest idea;
  - narrative details, decided in the narrative pass.
- The A1–A7 assumptions and the Open Questions table each name the epic or pass that resolves them.
- **Polish:** no `doc_standards` are configured, so it was skipped. There are no external handoffs.
- **Narrative handoff:** `needs_narrative` is set. `gds-create-narrative` was offered to the user.
- **Status:** gdd.md `status: final`. Next step: `gds-game-architecture`, in a fresh session.

## 2026-11-11 — Update: UX decisions carried back

Source: `ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md` (Notes for Other Docs) and its `.decision-log.md`. These are newer designer decisions, so they win over the v1.0 text. The UX spines are added to the gdd.md `inputs`.

- **Light tap window** is a player setting: 0.12 s (default), 0.2 s or 0.3 s (UX 2026-11-11). Flare Toss, Controls and the chain table now cite 0.12 s as the default. Lands in E1.
- **Quick Wick** changes the Snuff response, not the tap window (UX 2026-11-11). **Reverses** the Hub line "Snuff hold 0.12 → 0.08 s". Its new effect is not defined yet; added to Open Questions (E5).
- **Reserved amber:** the menu selection cursor counts as the player's lantern, so amber in menus is allowed (UX 2026-11-10). Art Style table updated.
- **Ember Cache glow:** the cache glows and draws nearby lurkers (UX 2026-11-10). Turns the deferred designer note into a decision. Glow radius and pull are a new assumption (A8), tuned in E1.
- **Lurker alert:** "the HUD turns red" **is replaced by** a pulsing red gutter frame (≤ 2 Hz) plus an eye icon; HUD values are not recoloured (UX 2026-11-11).
- **Off-screen stirring:** a half-open edge eye that opens as the lurker stirs, plus a glow with a minimum strength. Glow alone is not enough (UX 2026-11-11).
- **Weaver:** no health bar; health reads from fraying, falling segments and sagging threads (UX 2026-11-11).
- **Pause:** Esc or P on keyboard, Start on gamepad (UX 2026-11-11). Added to Controls.
- **Timing assists** are separate settings, not difficulty. "Difficulty never changes telegraphs" still holds; assisted runs stay out of Guild records (UX 2026-11-10). Resolves the "Assist options for Easy" open question.
- **Difficulty** is chosen at New Game and changeable any time in Options (UX 2026-11-10).
- **Gutters:** the HUD sits in ~60 px side gutters, leaving ~360 px of play area. Rooms are framed for 360 px; wider rooms scroll. Noted in Movement, Art Style and Level Design Framework for level design and the camera.
- **Options rollout:** a small Options screen ships from E1 (Game + Accessibility: reduce flashing, screen shake, reduced motion, tap window, Cling/Snuff hold→press toggles). Audio in E3. Video and Controls in E7. The brightness F1 hotkey is removed. **Changes** epics E1, E3 and E7 (screen shake moves from E7 to E1).
- **Cling/Snuff toggles** ship in E1 (UX log, Update O13). Full rebinding stays in E7.
- **Saves:** 3 slots instead of one profile; slot picker, Continue, Load; failed saves are shown (UX 2026-11-10/11). **Reverses** "One profile in M2".
- **Web baseline:** the itch embed is 960×540 (×2); Performance and Platform-Specific Details updated.
- **Steam Deck:** the Deck-size legibility check moves to E1 with the font choice; the full pass stays in E7.
- **UI font:** Fusion Pixel Font 8px, proportional latin build, OFL 1.1 (UX log, Update O1). Added to Art Style and E1.
- **Journal:** a minimal Journal tab (creature entries, "new" marks) moves to E5; E7 keeps the death log, lore, records and polish.
- **Not carried over (architecture notes):** death card line storage, save-failure UI details, slot delete, and devicePixelRatio scaling stay with the architecture.
- **Status:** stays `final`; `updated: 2026-11-11`.

## 2026-11-11 — Designer decisions on the two UX-update follow-ups

- **Quick Wick = instant Snuff.** The light starts dimming the moment Light (V) is pressed. A release inside the player's tap window still becomes a Flare Toss. The tap window does not change. Replaces the E5 Open Question added earlier today. Updated: Hub gear table, epics E5.
- **Spine shafts narrow from 26 tiles (416 px) to 22 tiles (352 px),** so they fit the ~360 px view between the gutters with no sideways scrolling. The Weaver arena stays 30 tiles (480 px) and scrolls horizontally with the camera ("one screen wide" removed). Updated: Level Types, the gutter framing note, the Weaver arena, epics E2 and E4. The M1 findings give no shaft widths, so nothing there conflicts.

- 2026-11-11 — Snuff toggle mode (from UX): with the Accessibility Snuff toggle On, Light only throws Flare Tosses and Snuff moves to its own key (default Shift; pad LB) as a press-toggle. It still ends the chain. Pillar 4's "no new buttons" holds for the default scheme; the extra key exists only in this accessibility mode.

## 2026-11-12 — Follow-ups from the game architecture

Source: `_bmad-output/game-architecture.md`, Validation → Follow-ups.

- **Room-exit backstop:** crossing a room exit with a live chain banks it like a landing (ADR-2). Added as a row in the chain table, with a note that level design keeps exits out of chain runs and The Fall is the only exception.
- **Retargeting needs a fresh telegraph:** a lurker that switches from a flare or cache to the player telegraphs again (≥ 0.75 s). Added to Predators: Lurker.
- **Ember Cache wake rule:** the cache wakes lurkers only if its glow radius is ≥ 80 px (same notice rule as the player). Added to Economy; the radius stays an E1 tuning assumption.
- **Spine width wording:** "22 tiles of open space" → "22 tiles wall to wall, side walls included". Updated: Level Types, the gutter framing note, epics E1 and E4.
- **Open questions:** added a cap on simultaneous flares (E1 perf scene + playtest); the bloom question records the architecture's answer and moves to the E1 perf scene.
- **Status:** stays `final`; `updated: 2026-11-12`.

## 2026-11-12 — Narrative design follow-ups

Source: `_bmad-output/narrative-design.md` (gds-create-narrative, complete), Production Planning → changes required.

- **Cast and lore:** Glim, Oda Vell, Old Tessaly; embers are the abyss's light (coin and fuel); "you take too". Added to Narrative and Tone, which now points to the narrative doc (the designer note is resolved).
- **Clue budget:** Layer 1 has exactly three pointed clues (Tessaly First Dive, The Watching Departure, Tessaly after the Weaver). Updated Narrative and Tone; added a story-clue row to Gameplay Metrics.
- **Hub:** Oda's house added (interior beside the Guild; not a save point); new games open there from E5.
- **Memorial clue changed:** it is now the Guild tag of Oda's dive partner, not "the first name tied to the Last Explorer" (Oda is known from the start). **Changes** the Guild row and E6.
- **The Last Entry** is Oda's unsigned camp; her cold lantern is a lantern anchor (S4 row, E4).
- **Naturalist** copies entries and pays for the copy.
- **Lift ride up:** fixed duration; full Watching Departure once per station layer after meeting a lurker.
- **Boss defeat:** win first, then a dim-and-withdraw coda; bosses are never shown dying.
- **Amber rule clarified:** lit ember lanterns only in the hub and on anchors; layer lamps dead or cold; creature sparks turn amber as they fade.
- **Epics:** E1 death lines follow the narrative voice; E4 adds the Memorial name list, `anchor_s4_oda` and story flags; E5 adds a UX update first, Oda's house and opening, story text, flag registry and text validators, and grows **M → L**; E6 adds the partner tag, defeat presentation and the M2 closing beat.
- **Status:** stays `final`; `updated: 2026-11-12`.

## 2026-11-12 — Owners for deferred work

- **Mechanic ideas list** (parry, phase dash, cash in chain, pogo directions, climbing): owner is the M2 retrospective, before the Layer 2 GDD update. Out of Scope updated. The ledger's "parry: top candidate for M2" corrected to "after M2".
- **Chain-bending upgrades:** closed, absorbed by always-on Smith gear and the parked Dive Boons.
- **Death line and HUD polish:** marked as owned by E1 in the ledger.
- **UX O15 accessibility pass and O19 title logo:** added to E7.

## 2026-11-12 — Epic-planning follow-ups

Source: `planning-artifacts/epics.md` (gds-create-epics-and-stories, complete), follow-up 1.

- **E1 grows M → L** (the M1 migration plus the CP1–CP3 foundations). Updated: Epic Structure.
- **M2 estimate 44–88 weeks (about 10–20 months):** the sum of the size bands for four L epics and three M. Corrects "36–72", which predated E5's M → L. The "≈ 40–80" in `planning-artifacts/epics.md` (the sum before E1 grew) is corrected to match.
- **Playtest "no" rule changed:** a "no" blocks only the epics that build on that answer; its fix becomes the first story of the next dependent epic; independent epics proceed. **Replaces** "fix it before starting the next epic". Updated: Epic Structure, Risks, `epics.md` intro.
- **Dependencies added** to Epic Structure: E1 → every epic · E2 → E3 (the Weaver sounds and the test-arena theme) and E6 · E4 → E5, E6 · E5 → E6 · E1–E6 → E7. E3 blocks nothing before E7. Updated: `epics.md` E3.
- **Brightness ships in E1** (R1, decided by sonlm 2026-11-12; UX A1): 4 levels in the Accessibility tab, replacing the M1 F1 hotkey that E1 removes; it moves to the Video tab in E7. Fixes the earlier text that had F1 removed in E7. Updated: Options rollout, `epics.md` E1 and E7.
- **Not changed here:** UX `EXPERIENCE.md` still lists Brightness as an E7 assumption (A1). Left for the readiness check or a UX update.
- **Status:** stays `final`; `updated: 2026-11-12`.

## 2026-11-12 — Implementation-readiness decisions (Epic 1 fixes)

Source: `planning-artifacts/implementation-readiness-report-2026-11-12.md` (verdict NEEDS WORK). Recorded as R14–R16 in `planning-artifacts/epics.md`.

- **R14 Progress saves (sonlm):** besides the resume saves (station rest, hub arrival, quit at a lit anchor), the slot is saved at progress moments: a difficulty change, a purchase, a story flag, the Weaver phase checkpoint and its defeat. These never move the resume point or make carried embers safe. Updated: Platform-Specific Details → Saves; architecture Data Persistence; project-context.
- **R15 Settings as JSON (sonlm):** `user://settings.json` replaces `settings.cfg`, parsed with the silent `JSON.new().parse()`. Godot 4.7.2 prints an engine `ERROR:` on a corrupt `ConfigFile`, which fails the test runner. Architecture and project-context only; no GDD text named the file.
- **R16 E1 shaft loop (sonlm):** the rebuilt M1 shaft's bottom exit leads to its own top entry, banking the chain like a landing, so the E1 kit build can rest, deposit and redive at the placeholder station. E1 only; Layer 1 (E4) is unaffected.
- **Status:** stays `final`; `updated: 2026-11-12`.

## 2026-11-12 — Implementation-readiness decisions (Epic 2 fixes)

Recorded as R18–R20 in `planning-artifacts/epics.md`.

- **R18 Strand drop (sonlm):** a weakened strand drops only while the Weaver stands on it; slashing the second anchor otherwise does nothing. Without this, dropping all 4 strands before 9 HP was a softlock (no pogo fuel, no stun, no damage). Updated: Weaver loop table.
- **R19 Flare vs bite (sonlm):** a flare the Weaver senses cancels a bite that is in telegraph, and it flees. Updated: Weaver loop table.
- **R20 Flare size (sonlm):** the Weaver flees any burning flare (a chain-2 flare is 71 px), with no 80 px minimum; it ignores the Ember Cache. Updated: Weaver loop table; architecture Light Sensing.
- **Also fixed in the stories (no GDD change):** HP damage clamps at the 9 and 6 thresholds and ends a stun in progress; hits outside a stun deal 0 (a deflect); the bite reach is a tuned value (default 24 px).
- **Status:** stays `final`; `updated: 2026-11-12`.

## 2026-11-22 — Story 1.19 decisions (health and the damage table)

Source: `implementation-artifacts/1-19-health-4-hp-and-the-damage-table.md` (Q1, Q2, Q3; answered by sonlm at story creation).

- **Q1 Hit flash vs the flash cap (sonlm):** the white hit flash shows at most once per second; the reduce-flashing dim and the 2.5 Hz invulnerability blink are unchanged. **Why:** simulated per tick with the M1 blink, hits back to back as each 0.6 s invulnerability ends (a hunting lurker can do it) reach 4.0 flashes in some one-second window (3.5 at 40 ticks apart, 3.0 at 48); with the white flash gated to once per 60 ticks every case is ≤ 3.0. Updated: Accessibility (Flash safety). UX `EXPERIENCE.md` carries a dated note.
- **Q2 Spikes while invulnerable (sonlm):** no damage, but the player is still returned to the last safe ground, never left standing in spikes. Updated: the Health and damage table's spikes row.
- **Q3 Spike readability (sonlm):** spikes were to be drawn lit like walls for now, with E4 deciding their look with real rooms. **Revised the same day** at the laptop feel check (sonlm: "I can't even see it"; then option a): lit like walls, they were invisible outside the player's light, so they are drawn unshaded, like ledge rims. E4 still decides the final look (ledger owner E4). No GDD change.
- **Also recorded:** the bank-heal threshold is the `Tuning` key `bank_heal_min` (10). Updated: Health and damage → Healing.
- **Code review, the flash gap at a death (sonlm, 2026-11-22):** the once-per-second gap carries across a death (World hands the last white frame to the new life), and a hit inside it shows no white, a killing blow included. **Why:** per life, a lethal white and a hit just after the 0.6 s respawn were 37 ticks apart; and modelled per tick, a dim or a white added to a refused killing blow reaches 3.5 flashes/s when four spike hits land back to back, over the cap of 3. With the gap carried and the killing blow plain, every modelled case reads 3.0 or less. The death card (Story 1.29) is the killing blow's feedback. Updated: Accessibility → Flash safety; `EXPERIENCE.md`'s note.
- **Code review, holding a direction into floor-level spikes (sonlm, 2026-11-22):** left as built. Measured: the player is held at the spike edge and loses 1 HP every 0.6 s, dead in 2.1 s. No real room has a spike until E4, where the return rule is decided with real rooms (ledger owner E4). No GDD change.
- **Code review, the hunting-lurker row (sonlm, 2026-11-22):** the row now says a lurker hit knocks back, gives 0.6 s of invulnerability and breaks the chain, as crawler contact does. The code already did this (`Player.hurt()` is one path for every source); the row had left it unsaid. Updated: Health and damage table.
- **Status:** stays `final`; `updated: 2026-11-22`.

## 2026-11-22 — Story 1.20 decisions (light sensing for predators)

Source: `implementation-artifacts/1-20-light-sensing-for-predators.md` (Q1, Q2, Q3; answered by sonlm at story creation, all three recommended options).

- **Q1 Where a lurker senses you once it has noticed you (sonlm, (b)):** the telegraph needs the lurker on screen on every tick (the whole warning is seen); the hunt needs only light and distance (the GDD's Hunt line had no screen test). For a lone player light the one change from M1 is a hunter that trails out of view: it keeps hunting while in reach (at most 138 × 1.6 ≈ 221 px) instead of giving up at the screen edge. Landing, Snuff and cling still save you. Updated: Predators: Lurker (Telegraph, Hunt).
- **Q2 Re-brightening inside the 0.6 s wait (sonlm, (a)):** the hunt resumes at once with no new telegraph, as M1 built it. Updated: Predators: Lurker (Hunt).
- **Q3 The stir step (sonlm, (a)):** half-open at once, open after 0.35 s, and one step per 0.35 s either way (≤ 2.9 changes a second, under the 3 flashes/s cap), reviewed at the CP2 gate (1.30). Updated: Predators: Lurker (Stirs).
- **Also recorded (calls made at story creation, sonlm may veto):** the 8 px screen-margin band stirs (no silent gap between noticing and stirring); stirring runs while a lurker returns home as well as at rest; a telegraph switching between two decoys keeps its timer (only a switch onto the player restarts it). No GDD change until sonlm confirms them. (Confirmed 2026-11-25: see the next entry.)
- **Status:** stays `final`; `updated: 2026-11-22`.

## 2026-11-25 — Story 1.20 code review decisions

Source: `implementation-artifacts/1-20-light-sensing-for-predators.md` (Review Findings; both answered by sonlm at the review, the recommended option each time).

- **The three calls made at story creation (sonlm: confirm all three):** the 8 px strip inside the play-area edge stirs; a lurker on its way home stirs like one at rest; a telegraph switching between two decoys keeps its timer. Updated: Predators: Lurker (Stirs, Retargeting).
- **A lurker hunting a decoy off screen when the player's light becomes the brighter (sonlm, (a)):** it stays on the decoy. It switches to the player only once it is on screen and can telegraph, so a flare keeps working however long the chain gets, and no telegraph ever runs where it can't be seen. As first built it entered the telegraph for one unseen tick and went home. Updated: Predators: Lurker (Retargeting).
- **Also fixed at the review, no rule change:** a hunt that follows a retarget telegraph starts from rest, as every hunt did in M1 (it kept the old hunt's 95 px/s).
- **Status:** stays `final`; `updated: 2026-11-25`.

## 2026-11-26 — Story 1.22 decisions (three ember stages, the Ember Cache and difficulty tiers)

Source: `implementation-artifacts/1-22-three-ember-stages-the-ember-cache-and-difficulty-tiers.md` (Q1, Q2; answered by sonlm at story creation, the default each time).

- **Q1 Does an Easy or Hard death destroy an unrecovered cache? (sonlm: yes, every tier):** any death destroys an Ember Cache not yet recovered, on every tier, so at most one cache ever exists. **Why:** "die again before you recover it and it's gone" is the cache's own rule; the case arises only when the tier changes while a cache is out (Options, Story 1.36), and the death report's `cache_destroyed` lets the death card (1.29) say so on every tier. Updated: Economy (Difficulty tiers).
- **Q2 The cache burns amber (sonlm: amber):** the Ember Cache glows amber, steady (no flicker or pulse), because it holds your embers, as a lit anchor holds your spark. DESIGN.md's "nothing else in the world is amber" gains the cache. Updated: Economy (Ember Cache glow); DESIGN.md.
- **Also recorded:** the cache's glow radius is the `Tuning` key `cache_radius`, 80 px to start (the notice floor, so it lures from the first build), tuned at the CP2 gate (1.30); the cache lies on the last clean floor the player stood on in that room, never in mid-air or over a hazard (`Room.floor_spot()`). Updated: Economy (the Carried row, Ember Cache glow).
- **Status:** stays `final`; `updated: 2026-11-26`.

## 2026-11-26 — Story 1.23 decisions (Flare Toss)

Source: `implementation-artifacts/1-23-flare-toss.md` (Q1–Q3; answered by sonlm at story creation, the default each time; D7, D8, D12).

- **Q1 A toss from a wall cling (sonlm: yes, and the cling goes on):** with 2 or more links a tap throws, on a wall as anywhere. The flare burns at the chain's own radius (a cling only shields your light, 40 px; it does not shrink the chain) and is thrown away from the wall; your light stays at 40 px and the cling's grace is neither refilled nor reset. **Why:** one rule to learn; hidden on the wall with a decoy out is the strongest thing the kit does, and it costs half the chain. Updated: Flare Toss (From a wall cling).
- **Q2 The flare cap (sonlm: 5, the oldest goes out):** at most 5 flares burn at once (`Tuning` `flare_max`), and at the cap a new toss puts out the one with the least time left; the tap is never refused. **Why:** halving alone does not bound the count (toss, pogo, toss), and five flares with your own light are exactly the 6-light budget, so always-lights can never exceed it. Updated: Flare Toss (Cap); Open Questions (the flare-cap row, answered).
- **Q3 The fall, "normal gravity" (sonlm: gravity, capped at 210 px/s; D7):** the full 900 px/s², never the player's ×0.6 fall float, capped at the terminal fall. Without the cap a flare thrown across the shaft lands up to about 980 px below the throw; with it, 0–275 px in the 22-column shaft, and a flare thrown in a dive never falls away from you. The feel is judged at the laptop check (Story 1.23, Task 12). Updated: Flare Toss (Throw). **Corrected at the 1.23 code review (2026-11-26, sonlm: fix the words, keep the arc):** the entry first said the flare "falls level with you"; measured, it reaches a diver's terminal speed 25 ticks after the throw and stays about 73 px above, since the throw does not add the thrower's own speed. The arc is the one that passed the laptop check.
- **D8 The fade is what you see; the sensed radius stays whole:** the flare is a light of its full radius for the whole burn, counted from the throw, and its last second's fade is the player's warning. Predators leave on the tick it goes out, and a lurker that then turns to you owes a full telegraph. A radius that shrank with the fade would hand lurkers back up to a second early, at a time no one can see. Updated: Flare Toss (The flare).
- **A lurker on a still light (sonlm, 2026-11-26, at the laptop feel check: keep):** a lurker that reaches a stuck flare or an Ember Cache swings through it (about ± 21 px) for as long as it burns, and that stays: it reads as worrying at the light. No rule change, no GDD change.
- **Also recorded:** no toss while snuffed, by the chain's own rule (a Snuff breaks the chain and a snuffed hit adds no link); the banked share is whole embers, rounded down; a toss never ends a chain, so it never bank-heals; a toss at 2 or 3 links burns under 80 px and lures no lurker (readiness R20); the `Tuning` keys are `flare_burn`, `flare_throw_x` / `flare_throw_y` and `flare_max`. Updated: Flare Toss.
- **Status:** stays `final`; `updated: 2026-11-26`.

## 2026-11-27 — Story 1.24 decisions (interact, lantern anchors and the Lift Station rest)

Source: `implementation-artifacts/1-24-interact-lantern-anchors-and-lift-station-rest.md` (Q1, Q2; answered by sonlm at story creation, the default each time; D4, D5, D7, D8).

- **Q1 Where the station and the two anchors stand in the M1 shaft (sonlm: the right ledges):** the Lift Station at (5, 5) on the start ledge, on the only way off it, and the lantern anchors at (20, 23) and (20, 71), on the right-hand wall ledges about 1.4 and 4.3 screens down; no enemy moved. sonlm approved the cells after playing them (Story 1.24, Task 13, 2026-11-29, build `20261127-673dc56`), as the shaft itself was. The ids `station_m1_top`, `anchor_m1_1` and `anchor_m1_2` are save data from the first build a tester gets.
- **Q2 Does a lit lantern cast light? (sonlm: sprite only):** no. A lit anchor is a lantern, not a light: an unshaded sprite that turns from cold to amber, with no light and nothing for a lurker to sense. **Why:** lights are the cost centre (6 on screen, and the player's with five flares already fill it), and a sensed light would make every anchor a decoy, which no document asks for. Story 4.6 draws the real ones and can ask again. Updated: Respawn and rest points.
- **D4 Lit is the object's own id, and lighting does not save:** a lit anchor or station is the slot flag named by its room-header id. A touch writes no save: a lit flag lost to a hard quit costs one more touch, and a save on every lantern would show the autosave icon each time. The flags are written by the next resume save (a rest; from Story 1.34, a quit at a lit anchor).
- **D5 "Deeper" is the lower row in the same room:** an anchor or a station replaces the dive's respawn point when it is lower in the same room; a point in another room is always replaced by the one the player touches, until rooms have a place in the layer (`map=`, Story 4.7, which owns the cross-room rule). A dive with no point takes the first one touched. The respawn point belongs to the dive, so a rest makes that station the point, and a deeper anchor that is already lit takes over again when touched. Updated: Respawn and rest points.
- **D7 The rest is instant and locks nothing:** ↓ at a station heals to full, deposits the carried embers, starts a new dive there (every enemy back) and saves, inside one frame, with no input lock and no screen. The sequence the player watches and the station menu are Story 1.32's, started from the rest's own signal.
- **D8 After a rest whose save fails, memory stays the truth:** the heal, the deposit and the new dive stand, with no pause and no crash; undoing the deposit would mean that in a session where every save fails no rest ever banks anything. To keep the embers from being written twice, the deposited total is saved only with the dive it left: a progress save writes the last resume save's deposit, as it already does for the Ember Cache. Nothing spends deposited embers in E1; the first spend (E5) must respect this.
- **Also recorded:** a rest moves the respawn point up to its station (the epic's own sentence), brings lurkers back to rest and frees every flare, and leaves an Ember Cache where it lies; no enemy spawns within 3 cells of an anchor or a station, the same rule as an arrival from below.
- **Status:** stays `final`; `updated: 2026-11-27`.

## 2026-11-28 — Experiment: Down in the air means down (short pogo bounce + fast fall)

- **Source:** sonlm, 2026-11-28: every pogo floats the player up and there is no way to choose to go down faster. Option 1 of three, chosen by sonlm; spec `spec-down-in-air-fast-fall.md`, on its own branch (`exp/down-in-air`) until the laptop feel check. Merged, tuned or dropped by sonlm's call.
- **The rule:** ↓ held in the air (0.6 tilt or more) means "down". A fall with ↓ held uses full gravity and tops at 330 px/s; a pogo hit taken with ↓ held bounces at −210 px/s (apex ≈ 24 px). With ↓ released every M1 number is unchanged; releasing ↓ mid-fall eases back to 210 px/s at gravity's rate.
- **Why these numbers:** 330 px/s is the fall M1 had before the playtest slowed it to 210 "so a dive reads"; here the player opts in. −210 px/s is about half the full bounce's height and brings the player back to the hit's height in 0.47 s of game time instead of 0.76 s (measured with ↓ held all the way: 32 frames, 0.53 s of real time, since the 75 ms hitstop adds to it).
- **Flash cap (NFR8):** a shorter bounce brings pogo hits closer. On a first-contact hit (↓ held, Attack pressed all the time, a neighbour 48 px along the same row) the two counted hits come 28 frames (0.467 s of real time) apart at chain 0 and 30 frames (0.500 s) at a capped chain, against the 0.333 s floor (20 frames). That is not the worst case: see "From the review" below. The cap is held by the re-arm delay; the floor in `test_tuning` (2 × bounce / gravity ≥ 1/3 s) only keeps the bounce a real bounce.
- **Not changed:** the lurker (a normal fall already outruns a 95 px/s hunt; the fast fall widens the margin), the camera's 70 px lead, room files, `Spec`. No new key, button, effect or text.
- **No chords:** the GDD's "every action is a single button (no chords)" stands. ↓ held in the air is a held direction that changes how a move comes out, as holding Jump gives the full jump height; it is not a second button for an action, and nothing needs two buttons pressed together to exist.
- **The flare:** a flare caps at the normal fall's 210 px/s, so the GDD's "never falls away from the diver … about 73 px above" holds for a normal fall only; a diver fast-falling at 330 px/s leaves it behind at 120 px/s.
- **From the review (2026-11-28), the flash cap:** the first test and the floor both assumed a first-contact hit. At a capped chain Blade Bloom's pogo box reaches 43 px under the feet, so a late press hits with the box deep in the row and the 24 px bounce never lifts it out; with a step to the neighbour timed for the end of the first swing, two counted hits came 19 frames apart (18 in the later sweep), against the floor of 20. The full bounce gave 25 or more in the same probe's late-press trials only; that is not a floor for the full bounce (a hit late in a running swing lets the next swing start 5 to 7 ticks later, as it always did). Raising the bounce cannot fix it short of the full bounce. **sonlm chose a re-arm delay:** after a hit taken with ↓ held the next pogo cannot start for 20 real ticks (1/3 s; ticks, so the hitstop cannot shorten it). `smoke_fast_fall` holds it: the re-arm itself (20 ticks; a normal bounce re-arms on the cooldown, 7 ticks in the test) and a sweep of late, deep hits at a capped chain (smallest gap 20 frames, which the test requires exactly: with the delay any counted pair is 20 or more, so only an exact 20 shows the sweep still reaches the case).
- **From the review of the fix (2026-11-28), the re-arm's cost:** the question put to sonlm said the delay is "about 3 ticks longer than the attack cooldown already allows". That holds only for a hit on a swing's first tick. The cooldown runs from the swing's start and the re-arm from the hit, so the extra wait is about 2 ticks after a hit on a swing's first tick and up to about 15 after a hit late in a swing; an Attack press in about the first 13 ticks after such a hit is not kept (a press waits 0.10 s), and one from about tick 14 starts the pogo at tick 20. The review of the fix corrected the docs, and sonlm is told in the hand-over. The same review narrowed the delay to air swings: a swing started on the floor is a slash and can never be a counted hit, so it starts on the cooldown as before (in the test the player stands 1 tick after the hit and the slash starts 11 ticks after it, when the cooldown ends; the pogo would wait for tick 20). The same review pinned one behaviour the wall rule adds: walking off a floor that ends beside a wall with ↓ held, a Jump pressed inside the coyote time is now the coyote jump, where it used to go into the cling that began and ended on that tick; without ↓ the same press starts a cling, as in M1.
- **From the review (2026-11-28), the stick:** the first wording said a stick steering diagonally never fast-falls. At 0.6 that is true only up to about 37° below level; a full diagonal reads 0.71 on ↓. **sonlm chose to keep 0.6:** a full diagonal counts as Down (the player dives toward a target below and to the side), and the pad rule (a release level, the diagonal) is tuned on a real pad in Story 1.37. No pad is bound yet.
- **From the review (2026-11-28), the wall:** with ↓ held no cling starts (↓ drops off a wall, FR7). Before, ↓ + Jump beside a wall started and ended a cling on every tick, and each tick took the waiting Jump press, so a Jump pressed just before landing from a fast fall along a wall was lost.
- **Feel-check questions:** does ↓ give real control of the descent; is the short bounce still high enough to steer; is it a help or a trap for players who hold ↓ + Attack by habit; should ↓ pressed after the hit also cut the rise; does outrunning a lurker by fast fall feel too safe; a flare thrown in a fast fall is left behind: good (it lures upward) or wrong? Also: does an Attack press right after a short bounce ever feel swallowed by the 20-tick re-arm? The window is widest after a hit that lands late in a swing (Attack already pressed on the way down), at any chain; a high chain (`--chain=15` on a debug build) adds the big-box case the delay was made for.
- **Status:** stays `final`; `updated: 2026-11-28`. The GDD rows are marked "experiment, 2026-11-28; feel check pending" until sonlm's call. **Superseded in part on 2026-11-29 (next entry):** the short bounce and its re-arm are removed and the fast fall is 270 px/s.

## 2026-11-29 — Feel check of "Down in the air": the short bounce removed, the fast fall 270 px/s

- **Source:** sonlm's laptop feel check of build `20261128-5e95664` (2026-11-29), against the seven questions as the play guide asked them. The answers, as plain statements: (1) ↓ gives the control of the descent that was asked for; (2) the short bounce is too short to steer to the next target; (3) it gets in the way when ↓ is held by habit; (4) ↓ pressed after the hit not cutting the rise is fine; (5) "easier but hard to dodge falling", which sonlm confirmed means: escaping a lurker is easier, and at 330 px/s what comes up from below is hard to dodge; (6) a flare left behind by a fast fall is not a problem; (7) not answered (the question about a swallowed Attack press was not understood).
- **Decisions (sonlm, 2026-11-29, from option lists):** remove the short bounce, so ↓ only makes the fall faster and every pogo bounces the full height; slow the fast fall from 330 to 270 px/s.
- **What changed:** `Tuning` `fast_fall_max` 330 → 270 (reached 18 ticks into a fall; about 0.63 s of warning below against 0.5 s at 330 and 0.85 s at 210; a release eases back to 210 in 4 ticks; a flare is left behind at 60 px/s). `short_pogo_velocity` is removed (`BASE` is 41 keys), and with it the 20-tick re-arm delay, `test_tuning`'s rebound floor and question 7. Kept: the firm 0.6 threshold, the brake on release, "no cling starts with ↓ held", `fall_cap_errors()`.
- **What ↓ does to a pogo now:** nothing until the top of the bounce. From the hit to the top (24 ticks of real time, longer than the flash cap's 20) every tick is the same with ↓ held as without, in height and in speed (`smoke_fast_fall`, tick for tick); after the top the fall is the fast one, so with ↓ held all the way the player is back at the hit's height 43 ticks (0.72 s) after the hit. The next swing after a hit starts on the cooldown either way (18 ticks after the swing that hit, in the test). First contact, ↓ held, a neighbour 48 px along the row: two counted hits 42 frames apart at chain 0 and 43 at a capped chain.
- **Found while measuring (not the experiment's): the flash cap has a hole in the game as it is.** The first review's sweep of late, deep hits, run again with the full bounce: at a capped chain, with ↓ never pressed, a first Attack press that lands 40 to 45 px past the line where the grown pogo box first touches the row, then a step toward a neighbour 34 px away from tick 14, gives two counted hits **18 frames apart** (floor 20, `Spec.POGO_GAP_MIN`). The full bounce lifts the feet 48 px but the box reaches 43 px under them, so a hit that deep leaves the box in the row when the cooldown ends. The 2026-11-28 entry's "25 or more" for the full bounce came from depths 22 and 34 only. With ↓ held the same result came at nominal depths 31 to 48: nothing after the hit differs, but at 270 px/s the same late press lands deeper, so the press timings that reach it are about twice as many ticks wide. `smoke_bot` never presses late, so no test saw it. Ledgered for Story 1.30 with the uncounted kill sparks, which is the same question: what is rate-limited, the hits or their effects.
- **Second feel check:** on the new build, questions 1 and 5 again (control of the descent; is 270 px/s still fast enough to be worth holding, and can what comes up be dodged), and whether the full bounce with ↓ held by habit now feels right.
- **Status:** stays `final`; `updated: 2026-11-29`. The GDD rows are marked "experiment, 2026-11-28, tuned 2026-11-29; second feel check pending" until sonlm's call.

## 2026-11-29 — "Down in the air" kept and merged; the hit burst is rate-capped

- **Second feel check (sonlm, 2026-11-29, build `20261129-4ed97c2`):** 270 px/s is fast enough to be worth holding ↓; what comes up from below can be dodged at 270; with ↓ held by habit the full bounce feels right. No change was asked for. Read as the verdict to keep it: `exp/down-in-air` is merged into `feat/m2-e1` (local, not pushed), the "experiment" marks are removed from the GDD, FR1 and the UX controls table, and `tests/spec.gd` holds `FAST_FALL_MAX` 270.
- **The flash cap's hole, sonlm's choice (2026-11-29): limit the effects, not the hits.** Offered two ways to close the hole found at the first feel check's tune (two counted pogo hits 18 frames apart at a capped chain): a hit inside the gap plays no effects, or a pogo cannot start inside the gap (which drops presses, the delay the tune had just removed). sonlm chose the first.
- **The rule:** the hit burst is what a swing's hit plays at the player: sparks on each body it reaches and, for a counted pogo hit, the chain popup, the light swell and the camera kick. It plays at most once per 20 ticks (1/3 s of real time, the cap's 3 a second). A hit inside the gap is whole: the link, the bounce, the freeze frame, the kill, the squash; it only stays quiet. The gap runs from the last burst that played, so a quiet hit never pushes the next burst back, and it carries across a death, as the white hit flash's second does.
- **What it covers, each measured before the fix:** the late press at a capped chain (18 frames); a second body killed inside a swing that already has its hit (2 frames; the "uncounted kill sparks" of the 2026-11-28 review); two ground slashes on the cooldown (14 frames; never measured before, since a slash counts no hit).
- **How it is built:** a pure rule in `Fx` (`burst_allowed(last, now)`, `BURST_GAP_TICKS` 20), the tick on the Player (`last_burst_frame`, carried by World across lives), asked once per tick before the bodies. The sparks moved from `Crawler.take_hit()` to the Player's swing, since the hitter knows the rate; the camera kick hangs on a new signal, `hit_burst`, and `pogo_hit` still fires for every counted hit. No new `EFFECTS` row: the four burst rows say they are gated.
- **Not changed:** `Spec.POGO_GAP_MIN` and `smoke_bot`'s check (on the bot's line the hits themselves stay that far apart, so no hit there loses its burst); the hitstop and the squash (a freeze and a motion, not flashes); the white hit flash's own gap.
- **Not covered, ledgered:** the "+N banked" and "-N lost" popups are outside the gate; a flare toss banks with a popup on every tap.
- **Needs sonlm's look (passed 2026-12-02, see that entry):** whether a quiet hit reads as a miss, with no chain number on screen until Story 1.26. Build `20261129-278a39d` (BUILD OK; suite `== ALL GREEN (40 tests)`, 3283 ok). One independent review of the fix found no way around the cap; its two open points are ledgered for Story 1.30 (the cap is counted effect by effect; a slash then a pogo is not a test case).
- **Status:** stays `final`; `updated: 2026-11-29`.

## 2026-12-02 — The look at quiet hits: passed, for enemies that die in one hit

- **Source:** sonlm's laptop look (2026-12-02) in the dev room `hit_row` (`rooms/dev/hit_row.txt`: four rows of six hoverers, two packs of four walkers), web debug build `20261202-f6e5bd6`, opened with `?room=hit_row&chain=15`. The room was added the same day because sonlm asked for more enemies to hit.
- **sonlm's words:** "They still feel like hits. It dissapear and blink after all."
- **Read as:** a hit with no sparks, popup or camera kick does not read as a miss. The cue sonlm named is the enemy disappearing. No change was asked for; the burst cap stays as built (`Fx.burst_allowed()`, `BURST_GAP_TICKS` 20).
- **What "blink" was is not known.** Nothing a quiet hit plays blinks; it may be the player's invulnerability blink after contact in a packed room. It is not recorded as a cue of the design.
  - **Likely found the same day:** the room's rows were four cells (64 px) apart, and a pogo's bounce tops out with the body about 89 px over the hoverer it hit, so a bounce under a live hoverer of the row above rose into it: 1 HP and the invulnerability blink (measured: hp 3 from 4 on one bounce). `hit_row` now has its rows seven cells apart and staggered (hp 4 from 4 on the same bounce). The look's verdict on quiet hits does not depend on it.
- **The limit of this pass:** every enemy in the room dies in one hit (GDD enemy table, FR58: crawlers have 1 HP), so every quiet hit still removed its target. A quiet hit on an enemy that survives would show nothing of its own. Anything that takes more than one hit needs its own reaction to a hit that does not kill, and this look repeated on that case.
- **Status:** the GDD is not changed by this entry (stays `final`, `updated: 2026-11-29`).

## 2026-12-02 — Experiment: crawlers take two hits

- **Source:** sonlm, after the look at quiet hits in `hit_row` (2026-12-02): "can you make the enemies a bit tankier". No spec file: this entry and the GDD's "A hit a crawler survives" are the record. Branch `exp/crawler-hp`, off `feat/m2-e1`.
- **Decisions (sonlm, 2026-12-02, from option lists):** the change is for the game, as a trial on its own branch, not for the test room alone; every pogo hit adds a link, the one an enemy survives too.
- **Chosen by the agent, for sonlm's feel check:** 2 hits ("a bit" over 1; `Tuning` `crawler_hp`), walkers and hoverers alike. Spiderlings (E2) stay at 1; the lurker is not killable.
- **What a hit a crawler survives does (`Tuning` `crawler_flinch` 0.3 s):**
  - Its sprite squashes and then stays dented: the enemy's own answer to the hit. The 2026-12-02 look passed because a quiet hit's enemy disappears; an enemy that survives a quiet hit shows nothing unless it reacts itself. It is a change of shape, never of brightness, so the flash cap is not touched (`Fx.EFFECTS` `crawler_flinch`, a MOTION row). Placeholder art: a damaged frame belongs with the real sprites.
  - A walker stands still, and neither kind hurts on contact. Without this a walker that survived a slash walked on into the player, and a pogo hit that landed with the bodies already touching was answered with contact damage. A hoverer keeps drifting: its place depends on time alone, so a shaft still plays the same every time.
  - The flinch is longer than the attack cooldown (0.22 s), so a second swing started on the cooldown lands first. `test_tuning` holds that under every gear.
- **One hit per attack cooldown (found by the tests, not asked for).** A swing hits a body once. That alone was not enough: the cooldown runs from a swing's start, so a hit late in one swing was followed by the next swing's hit **6 frames later**, on the same hoverer, with Attack held (`smoke_fast_fall`, first run). Whether a crawler died in one pass then hung on a swing phase the player cannot see. A crawler that survived a hit now cannot be hit again for one attack cooldown; a swing that finds it guarded keeps its hit and takes it on the tick the guard ends (18 frames after the first hit in the test: the cooldown's 14 and the hitstop).
- **What it does to the chain, measured on the test bot in `m1_shaft`:** the bot now stays on a crawler until it is dead. Its best chain went from **8 to 20, the cap**; 38 pogo hits instead of 19; 41 s to the bottom instead of 27 s; it ends on 3 HP of 4 instead of 1. Closest two hits 0.8 s apart (the floor is 0.333 s). The same enemies pay two links each, so embers, the bank-heal at 10 links and E4's gate chains, all set for one link per crawler, are about twice as easy to reach. Ledgered.
- **Tests:** `smoke_crawler` (new; eleven broken-rule variants each fail it or `test_tuning` / `smoke_burst`), `smoke_burst`'s row of three hits run again on hoverers that survive (the quiet hit shows the squash and no burst), `test_tuning` (43 keys; the flinch above the cooldown; `crawler_hp` a whole number of 1 or more), `smoke_bot` (stays on its target). `smoke_fast_fall` and the older `smoke_burst` cases set their hoverers to their last hit: they time hits that kill. Tests that mean a kill call `Crawler.die()`.
- **The killing slash is the quiet one.** Two slashes on the cooldown land 14 frames apart and the burst's gap is 20, so on a walker slashed twice at full pace the first hit sparks and the kill does not, every time. It is inside NFR8 and the walker still disappears, but the kill has less on screen than the hit before it. The same holds for a second pogo hit that follows the first inside 20 frames (a late press at a capped chain: 18).
- **The slash guarantee at every timing:** `smoke_crawler` puts a walker in front 0 to 4 ticks into a slash, so the first hit lands on swing ticks 3 to 7 (7 is a slash's last active tick). In each the next slash kills it and the player takes no damage. On tick 7 the guard ends on the next slash's last active tick: it holds with nothing to spare, by the numbers 0.12 s, 0.22 s and 0.3 s.
- **Feel-check questions:** in the real shaft first: does two hits feel better than one, or does it only slow the dive; does the chain now climb too easily. Then in `hit_row`: is the dented look enough to tell which enemy has one hit left; does a walker's pause after a slash read as a flinch or as a freeze; does the second slash, the kill with no sparks, feel weak; does a quiet hit on an enemy that survives still feel like a hit.
- **Status:** the GDD rows are marked "experiment, 2026-12-02; feel check pending" until sonlm's call; `updated: 2026-12-02`. **Superseded on 2026-12-03:** kept and merged, see "Crawlers take two hits" kept and merged.

## 2026-12-02 — Feel check of "crawlers take two hits": kept in principle, impact missing

- **Source:** sonlm's laptop feel check of build `20261202-f8141c1` (2026-12-02), the real shaft and then `hit_row`. The questions as asked, and the answers word for word:
  1. "Do two hits feel better than one, or do they just slow the dive down?" — "yes. There should be more impact"
  2. "Does the chain climb too easily now?" — "yes but it is fine"
  3. "Can you tell which enemy has one hit left from the dented look?" — "yes"
  4. "Does a walker's pause after a slash look like a flinch or like the game freezing?" — "Somewhat"
  5. "Does the second slash, the kill with no sparks, feel weak?" — "Well it has not much effect (VFX, SFX) so yes"
- **The agent's reading (questions 1 and 4 were either/or, so these are readings, not sonlm's words):** 1: two hits are better than one, and a hit needs more impact. 4: the pause reads as a flinch only partly. 5: the kill is weak, and so are hits in general, for want of effects and sound.
- **What follows:** not a verdict to merge. The experiment stays on `exp/crawler-hp` for an impact pass and a second feel check. The chain economy (answer 2) needs no change now; the ledger item for Story 1.30 keeps the answer.
- **The constraint on the impact pass:** two slashes land 14 frames apart and the hit burst plays once per 20 (NFR8), so nothing that is part of the burst can ever play on a kill that follows a hit at full pace. What can: effects that are not a change of brightness (a freeze, motion), or giving the sparks to the kill instead of the hit before it.
- **Sound:** the game has none yet. It is Epic 3 (Story 3.1 the SFX pipeline, Story 3.2 the `Audio` autoload and the core set, "pogo hit" among them), and no audio plays before the web click-to-play gate (Story 1.33).

## 2026-12-02 — The impact pass on "crawlers take two hits"

- **Decisions (sonlm, 2026-12-02, from option lists):** the sparks go to the kill, not to the hit before it; sound stays in Epic 3 as planned (offered: pull the SFX pipeline and three hit sounds forward into Epic 1).
- **Built on `exp/crawler-hp`, each chosen by the agent for the feel check except the sparks:**
  - **Sparks on the kill.** `Fx.pop` plays only on a body the swing killed. A slash that a walker survives plays nothing of the burst, so it is not recorded and the kill that follows it sparks (18 frames later in the test, inside the gap's 20). **Not every kill sparks:** a kill inside 20 frames of another kill is still quiet. Two walkers under one slash, the nearer on its last hit: the first slash kills it with sparks and the next kills the other 18 frames later with none (`smoke_crawler`). Walkers pass through each other, so packs bunch and this happens in play; every kill throws its husk, the quiet one too. A loud counted pogo hit that a hoverer survives still plays its chain popup, light swell and camera kick, and is recorded for the gap in `_on_pogo_hit()`: were it not, the next hit inside the gap would be loud too (a broken-rule check holds this). It agrees with the GDD's "creature deaths dissolve into sparks".
  - **A freeze on slash hits:** the same 75 ms hitstop as a pogo hit, once per slash, on its first hit. Two slashes that hit are now 18 frames apart instead of 14 (the cooldown is game time and the freeze stretches it).
  - **A recoil:** a hit a crawler survives jolts its sprite 6 px away from the hitter and eases back with the squash; a walker is pushed along its floor, never into it. The body does not move, so a walker stays on its ledge and every measured guarantee stands. For answer 4 ("Somewhat"): the pause should now read as a flinch.
  - **A husk:** a killed crawler leaves its sprite, thrown away from the hit at 130 px/s with a small hop and shrinking to nothing over 14 ticks (0.23 s). Motion only, with no change of brightness or alpha, so every kill has it whatever the burst's gap says.
- **Not built:** a camera kick on slash kills (the kick was judged "barely visible" at the 2026-11-21 look; Story 1.30 owns it); sound.
- **Tests:** `smoke_crawler` (sparks per hit for a pogo pair and a slash pair, the freeze on each slash hit, the recoil's size and direction, the husk: one per kill, thrown away from the player, shrinking, its colour unchanged, freed in time), `smoke_burst`'s surviving row (the loud hits play popup, swell and kick with no sparks; the middle one is quiet). Nine broken-rule variants each fail one of them. Suite `== ALL GREEN (41 tests)`.
- **Second feel-check questions:** do hits have enough impact now; does the kill feel like the strongest hit; does the freeze on every slash feel good or does it make slashing sticky; does the walker's flinch read as a flinch; is the husk flying off right or too much.

## 2026-12-03 — "Crawlers take two hits" kept and merged

- **Source:** sonlm's second laptop feel check, of build `20261203-48ec845` (2026-12-03), the real shaft and then `hit_row`. The questions as asked, and the answers word for word:
  1. "Do hits have enough impact now?" — "yes"
  2. "Does the kill feel stronger than the first hit?" — "yes"
  3. "Does the freeze on slashes make slashing feel sticky?" — "no"
  4. "Does the walker now look like it flinches when hit?" — "yes"
  5. "Is the body flying off too much?" — "no"
  6. "Keep two-hit enemies and merge them into the main work?" — "yes"
- **And, after the answers:** "I might change my thought later".
- **What follows:** `exp/crawler-hp` is merged into `feat/m2-e1` (local, not pushed). The "experiment … pending" marks are removed from the GDD (enemy table, "A hit a crawler survives", Slash, Feel rules), FR4, FR38, FR58, the project context and the code docs. No game code changed after the build that was judged, so `20261203-48ec845` is the merged game.
- **What stands as built, none asked to change:** 2 hits for walkers and hoverers and a link per pogo hit; the 0.3 s flinch and the one-hit-per-cooldown guard; sparks on the kill; the 75 ms freeze once per slash that hits (two slashes that hit are 18 frames apart); the 6 px recoil; the husk (14 ticks, 130 px/s). Answer 4 went from "Somewhat" to "yes" with the recoil. Sound stays in Epic 3.
- **If sonlm changes their mind:** the number is data. One hit again is a GDD-first change (the enemy table and FR58, then `Spec.CRAWLER_HP` and `Tuning` `crawler_hp`), not a revert of the merge: at `crawler_hp` 1 no hit is survived, so the flinch, the guard and the recoil never run, and the sparks on the kill, the slash freeze and the husk stay as feel rules of their own. The branch `exp/crawler-hp` is kept.
- **Still open, ledgered:** the chain economy was set for one link per crawler (Story 1.30, the CP2 kit playtest; sonlm: "yes but it is fine"); the dented pose is placeholder art (Story 4.6).

## 2026-12-03 — Story 1.24 code review decisions

Source: `implementation-artifacts/1-24-interact-lantern-anchors-and-lift-station-rest.md` (Review Findings; both answered by sonlm at the review, the recommended option each time). Neither changes what a player sees in a shipped build, so no GDD table moved.

- **A rest in a room that can't be built again (sonlm: check first, refuse):** `World` asks `RoomLoader.inspect()` before the rest changes anything, and a room that no longer loads means no rest and one warning. As built (AC9 step 6) the heal, the deposit and the dive reset came first, then the failed build killed the player with no save: measured at the review, HP 4, 0 carried, 30 deposited and no `rested`. It can only happen when a room file is edited under an editor or debug run, never from an exported build.
- **`World.rest()` takes an entry object only (sonlm: an anchor or a station):** `spawn`, `up` and `down` are refused; a rest at `up` would have written a resume point in the top opening, where an arrival is still falling. An anchor's id is accepted: every entry object stands on a floor, and a later object that is not a station may rest without this rule changing. Only the Lift Station calls it today.

## 2026-12-16 — Story 1.27 decisions (alert frame, off-screen stirring and flare cost)

Source: `implementation-artifacts/1-27-alert-frame-off-screen-stirring-and-flare-cost.md` (Questions for sonlm, answered 2026-12-10; the art sheet, answered 2026-12-16).

- **Q1, a telegraph that was cut short (sonlm, 2026-12-10: the 0.35 s wait):** a lurker whose warning was cut short (it left the screen, or the light it noticed went) waits 0.35 s before it can start another. A telegraph needs the lurker on screen on every tick, so a view that bobs across the edge restarted it every other tick, and its on-screen eye flickered with nothing holding the rate. The wait is the project's third hold of 0.35 s (the eye's step, Story 1.20; the light budget's relight hold, Story 1.23). It only adds warning time: a first telegraph is never delayed, and a switch onto the player from a telegraph or a hunt is a full telegraph as before. GDD Predators: Lurker, Telegraph; `Spec.RETELEGRAPH_HOLD`.
- **Q2, where the edge eye stands (sonlm, 2026-12-10: the side edge):** always on the left or the right edge of the play area, the side of the half the lurker is in, level with the lurker and kept 8 px from the top and the bottom. A lurker above or below the view shows in that corner. In a 22-column room every lurker is level with the view sideways, so this is the rule the shaft uses.
- **When the flare cost shows (the agent's reading of UX-DR38, Story 1.27 D3):** while a lurker stirs (on screen or off), telegraphs or hunts, and the chain is 2 or more. UX-DR38 said "stirring or hunting", but EXPERIENCE's J2 flow has the player toss at the end of the telegraph with the hatch on show.
- **The art sheet (sonlm, 2026-12-16, `builds/shots-1.27/alert_sheet_<zone>_x2.png`):** the glow beside the edge eye is variant A, a 9-row core with 2-row tails ("a.A"); the eye drawings, half-open and open, are kept ("b. keep"); the hatch, lines in the gutter colour every 3 px, is kept ("c. Keep"); the eye stands 2 px inside the play area's edge ("d. What is the gutter, keep"). sonlm also asked: "Also will the art change in the future, it looks very basic now". The agent's answer, given with the laptop-look hand-over the same day: the world's tiles and creatures are redrawn in Epic 4 (Stories 4.5 and 4.6) and Epic 7 has an art pass with HUD polish (FR80); the HUD's icons stay small pixel grids until then. Ledgered under the Story 1.26 look's "very basic UI" item, owner Story 1.30, which asks what it should have instead before FR80's pass is scoped.
- **Not decided here:** the eye's 8 px clamp from the top and the bottom, the frame's pulse depth (0.4) and its 0.4 s minimum, and the lurker's wall glow in the one red are judged in the build at the laptop look; the HUD defaults are Story 1.30's review.

## 2026-12-17 — Story 1.27 laptop look (build `20261216-f11b087`, the web debug page)

Source: the same story file, Debug Log, "Task 13". sonlm's words are quoted whole there.

- **Kept:** the alert frame's pulse ("A. Ok"), the lurker's wall glow in the one red ("G. Ok"), the reduce-flashing run, a solid frame and a steady glow ("H. Ok").
- **The alert eye in the right gutter is removed** (sonlm: "B. I don't think normal players notice it"; asked what to do with it, of "Make it bigger", "Remove it" and "Leave it for now": "Remove it"). The alert in the gutters is the frame alone. GDD Predators: Lurker, Telegraph; DESIGN Components (no `alert-eye`, no `alert-eye-top`); EXPERIENCE; UX-DR40.
  - What it does to "colour is never the only signal" (NFR9, UX-DR129), said to sonlm with the change: the eye was the alert's steady shape. Without it the gutters show a border where there was none (two new 60 px lines at the top and the bottom of each gutter, and the two rules of each turned red) and its pulse; under reduce flashing the border alone. The rule is still met by the telegraph itself: it only runs while the lurker is in the play area, where its own eyes open and it shivers. The gutter alert is the weaker of the two for a player who cannot tell red, and the accessibility pass (Story 7.14, UX O15) checks it.
- **"I thin the whole screen should be a bit brigter as well"** (under A; asked which of three readings: "Game too dark always"). Not decided: the default of `Settings.brightness` (level 1 of 0 to 3, ambient 0.16) is a GDD value outside Story 1.27. sonlm has the two links to try levels 2 and 3 on the same build; the pick and the change are in the ledger.
- **Of the three warnings only the frame landed at this look:** the gutter eye went unnoticed (removed), the hatch was "Saw them, unclear" ("I noticed the blocks change but did not know what it meant"), the edge eye "Did not notice". For the hatch, the edge eye, where it stands and the frame's 0.4 s minimum no change and no keep is decided yet: asked again in one list.
- **The rest of the look, answered the same day** (one lettered list, then one option question for F):
  - **Brightness: "A2. 3 is good".** The default of `Settings.brightness` becomes level 3 (ambient 0.45), on a commit of its own after this story, GDD first (GDD Accessibility; the entry below).
  - **The flare cost hatch is kept as drawn: "C1"** ("leave them. The room that teaches the flare (Scaffold Drop, story 4.10) teaches the stripes too"). It was seen and not understood, so the teaching is Story 4.10's.
  - **The edge eye is not judged: "D1"** ("leave it until the kit playtest (story 1.30), where I set up a spot in which it stays longer"). Where it stands, the 8 px clamp included, is judged there with it. Nothing about it changes now.
  - **The frame's 0.4 s minimum is left as is, not looked at.** sonlm: "I still don't understand F"; the rule was explained as what stops the border from blinking on and off when a warning ends almost at once; "Fine, leave it (Recommended)". It was not tried by hand: the tests hold it, and Story 1.30 still reviews it with the cut-short frame (ledger).

## 2026-12-17 — The default brightness is level 3

Source: Story 1.27's laptop look (the entry above). Not part of that story: a commit of its own.

- **The default of `Settings.brightness` is 3, the brightest of the four levels (ambient 0.45; it was 1, ambient 0.16, the M1 level).** sonlm, on build `20261216-f11b087`: "I thin the whole screen should be a bit brigter as well"; asked which reading: "Game too dark always"; given the links for levels 2 and 3: "A2. 3 is good". It changes only the world's ambient level: light radii, what predators sense, the reserved colours and the HUD are as they were. GDD Accessibility; EXPERIENCE Accessibility Floor.
- **Settings files saved by older builds are replaced once** (sonlm, asked how the new default should reach existing saves: "Reset old settings once (Recommended)"). A first run writes `settings.json` with the defaults, so every install already held "brightness 1" and a new default alone would not show. No build so far lets a player change a setting (Options is Story 1.36; `--set` is for one session and writes nothing), so an older file holds only the old defaults: the settings file's version goes from 1 to 2, and a version-1 file is replaced with the new defaults at the first boot, with one warning in the log. Slot saves are not touched.
- **What it leaves open (ledger):** level 3 is the top of the range, so Options can only make the dark darker; and the next change of the settings version, once players can set things, needs a real migration, not a reset. Both are Story 1.36's. The edge eye's glow floor was reasoned against a darker backdrop; the kit playtest (Story 1.30) judges the eye at the new level.

## 2026-12-21 — Layer 1 palettes: teal down to clear blue (experiment, branch `exp/palette-sea`)

Source: sonlm, starting on the game's art. Not part of a story: a branch of its own, kept or dropped at sonlm's laptop look.

- **The three Layer 1 palettes are replaced.** sonlm, on the planned palettes (brown dusk, muted umber, M1's cold violet): "Can't I use other color. These color scheme is pretty bad". Asked what is bad, from five options: "B and D" (B: too grey and washed out; D: the wrong colour family, the blue-violet). Shown the game's sprites in six palettes on one page: "A and C." (A: sea-cave teal; C: clear blue). Asked how the two lie over the three depths: "Plan 2" (teal at the top, a blend of the two in the middle, blue in the deep; no warm zone).
  - Top (`dusk`, S1, A): `#081c22` `#0e363d` `#2a9087` `#a5e8cf`.
  - Middle (`umber`, S2–S3): `#081826` `#0e314c` `#2a88a6` `#a6e2e2`, each channel the mean of the other two zones'.
  - Deep (`violet`, S4–S5, B, C): `#07142b` `#0f2c5c` `#2b7fc4` `#a8dcf5`.
- **What does not change:** the two reserved colours (`#ffd27a`, `#d9473f`) and their rules, four colours per zone, the six UI roles and how they are derived (gutter = index 0 at 55%; Label and Empty lightened by the smallest step that passes), and the contrast floors (4.5:1 text, 3:1 shapes). Every role passes them in the new zones; the numbers in DESIGN's tables are recomputed with the test's own maths.
- **Index 1 is darker than a pure teal or blue would be** so that predator red stays about 3:1 on the backdrop, which is index 1 (the agent's choice while drawing the mocks; sonlm picked from the pictures that have it).
- **The zone ids keep their names** (`dusk`, `umber`, `violet`) and now mean top, middle and deep. They are in room files and tests, in no save. Renaming them is Story 4.5's, with the zone palettes on world art (ledger).
- **The world is drawn in the deep zone's blue everywhere** until Story 4.5: one sprite palette (`tools/sprites/palette_edge.txt`), one backdrop, one ledge rim, one tint of the dark, as before with violet. The only playable room, `m1_shaft`, is in the deep zone. The teal is seen only in the HUD of a top-zone room until then.
- **The dark's tint** (`World.AMBIENT_TINT`) goes from a violet cast to a blue one with the same weight on brightness, so brightness level 3 (sonlm, 2026-12-17) is not darker.
- **Open:** how it looks in play and at Deck size is sonlm's look; Story 1.18's Deck-size check was made on the old colours. **Closed in part on 2026-12-22 (next entry):** kept in play and merged; the Deck-size look stays open.

## 2026-12-22 — The Layer 1 palettes kept and merged

Source: sonlm's laptop look at build `20261221-15de276` (the branch `exp/palette-sea`; which target was opened, the web page or the Windows build, is not known).

- **The questions, as asked, and sonlm's answers, as written:**
  - A, the blue walls and background (1: good, keep; 2: too bright; 3: too dark; 4: don't like it): "ok".
  - B, the lantern's light, which on blue walls makes a blue-green lit circle, not a golden one (1: fine; 2: I want the light to look warmer): "ok".
  - C, the wall creature's red eyes on blue (1: easy to see; 2: hard to see): "ok".
  - D, the side bars, the two dark strips with hearts and numbers (1: easy to read; 2: hard to read): "1".
  - E, left over from Story 1.27, the same build (is the small eye under the big chain number gone, and does the game open bright by itself? 1: yes to both; 2: no): "Yes".
- **Read as the verdict to keep it:** no change was asked for. `exp/palette-sea` is merged into `feat/m2-e1` (local, not pushed); no game code changed after the build sonlm looked at.
- **What the look did not cover:** the teal and the blend, which no playable room shows (Story 4.5); and the Deck size, since the look was on the laptop at its own scale and nothing says a ×2 screen was looked at (Story 1.30, ledger).
- **Story 1.27's open look is closed by answer E:** the alert is the frame alone and the game opens at brightness 3, both seen by sonlm in a build that holds `5e3ca28`'s code.


## 2026-12-22 — Story 1.27 code review: the cost hatch gets a hold of its own

Source: the code review of Story 1.27 (`8a58c25..0008f82`; three independent reviewers), one decision put to sonlm as an option question.

- **What the review found, measured on a scratch copy:** the hatch on the chain meter showed while a lurker stirred (`stir` above 0), telegraphed (read as the alert frame) or hunted. `stir` falls to 0 through a telegraph or a hunt and steps up again at most once per 0.35 s, so right after a telegraph was cut short or a hunt of a flare ended, the hatch was gone and came back though the lurker was still stirring: off for 14, 9 and 4 ticks after telegraphs cut at 40, 45 and 50 ticks, and for 1 tick after the hunt.
- **The question, as asked:** "The stripes on the chain meter (they mark the links a flare toss would cost while a lurker is a threat) can vanish for up to a third of a second and then come back, right after a lurker's warning is cut short or its chase of a flare ends, although the lurker is still watching you. I measured it: gone for 4 to 14 ticks, then back. What should I do?" Options: "Keep them 0.4 s longer (Recommended)"; "Leave it for the kit playtest".
- **sonlm's answer:** "Keep them 0.4 s longer (Recommended)", the option's text: "The stripes stay for 0.4 seconds after the last moment a lurker was a threat, so they no longer blink out and back. They still go at once when you land or lose the chain, and in a new room. The design documents change first ("hides at once" becomes "hides 0.4 s after the threat ends"), then the code, with tests."
- **The rule now:** the hatch shows while a lurker stirs, telegraphs or hunts and the chain is 2 or more, and for 400 ms from the last tick one did (24 ticks, that tick included: `HudMeter.COST_HOLD`). It hides at once when the chain falls under 2, and in a new room. It no longer follows the alert frame's minimum: it reads `telegraphing()` itself and holds by its own clock, as the frame and the edge cue each do. This rewrites UX-DR38's "hides at once" for the threat's end; GDD Lurker (Telegraph), DESIGN (front matter and Components, Flare cost hatch), EXPERIENCE (Component Patterns) and `epics.md` (UX-DR38, Story 1.27's as-built line) say so.
- **Also asked, the review's 24 small fixes** (leftover wording of the removed gutter eye, test checks that could not fail, the screenshot tool, one read of a predator's `stir_level()`): "Apply every fix (Recommended)".

## 2026-12-22 — The death card's voice: four sample lines approved

Source: Story 1.28, two rounds of option questions to sonlm. The agent drafted nine pairs (a line for what killed you, a tip for how to avoid it), each measured and checked against the code; all nine are in the story file's Completion Notes. No string, no code.

- **Round 1, one question per cause, as asked, and sonlm's answers, as written** (each option showed its whole pair):
  - "When you die, the game shows two short lines: what killed you, then how to avoid it. Which pair do you like for the crawler that walks on a ledge?" ("It never looks up"; "It walks its shift"): "It walks its shift".
  - "Which pair do you like for the enemy that floats in the open shaft? (The name "Hoverer" is new to players. If you want another name, write it in Other.)" ("It drifts"; "Like a loose hook"): "Like a loose hook".
  - "Which pair do you like for the lurker, the creature in the wall that wakes when your light is big?" ("Where the light is dim"; "How bright you were"; "A bright lamp"): "Where the light is dim". The option said its weak point: "it says where the lurker is, not how to get away, and you did not notice that edge eye when you played".
  - "Which pair do you like for spikes?" ("Nothing to bounce on"; "Old iron"): "Old iron". The option said: "It says the spikes are iron, so the final spike art would have to be iron too".
- **Round 2:**
  - "Pick exactly three of your four lines as the samples. Every later death line has to sound like these three. The one you leave out is kept as a draft, and you approve it later with the final text.": "Crawler, Hoverer, Lurker, Spikes".
  - "Do you want to change any word in the four lines? This includes the names Crawler, Hoverer, Lurker and Spikes." ("Keep them as they are"; "Change the lurker tip", to "When its eyes open, land or go dark."; "Change something else"): "Keep them as they are".
- **Read as (the agent's reading):** all four are approved samples. The gate needs three and sonlm picked four; leaving one out would have been the agent's choice.
- **The anchors:**
  - "Crawler. It walks its shift and sees no one." / "Strike first, or leave its ledge."
  - "Hoverer. It swings like a loose hook." / "Strike before your feet touch it."
  - "Lurker. It waits where the light is dim." / "Watch the edge for an opening eye."
  - "Spikes. Old iron keeps its edge." / "Steer for a clear ledge, or hold the wall."
- **Fixed with them:** the four E1 causes, the names the player reads and their string keys (`narrative-design.md` → Voice Anchors). The strings are Story 1.29's, and sonlm approves them there before they are committed.
- **What it leaves open (ledger):** whether a 15-word pair and the ember lines can be read in about 3 s (Story 1.29); the lurker tip leans on the edge eye, which is not judged yet (Story 1.30); the final spike art has to read as iron (E4).

## 2026-12-22 — Code review of Story 1.28 and the Layer 1 palettes: the lurker's words and its red light

Source: the code review of Story 1.28 (`7afcd77..6fc113b`) and of the palette merge (`a3ab904`), which had none (three independent reviewers), three decisions put to sonlm as option questions.

- **The red light on the wall.** Asked: "When a lurker wakes, its eyes should throw red light on the wall as a warning. On the new blue walls that red is almost gone: the wall just stays blue. Should I bring the red back?" sonlm: "Bring the red back (Recommended)", the option's text: "I draw the red as a glow on top of the wall, not as a light. I tried it in a test picture and it shows clearly red on blue, a bit strong, so I would tone it down. You check it in the next build."
  - Rendered with a lurker telegraphing, the wall within 24 px of its eyes averaged (62, 33, 69) on violet and (25, 45, 99) on blue: a light multiplies the wall's colour, and the blues hold almost no red.
  - **As built:** the light stays, with its budget rules, and the red sprite that stands in for a demoted glow now shows with it, weaker (`Lurker.GLOW_HALO` 0.25 against 0.35; the agent's pick from renders at 0.15, 0.2 and 0.25): (77, 62, 113). A swap by the light budget no longer turns the wall from blue to red.
  - **sonlm's look the same day** (build `20261222-81f0022`, the web page): asked "A. The red light on the wall" (1 good, keep it; 2 too weak, I want more red; 3 too strong; 4 did not notice) and "B. The lurker itself, with the red over it" (1 easy to see; 2 the red makes its body hard to see), sonlm: "A. b / B. a". Read as (the agent's reading) A2, too weak, and B1, easy to see.
  - **As built after it:** `GLOW_HALO` 1.15 at `GLOW_ENERGY` 0.65 (was 0.25 at 1.3): the red's alpha goes from 0.33 to 0.75, and the light under it is halved because it mostly brightened the blue. The glow is drawn under the lurker's body and the player, so both stay dark or clear shapes on the red. The same wall averages about (119, 71, 115).
  - **sonlm's second look, the same day** (build `20261222-afdc1fe`, the web page): asked "A. The red light on the wall" (1 good, keep it; 2 still too weak; 3 too strong now) and "B. The lurker's body, now dark in front of the red" (1 better than before; 2 same as before; 3 worse than before), sonlm: "A1, B1". **Kept; closed.**
- **The lurker's death text.** Asked with both weak points said: the line suggests that the dark is dangerous while a bright light is what wakes it, and the edge eye never shows while a lurker on screen is waking or while it chases you. sonlm: "A bright lamp (Recommended)". The pair is now "Lurker. A bright lamp wakes the wall." / "When its eyes open, land or go dark." It replaces the UX sample in `narrative-design.md`, EXPERIENCE (Voice and Tone, J3) and UX-DR86; the mocks keep the old text.
- **Four samples.** Asked: "The last question about the death lines asked you to pick exactly three as samples, and you picked all four (Crawler, Hoverer, Lurker, Spikes). Did you mean that all four are approved samples?" sonlm: "Yes, all four (Recommended)". The agent's reading of earlier the same day is now sonlm's word.
- **Corrected:** the 2026-12-21 entry says teal is seen only in the HUD of a top-zone room until Story 4.5. Menus outside play use that zone too, so the title screen (Story 1.33) shows it first (ledger).

## 2026-12-22 — The death card: its final words, and how long it stays

Source: Story 1.29, option questions to sonlm (two when the story was written, six before the strings went in).

- **A Normal death with nothing left behind** shows no extra line: "Nothing more (Recommended)". "Embers left below. Once." appears only when this death left embers below.
- **How long the card stays:** "5 seconds (Recommended)". It was about 3 s. A fresh press still skips it from 0.6 s on (the closing rule changed at the first laptop look, below: Jump or Attack only, once every button has been up for 0.4 s).
- **The Crawler's tip.** "Killed by a Crawler, the card says: "Crawler. It walks its shift and sees no one." and then the tip "Strike first, or leave its ledge." A Crawler now takes two hits, so one strike is not always enough. Which tip should the game show?" ("Strike twice (Recommended)": "Strike twice, or leave its ledge."; "Keep it"): "Strike twice (Recommended)".
- **The Hoverer's tip.** "Killed by a Hoverer, the card says: "Hoverer. It swings like a loose hook." and then the tip "Strike before your feet touch it." But touching it from the side or from below also hurts, and a strike in the air only reaches below you. Which tip should the game show?" ("Stay above it (Recommended)": "Stay above it, and strike down."; "Keep it"): "Stay above it (Recommended)".
- **The Spikes' tip.** "Killed by spikes, the card says: "Spikes. Old iron keeps its edge." and then the tip "Steer for a clear ledge, or hold the wall." But if you hold a wall too long you slide down it, onto the spikes if they are at the bottom. Which tip should the game show?" ("Only the ledge (Recommended)": "Steer for a clear ledge."; "Look first": "Look below, then steer for a clear ledge."; "Keep it"): "Only the ledge (Recommended)".
- **The texts settled before.** "These texts were settled earlier. Lurker: "Lurker. A bright lamp wakes the wall." / "When its eyes open, land or go dark." Normal, when embers were dropped: "Embers left below. Once." Hard: "Nothing left below." Are they final?" ("Yes, all final (Recommended)"; "Change the Lurker card"; "Change the Normal or Hard line"): "Yes, all final (Recommended)".
- **The cache-gone line.** "You drop your embers, then die again before picking them up. The old ones are gone for good. On Normal this line stands right under "Embers left below. Once." What should it say?" ("The old cache went dark. (Recommended)"; "The cache went dark."): "The old cache went dark. (Recommended)".
- **A death with no cause.** "If the game ever kills you without knowing why (a bug, almost never seen), the card shows one line and no tip. What should it say?" ("The pit. It leaves no mark. (Recommended)"; "The pit. It keeps no record."): "The pit. It leaves no mark. (Recommended)".
- **Read as (the agent's reading):** the four LINEs are final as well. The three tip questions quoted the Crawler's, the Hoverer's and the Spikes' LINE and offered to change only the tip. (Put to sonlm at the code review, below: those three LINEs are kept for now and are not final.)
- **If crawlers ever die to one hit again**, "Strike twice" is wrong and changes with them (the option said so).

### The laptop look, first round (2026-12-22, build `20261222-dd0f008`, the web page)

- **Dying.** "When you died, did you know at once that you were dead?": "Yes, at once".
- **Reading time.** "Could you read them all before the card closed by itself after 5 seconds?" (the four-line card): "Yes, all of it". The 5 s stays.
- **Small screen.** "How easy were the lines on the death card to read at that size?" (Steam Deck size, set with a bank card): "Hard, but readable". Letters twice as big are shown at the next look; the size is not decided.
- **Ember numbers.** "Did you notice that?" (the count to 0 and the empty rings): "Yes, and it was clear".
- **Anything wrong?** "Coming back felt wrong", "Closing it felt wrong". Asked what happened: closing: "It closed by accident" ("You were still pressing the arrows or jump from playing, and the card went away before you wanted it to."); coming back: "Too sudden" and "I did not know where I was".
- **How should closing it work?** ("Z or X, after letting go (Recommended)"; "Any button, but later"; "Hold a button"; "It only closes by itself"): "Z or X, after letting go (Recommended)", the option's text: "The arrows never close it. Z or X closes it, but only after you have let go of all buttons for a short moment (0.4 seconds). Leftover presses from playing do nothing, and you can still restart fast."
- **How should the new life start?** ("Light opens from the diver (Recommended)"; "The room fades in"; "The diver's lamp flares up"): "Light opens from the diver (Recommended)", the option's text: "The text goes, the picture stays dark, and a circle of light opens from the diver until you see the whole room, in about half a second. Your eye goes straight to where you are. You can already move while it opens."
- **As built after it (the agent's numbers):** once the hands have been off for 0.4 s it stays allowed, so a move key held later does not block Z or X; the dark outside the circle is the zone surface at 90% (picked from renders at 70, 90 and 100%: at 90 the eye goes to the diver and a threat's shape still shows); the circle starts at 24 px and takes 0.5 s, slow then fast; under reduced motion the play area fades in whole.

### The laptop look, second round (2026-12-22, build `20261222-dd0f008-dirty`, the web page)

- **Closing.** "Closing the death card: it now closes only with Z or X, after you let go of all buttons for a moment. How did it feel?" ("Good now"; "Still closes by accident"; "Too slow or ignores me"; "I'm not sure"): "Good now", the option's text: "It stayed until I wanted it gone, and it closed when I pressed Z or X."
- **Coming back.** "Coming back after a death: a circle of light now opens from the diver in half a second. Did you know at once where you were?" ("Yes, it feels right"; "Better, but too fast"; "Better, but too slow"; "Still felt wrong"): "Yes, it feels right", the option's text: "The light showed me the diver, and I could go on playing at once. Keep it."
- **The letters.** "The letters on the death card: which size do you want?" (small and big compared side by side at Steam Deck size) ("Big, Crawler on two rows"; "Big, shorter Crawler line": "Crawler. It walks its shift."; "Small, as it is now"): "Small, as it is now", the option's text: "Keep the letters in the game now. You said they were "Hard, but readable" at the small screen size. Nothing changes."
- **So:** the card's closing rule and the circle of light are kept as built, and the card's lines stay at 8 px. Closed.

### The code review (2026-12-22, late; three option questions to sonlm)

- **The ember icons around a fast restart.** "After a death, the two small ember icons in the left bar turn hollow. If you restart at the very first moment, the held-ember icon changes shape four times inside one second. The game's own rule against flicker allows three. I measured it, and it also happens with the 'reduced motion' setting on. The fix: when you restart that fast, the hollow icons stay for a quarter of a second into the new life (the numbers are never late). Should I fix it?" ("Fix it (Recommended)"; "Leave it as it is"): "Fix it (Recommended)", the option's text: "The icons never change shape more than three times a second. After a very fast restart the hollow icons stay about a quarter of a second longer."
  - **As built:** every change of the two icons' pictures (the flicker, the outline coming, the ember coming back) waits until 20 ticks after the icon's last change, both rows together. After the earliest restart the outlines stay 14 ticks into the next life (20 ticks after they came); under reduced motion, where nothing counts, they come up to 19 ticks after the death. A number never waits. Measured before: changes at ticks 21, 41, 72 and 78; after: no two under 20 ticks apart and at most 3 inside any second, in every case tried.
- **Three first lines of the card.** "Three first lines of the death card were only shown to you inside the questions about their tips, and you were never asked about them on their own: "Crawler. It walks its shift and sees no one." / "Hoverer. It swings like a loose hook." / "Spikes. Old iron keeps its edge." The documents already call them final. Are they final?" ("Yes, all three are final (Recommended)"; "I want to change one"): sonlm typed an answer of their own: "Definitely might change later but keep them for now".
  - **Read as (the agent's reading):** the three lines stay in the build exactly as they are, and they are not final. Nothing else moved: the four tips, the Lurker's line, the tier lines, the cache-gone line and the no-cause line are final as answered above. The documents that said all twelve strings are final now say so for nine and "kept for now" for these three (`narrative-design.md`, Voice Anchors; `project-context.md`; `docs/development-guide.md`).
- **The 14 smaller findings.** "The review also found 14 smaller things with a clear fix. [...] How should I handle these 14?" ("Fix them all now (Recommended)"; "Leave them as a list"; "Show me each one first"): "Fix them all now (Recommended)".
  - **What a player can notice of them:** the Up arrow no longer closes the death card. Up is bound to Jump as well as to moving up, and the rule from the first laptop look is "The arrows never close it. Z or X closes it"; a close press on the tick a move key goes down is now the arrow's. The rest are tests, comments and documents (the story file lists all 14).

### The look after the code review (2026-12-23, build `20261223-0db1b9b`, the web page): the closing rule gets an end

- **sonlm's words:** "I dont think Z and X close it" and "How can it fill, and i die and restart, it automaticlaly bring everything to zero". The hand-over had asked: "1. Die, then press the Up arrow. The card should stay; Z or X closes it. 2. Die and restart as fast as you can. The hollow ember icons should fill again a moment later, without flicker."
- **Measured first, on that build's web page with real key events:** with the hands off for a second, Z or X closes the card at once. With keys coming one after another from the death, never 0.4 s apart, the card ignored every one of them and went by itself after 5 s: 13 presses of Z and X after an Up arrow, 9 with the Right arrow never let go, 15 of Z alone. The second look's build did the same, so it is the first look's rule ("only after you have let go of all buttons for a short moment"), not a change of the code review.
- **How were the keys pressed?** "When Z and X did not close the death card, how were you pressing the keys?" ("Keys quickly in a row"; "A key stayed held down"; "One press after a pause"; "I'm not sure"): "Keys quickly in a row", the option's text: "For example the Up arrow, then Z, then X, one after another without a real pause. Or Z tapped several times."
- **Should the rule change?** "Today Z or X closes the death card only after all keys have been up for 0.4 seconds. If you keep tapping Z, or keep an arrow held down, the card never closes early and waits out its 5 seconds. I measured this on the real web build; yesterday's build did the same. Should I change the rule?" ("Z or X always works after 1.5 s (Recommended)"; "Keep it as it is"; "Remove the pause"): "Z or X always works after 1.5 s (Recommended)", the option's text: "The 0.4-second pause is only needed in the first 1.5 seconds after a death, when leftover presses from the fight happen. After that, any new press of Z or X closes the card, even while tapping or holding an arrow. The arrows still never close it."
  - **As built:** from the card's tick 90 (1.5 s, counted like World's wait: a pause is no time) a fresh Jump or Attack closes it with no quiet before it. Before that the first look's rule stands: 0.4 s with every gameplay button up, once. The lock of 0.6 s, the 5 s and "a held button is no press" are unchanged, and an arrow never closes the card at any time. Measured on the new build: the same three runs end at 1.77, 1.61 and 1.55 s instead of 4.9 s, and the Up arrow tapped for 4.4 s closes nothing.
- **The ember icons.** "The two small ember icons in the left bar (next to +0 and 0): after a death that takes your embers they become empty rings. In the new life the numbers stay at 0 and the rings turn back into solid dots. Did that look right to you?" ("Yes, it looks fine"; "I did not notice"; "Something looked wrong"): "Yes, it looks fine", the option's text: "Rings after the death, solid dots again in the new life." The hand-over's "fill again" had meant the icons, not the numbers. Closed.
- **sonlm's look at the new rule (2026-12-23, build `20261223-c0c995c`):** "It work normally now". Read as (the agent's reading): Z and X close the card as expected and nothing looked wrong; no answer was given item by item. Closed.

## 2026-12-26 — A gate for the core loop, and it comes first

- **What started it.** On the list of gates, sonlm: "Where is the core gameplay loop. That is the most important ones". No playtest question in the plan asked it; M1's yes (2026-11-10) had become "a bit boring" (2026-11-14), "too easy and simple", "No stress" (2026-12-23) and "Still easy, a bit dull even" (2026-12-24).
- **Should there be one?** "No gate in the plan asks if the core loop is fun (bounce, get brighter, get hunted, cash out or risk one more). Should I add one?" ("Yes, put it first (Recommended)"; "Add it to the open gate"; "Keep the plan as it is"): "Yes, put it first (Recommended)".
- **Like this?** (the draft, shown in short) ("Yes, write it in (Recommended)"; "Yes, but one play is enough"; "Stop the menus too"): "Yes, write it in (Recommended)", the option's text: "The boss, the Layer 1 rooms and the fair-deaths rounds wait for your yes. Menus may go on. My additions: your yes counts after you play again on another day, because the first yes in November lasted four days. Every later playtest asks the loop question again."
- **So:** Story 1.42 stands before Story 1.30; the Dependencies, the risk "The loop stops being fun" and E1's question are updated. Full text: `planning-artifacts/sprint-change-proposal-2026-12-26.md`.
- **Not decided:** anything about the loop itself. The Core Gameplay Loop section is unchanged. For the record: today a landing, Snuff, a cling that runs out and a hit all bank every held ember, and only death loses them, so step 4 ("decide when to cash out") offers little to decide. The second try-out is about that.
