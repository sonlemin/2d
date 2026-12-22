---
title: "The Unbroken Chain — DESIGN"
status: final
created: 2026-11-10
updated: 2026-11-11
sources:
  - ../../gdds/gdd-pixel_art_game-2026-11-10/gdd.md
  - ../../gdds/gdd-pixel_art_game-2026-11-10/epics.md
  - ../../gdds/gdd-pixel_art_game-2026-11-10/decision-log.md
  - ../../../implementation-artifacts/m1-playtest-findings.md
  - ../../briefs/brief-pixel_art_game-2026-11-08/brief.md
  - ../../briefs/brief-pixel_art_game-2026-11-08/addendum.md
  - ../../research/domain-indie-pixel-art-pogo-descent-platformer-research-2026-11-07.md
name: The Unbroken Chain
description: Dark, zone-tinted pixel UI at 480x270 where amber is always the player and red is always a predator.
colors:
  # Reserved (GDD Art Style). Constant in every zone.
  chain-amber: '#ffd27a'
  predator-red: '#d9473f'
  # Layer 1 palette zones (GDD Art Style), index 0 = darkest, 3 = lightest.
  zone-dusk-0: '#081c22'
  zone-dusk-1: '#0e363d'
  zone-dusk-2: '#2a9087'
  zone-dusk-3: '#a5e8cf'
  zone-umber-0: '#081826'
  zone-umber-1: '#0e314c'
  zone-umber-2: '#2a88a6'
  zone-umber-3: '#a6e2e2'
  zone-violet-0: '#07142b'
  zone-violet-1: '#0f2c5c'
  zone-violet-2: '#2b7fc4'
  zone-violet-3: '#a8dcf5'
  # Gutter fill: zone index 0 darkened to 55%. [ASSUMPTION] factor 0.55 (mock value).
  gutter-dusk: '#040f13'
  gutter-umber: '#040d15'
  gutter-violet: '#040b18'
  # UI role colours per zone (UI only, never world art). Overrides are marked; see Colors > Contrast floors.
  ui-hp-dusk: '#a5e8cf'      # zone index 3
  ui-hp-umber: '#a6e2e2'     # zone index 3
  ui-hp-violet: '#a8dcf5'    # zone index 3
  ui-label-dusk: '#2a9087'   # zone index 2, passes as is
  ui-label-umber: '#2c8aa7'  # override: index 2 lightened 2% toward index 3
  ui-label-violet: '#3083c6' # override: index 2 lightened 4% toward index 3
  ui-empty-dusk: '#3e6f6c'   # override: index 1 lightened 32% toward index 3
  ui-empty-umber: '#3f6a7c'  # override: index 1 lightened 32% toward index 3
  ui-empty-violet: '#41668e' # override: index 1 lightened 33% toward index 3
  ui-rule-dusk: '#0e363d'    # zone index 1, decorative
  ui-rule-umber: '#0e314c'   # zone index 1, decorative
  ui-rule-violet: '#0f2c5c'  # zone index 1, decorative
typography:
  hud-value:
    fontFamily: 'Fusion Pixel Font 8px, proportional (latin build)'  # decided 2026-11-11 (O1); OFL 1.1; Godot size 8; cap 6 / x-height 4 / descender 2
    fontSize: 8px
    lineHeight: 8px
  hud-value-large:
    fontFamily: '{typography.hud-value.fontFamily}'
    fontSize: 16px
    lineHeight: 16px
  # Chain number: 0-2 links 24, 3-5 26, 6-9 28, 10+ 32. The digits at the four sizes: approved by sonlm at
  # Story 1.26's art sheet, 2026-12-10 ("1a"). The steps at 3, 6 and 10 links: kept at that story's
  # laptop look (sonlm, 2026-12-10) and still [ASSUMPTION — default, review] until Story 1.30's review of the
  # HUD defaults. fontSize is a type size: the ink is the cap, 18 / 20 / 22 / 24 px.
  chain-number:
    fontFamily: 'Chain numerals (digits 0-9 as pixel grids at each size: Fusion Pixel Font x3 and x4 at 24 and 32, hand-pixelled from the same shapes at 26 and 28)'
    fontSize: 24px
    lineHeight: 24px
  chain-number-step3:
    fontFamily: '{typography.chain-number.fontFamily}'
    fontSize: 26px
    lineHeight: 26px
  chain-number-step6:
    fontFamily: '{typography.chain-number.fontFamily}'
    fontSize: 28px
    lineHeight: 28px
  chain-number-peak:
    fontFamily: '{typography.chain-number.fontFamily}'
    fontSize: 32px
    lineHeight: 32px
  menu-item:
    fontFamily: '{typography.hud-value.fontFamily}'
    fontSize: 8px
    lineHeight: 8px
  body-line:
    fontFamily: '{typography.hud-value.fontFamily}'
    fontSize: 8px
    lineHeight: 12px
rounded:
  none: 0px
  DEFAULT: 0px
spacing:
  grid: 8px
  native-width: 480px
  native-height: 270px
  embed-width: 960px
  embed-height: 540px
  gutter-width: 60px
  gutter-usable: 58px  # 60 minus the inner and outer 1 px rules (O17, 2026-11-11)
  play-area-width: 360px
  rule: 1px
  outer-rule: 1px  # decided 2026-11-11 (O17): gutter edge facing the letterbox
  line-pitch: 12px
  gutter-icon: 7px
  ember-icon: 5px
  icon-top: 10px
  value-top: 24px
  pip-size: 7px
  pip-pitch: 10px
  ember-row-pitch: 12px  # the side-by-side rows: held row to carried row
  ember-text-offset: 8px  # the side-by-side rows: a row's icon x to its text x
  ember-block-top: 120px  # the stacked block: the held icon's top, in the lower left gutter (sonlm, 2026-12-09)
  ember-block-icon: 10px  # the stacked block: a row's ember, the {spacing.ember-icon} grid drawn x2
  ember-text-drop: 12px  # the stacked block: a row's icon top to its count's cap top
  ember-block-pitch: 34px  # the stacked block: held icon top to carried icon top
  ember-block-scale-max: 2  # the stacked block shows while the view is drawn at this pixel scale or smaller (sonlm, 2026-12-10)
  meter-segment-width: 12px
  meter-segment-height: 6px
  meter-pitch: 9px
  meter-base-y: 258px
  notch-width: 3px
  notch-height: 6px
  notch-offset: 2px
  grace-bar-width: 2px
  grace-bar-gap: 2px
  alert-frame: 1px
  large-icon: 14px
  large-ember-icon: 10px
  large-stack-top: 120px
  menu-row-pitch: 24px
  menu-text-x: 64px
  cursor-gap: 9px
  tab-pitch: 70px
  tab-underline-y: 30px
  tab-divider-y: 36px
  summary-row-pitch: 14px
  # E1 defaults added 2026-11-11. [ASSUMPTION — default, review]
  chain-pop: 1px
  text-outline: 1px
  eye-width: 7px  # no longer a default: the eye art was kept by sonlm at Story 1.27's art sheet, 2026-12-16
  eye-height: 5px  # the same pick
  edge-cue-inset: 2px  # no longer a default: kept by sonlm at the same sheet
  edge-cue-margin: 8px  # still a default: the sheet could not show it, and the laptop look (2026-12-17) did not see the edge eye in play; judged at the kit playtest (Story 1.30)
  # The glow beside the edge eye: variant A, sonlm's pick at Story 1.27's art sheet, 2026-12-16 ("a.A").
  edge-glow-width: 2px
  edge-glow-core: 9px
  edge-glow-tail: 2px
  cling-cue-width: 2px
  cling-cue-height: 8px
  cling-cue-gap: 2px
  hatch-pitch: 3px  # no longer a default: kept by sonlm at Story 1.27's art sheet, 2026-12-16
  glyph-size: 12px
  glyph-max-width: 32px
  glyph-lift: 4px
  glyph-clamp: 4px
  autosave-icon: 7px
  autosave-top: 252px
  value-right: 412px
  toggle-box: 7px
  slider-segment-width: 4px
  slider-segment-height: 6px
  slider-pitch: 5px
  slot-row-pitch: 40px
  death-text-width: 328px
  # Decided 2026-11-11 (mock gap defaults).
  controls-row-pitch: 14px
  # Positions chosen in the key mocks (mockups/), added 2026-11-11. [ASSUMPTION — default, review]
  menu-top: 64px
  title-menu-top: 104px
  tab-left: 60px
  tab-top: 18px
  bank-left: 280px
  bank-right: 420px
  bank-top: 72px
  bank-divider-y: 118px
  bank-stats-top: 126px
  controls-top: 172px
  controls-glyph-x: 120px
  pause-note-top: 136px
  pause-note-width: 208px
  toggle-x: 387px
  toggle-text-width: 15px
  control-text-gap: 3px
  popup-lift: 6px
  station-text-x: 80px
  station-total-top: 40px
