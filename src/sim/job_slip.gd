class_name JobSlip
extends RefCounted
## One slip of the board: a job of JobTable with the places this mine has for it, and how far it
## is. See JobRules for what the numbers mean for every kind.

var kind: int = JobTable.Kind.PLUMB
var layer: int = 1
var pay: int = 0
## Corner of the room it needs, the place it is about, and the second one of a kind that has two.
var corner: Vector2i = Vector2i(-1, -1)
var spot: Vector2i = Vector2i(-1, -1)
var other: Vector2i = Vector2i(-1, -1)
var need: int = 1
var have: int = 0
## Ticks left of what runs out, and what they were.
var left: int = 0
var total: int = 0
## Something of it is under way: the rattle rings.
var runs: bool = false
## It cannot be done any more.
var lost: bool = false


func is_done() -> bool:
	return have >= need and not lost


func save() -> Dictionary:
	return {
		"kind": JobTable.id_of(kind),
		"layer": layer,
		"pay": pay,
		"corner": [corner.x, corner.y],
		"spot": [spot.x, spot.y],
		"other": [other.x, other.y],
		"need": need,
		"have": have,
		"left": left,
		"total": total,
		"runs": runs,
		"lost": lost,
	}


## Null for a kind nobody offers any more.
static func from(data: Dictionary) -> JobSlip:
	var slip: JobSlip = JobSlip.new()
	slip.kind = JobTable.find(str(data.get("kind", "")))
	if slip.kind < 0:
		return null
	var nowhere: Vector2i = Vector2i(-1, -1)
	slip.layer = clampi(Loose.whole(data.get("layer", 1)), 1, JobTable.PAY.size())
	slip.pay = maxi(Loose.whole(data.get("pay", 0)), 0)
	slip.corner = Loose.cell(data.get("corner", []), nowhere)
	slip.spot = Loose.cell(data.get("spot", []), nowhere)
	slip.other = Loose.cell(data.get("other", []), nowhere)
	slip.need = maxi(Loose.whole(data.get("need", 1)), 1)
	slip.have = maxi(Loose.whole(data.get("have", 0)), 0)
	slip.left = maxi(Loose.whole(data.get("left", 0)), 0)
	slip.total = maxi(Loose.whole(data.get("total", 0)), slip.left)
	slip.runs = data.get("runs", false) == true
	slip.lost = data.get("lost", false) == true
	return slip
