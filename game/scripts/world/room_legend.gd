class_name RoomLegend
## The one definition of every room grid char (AR21, Story 1.5 D4). `docs/rooms.md` documents it.
## A new char is added to docs/rooms.md first, then here, then as a case in test_room_loader.gd.

const WALL := "#"
const EMPTY := "."
const SPAWN := "P"  ## the player's start; nothing is spawned for it (Room.entry_position(&"spawn"))
## A spike (Story 1.19): not solid, it sits on a floor (validate() wants something solid below it).
## RoomLoader draws art/spike.png there and records the cell in room.hazards; World polls it.
const SPIKE := "^"
## Tile chars that hurt on contact, each a known legend char (is_known() accepts them). A hazard is
## never a ledge, and the room sweep (Story 1.10) checks every hazard pit has a ledge or cling
## stretch within a 1.5 s fall above it.
const HAZARDS: Array[String] = [SPIKE]

## Chars that spawn an entity through Room.spawn(): `args` are set before add_child (AR23).
## `in_wall = true`: next to a wall or the room edge, the cell also gets a wall tile, so a lurker
## hiding in a wall leaves no hole in it (M1's rule, plus the edge for 1-tile walls, D5).
## `killable = true`: the player can kill it, so the build gives it `room_id` + `cell` and skips it
## once DiveState marks that cell killed (AR24). Lurkers can't be killed in E1.
## `persistent = true` (Story 1.24 D3): the cell needs an `obj=` line, and the build gives the node
## that id (ids are save data: an anchor's lit flag is its id). `kind` is the prefix the id must
## start with (AR26: `<kind>_<room short>_<n>`). `entry = true`: the id is also an entry of the room,
## a place a respawn or a rest puts the player (Room.entry_cell()), so the cell must be one a body
## can stand in. A gate or a hoard (E4) is persistent without being an entry.
const SPAWNS := {
	"c": {scene = preload("res://scenes/actors/crawler.tscn"), args = {hover = false}, killable = true},
	"h": {scene = preload("res://scenes/actors/crawler.tscn"), args = {hover = true}, killable = true},
	"L": {scene = preload("res://scenes/actors/lurker.tscn"), args = {}, in_wall = true},
	"A": {scene = preload("res://scenes/objects/lantern_anchor.tscn"), args = {}, persistent = true, entry = true, kind = "anchor"},
	"S": {scene = preload("res://scenes/objects/lift_station.tscn"), args = {}, persistent = true, entry = true, kind = "station"},
}


static func is_known(ch: String) -> bool:
	return ch == WALL or ch == EMPTY or ch == SPAWN or ch in HAZARDS or SPAWNS.has(ch)


static func is_in_wall(ch: String) -> bool:
	return SPAWNS.has(ch) and SPAWNS[ch].get("in_wall", false)


static func is_persistent(ch: String) -> bool:
	return SPAWNS.has(ch) and SPAWNS[ch].get("persistent", false)


static func is_entry(ch: String) -> bool:
	return SPAWNS.has(ch) and SPAWNS[ch].get("entry", false)


## The prefix a persistent kind's obj id starts with ("anchor", "station"); "" for a char with none.
static func kind_of(ch: String) -> String:
	return SPAWNS[ch].get("kind", "") if SPAWNS.has(ch) else ""