components:
  zone-roles:
    note: 'One map per zone. Component fields below show Dusk; at runtime swap dusk for the active zone (umber, violet), cross-fading over 500 ms at a zone boundary (EXPERIENCE Game Feel & Juice). Only chain-amber and predator-red stay constant.'
    dusk:
      hp: '{colors.ui-hp-dusk}'
      label: '{colors.ui-label-dusk}'
      empty: '{colors.ui-empty-dusk}'
      rule: '{colors.ui-rule-dusk}'
      surface: '{colors.zone-dusk-0}'
      gutter: '{colors.gutter-dusk}'
    umber:
      hp: '{colors.ui-hp-umber}'
      label: '{colors.ui-label-umber}'
      empty: '{colors.ui-empty-umber}'
      rule: '{colors.ui-rule-umber}'
      surface: '{colors.zone-umber-0}'
      gutter: '{colors.gutter-umber}'
    violet:
      hp: '{colors.ui-hp-violet}'
      label: '{colors.ui-label-violet}'
      empty: '{colors.ui-empty-violet}'
      rule: '{colors.ui-rule-violet}'
      surface: '{colors.zone-violet-0}'
      gutter: '{colors.gutter-violet}'
  gutter:
    width: '{spacing.gutter-width}'
    fill: '{components.zone-roles.dusk.gutter}'
    rule-width: '{spacing.rule}'
    rule-color: '{components.zone-roles.dusk.rule}'
    outer-rule-width: '{spacing.outer-rule}'  # decided 2026-11-11 (O17)
    outer-rule-color: '{components.zone-roles.dusk.rule}'  # same index-1 colour as the inner rule
    zone-change: 'all zone-role colours cross-fade over 500 ms at a zone boundary; snap under reduced motion (EXPERIENCE Game Feel & Juice)'
  gutter-icon:
    set: 'ember (embers), chain link (chain: two joined links over the chain number, sonlm 2026-12-10); HP has no header icon: its pips are hearts (sonlm, 2026-12-10)'
    size: '{spacing.gutter-icon}'
    ember-size: '{spacing.ember-icon}'  # the grid; the stacked ember block draws it x2 ({spacing.ember-block-icon})
    color: '{components.zone-roles.dusk.label}'
    art: 'chain link: two joined links in 7 x 7; ember 5 x 5 blob (see Shapes)'  # the link: sonlm's pick at Story 1.26's art sheet, 2026-12-10; the ember: [ASSUMPTION — default, review]
    ember-section-icon: 'none; the held and carried row icons act as the header'  # [ASSUMPTION — default, review]
  text-outline:  # [ASSUMPTION — default, review]
    width: '{spacing.text-outline}'
    color: '{components.zone-roles.dusk.surface}'
    neighbours: '4 (no diagonals)'
    applies-to: 'text and cues drawn over the play area; never gutter or menu text'
  hp-pip:
    size: '{spacing.pip-size}'
    pitch: '{spacing.pip-pitch}'
    count: '4, vertical'
    shape: 'heart 7 x 7 (Shapes): full, empty (its 1 px outline), cracked'  # sonlm, 2026-12-10: hearts, not squares
    blink: 'none: the row is drawn whole at all times'  # sonlm, 2026-12-10
    full: '{components.zone-roles.dusk.hp}'
    empty-outline: '{components.zone-roles.dusk.empty}'
    empty-outline-width: '{spacing.rule}'
  ember-counter:
    type: '{typography.hud-value}'
    layout: 'side by side: each icon left of its count'
    icon-size: '{spacing.ember-icon}'
    stacked-when: 'the view is drawn at pixel scale {spacing.ember-block-scale-max} or smaller'  # sonlm, 2026-12-10
    stacked-type: '{typography.hud-value-large}'  # sonlm, 2026-12-09: 8 px could not be read at Deck size
    stacked-type-overflow: '{typography.hud-value}'  # a count wider than {spacing.gutter-usable} at 16 px; agent default, review
    stacked-layout: 'each icon centred over its count, both centred in the gutter'
    stacked-icon-size: '{spacing.ember-block-icon}'
    held-icon: '{colors.chain-amber}'
    held-icon-motion: 'flicker: round, then its top edge narrowed to one cell (two grid cells fewer), at most 3 changes a second'  # sonlm's looks of 2026-12-10: one cell went unnoticed, four were "a little distracting"
    held-prefix: '+'
    held-text: '{colors.chain-amber}'
    carried-icon: '{components.zone-roles.dusk.hp}'
    carried-icon-motion: 'none (solid)'
    carried-text: '{components.zone-roles.dusk.hp}'
  chain-number:
    type: '{typography.chain-number}'
    type-step3: '{typography.chain-number-step3}'
    type-step6: '{typography.chain-number-step6}'
    type-peak: '{typography.chain-number-peak}'
    pop: '{spacing.chain-pop}'
    color: '{colors.chain-amber}'
    color-zero: '{components.zone-roles.dusk.label}'  # sonlm's pick at Story 1.26's laptop look, 2026-12-10 ("9b"); the empty colour until then
  chain-meter:
    segments: '20'
    segment: '{spacing.meter-segment-width} x {spacing.meter-segment-height}'
    pitch: '{spacing.meter-pitch}'
    filled: '{colors.chain-amber}'
    empty-outline: '{components.zone-roles.dusk.empty}'
    empty-outline-width: '{spacing.rule}'
    break-fall: '18 ticks: t * t / 12 px lower at alpha 1 - t / 18; a hit break and a death only'  # Story 1.26 [ASSUMPTION — default, review]
  cling-grace-bar:
    width: '{spacing.grace-bar-width}'
    gap: '{spacing.grace-bar-gap}'
    height: 'ceil((9 x links - 3) x grace left / grace), bottom y 263; shown only while clinging with 1 link or more'  # Story 1.26
    color: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review]
  flare-notch:
    segment: '2'
    size: '{spacing.notch-width} x {spacing.notch-height}'
    color: '{components.zone-roles.dusk.label}'
    offset: '{spacing.notch-offset}'
  flare-cost-hatch:
    pattern: '1 px diagonal lines over the lit segments a toss would remove: cell (dx, dy) of a 12 x 6 segment is hatched when (dx - dy) mod 3 is 0'  # Story 1.27
    shows: 'while a lurker stirs (on screen or off), telegraphs or hunts, and for 400 ms from the last tick one did, and the chain is 2 or more'  # Story 1.27 D3; the 400 ms hold: sonlm at the story's code review, 2026-12-22
    color: '{components.zone-roles.dusk.gutter}'  # sonlm's pick at Story 1.27's art sheet, 2026-12-16 ("c. Keep")
    pitch: '{spacing.hatch-pitch}'  # the same pick
  cling-cue:  # [ASSUMPTION — default, review]
    form: 'vertical bar beside the player, drains top-down'
    size: '{spacing.cling-cue-width} x {spacing.cling-cue-height}'
    gap: '{spacing.cling-cue-gap}'
    color: '{components.zone-roles.dusk.hp}'
    outline: '{components.text-outline.color}'
  alert-frame:
    width: '{spacing.alert-frame}'
    color: '{colors.predator-red}'
    pulse-max: '2 Hz'
    pulse: 'alpha between 0.4 and 1.0, a sine at 2 Hz counted from the tick the frame appears, where it is 1.0; it never restarts while the frame shows'  # Story 1.27; the pulse was kept by sonlm at the laptop look, 2026-12-17 ("A. Ok")
    minimum: '24 ticks (400 ms)'  # EXPERIENCE D8; left as is at Story 1.27's laptop look, 2026-12-17 (sonlm: "Fine, leave it"): not tried by hand, the tests hold it; Story 1.30 reviews it
    reduce-flashing: 'solid, no pulse'
  # alert-eye: removed (sonlm, 2026-12-17, Story 1.27's laptop look: "I don't think normal players notice it"; "Remove it"). It was the open eye in the right gutter, top y 68, shown with the frame.
  edge-cue:
    color: '{colors.predator-red}'
    glow-floor: '3:1 against zone index 0'
    form: 'at the play-area edge, level with a lurker that stirs off screen: the half-open eye, then the open eye; nothing while it does not stir; the eye art in Shapes'  # Story 1.27
    size: '{spacing.eye-width} x {spacing.eye-height}'
    inset: '{spacing.edge-cue-inset}'  # sonlm's pick at Story 1.27's art sheet, 2026-12-16 ("d. ... keep")
    margin: '{spacing.edge-cue-margin}'  # [ASSUMPTION — default, review]: not judged at Story 1.27's laptop look (2026-12-17: the edge eye went unnoticed in play); the kit playtest, Story 1.30
    glow: '{spacing.edge-glow-width} strip between the gutter and the eye: a {spacing.edge-glow-core} core centred on the eye, opaque, from the zone glow floor to predator red at 2 Hz; a {spacing.edge-glow-tail} tail at each end in predator red at 50%'  # variant A: sonlm's pick at the same sheet ("a.A")
    step: 'the picture (none, half, open) changes at most once per 21 ticks (0.35 s)'  # Story 1.27 D4
  glyph-prompt:  # [ASSUMPTION — default, review]
    type: '{typography.hud-value}'
    size: '{spacing.glyph-size}'
    max-width: '{spacing.glyph-max-width}'
    label: '{components.zone-roles.dusk.hp}'
    outline: '{components.zone-roles.dusk.hp}'
    backing: '{components.zone-roles.dusk.surface}'
    lift: '{spacing.glyph-lift}'
    clamp: '{spacing.glyph-clamp}'
  bank-popup:
    color: '{colors.chain-amber}'
    type: '{typography.hud-value}'
    lift: '{spacing.popup-lift}'  # [ASSUMPTION — default, review] cap bottom above the player sprite's top
    text: 'x{links} +{embers}, string key POPUP_BANK'  # Story 1.26
    life: '600 ms: whole for 300 ms, fading over the last 300; rises 14 px (not under reduced motion)'  # Story 1.26
    shows: 'where a chain ends safely with embers held; never over a hit, a hit break, a death or a Flare Toss'  # sonlm, 2026-12-10
  speech-box:
    type: '{typography.body-line}'
    frame: '[OPEN]'
  shop-list:
    item: '{components.menu-item}'
    cursor: '{components.ember-cursor}'
  ember-cursor:
    size: '{spacing.ember-icon}'
    color: '{colors.chain-amber}'
    gap: '{spacing.cursor-gap}'
  menu-item:
    type: '{typography.menu-item}'
    selected: '{components.zone-roles.dusk.hp}'
    idle: '{components.zone-roles.dusk.label}'
    pitch: '{spacing.menu-row-pitch}'
  tab:
    type: '{typography.menu-item}'
    active: '{components.zone-roles.dusk.hp}'
    idle: '{components.zone-roles.dusk.label}'
    underline: '{components.zone-roles.dusk.hp}'
    divider: '{components.zone-roles.dusk.rule}'
    pitch: '{spacing.tab-pitch}'
    left: '{spacing.tab-left}'  # [ASSUMPTION — default, review]
    top: '{spacing.tab-top}'  # [ASSUMPTION — default, review]
    not-landed: 'hidden (Pause and Options tabs alike)'
  bank-summary:
    label: '{components.zone-roles.dusk.label}'
    value: '{components.zone-roles.dusk.hp}'
    held-value: '{colors.chain-amber}'
    divider: '{components.zone-roles.dusk.rule}'
    pitch: '{spacing.summary-row-pitch}'
    left: '{spacing.bank-left}'  # [ASSUMPTION — default, review]
    right: '{spacing.bank-right}'  # [ASSUMPTION — default, review]
    top: '{spacing.bank-top}'  # [ASSUMPTION — default, review]
    divider-y: '{spacing.bank-divider-y}'  # [ASSUMPTION — default, review]
    stats-top: '{spacing.bank-stats-top}'  # [ASSUMPTION — default, review]
  controls-reference:
    type: '{typography.body-line}'
    label: '{components.zone-roles.dusk.label}'
    value: '{components.zone-roles.dusk.hp}'
    pitch: '{spacing.controls-row-pitch}'
    left: '{spacing.menu-text-x}'  # [ASSUMPTION — default, review]
    top: '{spacing.controls-top}'  # [ASSUMPTION — default, review]
    glyph-x: '{spacing.controls-glyph-x}'  # [ASSUMPTION — default, review]
  pause-note:  # [ASSUMPTION — default, review]
    type: '{typography.body-line}'
    color: '{components.zone-roles.dusk.hp}'
    left: '{spacing.menu-text-x}'
    top: '{spacing.pause-note-top}'
    width: '{spacing.pause-note-width}'
  options-control:  # [ASSUMPTION — default, review]
    item: '{components.menu-item}'
    value-right: '{spacing.value-right}'
    toggle: '{spacing.toggle-box} box plus On/Off text; On = filled, Off = 1 px outline'
    toggle-on: '{components.zone-roles.dusk.hp}'
    toggle-off: '{components.zone-roles.dusk.empty}'
    slider: '10 segments of {spacing.slider-segment-width} x {spacing.slider-segment-height} at {spacing.slider-pitch}; filled = on, 1 px outline = off; value number at the right'
    slider-filled: '{components.zone-roles.dusk.hp}'
    slider-empty: '{components.zone-roles.dusk.empty}'
    choice: 'value text between 3 x 5 arrows in the label colour; an arrow hides at the end of the list'
    value-idle: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review] On/Off and choice text
    value-selected: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review]
    toggle-x: '{spacing.toggle-x}'  # [ASSUMPTION — default, review]
    toggle-text-width: '{spacing.toggle-text-width}'  # [ASSUMPTION — default, review]
    text-gap: '{spacing.control-text-gap}'  # [ASSUMPTION — default, review] box to text, arrow to text
  confirm-step:  # [ASSUMPTION — default, review]
    question: '{typography.body-line}'
    item: '{components.menu-item}'
    default: 'No'
    question-color: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review]
    top: '{spacing.menu-top}'  # [ASSUMPTION — default, review] question row; No / Yes follow at menu-row-pitch
  menu-screen:
    background: '{components.zone-roles.dusk.surface}'
    zone-outside-play: 'dusk (title, options from title, slot picker, credits, click-to-play gate)'  # [ASSUMPTION — default, review]
  title-screen:
    item: '{components.menu-item}'
    logo: '[OPEN]'
    menu-top: '{spacing.title-menu-top}'  # [ASSUMPTION — default, review]
    gutters: 'none'  # [ASSUMPTION — default, review]
  click-to-play-gate:
    type: '{typography.body-line}'
    color: '{components.zone-roles.dusk.hp}'
    suggestion-color: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review]
    placement: 'centred in the 480 x 270 frame; no gutters'  # [ASSUMPTION — default, review]
  difficulty-step:
    item: '{components.menu-item}'
    text: '{typography.body-line}'
  death-card:
    type: '{typography.body-line}'
    layout: 'play area dims; cause and tip centred in the 360 px play area; ember losses in the left gutter'
    dim: '{components.zone-roles.dusk.surface} at 70% over the play area'  # [ASSUMPTION — default, review]
    width: '{spacing.death-text-width}'  # [ASSUMPTION — default, review]
    cause: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review]
    tip: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review]
    tier-line: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review] colour; copy decided
    tier-copy: 'Normal, when embers were left: Embers left below. Once. / Hard: Nothing left below. / Easy: none'  # sonlm, 2026-12-22: no line when nothing was left
    held-zero: '+0; on Easy the held icon stays solid and still'  # [ASSUMPTION — default, review]
  station-menu:
    item: '{components.menu-item}'
    cursor: '{components.ember-cursor}'
    placement: 'replaces the play area only; gutters stay'  # [ASSUMPTION — default, review]
    background: '{components.menu-screen.background}'
    bank: '{components.bank-summary}'
    text-x: '{spacing.station-text-x}'  # [ASSUMPTION — default, review] keeps the cursor out of the gutter
    total-top: '{spacing.station-total-top}'  # [ASSUMPTION — default, review]
    items-top: '{spacing.menu-top}'  # [ASSUMPTION — default, review]
  map-tab:
    visited: '[OPEN]'
    revealed-unvisited: 'dotted outline'
  journal-tab:
    type: '{typography.body-line}'
    new-mark: '[OPEN]'
  guild-records-board:
    spec: '[OPEN]'
  slot-picker:
    item: '{components.menu-item}'
    cursor: '{components.ember-cursor}'
    details: '{typography.body-line}'
    pitch: '{spacing.slot-row-pitch}'  # [ASSUMPTION — default, review]
    top: '{spacing.menu-top}'  # [ASSUMPTION — default, review]
    details-offset: '{spacing.line-pitch}'  # [ASSUMPTION — default, review] line 2 below line 1
    details-color: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review]
    empty-text: 'Slot N — Empty'
    empty-label: '{components.zone-roles.dusk.label}'  # [ASSUMPTION — default, review]
    confirm: '{components.confirm-step}'
  credits-screen:
    type: '{typography.body-line}'
  autosave-icon:
    art: 'lantern, 7 x 7 (see Shapes)'  # [ASSUMPTION — default, review]
    size: '{spacing.autosave-icon}'  # [ASSUMPTION — default, review]
    top: '{spacing.autosave-top}'  # [ASSUMPTION — default, review]
    color: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review]
    failed: 'same icon crossed by a 1 px diagonal stroke; field note "Not saved"'
    failed-color: '{components.zone-roles.dusk.hp}'  # [ASSUMPTION — default, review] cross and note
    note: '{typography.body-line}'
  large-hud:
    icon: '{spacing.large-icon}'
    ember-icon: '{spacing.large-ember-icon}'
    number: '{typography.hud-value-large}'
    stack-top: '{spacing.large-stack-top}'
