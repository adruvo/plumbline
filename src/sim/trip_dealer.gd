class_name TripDealer
extends RefCounted
## Deals what a trip has while the miner stands at a winch: the five openings of a new player one
## after the other, and from the sixth trip on one tale of TaleTable, what else lies on the way, and
## two slips of JobTable for the board. Every tale is dealt once before any comes again, a kind of
## job nobody had before one that is known. Static functions on a MineSim: MineSim.tales and
## MineSim.board hold what was dealt.

const TALE_SALT: int = 0x7A1E
const REST_SALT: int = 49979687
const OPENING_SALT: int = 0x51F1
const JOB_SALT: int = 0x10B5
## Rows over the end of the cable in which a room may lie, and tiles beside the way down.
const NEAR_END: int = 16
const GAPS: Vector2i = Vector2i(2, 6)
## The same for the openings: near the end of what may be a short cable.
const OPENING_ROWS: Vector2i = Vector2i(7, 40)
const OPENING_GAPS: Vector2i = Vector2i(2, 5)
const OPENING_END: int = 6
## Row the cable has to reach before the tales of the shale are told.
const SHALE_REACH: int = 40
## Row it has to reach from the surface before there is work for him down there.
const JOB_REACH: int = 56
## Chance of a tale once all of a layer are told.
const AGAIN_CHANCE: float = 0.75
## Chance that the job which fits anywhere waits behind all others he knows.
const COMMON_LAST: float = 0.6


## A mine of a career: this miner has made these openings, heard these tales and had these jobs.
static func begin(sim: MineSim, profile: Profile) -> void:
	join(sim, profile)
	StakeRules.lay(sim, profile)
	var made: int = clampi(profile.first_dives, 0, TaleTable.OPENINGS)
	sim.tales.opening = made if made < TaleTable.OPENINGS else MineTales.NO_OPENING
	next(sim)
	if made >= TaleTable.OPENINGS:
		RigLodes.open(sim, profile.deepest_layer)
	JourneyTries.go_on(sim)


## A mine that was begun before there were any tales goes on with them from the next trip.
static func join(sim: MineSim, profile: Profile) -> void:
	var tales: MineTales = sim.tales
	tales.open = true
	tales.deeper = EndlessRules.runs(sim)
	# In another mine he does not start to look all over again.
	for tale: int in TaleTable.FIRST:
		if profile.tales_told.has(tale) and not profile.tales_known.has(tale):
			tales.waited = 1
	_add_all(tales.told, profile.tales_told)
	_add_all(tales.known, profile.tales_known)
	_add_all(sim.board.known, profile.jobs_known)


static func _add_all(to: PackedInt32Array, from: PackedInt32Array) -> void:
	for one: int in from:
		if not to.has(one):
			to.append(one)


## The miner is back at a winch: how the trip ended, and what the next one brings.
static func next(sim: MineSim) -> void:
	open_trip(sim)
	while is_busy(sim):
		go_on(sim)


