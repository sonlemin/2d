extends RefCounted
## Ends a death's wait the way the death card does, for tests that need the next life and not the
## card (Story 1.29). It drives World's own command, so the 36-tick lock still holds. A test calls
## from the `physics_frame` signal, before the tick, so its respawn comes one frame after the
## earliest one a real press could get (37 measured, not 36).
## A helper, not a test: no test_ / smoke_ prefix, so the runner's glob never runs it.

const LOCK_LIMIT := 60  ## frames: the lock is 36; a World that never lets go fails the caller's check


## After the death: skips the wait as soon as World allows, then one frame, so the new life stands in
## its rebuilt room and has not ticked yet. False when no skip was accepted.
static func skip(world: World) -> bool:
	for i in LOCK_LIMIT:
		if world.skip_death():
			await world.get_tree().physics_frame
			return true
		await world.get_tree().physics_frame
	return false