---

# DESIGN.md — The Unbroken Chain

The GDD owns the game's art direction (GDD Art and Audio Direction). This file owns the look of the UI: HUD, menus and screen text. EXPERIENCE.md owns behaviour and copy.

**The spines win.** If any mock disagrees with DESIGN.md or EXPERIENCE.md, the spines are the contract and the mock is wrong.

Key-screen mocks are drawn at 480×270 native, shown at ×2. Each page lists the spine sections it shows and what it assumed.

- [In-game HUD](mockups/key-hud.html): normal, lurker alert, cling, bank, Dusk zone, large HUD, save failed.
- [Death card](mockups/key-death-card.html): Normal (cache dropped), Normal (cache gone), Easy, Hard.
- [Title and slot picker](mockups/key-title-slots.html): title, Load slot picker, delete confirm.
- [Pause and Options](mockups/key-pause-options.html): Pause tab (E1), Options > Accessibility, control specimens, save-failure note.
- [Station rest and menu](mockups/key-station-menu.html): rest count-up, station menu, Fast travel list.
- [Click-to-play gate](mockups/key-web-gate.html): gate at ×2, gate below ×2 with the fullscreen suggestion.

Exploration mocks record how decisions were made. They are not spec.

- [HUD placement mock, variant C](.working/hud-chain-placement-2026-11-10.html): side-gutter HUD (chosen). Geometry source.
- [UI colour themes mock, theme C](.working/ui-color-themes-2026-11-10.html): zone-matched colours (chosen). Colour source.
- [Menu directions mock, direction B](.working/menu-directions-2026-11-10.html): ember cursor (chosen).
- [Font candidates](.working/font-candidates-2026-11-11.html): four 8 px faces rendered in the gutter strip, the Dusk menu and at Deck size; Fusion Pixel Font 8px chosen (O1).

## Brand & Style

Dark screens lit by a small warm light. The UI is quiet, flat and pixel-exact, so the chain-light stays the brightest thing on screen. It borrows Downwell's minimal side gutters and big chain number, and Celeste's crisp, nearly invisible HUD and plain menus.

Two colours carry meaning everywhere: amber is the player and red is a predator. Every other UI colour comes from the current palette zone, so the HUD darkens and cools with the world as you descend (GDD "daylight fades as you descend").

## Colors

### Reserved

| Token | Hex | Used for | Never used for |
|---|---|---|---|
| `chain-amber` | `#ffd27a` | Chain number, filled meter segments, the held ember icon and count, bank popup, the ember cursor | Anything not the player's light |
| `predator-red` | `#d9473f` | Alert frame, off-screen edge cue | Damage, errors, low HP, decoration, text |