## The same with only what the keeper speaks of. The rest comes bit by bit, one a tick, see
## MineSim.step: a place for a room can take a few milliseconds to find.
static func open_trip(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if tales.opening < TaleTable.OPENINGS:
		if sim.anchor.y < MineWorld.LAYER3_ROW:
			_lay_opening(sim)
		return
	if not tales.open:
		return
	tales.close(sim)
	_deal(sim)
	_shuffle_slips(sim)


## Something nobody has met before, in ground nobody has seen, as deep as his cable goes.
static func _lay_opening(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	var kind: int = TaleTable.room_of(tales.opening)
	if kind >= 0:
		var rng: SimRng = SimRng.new(sim.world.seed_value ^ (OPENING_SALT * (tales.opening + 1)))
		var rows: Vector2i = OPENING_ROWS
		if sim.anchor != MineSim.ANCHOR:
			rows = TaleTable.ROWS[1]
		var at: Vector2i = LateRoom.spot(
			sim, RoomTable.size(kind), rng, rows, OPENING_GAPS, OPENING_END
		)
		if at.x >= 0:
			LateRoom.build(sim, kind, at)
	tales.opening += 1


## True on the trip that brings this opening, until it was met.
static func opens(sim: MineSim, tale: int) -> bool:
	return sim.tales.opening == tale + 1 and not sim.tally.has(TaleTable.met_key(tale))


## Openings made so far, for the profile: one that has not shown its thing comes again.
static func openings_made(sim: MineSim) -> int:
	var opening: int = sim.tales.opening
	if opening <= 0 or opening > TaleTable.OPENINGS:
		return 0
	return opening if sim.tally.has(TaleTable.met_key(opening - 1)) else opening - 1


## The profile keeps what was made, told and met, and that the man behind the rock is up. What he
## heard at the winch before he left for another mine is told again there.
static func note(profile: Profile, sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	profile.first_dives = maxi(profile.first_dives, openings_made(sim))
	profile.rescued = profile.rescued or sim.tally.has("rescued")
	for tale: int in tales.told:
		var ahead: bool = (tale == tales.now and tales.is_new) or tales.unheard.has(tale)
		var waits: bool = ahead and sim.away == 0 and not tales.known.has(tale)
		if not waits and not profile.tales_told.has(tale):
			profile.tales_told.append(tale)
	TaleRules.keep_tools(profile, sim)
	_add_all(profile.tales_known, tales.known)
	var jobs: PackedInt32Array = sim.board.known.duplicate()
	if not jobs.is_empty():
		_add_all(jobs, profile.jobs_known)
		# The one he took last stays at the end, see _shuffle_slips.
		jobs.remove_at(jobs.find(sim.board.known[-1]))
		jobs.append(sim.board.known[-1])
		profile.jobs_known = jobs


## The layer he digs in from this winch, as far as his cable goes: 1 to 5.
static func layer_of_trip(sim: MineSim) -> int:
	if sim.anchor != MineSim.ANCHOR:
		return MineWorld.layer_of(sim.anchor.y)
	return 2 if int(MineCable.limit(sim)) >= SHALE_REACH else 1


## Through the bottom into the next round: he takes along what he knows, and what he was told
## up there is over.
static func fall(from: MineSim, to: MineSim) -> void:
	to.tales.restore(from.tales.save())
	to.board.known = from.board.known.duplicate()
	next(to)


## He begins at a lower winch: what was laid out at the surface is for another time.
static func move(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if tales.trip == 0:
		return
	RigLodes.open(sim, sim.deepest_layer)
	var waiting: PackedInt32Array = tales.unheard.duplicate()
	if tales.is_new:
		waiting.append(tales.now)
	for tale: int in waiting:
		if not tales.known.has(tale):
			tales.told.remove_at(tales.told.find(tale))
	tales.close(sim)
	tales.last = TaleTable.NONE
	tales.trip = 1
	_deal(sim)
	_shuffle_slips(sim)


static func _deal(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	var layer: int = layer_of_trip(sim)
	_lose_patience(sim, layer)
	var salt: int = (TALE_SALT * (tales.told.size() + 1)) ^ (tales.trip * 7919)
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ salt)
	tales.is_new = false
	for tale: int in _deck(sim, layer, rng):
		if not _waits_already(sim, tale) and not TaleRules.lay_out(sim, tale, layer, rng):
			continue
		tales.now = tale
		tales.is_new = not tales.told.has(tale)
		if tales.is_new:
			tales.told.append(tale)
		break
	tales.owes = true


## What he may come across besides, and what hunts there.
static func _deal_the_rest(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	tales.owes = false
	var layer: int = layer_of_trip(sim)
	var salt: int = (REST_SALT * (tales.told.size() + 1)) ^ (tales.trip * 7919)
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ salt)
	_deal_more(sim, layer, rng)
	HunterPack.deal(sim, layer, rng)


## Nobody goes without a tool because he dug past it: after two trips in vain the keeper has it.
static func _lose_patience(sim: MineSim, layer: int) -> void:
	var tales: MineTales = sim.tales
	tales.gift = TaleTable.NONE
	for tale: int in TaleTable.FIRST:
		if not TaleRules.is_due(sim, tale, layer):
			continue
		tales.waited += 1
		if tales.waited > TaleTable.PATIENCE:
			tales.waited = 0
			tales.gift = tale
			if not tales.told.has(tale):
				tales.told.append(tale)
			tales.known.append(tale)
			TaleRules.keep_found(sim)
			sim.emit(MineSim.Ev.ITEM, sim.cell, TaleRules.item_of(tale))
		return
	tales.waited = 0


## Rooms, people and hunters he may come across besides. The keeper keeps them to himself:
## their light is seen through the rock.
static func _deal_more(sim: MineSim, layer: int, rng: SimRng) -> void:
	var tales: MineTales = sim.tales
	var place: Vector2i = tales.spot
	var clock: int = tales.left
	for tale: int in _deck(sim, layer, rng, true):
		if tales.more.size() >= TaleTable.MORE[layer - 1]:
			break
		# What runs on the clock of the trip has it for itself.
		var alone: bool = GroundRules.TIMED.has(tale)
		var second: bool = TaleTable.is_hunter(tale) and tales.hunter.mood != MineHunter.Mood.NONE
		if tale == tales.now or alone or second:
			continue
		if not _waits_already(sim, tale) and not TaleRules.lay_out(sim, tale, layer, rng):
			continue
		tales.more.append(tale)
		if not tales.told.has(tale):
			tales.told.append(tale)
			tales.unheard.append(tale)
	tales.spot = place
	tales.left = clock


## A room of an earlier trip that nobody has looked into yet and that this cable reaches.
static func _waits_already(sim: MineSim, tale: int) -> bool:
	var kind: int = TaleTable.room_of(tale)
	if kind < 0 or sim.tales.known.has(tale):
		return false
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	for room: Vector4i in sim.rooms:
		var middle: Vector2i = Vector2i(room.y, room.z) + RoomTable.size(room.x) / 2
		if room.x != kind or room.w != 0 or middle.y < rows.x or middle.y > rows.y:
			continue
		if LateRoom.is_in_reach(sim, middle):
			sim.tales.spot = middle
			return true
	return false


## What may be dealt from this winch, in order: first what was never told, then what he went
## past, then what may come again. only_new leaves the last ones out.
static func _deck(
	sim: MineSim, layer: int, rng: SimRng, only_new: bool = false
) -> PackedInt32Array:
	var tales: MineTales = sim.tales
	var fresh: PackedInt32Array = PackedInt32Array()
	var past: Array[int] = []
	var old: Array[int] = []
	var beast: int = TaleTable.NONE
	for tale: int in range(TaleTable.OPENINGS, TaleTable.COUNT):
		var home: int = TaleTable.layer_of(tale)
		var fits: bool = home == layer or (layer == 2 and home == 1)
		# Under the heart everybody from above may turn up.
		fits = fits or (tales.deeper and home > 1 and home < layer)
		if TaleTable.FIRST.has(tale):
			# He hears of a tool until he has it.
			if TaleRules.is_due(sim, tale, layer):
				fresh.insert(0, tale)
			continue
		if fits and home == 1 and sim.anchor != MineSim.ANCHOR:
			# From the landing nobody goes up into the soil again, but what lives there comes down.
			fits = TaleTable.is_hunter(tale)
		if fits and not tales.told.has(tale):
			if home == layer and TaleTable.is_hunter(tale):
				beast = tale
			else:
				fresh.append(tale)
		elif tale == tales.last:
			continue
		elif fits and not tales.known.has(tale):
			past.append(tale)
		elif fits and (tales.deeper or TaleTable.comes_again(tale)):
			old.append(tale)
	if beast != TaleTable.NONE:
		# What hunts in a layer is met soon after he comes there, right after the tools.
		var tools: int = 0
		while tools < fresh.size() and TaleTable.FIRST.has(fresh[tools]):
			tools += 1
		fresh.insert(tools, beast)
	rng.shuffle(past)
	fresh.append_array(PackedInt32Array(past))
	if not tales.deeper and (only_new or (fresh.is_empty() and not rng.chance(AGAIN_CHANCE))):
		return fresh
	rng.shuffle(old)
	fresh.append_array(PackedInt32Array(old))
	return fresh


## The kinds for the board in the order they are tried: one nobody has had yet first, never the
## one he took last, and not the pair he just saw as long as there are others.
static func _shuffle_slips(sim: MineSim) -> void:
	var board: JobBoard = sim.board
	if board.built and board.job() != null:
		# He came in at another winch and is still on his way with it.
		return
	var layer: int = _job_layer(sim)
	var rng: SimRng = _job_rng(sim, JobTable.COUNT)
	var before: PackedInt32Array = board.kinds()
	board.clear()
	var fresh: Array[int] = []
	var known: Array[int] = []
	var again: Array[int] = []
	# Kinds that wait for a deeper layer: only when there is no second slip without them.
	var early: Array[int] = []
	var just_had: int = board.last
	if sim.dives == 0 and not board.known.is_empty():
		# Another mine: the job he went down with before is the last of those he knows.
		just_had = board.known[-1]
	for kind: int in JobTable.COUNT:
		if kind == just_had or not JobTable.fits(kind, layer) or not JobRules.is_due(sim, kind):
			continue
		if not JobRules.is_open(sim, kind, layer):
			if JobTable.LAYERS.has(kind):
				early.append(kind)
			continue
		if before.has(kind):
			again.append(kind)
		elif board.known.has(kind):
			known.append(kind)
		else:
			fresh.append(kind)
	rng.shuffle(fresh)
	rng.shuffle(known)
	if rng.chance(COMMON_LAST):
		# It fits into every mine, so it would hang there on half of all trips.
		if known.has(JobTable.Kind.PLUMB):
			known.erase(JobTable.Kind.PLUMB)
			known.append(JobTable.Kind.PLUMB)
	rng.shuffle(again)
	# One new kind a trip: the other slip is something he has done before, if there is anything.
	rng.shuffle(early)
	if early.has(JobTable.Kind.DARK):
		# It needs no place, so it would always be the one that fits.
		early.erase(JobTable.Kind.DARK)
		early.append(JobTable.Kind.DARK)
	board.deck = PackedInt32Array(fresh.slice(0, 1) + known + again + fresh.slice(1) + early)


## Something of the next trip is not laid out yet.
static func is_busy(sim: MineSim) -> bool:
	return sim.tales.owes or sim.rigging.behind or not sim.board.deck.is_empty()


static func go_on(sim: MineSim) -> void:
	if sim.tales.owes:
		_deal_the_rest(sim)
	elif sim.rigging.behind:
		# Before the slips: a job looks for its place around what lies there by now.
		sim.rigging.behind = false
		RigFinds.next(sim)
	else:
		hang(sim)


## Tries the next kind of the deck: the slip is on the board when this mine has a place for it.
static func hang(sim: MineSim) -> void:
	var board: JobBoard = sim.board
	var kind: int = board.deck[0]
	board.deck.remove_at(0)
	var rng: SimRng = _job_rng(sim, kind)
	var slip: JobSlip = JobPlaces.prepare(sim, kind, _job_layer(sim), rng)
	if slip != null and not board.meets(slip):
		board.slips.append(slip)
	if board.slips.size() < JobTable.SLIPS:
		return
	board.deck.clear()
	if rng.chance(0.5):
		board.slips.reverse()


static func _job_layer(sim: MineSim) -> int:
	if sim.anchor == MineSim.ANCHOR and int(MineCable.limit(sim)) < JOB_REACH:
		return 1
	return layer_of_trip(sim)


static func _job_rng(sim: MineSim, kind: int) -> SimRng:
	var salt: int = JOB_SALT * (sim.tales.trip + 1) ^ (sim.tales.told.size() * 104729)
	return SimRng.new(sim.world.seed_value ^ salt ^ (kind * 15485863))
