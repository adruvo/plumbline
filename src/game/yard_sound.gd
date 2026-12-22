class_name YardSound
extends Node
## What is heard in the yard: birds by day, crickets at night, rain when it rains. It fades as
## the camera goes down the shaft, where the air of the layers takes over (GameMood).

const SILENT_DB: float = -60.0
## How loud the loops are when nothing dims them, in the order of MineSounds.YARD.
const LOUD_DB: PackedFloat32Array = [-19.0, -21.0, -17.0]
## World units under the ground at which nothing of the yard is heard any more.
const REACH: float = 150.0
## Decibels per second.
const FADE: float = 40.0

var _players: Array[AudioStreamPlayer] = []


## Every frame. depth: how far the camera is under the ground, in world units.
func listen(delta: float, light: SkyHour, wet: float, depth: float) -> void:
	if _players.is_empty() and not _begin():
		return
	var near: float = clampf(1.0 - depth / REACH, 0.0, 1.0)
	var night: float = clampf(light.stars, 0.0, 1.0)
	var shares: PackedFloat32Array = [(1.0 - night) * (1.0 - wet), night * (1.0 - wet), wet]
	for loop: int in _players.size():
		var wanted: float = maxf(LOUD_DB[loop] + linear_to_db(shares[loop] * near), SILENT_DB)
		var player: AudioStreamPlayer = _players[loop]
		player.volume_db = move_toward(player.volume_db, wanted, delta * FADE)


## At launch the sounds are still being made. The yard is quiet until then, nobody waits.
func _begin() -> bool:
	if not MineSounds.is_yard_made():
		return false
	for loop: StringName in MineSounds.YARD:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = MineSounds.yard()[loop]
		player.bus = Settings.BUS_MUSIC
		player.volume_db = SILENT_DB
		add_child(player)
		player.play()
		_players.append(player)
	return true