The ember cursor counts as the player's lantern, so amber is allowed in menus (log 2026-11-10; [NOTE FOR GDD] in EXPERIENCE.md). Carried embers use the zone HP colour, so held and carried look different (theme C). The M1 code uses `#ff594d` for the alert.

In the world, amber also marks the player's own light out in the abyss (narrative design, 2026-11-12; GDD Art Style): a **lit** lantern anchor burns amber (it holds your spark), lit lanterns in the hub burn amber, and the sparks of a hit creature start in its own tint and turn amber as they fade (you take its light). Unlit anchors and the old lamps in the layers are dead or a cold tint, never amber. The Ember Cache burns amber too, steady, because it holds your embers (sonlm, 2026-11-26, Story 1.22 Q2; GDD Economy). Nothing else in the world is amber. It must move to `{colors.predator-red}`.

### Layer 1 zones

| Zone | Segments | 0 | 1 | 2 | 3 | Gutter |
|---|---|---|---|---|---|---|
| Dusk | S1, A | `#081c22` | `#0e363d` | `#2a9087` | `#a5e8cf` | `#040f13` |
| Umber | S2–S3 | `#081826` | `#0e314c` | `#2a88a6` | `#a6e2e2` | `#040d15` |
| Cold violet | S4–S5, B, C | `#07142b` | `#0f2c5c` | `#2b7fc4` | `#a8dcf5` | `#040b18` |

The zone names and ids (`dusk`, `umber`, `violet`) are kept from the first palettes and now mean positions: the top, the middle and the deep part of the spine. Their colours are sonlm's picks of 2026-12-21 (sea-cave teal at the top, a blend in the middle, clear blue in the deep; decision log). Renaming the ids is Story 4.5's.

The GDD leaves the hub and Layer 2 palettes open. Their UI tokens are added when the palettes exist, and must pass the same floors.

### Zone-matched UI roles

Each role has one token per zone (`ui-<role>-<zone>`), mapped in `components.zone-roles.<zone>`. Swap the zone part for the active zone.

| Role | Tokens | Base index | Used for |
|---|---|---|---|
| HP | `ui-hp-*` | 3 | Full HP pips, carried count and icon, selected menu item, active tab, bank values |
| Label | `ui-label-*` | 2, lightened where needed | Gutter icons, idle menu items, idle tabs, bank labels, flare notch, chain number at 0 |
| Empty | `ui-empty-*` | 1, lightened | Empty pip and segment outlines |
| Rule | `ui-rule-*` | 1 | 1 px rules and dividers (decorative) |
| Surface | `zone-*-0` | 0 | Menu screen background |
| Gutter | `gutter-*` | 0 at 55% | Gutter fill |

### Contrast floors

Floors (log 2026-11-11): **4.5:1 for text, 3:1 for UI shapes**. Each role is checked against the zone's gutter fill and against its play area (zone index 0, the darkest world colour, which is also the menu surface). A role that misses gets a UI-only override: the zone colour blended toward its index 3 by the smallest step that passes both. Overrides keep the zone's hue.

| Zone | Role | Hex | On gutter | On play area | Floor | Note |
|---|---|---|---|---|---|---|
| Dusk | HP | `#a5e8cf` | 13.89 | 12.54 | 4.5 | index 3 |
| Dusk | Label | `#2a9087` | 5.02 | 4.53 | 4.5 | index 2, no override |
| Dusk | Empty | `#3e6f6c` | 3.41 | 3.08 | 3.0 | override (index 1 was 1.49 / 1.35) |
| Umber | HP | `#a6e2e2` | 13.60 | 12.49 | 4.5 | index 3 |
| Umber | Label | `#2c8aa7` | 4.94 | 4.53 | 4.5 | override (index 2 was 4.82 / 4.42) |
| Umber | Empty | `#3f6a7c` | 3.32 | 3.05 | 3.0 | override (index 1 was 1.46 / 1.34) |
| Cold violet | HP | `#a8dcf5` | 13.34 | 12.43 | 4.5 | index 3 |
| Cold violet | Label | `#3083c6` | 4.87 | 4.53 | 4.5 | override (index 2 was 4.63 / 4.31) |
| Cold violet | Empty | `#41668e` | 3.30 | 3.07 | 3.0 | override (index 1 was 1.44 / 1.34) |

