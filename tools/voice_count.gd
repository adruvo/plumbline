class_name VoiceCount
extends RefCounted
## Counts on a tour what MineVoice says: how many messages, how long the tips stood, and the
## busiest minute. See docs/voice.md.

var _voice: MineVoice
var _ways: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var _tips: PackedFloat32Array = PackedFloat32Array()
var _short: PackedStringArray = PackedStringArray()
var _busiest: int = 0
var _said: Dictionary[String, int] = {}


## Call as often as you like: it notices when another mine is being played.
func listen(game: Game) -> void:
	_busiest = maxi(_busiest, game.voice.count())
	if game.voice == _voice:
		return
	_voice = game.voice
	_voice.spoken.connect(_on_spoken)


func cut_short() -> int:
	return _short.size()


func busiest() -> int:
	return _busiest


func report(seconds: float) -> String:
	var all: int = 0
	for many: int in _ways:
		all += many
	var words: PackedStringArray = PackedStringArray()
	for text: String in _said:
		words.append("%dx %s" % [_said[text], text])
	return (
		(
			"%d messages in %.1f minutes (%d tips, %d plates, %d words, %d toasts, %d of the keeper), "
			% [all, seconds / 60.0, _ways[0], _ways[1], _ways[2], _ways[3], _ways[4]]
		)
		+ (
			"busiest minute %d, tips under 3 seconds: %d of %d %s\n%s"
			% [_busiest, _short.size(), _tips.size(), ", ".join(_short), "\n".join(words)]
		)
	)


func _on_spoken(way: MineVoice.Way, text: String, seconds: float) -> void:
	_ways[way] += 1
	_said[text] = _said.get(text, 0) + 1
	if way != MineVoice.Way.TIP:
		return
	_tips.append(seconds)
	if seconds < MineVoice.TOLD:
		_short.append("%.1f %s" % [seconds, text])
