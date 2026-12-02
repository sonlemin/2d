class_name Crawler
extends CharacterBody2D
## Chain fuel. It takes `crawler_hp` hits, slash or pogo (experiment 2026-12-02, sonlm: "a bit
## tankier"; it was one). Walkers patrol a ledge and turn at walls and edges. Hoverers float in the
## open shaft, drifting side to side so a dive can string them together.

# Walk speed, gravity and the hover drift are Game.tuning keys (crawler_*, AR15).

## Per instance: the room build sets these before add_child (Room.spawn args, AR23).
var hover := false
## Identity for the killed-enemy rule (AR24): the room and grid cell it was built from. A crawler
## spawned any other way has none and is never remembered.
var room_id: StringName = &""
var cell := Vector2i(-1, -1)

## Hits left, set from `crawler_hp` in _ready(); public for tests. A rebuilt room builds it whole.
var hp := 1

## The squash a hit it survives starts from, and the dented pose it eases to and keeps: the enemy's
## own answer to a hit, since a hit inside the burst gap plays no sparks and this enemy does not
## vanish (sonlm's look, 2026-12-02: a quiet hit reads as a hit because the enemy disappears). Scale
## only, never brightness, so it needs no rate cap (Fx.EFFECTS `crawler_flinch`, NFR8).
const FLINCH_SCALE := Vector2(1.4, 0.5)
const DENTED_SCALE := Vector2(1.15, 0.7)
const RECOIL := 6.0  ## px the sprite jolts away from a hit it survives, eased back with the squash; the body does not move, so a walker stays on its ledge. Presentation, reviewed at the feel check.
const SPRITE_FOOT := 7.0  # px from the origin down to the feet drawn in the 16 px sprite (tools/sprites/crawler.txt, row 14)

var _flinch := 0.0  # s left of the flinch (game time, as the attack cooldown it is measured against)
var _guard := 0.0  # s left in which it cannot be hit again (game time)
var _hit_from := Vector2.INF  # where the last hit came from (hit_from()); INF: not told
var _recoil := Vector2.ZERO  # the sprite's offset from that hit, easing to zero
var _dir := -1.0
var _t := 0.0
var _home := Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite
@onready var _edge_ray: RayCast2D = $EdgeRay


func _ready() -> void:
	add_to_group("enemy")
	_home = position
	hp = maxi(int(Game.tuning.f(&"crawler_hp")), 1)
	reset_phase()


## Desync hoverers by position, not randomness: the abyss is hand-built and must play the same every time.
func reset_phase() -> void:
	_t = fposmod(_home.x * 0.37 + _home.y * 0.11, Game.tuning.f(&"crawler_hover_period"))


func _physics_process(delta: float) -> void:
	var t := Game.tuning
	_flinch = maxf(_flinch - delta, 0.0)
	_guard = maxf(_guard - delta, 0.0)
	_ease_pose()
	if hover:
		# A hoverer drifts on through a flinch: its place is a function of time alone, so the shaft
		# plays the same every time whatever was hit ("no randomness in level behaviour").
		_t += delta
		position.x = _home.x + sin(_t / t.f(&"crawler_hover_period") * TAU) * t.f(&"crawler_hover_drift")
		return
	velocity.y = minf(velocity.y + t.f(&"crawler_gravity") * delta, 400.0)
	_edge_ray.position.x = 7.0 * _dir
	if is_on_floor() and (is_on_wall() or not _edge_ray.is_colliding()):
		_dir = -_dir
		_edge_ray.position.x = 7.0 * _dir
	# A walker stands still through its flinch, so one that was hit never walks into the hitter
	# before the next swing can start (`crawler_flinch` is longer than `attack_cooldown`).
	velocity.x = 0.0 if flinching() else t.f(&"crawler_walk_speed") * _dir
	_sprite.flip_h = _dir > 0.0
	move_and_slide()


