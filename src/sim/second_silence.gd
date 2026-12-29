class_name SecondSilence
extends JourneySecond
## Living, the Ear: the last lid wants both rows of the others, one after the other, and the heart
## does not knock them again. He has to have them in his head. Whoever errs hears them once more.

## Ticks between the end of the first row and the start of the second.
const JOINT: int = BeatRow.LONG

var is_done: bool = false


func kind() -> int:
	return Kind.SILENCE


func begin(_sim: MineSim, way: Journey) -> void:
	var ear: JourneyEar = way as JourneyEar
	ear.row.sides.clear()
	ear.row.gaps.clear()
	for lid: int in ear.lids.size() / 2:
		ear.row.sides.append_array(ear.lids[lid * 2])
		var gaps: PackedInt32Array = ear.lids[lid * 2 + 1].duplicate()
		if lid > 0 and not gaps.is_empty():
			gaps[0] = JOINT
		ear.row.gaps.append_array(gaps)
	ear.row.strict = true
	ear.row.ask()


func update(sim: MineSim, way: Journey) -> bool:
	var ear: JourneyEar = way as JourneyEar
	if sim.cell != ear.stand(number):
		ear.strike()
		return false
	if ear.row.many() == 0:
		return true
	match ear.play(sim, number):
		BeatRow.Out.RIGHT:
			is_done = true
		BeatRow.Out.WRONG:
			ear.row.again()
			_tell(sim, sim.cell, Journey.Second.FAILS)
	# Who cannot keep all of it in his head is let by after a part, and then the time counts no more.
	ear.row.strict = patience() > 0.5
	return is_done or ear.row.knocked.size() >= Journey.eased(sim, ear.row.many())


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	return (way as JourneyEar).hits(sim, number)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyEar).stand(number)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var ear: JourneyEar = way as JourneyEar
	return Vector2i.ZERO if ear.is_held() else JourneyEar.way_to(ear.row.answer())


func progress(way: Journey) -> Vector2i:
	var row: BeatRow = (way as JourneyEar).row
	return Vector2i(row.knocked.size(), row.many())