Label carries the text floor because it also colours idle menu text. Empty carries the shape floor. The chain number at 0 uses Label (sonlm's pick, 2026-12-10; in the empty colour it was hard to see at Deck size, Story 1.18), so it meets the text floor in every zone.

| Constant colour | Dusk gutter / play | Umber gutter / play | Violet gutter / play | Use |
|---|---|---|---|---|
| `chain-amber` | 13.62 / 12.30 | 13.74 / 12.62 | 13.84 / 12.90 | text and shapes |
| `predator-red` | 4.55 / 4.10 | 4.59 / 4.21 | 4.62 / 4.30 | shapes only (frame, eye, edge cue) |

Edge cue glow floor: at its peak, the glow must reach 3:1 against zone index 0. Over a flat zone 0 that takes about 81% predator red in Dusk (`#b13f39`, 3.03:1), 80% in Umber (`#af3e3a`, 3.06:1) and 78% in Cold violet (`#ab3c3b`, 3.01:1). The eye itself is solid predator red. The glow's core is opaque, so the floor holds over any wall or backdrop behind it, and it stands beside the eye, never under it: at the floor the glow and the eye are about 1.4 : 1 apart, and a glow around the eye would swallow it (Story 1.27).

Rules and dividers stay at index 1 (1.3–1.5:1). [ASSUMPTION] They are decorative, so the shape floor does not apply.

## Typography

| Rule | Value |
|---|---|
| Fonts | One pixel font for HUD and menus |
| Grid | 8 px grid; base size `{typography.hud-value.fontSize}` |
| Face | **Fusion Pixel Font 8px, proportional (latin build)**, `{typography.hud-value.fontFamily}` (decided 2026-11-11, O1). Godot font size 8, antialiasing and hinting off. Metrics: cap 6, x-height 4, descender 2 (6 + 2 fills the 8 px row). Digits are 5 px, uniform width, so counters do not jitter. The Deck-size check passed with notes with this face (Story 1.18, 2026-11-22, sonlm; ×2 shots of a HUD mock at Deck size, viewed on a laptop at about 11.3 cm wide). The four notes are deferred-work items: the carried count (Story 1.25), the chain number at 0 (Story 1.26), body lines (Story 1.29) and Latin-1 accents (the M2 retrospective). The face stays for now; changing it remains sonlm's call at each later check. |
| Text blocks | `{typography.body-line}`: 8 px glyphs on a 12 px line pitch. Used by the death card, speech box, journal entries, slot details, controls reference and credits. |
| Single lines | HUD values and menu items stay 8 / 8; menu rows sit at `{spacing.menu-row-pitch}`. |
| Chain number | Digits 0–9 as pixel grids at four type sizes (`HudDigits`, grids in code: sonlm, 2026-12-10), because an 8 px font scales cleanly only to 24 and 32. 0–2 links `{typography.chain-number}` (24 px), 3–5 `{typography.chain-number-step3}` (26 px), 6–9 `{typography.chain-number-step6}` (28 px), 10+ `{typography.chain-number-peak}` (32 px). The size is a type size and the ink is the cap: 18, 20, 22 and 24 px tall, so every step is 2 px. One cell per size for all ten digits: 12 × 18, 14 × 20, 14 × 22 and 16 × 24, with 3, 3, 4 and 4 px between two digits. The 24 and 32 sets are Fusion's own 8 px digits with every pixel drawn ×3 and ×4. The 26 and 28 sets are hand-pixelled from the same shapes: sides, stems and bars are 3 px at 26 and 4 px at 28, and the small joining blocks (the `0`'s slash, the `3`'s middle, the `4`'s step, at 28 the `1`'s flag) are 4 px wide at 26 and 3 px at 28. The `0` keeps Fusion's slash, which tells it from a ring. sonlm approved all four sets at Story 1.26's art sheet (2026-12-10: "1a"). `20` at 32 px is 36 px wide and fits the 58 px usable gutter. A grid is drawn one screen pixel per cell: glyphs are never scaled at draw time. At a step, the new size replaces the old in one frame, then the pop runs. Pop: on each link the number moves up `{spacing.chain-pop}` for 67 ms (4 frames at 60 fps), then returns. [ASSUMPTION — default, review] for the steps and the pop |
| Gutter text | None. Gutter labels are icons; only numbers remain. |
| Text in sprites | None. All text is rendered from the string table. |

**Measured widths** (Fusion 8 px, from the [font candidates page](.working/font-candidates-2026-11-11.html)) against the `{spacing.gutter-usable}` usable gutter:

| String | Width | Where | Fits |
|---|---|---|---|
| `0123456789` | 50 px | Any gutter number | Yes |
| `+999` (held row) | about 20 px, from x 22 to x 42 | Left gutter | Yes |
| `+1240` (held row) | 24 px (measured, Story 1.17), to x 46 | Left gutter | Yes |
| `x12 +24` (bank popup) | 33 px | Play area | Yes |
| `EMBERS` (old text label) | 31 px | Not used; labels are icons | n/a |

Licence: SIL OFL 1.1. The font may ship inside the game but may not be sold on its own; `OFL.txt` and the upstream `LICENSES/` folder ship with every build (see the [NOTE FOR ARCHITECTURE] in EXPERIENCE.md Notes for Other Docs).

Coverage: Latin-1 and Latin Extended-A are covered. The 8 px build lacks stacked Vietnamese marks (ầ ồ ở) and Cyrillic. Vietnamese is not needed now (English first, log 2026-11-11); a later localisation could use the Fusion 10 px or 12 px builds from the same release.

**Text outline** [ASSUMPTION — default, review]: text and cues drawn over the play area get a `{spacing.text-outline}` outline on 4 sides (no diagonals) in the zone surface colour (`{components.text-outline.color}`). This covers the bank popup, death card text, the "Not saved" note and the cling cue. Glyph prompt labels sit on a backing, so they are exempt. Gutter and menu text sit on flat fills and get no outline.

## Layout & Spacing

- Native canvas `{spacing.native-width}` × `{spacing.native-height}`. Whole-number scaling only (×2, ×3, ×4), nearest filtering, letterboxed (GDD Platform-Specific Details). The itch embed is `{spacing.embed-width}` × `{spacing.embed-height}` (×2).
- Two side gutters of `{spacing.gutter-width}` frame a play area of `{spacing.play-area-width}`. Each gutter has two 1 px rules in the zone's index-1 colour: the inner rule on the play-area edge and the outer rule (`{spacing.outer-rule}`, decided 2026-11-11, O17) on the letterbox edge, so the frame reads against black letterboxing. Usable gutter width is `{spacing.gutter-usable}` (left gutter x 1–58, right gutter x 421–478). Gutters appear everywhere, including the hub and the Weaver arena.
- Menus use the same 360 px column, from x = 60 to x = 420.

### Gutter HUD coordinates (native px)

Geometry comes from the [HUD mock C](.working/hud-chain-placement-2026-11-10.html) (exploration) and colours from the [theme mock C](.working/ui-color-themes-2026-11-10.html) (exploration). The [HUD key mock](mockups/key-hud.html) renders both.

The key mock and the two exploration mocks were not redrawn after Story 1.25's looks (2026-12-09, 2026-12-10). They still show a heart icon over four square pips; the table below and the build's `hud_<zone>_x2.png` and `hud_<zone>_x3.png` shots are the layout.

The ember rows have two layouts, and the pixel scale the view is drawn at picks one (sonlm, 2026-12-10: the stacked block reads at Deck size, and looked "a bit off" on a large screen, where the first layout stays). At a pixel scale of `{spacing.ember-block-scale-max}` or smaller (×2 is the Steam Deck and the 960 × 540 web page; also ×1 and the fit below it) the HUD draws the stacked block; at ×3 and larger, and before a window exists, the side-by-side rows. The layout follows the window as it is resized, with no animation. The game knows pixels, not centimetres: a HiDPI screen that draws a small window at ×4 gets the side-by-side rows (ledger; the Large HUD option, Story 7.4, is the way to force the block).

| Element | Gutter | Position |
|---|---|---|
| Heart icon | Left | None since 2026-12-10 (sonlm): the pips are hearts, so y 10–16 of the left gutter stays empty. |
| HP pips ×4 | Left | Hearts, 7 × 7, x 26–32, y 24 + 10·n (n = 0–3), ends y 60. HP is lost from the bottom pip up. |
| Ember icon (section) | Left | None. The row icons act as the header; y 80 stays empty. [ASSUMPTION — default, review] |
| Held row (side by side, ×3 and larger) | Left | Flickering icon x 14, y 96; `+N` text x 22, y 95 |
| Carried row (side by side) | Left | Solid icon x 14, y 108; text x 22, y 107 |
| Held icon (stacked, ×2 and smaller) | Left | Flickering, `{spacing.ember-block-icon}` square (10 × 10), x 25–34, top y `{spacing.ember-block-top}` (y 120–129) |
| Held `+N` (stacked) | Left | `{typography.hud-value-large}`, centred in the usable gutter (x 1–58), cap top y 132 (`{spacing.ember-text-drop}` under the icon's top) |
| Carried icon (stacked) | Left | Solid, 10 × 10, x 25–34, top y 154 (`{spacing.ember-block-pitch}` under the held icon's) |
| Carried count (stacked) | Left | `{typography.hud-value-large}`, centred in the usable gutter, cap top y 166 (the block ends at y 181) |
| Autosave icon | Left | 7 × 7, x 26–32, top y `{spacing.autosave-top}` (y 252–258) [ASSUMPTION — default, review] |
| Chain icon | Right | 7 × 7, x 447–453, top y `{spacing.icon-top}` (y 10–16): two joined links (Shapes), in the label colour, over the chain number. sonlm's pick at Story 1.26's art sheet (2026-12-10: "2a"); the ring it replaces read as a 0 while it stood alone ("Hide the link", the same day). |
| Chain number | Right | Centred x 450: the first digit's left edge is x 450 − width / 2 (whole division), so `7` covers x 443–456 and `20` x 432–467. Cap top y `{spacing.value-top}`; the tallest cap, 24 px at 32 px, ends on y 47. During the pop it is drawn `{spacing.chain-pop}` higher. |
| Chain meter | Right | x 444; segment n top at y 258 − 9·(n − 1); segment 1 spans y 258–263, segment 20 top is y 87 |
| Cling grace bar | Right | x 440–441, `{spacing.grace-bar-gap}` left of the meter, alongside the lit segments. Its bottom is y 263, the foot of segment 1. Its height is the lit stack's (9 × links − 3 px) times the fraction of the grace that is left, rounded up, so it shows at least 1 px until the tick the chain banks. It drains from the top. |
| Flare notch | Right | x 458, beside segment 2 (y 249–254) |
| Alert frame | Both | 1 px predator-red border around each gutter's edges (x 0–59 and x 420–479, y 0–269), drawn over the inner and outer rules while it shows. Each corner pixel is drawn once, so no corner is brighter while the frame is dim. |

A 7 px icon cannot centre exactly in a 60 px gutter, so each gutter's centre column is the one nearer the screen's edge: x 29 on the left (the pips' x 26–32 fix it) and x 450 on the right (the meter's and the chain number's). The autosave lantern stands on the pips' column and the chain link is its mirror image (Story 1.25, 2026-12-03; "centred x 30" could not say which of two columns).

[ASSUMPTION] This file sets these layout values: the 7 × 7 heart pips and chain link icon, the 2 px grace bar and the 1 px frame. Default icon art is in Shapes and may be redrawn to match Fusion Pixel Font. The chain link's art is no longer a default: sonlm picked it (Shapes).

### In-world UI positions (native px) [ASSUMPTION — default, review]

| Element | Position |
|---|---|
| Cling cue | `{spacing.cling-cue-width}` × `{spacing.cling-cue-height}`, `{spacing.cling-cue-gap}` outside the player sprite on the side away from the wall, top level with the sprite's head |
| Off-screen edge cue | Eye `{spacing.edge-cue-inset}` inside the play-area edge (x 62–68 left, x 411–417 right; sonlm kept the inset at Story 1.27's art sheet, 2026-12-16). Left when the lurker is in the left half of the view, else right (sonlm, 2026-12-10). Its centre row is level with the lurker, clamped to y 10–259, so the open eye keeps `{spacing.edge-cue-margin}` to the top and the bottom of the play area and the half-open and the open eye share a centre; a lurker above the view shows on rows 8–12, one below on rows 257–261. The glow fills the `{spacing.edge-cue-inset}` between the gutter and the eye (x 60–61 left, x 418–419 right): its core covers the eye's centre row ± 4, its tails 2 rows more at each end. Two cues on one side closer than 14 rows: one is drawn, the more open one. Stays on the play-area side of the gutter rule. |
| Glyph prompt | Centred above the object, bottom edge `{spacing.glyph-lift}` above the object's top; clamped `{spacing.glyph-clamp}` inside the play area (x 64–416, y ≥ 4) |
| "Not saved" note | Bottom-left of the play area, x 64, level with the autosave icon |
| Death card text | Centred in the play area, `{spacing.death-text-width}` wide (16 px margins), block centred vertically. `{typography.body-line}` at every pixel scale: sonlm compared 8 and 16 px lines at Deck size and kept 8 (2026-12-22). See the [death card mock](mockups/key-death-card.html). |
| Bank popup | Cap bottom `{spacing.popup-lift}` above the top of the player sprite (18 px above the player's centre), its text centred on the player, on whole pixels; then it rises 14 px over its 600 ms (HUD mock). [ASSUMPTION — default, review] |

### Menu positions (native px) [ASSUMPTION — default, review]

The key mocks set these positions (log 2026-11-11, mock gap defaults). Text x is `{spacing.menu-text-x}` unless stated; y is the top of the text row.

| Screen | Element | Position |
|---|---|---|
| Title ([mock](mockups/key-title-slots.html)) | Menu items | First row y `{spacing.title-menu-top}`, then `{spacing.menu-row-pitch}`. No gutters on the title. |
| Slot picker ([mock](mockups/key-title-slots.html)) | Slot rows | First row y `{spacing.menu-top}`, rows at `{spacing.slot-row-pitch}`; details line `{spacing.line-pitch}` below line 1 |
| Confirm step ([mock](mockups/key-title-slots.html)) | Question, No / Yes | Question at y `{spacing.menu-top}`; No and Yes on the next two menu rows |
| Pause and Options ([mock](mockups/key-pause-options.html)) | Tabs | Labels from x `{spacing.tab-left}`, top y `{spacing.tab-top}`, at `{spacing.tab-pitch}`; underline y `{spacing.tab-underline-y}`; divider y `{spacing.tab-divider-y}` across x 60–420 |
| Pause tab | Menu items | First row y `{spacing.menu-top}`, then `{spacing.menu-row-pitch}` |
| Pause tab | Bank summary | x `{spacing.bank-left}`–`{spacing.bank-right}` (value right-aligned); rows from y `{spacing.bank-top}` at `{spacing.summary-row-pitch}`; divider y `{spacing.bank-divider-y}`; depth and best chain from y `{spacing.bank-stats-top}` |
| Pause tab | Controls reference | Action at x `{spacing.menu-text-x}`, glyph column x `{spacing.controls-glyph-x}`, from y `{spacing.controls-top}`, rows at `{spacing.controls-row-pitch}` (decided: 12 px keycaps need more than the 12 px body pitch) |
| Pause tab | Pause note | x `{spacing.menu-text-x}`, y `{spacing.pause-note-top}`, wrapped to `{spacing.pause-note-width}` so it clears the bank column |
| Options | Rows | First row y `{spacing.menu-top}`; value right edge x `{spacing.value-right}`; toggle box x `{spacing.toggle-x}` (a `{spacing.toggle-text-width}` On/Off slot keeps boxes aligned); `{spacing.control-text-gap}` from box or arrow to text |
| Station menu ([mock](mockups/key-station-menu.html)) | Deposited total, items | Deposited row at x `{spacing.station-text-x}`, y `{spacing.station-total-top}`, value right-aligned at x 400; items from y `{spacing.menu-top}` at `{spacing.menu-row-pitch}`. Text x is `{spacing.station-text-x}` because at x 64 the ember cursor would sit at x 50, inside the left gutter. |
| Click-to-play gate ([mock](mockups/key-web-gate.html)) | Lines | Centred at x 240; one line at y 131; with the fullscreen suggestion, two lines at y 125 and 137 |

### Large HUD layout (native px)

An Accessibility option (EXPERIENCE.md). It doubles only numbers and icons. Pips, meter, notch, grace bar and frame keep their ×1 size. The ember block moves into the empty lower left gutter. The meter fills the lower right gutter, so nothing stacks there.

The ember block below is built since Story 1.25 and shows by itself at a pixel scale of ×2 or smaller (Gutter HUD coordinates; sonlm at the looks of 2026-12-09 and 2026-12-10: the 8 px counts could not be read at Deck size, and the block looked "a bit off" on a large screen). This option shows it at every scale and still changes the chain icon; Story 7.4 owns that (the alert eye it also changed was removed, 2026-12-17). The 14 × 14 heart icon below has no place since the pips became hearts (2026-12-10): what Large HUD does with the HP row is Story 7.4's to decide (ledger).

| Element | Gutter | Position |
|---|---|---|
| Heart icon | Left | 14 × 14, centred x 30, y 8–21 |
| HP pips ×4 | Left | x 26, y 28 + 10·n, ends y 64 (×1 size) |
| Held icon | Left | 10 × 10, centred x 30, top y `{spacing.large-stack-top}`, flickers (no section icon, as in the default layout) |
| Held `+N` | Left | `{typography.hud-value-large}`, centred x 30, top y 132 |
| Carried icon | Left | 10 × 10, centred x 30, top y 154, solid |
| Carried count | Left | `{typography.hud-value-large}`, centred x 30, top y 166 (block ends near y 182) |
| Chain icon | Right | 14 × 14, centred x 450, y 8–21 |
| Chain number | Right | Top y 26, sizes unchanged |
| Meter, notch, grace bar | Right | As the default layout |

[ASSUMPTION] "Numbers doubled" means the 8 px numbers. The chain number is already 24–32 px; doubled, `20` would be about 96 px wide and would not fit in 58 px.

Rechecked with Fusion's 5 px digits (2026-11-11): at 16 px, `+999` is about 40 px and `+1240` about 50 px; both fit the 58 px usable gutter. Six characters (`+12400`) are about 60 px and do not. [OPEN] Ember display above 4 digits in the large HUD (O12).

Measured in the build (Story 1.25, 2026-12-09, `Font.get_string_size()` on Godot 4.7.2): at 16 px a digit is 10 px and `+` is 8 px, so `+999` is 38 px, `+1250` 48 px, `+99999` 58 px and `99999` 50 px. The earlier "about 60 px" for six characters was 2 px high: `+12400` is 58 px and fits. Centred, the ink of `+99999` covers x 1–56: inside the usable gutter, in the column next to the outer rule. O12's ember half is answered for now by the rule in Components (Ember counter): a count wider than the usable gutter at 16 px is drawn at 8 px, which holds a `+` and ten digits. That rule is the agent's default from Story 1.25, for sonlm to confirm; the text scale half of O12 stays open (E7).

## Elevation & Depth

Flat. The UI has no shadows or gradients. Depth comes from three layers:

1. World (play area).
2. Gutters and in-world UI: glyph prompts, the cling cue, the off-screen edge cue.
3. Full-screen menus, which replace the view (pause never stacks). The speech box sits inside the play area. The station menu and the death card replace or dim only the play area, and the gutters stay.

The menu's "lantern glow" is the ember cursor alone, with no halo or light band (directions A and C were rejected).

## Shapes

All corners are square: `{rounded.none}`. Shapes are whole-pixel rectangles. The ember is a 5 × 5 blob (rows 3-5-5-5-3). Rules and outlines are 1 px.

Empty states are outlines, never dim fills. An empty pip is the heart's 1 px outline and an empty meter segment a 1 px outline of its full size, both in the zone's empty colour. An empty ember (a row a death took everything from, Death card) is the ember's 1 px outline, rows `.XXX.` / `X...X` / `X...X` / `X...X` / `.XXX.`, in its row's own colour: amber for held, the HP colour for carried (Story 1.29; the mock's art).

Default icon art, `X` = drawn pixel. [ASSUMPTION — default, review], except the chain link, which is sonlm's pick (below), and the open and the half-open eye, which sonlm kept at Story 1.27's art sheet (2026-12-16: "b. keep").

```
Heart 7×7      Chain link 7×7   Eye open 7×5   Eye half 7×3   Lantern 7×7
.XX.XX.        .XXX...          ..XXX..        .XXXXX.        ..XXX..
XXXXXXX        X...X..          .X...X.        X..X..X        .X...X.
XXXXXXX        X..XXX.          X..X..X        .XXXXX.        .X.X.X.
XXXXXXX        X.X.X.X          .X...X.                       .X.X.X.
.XXXXX.        .XXX..X          ..XXX..        Eye closed     .X...X.
..XXX..        ..X...X                         7×1: XXXXXXX   .XXXXX.
...X...        ...XXX.                                        ..X.X..
```

The HP pip is the heart (sonlm, 2026-12-10: hearts instead of squares, and no heart icon over them). Its two other frames, drawn as built in Story 1.25:

```
Heart empty 7×7   Heart cracked 7×7
.XX.XX.           .XX.XX.
X..X..X           XXX.XXX
X.....X           XXXX.XX
X.....X           XXX.XXX
.X...X.           .X.XXX.
..X.X..           ..X.X..
...X...           ...X...
```

The chain link is two joined links: one ring at the top left and one at the bottom right, sharing two pixels. sonlm picked it at Story 1.26's art sheet (2026-12-10: "2a") over a single link on its side and over no icon. The first drawing, an upright 5 × 7 ring, read as the digit 0 while it stood alone in the right gutter (sonlm, 2026-12-10: "Chain link still 0?", then "Hide the link") and is gone.

The held ember's flicker frame (DESIGN Components, Ember counter), as built in Story 1.25 after sonlm's looks of 2026-12-10: the round ember with its top edge narrowed to one cell.

```
Ember 5×5   Ember flicker 5×5
.XXX.       ..X..
XXXXX       XXXXX
XXXXX       XXXXX
XXXXX       XXXXX
.XXX.       .XXX.
```

The off-screen edge cue steps half → open as the lurker stirs, and back the same way. The closed eye is not drawn (Story 1.27): a lurker that does not stir warns of nothing, and a line at the edge would be a cue for it. Until 2026-12-17 the open frame was also the alert eye in the right gutter; that eye was removed (sonlm, 2026-12-17, Story 1.27's laptop look: "I don't think normal players notice it").

The flare cost hatch, on one 12 × 6 meter segment: `X` cells are drawn in the zone gutter colour, the others stay amber (kept by sonlm at Story 1.27's art sheet, 2026-12-16).

```
Hatch 12×6
X..X..X..X..
.X..X..X..X.
..X..X..X..X
X..X..X..X..
.X..X..X..X.
..X..X..X..X
```

The edge cue's glow, variant A (sonlm's pick at the same sheet over a 5-row and a 15-row core): beside the eye, 2 px wide, `C` the opaque core and `t` the tails at 50%. Shown here on the left edge with the open eye; the right edge is its mirror image.

```
t.........
t.........
C.........
C.........
C...XXX...
C..X...X..
C.X..X..X.
C..X...X..
C...XXX...
C.........
C.........
t.........
t.........
```

(In that drawing the glow is one cell wide for two pixels.) The crossed autosave icon adds a 1 px diagonal across the lantern, from top-left to bottom-right.

## Components

Visual specs only. EXPERIENCE.md Component Patterns gives behaviour and copy for the same components, under the same names.

| Component | Visual spec |
|---|---|
| Gutter | Flat `zone-roles.<zone>.gutter` strip, `{spacing.gutter-width}` wide, with a 1 px rule in `zone-roles.<zone>.rule` on the play-area edge and a matching `{spacing.outer-rule}` outer rule on the letterbox edge (decided 2026-11-11, O17). Fill and rules cross-fade with the zone (EXPERIENCE Game Feel & Juice). |
| Gutter icon | Ember (embers) and chain link (chain: two joined links over the chain number, sonlm's pick of 2026-12-10), in the label colour. They replace the old EMBERS / CHAIN text labels. HP has no header icon: its pips are hearts (sonlm, 2026-12-10). Art in Shapes. No ember section icon: the held and carried row icons act as the header. [ASSUMPTION — default, review] for the ember section |
| Text outline | See Typography. [ASSUMPTION — default, review] |
| HP pip | 4 hearts of `{spacing.pip-size}` at `{spacing.pip-pitch}`, vertical (Shapes; sonlm, 2026-12-10: hearts instead of squares). Full = the heart filled in the HP colour. Empty = the heart's 1 px outline in the empty colour. No alert recolour. The bottom pip empties first. A lost pip is drawn for 500 ms (30 ticks) as the cracked heart, the full heart with a 1 px zigzag gap down its middle. It shakes sideways for the first 400 ms, 50 ms a step: ±2 px for six steps (right first), ±1 px for two, then still for the last 100 ms; then it is the outline. The row never blinks and is never transparent: it is drawn whole at all times, under every setting (sonlm, 2026-12-10: "the healthbar shouldn't disappear for a moment ... Keep it constant"; until then the row blinked with the player through the invulnerability). The player's own sprite still blinks. The crack ends 100 ms before the invulnerability does, so a second hit never lands on a pip that is still cracked. sonlm at the Story 1.25 look (2026-12-09): the first build's 200 ms and ±1 px "barely shakes"; this is the stronger of the options offered. |
| Ember counter | Two rows. Held: a flickering amber icon and `+N` in amber. Carried: a solid icon (no flicker) and the count in the HP colour. Two layouts, picked by the pixel scale the view is drawn at (Gutter HUD coordinates; sonlm, 2026-12-10). At ×3 and larger, side by side: each 5 × 5 icon left of its count in `{typography.hud-value}`. At ×2 and smaller, stacked: each row is the ember grid drawn ×2 with its count under it in `{typography.hud-value-large}`, both centred in the gutter (sonlm, 2026-12-09: at 8 px the carried count could not be read at Deck size, and a 16 px count beside an 8 px one looked wrong). In the stacked block a count wider than `{spacing.gutter-usable}` at 16 px (a held or a carried count of 100,000 or more) is drawn in `{typography.hud-value}` with its cap top on the same y; that rule is the agent's default and a stopgap (8 px is what could not be read; a short form such as `12.3k` is Story 5.16's to choose, ledger). No alert recolour. Deposited embers never show here. The flicker is shape, never brightness: on its second frame the ember's top edge is one cell wide instead of three, two grid cells fewer (Shapes; 2 px side by side, 8 px stacked), and the frame changes at most every 20 ticks (3 changes per second), only while embers are held; under reduce flashing the ember is still. At zero the rows stay: `+0` with a still ember, and `0` (sonlm, 2026-12-03; kept at the look of 2026-12-10, where sonlm left it to the agent). Three frames were tried at sonlm's looks of 2026-12-10: one cell fewer went unnoticed ("What is dot flicker."), four cells fewer (a pointed top) was seen but "a little distracting", and sonlm then picked the smaller one between them, two cells. The rate never changed: 3 changes a second is the cap. An emptied row's outline (Death card) keeps the same clock: it comes or goes no sooner than 20 ticks after the icon's last change, whatever that was, both rows together. So after a restart at the earliest moment the outlines stay 14 ticks into the next life, and under reduced motion (no count) they can come up to 19 ticks after the death; a number never waits (sonlm at the code review of Story 1.29, 2026-12-22: without it the held icon changed four times inside one second, measured). Banked embers fly in (Story 1.26; sonlm, 2026-12-10: at once, with the popup): up to 5 embers, each the 5 × 5 grid at ×1 in amber, leave the bank's place on screen 3 ticks apart and take 18 ticks each to the carried icon, slow then fast, on whole pixels; each carries an equal share and the last one the remainder. The held row is true at once (`+0`); the carried row is the only number that waits: it shows the carried count less what is still in the air, so it counts up as they land and is right 30 ticks after the bank at the latest. A recovered Ember Cache flies the same way from the cache, with no text. A rest's deposit and a new life end a flight at once with the true count; a death ends it too, and the count then runs from the number that was on screen (Death card). Under reduced motion nothing flies and the count is right at once. A hit that breaks the chain and a Flare Toss move both rows in the same frame, with no flight. The flight's numbers were kept at Story 1.26's laptop look (sonlm, 2026-12-10). |
| Chain number | Large amber digits centred in the right gutter, drawn from pixel grids (Typography); the label colour at 0, where it stays (a value never hides). The `0` was in the empty colour until sonlm's pick at Story 1.26's laptop look, 2026-12-10 (at Deck size the dimmer `0` was hard to see: Story 1.18). No alert recolour. Sizes and pop in Typography. A drop (a Flare Toss, the chain's end) shows the new count at once, at a smaller size when it crosses a step, with no pop. At the 20-link cap a further hit does not pop it. |
| Chain meter | 20 vertical segments of 12 × 6 at 9 px pitch, filling bottom to top to the cap. Filled = amber; empty = 1 px outline in the empty colour. Links stay lit during cling. When links go: a safe end (a landing, a Snuff, a cling timeout, a room exit) empties it at once; a Flare Toss turns the spent segments to outlines at once; a hit that breaks the chain, and a death, leave outlines at once and draw the lit segments again falling and fading for 300 ms (18 ticks): at tick t each is t² / 12 px lower (whole px: 0, 3, 12 and 24 px at t 0, 6, 12, 17) at alpha 1 − t / 18. The alpha only falls, so nothing brightens. A new chain during a fall lights its segments under the falling ones, and a safe end of that new chain leaves the fall running to its own end (code review of Story 1.26). The fall was kept at Story 1.26's laptop look (sonlm, 2026-12-10). |
| Cling grace bar | A 2 px vertical bar left of the meter, shown only while clinging with a chain of 1 link or more (at chain 0 there is nothing to lose, so nothing shows). It shows the grace that is left and drains top-down while the cling lasts: the grace is 1.0 s per chain, refilled by a landing or a pogo hit and not by a new cling, so a second cling on the same chain starts below full. Height and place in Gutter HUD coordinates. It stands still in a pause and a hitstop, as the grace does. It uses the HP colour so it reads apart from the amber links. [ASSUMPTION — default, review] |
| Flare notch | 3 × 6 mark in the label colour, 2 px right of segment 2. |
| Flare cost hatch | Diagonal hatch on the lit segments a toss would take (the top half of the lit stack, rounding per GDD Flare Toss). Shown while a lurker stirs (on screen or off), telegraphs or hunts, and the chain is ≥ 2 (log 2026-11-11; the telegraph added in Story 1.27, since the toss is weighed there). It has a hold of its own: it stays for 400 ms from the last tick a lurker was a threat (24 ticks, that tick included), so it does not drop out and come back while a lurker's `stir` catches up after a cut telegraph or a hunt that ended, and it appears at most 3 times a second whatever a predator does (sonlm at Story 1.27's code review, 2026-12-22; until then it followed the alert frame's minimum and was measured gone for 4 to 14 ticks, then back). It still goes at once when the chain falls under 2, and in a new room. The hatch is 1 px lines from top-left to bottom-right every `{spacing.hatch-pitch}`, in the zone gutter colour over the amber fill (Shapes): the colour and the pitch are sonlm's pick at Story 1.27's art sheet, 2026-12-16. Falling segments of a broken chain are never hatched. At Story 1.27's laptop look (2026-12-17) sonlm saw the hatch and did not know what it meant ("Saw them, unclear"), and kept it as drawn: the room that teaches Flare Toss (S2 Scaffold Drop, Story 4.10) teaches the hatch with it. |
| Cling cue | A `{spacing.cling-cue-width}` × `{spacing.cling-cue-height}` vertical bar beside the player, on the side away from the wall, in the HP colour with the text outline (the zone surface colour on 4 sides, no corners). It drains top-down in step with the grace bar: its fill is 8 px times the fraction of the grace left, rounded up. Shown only while clinging with a chain of 1 link or more and grace left; it is not a light, and it is drawn unshaded so it reads in the dark. [ASSUMPTION — default, review] |
| Alert frame | A 1 px predator-red border on both gutters that pulses at 2 Hz or slower: its alpha moves between 1.0 and 0.4 as a sine at 2 Hz. It appears at full strength, and the pulse counts from that tick and never restarts while the frame shows, so overlapping telegraphs are one frame. It shows for the telegraph and at least 400 ms (24 ticks). It uses shape (a border where there was none), motion (the pulse) and colour, and it never stands alone: a telegraph only runs while the lurker is in the play area, where its own eyes open. The alert eye that showed with it in the right gutter was removed (sonlm, 2026-12-17, Story 1.27's laptop look: "I don't think normal players notice it"; "Remove it"). Under reduce flashing it stays solid with no pulse (log 2026-11-11). sonlm kept the pulse at Story 1.27's laptop look, 2026-12-17 ("A. Ok"). The 400 ms was left as is there ("Fine, leave it"): not tried by hand, the tests hold it, and Story 1.30 reviews it. |
| Off-screen edge cue | A small half-open predator-red eye at the play-area edge, level with a lurker that stirs off screen, that opens wider as it stirs. Nothing is drawn for a lurker on screen or one that does not stir. It uses the eye art in Shapes (log 2026-11-11) and sits on the play-area side of the gutter rule. Its picture (none, half-open, open) changes at most once per 350 ms; its height follows the lurker. A red glow goes with it, always: a 2 px strip between the gutter and the eye (Shapes; variant A, sonlm's pick at Story 1.27's art sheet, 2026-12-16). The strip's core moves between the zone's glow floor (Colors) and full predator red at 2 Hz, and is steady at full red under reduce flashing; its tails are predator red at 50%. Position in Layout & Spacing. |
| Glyph prompt | A keycap: a `{spacing.glyph-size}` square with a 1 px outline and an 8 px label in the HP colour, filled with the zone surface colour as a backing, so it needs no text outline. Long keys (Esc, Enter, Space) widen to fit the label plus 4 px, up to `{spacing.glyph-max-width}`. Arrows are 5 × 5 arrow icons. Gamepad face buttons use the same box with the corner pixels removed and a generic letter (A, B, X, Y); sticks and d-pad use 5 × 5 direction icons. No brand colours. [ASSUMPTION — default, review] |
| Bank popup | Amber text `x{links} +{embers}` (e.g. "x12 +24"; string key `POPUP_BANK`) above the player where a chain ends safely with embers held: a landing, a Snuff, a cling timeout, a room exit. Never over a hit (the popup over each hit was removed: sonlm, 2026-12-10; the chain number pops instead), and never for a hit that breaks the chain, a death or a Flare Toss. A bank on the very tick the player dies (a lethal touch on the landing tick) shows nothing of itself: no popup, no sparks, no flying embers; the embers did bank, and the death's cost takes them as carried ones (sonlm, 2026-12-10). At a room exit the popup and the sparks are not seen (they are the old room's) and the flying embers are the exit's cue (sonlm, 2026-12-10). The popup has no rate limit of its own: small text that only fades is no flash, and only ending the chain after every single hit brings it near three a second (sonlm, 2026-12-10). With the text outline. 8 px at every count; 10 px would scale the 8 px face by a fraction (Story 1.17 D7, sonlm 2026-11-21). Its cap bottom starts `{spacing.popup-lift}` above the player sprite's top, centred on the player, on whole pixels [ASSUMPTION — default, review]. It lives 600 ms: whole for the first 300 ms, fading over the last 300, rising 14 px meanwhile (not under reduced motion). With it, when the burst's 1/3 s gap allows (EXPERIENCE Game Feel & Juice): 12 sparks for 300 ms and a 32 px amber bloom that starts at 50% alpha and fades over the same 300 ms; under reduce flashing 6 sparks at half alpha and no bloom. A kill on the landing tick takes the sparks and the bank has none. |
| Speech box | Bottom of the 360 px play area, name tag, one line at a time, no portraits, body-line type. [OPEN] Frame, height and name-tag style. |
| Shop list | Menu items and the ember cursor, with the deposited total and prices. [OPEN] Layout. |
| Menu item | `{typography.menu-item}`, rows at `{spacing.menu-row-pitch}`, text x `{spacing.menu-text-x}`. Selected = HP colour, idle = label colour. No glow. |
| Ember cursor | 5 × 5 amber ember, `{spacing.cursor-gap}` left of the selected item's text, flickering by 1 px. |
| Tab | Labels at `{spacing.tab-pitch}` pitch. Active = HP colour with a 1 px underline; idle = label colour. A full-width 1 px rule sits below as a divider. Tabs that have not landed are hidden, in Pause as in Options (log 2026-11-11). [Mock](mockups/key-pause-options.html). |
| Bank summary | Label left in the label colour, value right in the HP colour, held value in amber, rows at `{spacing.summary-row-pitch}`, with a 1 px divider between bank and stats. No heading. Positions in Menu positions. |
| Controls reference | Two columns: the action in the label colour and the binding glyph in the HP colour, body-line type, rows at `{spacing.controls-row-pitch}` (log 2026-11-11). Glyph art as Glyph prompt. |
| Pause note | The save-failure explanation: body-line text in the HP colour under the Pause tab items, no icon. [ASSUMPTION — default, review] |
| Options control | Menu items with the value right-aligned at x `{spacing.value-right}`. Toggle: a `{spacing.toggle-box}` box plus "On" / "Off"; On = filled in the HP colour, Off = 1 px outline in the empty colour. Slider: 10 segments of `{spacing.slider-segment-width}` × `{spacing.slider-segment-height}` at `{spacing.slider-pitch}` (49 px), filled = HP colour, empty = outlines, with the value number to the right. Choice list: value text between 3 × 5 arrows in the label colour; an arrow hides at the end of the list. On/Off and choice text use the label colour, and the HP colour on the selected row. [ASSUMPTION — default, review] [Mock](mockups/key-pause-options.html). |
| Confirm step | Replaces the current menu's items in place, with no box and no stacking: one body-line question in the HP colour, then No / Yes as menu items, No selected by default. Used by Quit, slot overwrite and slot delete. [ASSUMPTION — default, review] |
| Menu screen | Surface fill of the current zone. Outside play (title, Options from the title, slot picker, credits, click-to-play gate) it uses Dusk, the game's opening zone. [ASSUMPTION — default, review] |
| Title screen | Logo over a dark, slowly scrolling live shaft; menu items with the ember cursor; no gutters [ASSUMPTION — default, review]. [OPEN] Logo art. [Mock](mockups/key-title-slots.html). |
| Click-to-play gate | One line of body text in the HP colour on the menu surface, centred, no gutters. When the window is below ×2 it adds a fullscreen suggestion as a second body line in the label colour. [ASSUMPTION — default, review] for placement and the suggestion colour. [Mock](mockups/key-web-gate.html). |
| Difficulty step | Three menu items plus one body-line text block on death cost. |
| Death card | The play area dims to the zone surface at 70%. The death line (cause and tip) is centred in the 360 px play area, `{spacing.death-text-width}` wide, in body-line type with the text outline: cause in the HP colour, tip in the label colour. The tier line is a third body line under the tip, in the label colour (log 2026-11-11); copy per tier is in EXPERIENCE State Patterns. On Normal it shows only when the death left embers below (sonlm, 2026-12-22). On any tier, the "cache gone" line comes last when the death destroyed an earlier cache (sonlm, 2026-11-26). A row that does not apply is left out and the block centres again. The dim and the text fade in together over 200 ms. No button prompt is shown. When the next life starts, the card's text goes and the dark over the play area opens as a circle from the diver: whole pixels, a hard edge, 24 px at first, over the whole play area after 500 ms, slow then fast (Story 1.29; sonlm, 2026-12-22). The dark outside the circle is the zone surface at 90%, a step darker than the card's dim (the agent's number, picked from renders at 70, 90 and 100% and kept at sonlm's second look); the circle follows the diver, who can move at once. Under reduced motion there is no circle: the whole play area fades in from that dark over the same 500 ms. Ember losses show in the left gutter (log 2026-11-11): from the numbers that were on screen, the held and carried rows count to their new values over 500 ms, and a row that lost everything then shows its icon as an outline (Shapes) until the next life, on the ember counter's own clock (Ember counter: one change of an icon per 20 ticks). Under reduced motion the numbers show at once, and the outlines with them when that clock allows. A held row at zero shows `+0`; on Easy its icon stays solid and still. [ASSUMPTION — default, review] for the dim, colours, width, the `+0` row and the tier-line colour. [Mock](mockups/key-death-card.html): its rows carry the words as built since the code review of 1.29; it draws no reveal. |
| Station menu | Replaces the play area only. The gutters stay, so the healed HP shows. Surface fill; the deposited total from the bank summary at the top, then Descend / Fast travel / Leave with the ember cursor. The Fast travel list replaces the items in place. Text sits at x `{spacing.station-text-x}` so the cursor stays out of the gutter. [ASSUMPTION — default, review] [Mock](mockups/key-station-menu.html). |
| Map tab | Room boxes with doors. Unvisited rooms that the Cartographer reveals are dotted outlines. Icons for stations, anchors, Ember Cache, chain gates. [OPEN] Room colours and icon art. |
| Journal tab | Entries in body-line type; new entries carry a "new" mark. [OPEN] Entry layout and mark art. |
| Guild records board | [OPEN] In-world board or menu panel. |
| Slot picker | 3 rows at `{spacing.slot-row-pitch}`. Line 1 is "Slot N" as a menu item. Line 2, in body-line type and the label colour, gives depth · best chain · play time · difficulty, e.g. "Depth S3 · Best chain 17 · 2:14 · Normal" (play time h:mm). An empty slot shows line 1 only, in the label colour (copy in EXPERIENCE Component Patterns). [ASSUMPTION — default, review] for colours and the details format. [Mock](mockups/key-title-slots.html). |
| Credits screen | Body-line text on the menu surface, including the AI disclosure line. |
| Autosave icon | A 7 × 7 lantern (Shapes) in the HP colour at the bottom of the left gutter (Layout & Spacing). On a failed save it becomes the crossed lantern, and the field note "Not saved" shows at the bottom-left of the play area (log 2026-11-11). The cross and the note use the HP colour. [ASSUMPTION — default, review] for art, position and colour. [Mock](mockups/key-hud.html). |
| Large HUD | The large HUD layout in Layout & Spacing. |

## Do's and Don'ts

- Do keep amber for the player's light and red for predators. Nothing else uses them.
- Do take every other UI colour from the active zone's role tokens.
- Do meet 4.5:1 for text and 3:1 for UI shapes against the gutter and the play area. Add a UI-only override when a zone misses.
- Do keep every HUD element inside the gutters. Only these cover the play area: in-world UI (glyph prompts, the cling cue, the off-screen edge cue, the bank popup, the banked embers on their way to the left gutter, the "Not saved" note), the speech box, the death card and the station menu.
- Do draw empty states as outlines.
- Do snap everything to whole pixels and scale by whole numbers only.
- Don't add gradients, rounded corners or shadows to the UI. The only glow is the off-screen edge cue, which the GDD requires.
- Don't recolour HUD values for alerts. The alert is the gutter frame.
- Don't flash the HUD. The alert frame pulses at 2 Hz or slower and nothing exceeds 3 flashes per second; reduce flashing makes it steady (EXPERIENCE.md Game Feel & Juice). The HP pips never blink (sonlm, 2026-12-10).
- Don't use colour as the only signal. Alert, empty, held, cost (hatch) and save-failed (cross) states also change shape or motion.
- Don't put text in the gutters, except numbers.
- Don't show a completion percentage anywhere (GDD Exploration Rewards).
- Don't bake text into sprites.