## The Health.CAUSES id its contact hurts with: walkers and hoverers have different avoidance tips on
## the death card (Story 1.28), so they are two causes on one damage row.
func contact_cause() -> StringName:
	return &"crawler_hoverer" if hover else &"crawler_walker"


## False through the flinch: the player's contact poll skips a crawler that was just hit, so a hit
## that lands with the two already touching (a late pogo press, a slash at arm's length) is never
## answered with contact damage before the next swing can start. Read on the same tick as the hit:
## the poll runs at the end of the Player's tick, after its swing.
func harmful() -> bool:
	return not flinching()


func flinching() -> bool:
	return _flinch > 0.0


## False for one attack cooldown after a hit it survived: a crawler takes one hit per cooldown,
## the pace of two swings that each hit on their first tick. Without it a hit late in a swing is
## followed by the next swing's a few ticks later (the cooldown runs from the swing's start), and
## whether a crawler died in one pass would hang on a swing phase the player cannot see (measured
## 2026-12-02: two counted hits on one hoverer 6 frames apart). The hitter asks before it hits; a
## swing that finds it guarded has not used its hit on it, and takes it on the tick the guard ends.
func hittable() -> bool:
	return _guard <= 0.0


## The hitter says where it stands, before take_hit(): the flinch recoils away from there and a
## husk is thrown that way. Its own method, since take_hit() is the one every hittable thing has.
func hit_from(pos: Vector2) -> void:
	_hit_from = pos


## The direction away from the last hit, or zero when the hitter did not say. A walker stands on a
## floor, so it is pushed along it and never into it: a slash comes from a body centre 6 px above
## the walker's.
func _away() -> Vector2:
	if _hit_from == Vector2.INF:
		return Vector2.ZERO
	var d := global_position - _hit_from
	return d.normalized() if hover else Vector2(signf(d.x), 0.0)


## One hit, slash or pogo. The last one kills; any other starts the flinch and the guard. The
## Player hits a body at most once per swing, so one swing is one hit however long it overlaps.
func take_hit() -> void:
	hp -= 1
	if hp <= 0:
		die()
		return
	_flinch = Game.tuning.f(&"crawler_flinch")
	_guard = Game.tuning.f(&"attack_cooldown")
	_sprite.scale = FLINCH_SCALE
	_recoil = _away() * RECOIL
	_place_sprite()


func die() -> void:
	if cell != Vector2i(-1, -1):
		Game.dive.mark_killed(room_id, cell)  # stays dead this dive, across deaths and room swaps
	# No sparks here: the hit's burst is the hitter's to play, since it is rate-capped (NFR8;
	# Player._process_swing(), Fx.burst_allowed()). The husk is motion, so every kill has it.
	Fx.husk(get_parent(), _sprite, _away())
	queue_free()


## Eases the sprite to its pose on the physics tick, one tick = 1/60 s of real time, as the player's
## pogo squash does, so the flinch shows through the hitstop. A crawler that was hit keeps the
## dented pose: the player can tell which one needs one more hit, by shape, never by colour.
func _ease_pose() -> void:
	var rest := DENTED_SCALE if hp < int(Game.tuning.f(&"crawler_hp")) else Vector2.ONE
	if _sprite.scale.is_equal_approx(rest) and _recoil == Vector2.ZERO:
		return
	var k := clampf(12.0 / Engine.physics_ticks_per_second, 0.0, 1.0)
	_sprite.scale = _sprite.scale.lerp(rest, k)
	_recoil = _recoil.lerp(Vector2.ZERO, k)
	if _recoil.length() < 0.25:
		_recoil = Vector2.ZERO
	_place_sprite()


## Scaling is about the sprite's centre: shifted down so the feet stay where they were, and a
## dented walker does not float over its ledge. The recoil is added on top.
func _place_sprite() -> void:
	_sprite.position = _recoil + Vector2(0.0, SPRITE_FOOT * (1.0 - _sprite.scale.y))
