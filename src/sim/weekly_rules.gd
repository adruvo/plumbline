class_name WeeklyRules
extends RefCounted
## The mines everybody gets. The weekly dig is one mine from Monday to Sunday (UTC). It
## starts in the Ember Hall with a lent kit. The cable and the shift change from week to
## week. The daily dig has the first two layers. Static.

## A cable with less than this share of the usual length.
const SHORT: float = 0.9
const SECONDS_PER_DAY: int = 86400
## 1970-01-01 was a Thursday: three days later the first whole week began.
const FIRST_MONDAY: int = -3
## Attempts the local list keeps per week.
const ROWS: int = 5


## Number of the week a moment lies in, counted from 1970.
static func week_of(unix_time: int) -> int:
	return floori(float(unix_time / SECONDS_PER_DAY - FIRST_MONDAY) / 7.0)


## Whole days until the next weekly mine.
static func days_left(unix_time: int) -> int:
	return 7 - posmod(unix_time / SECONDS_PER_DAY - FIRST_MONDAY, 7)


static func world_seed(week: int) -> int:
	return SimRng.seed_from_string("weekly-%d" % week)


static func cable(week: int) -> int:
	return posmod(week, CableTable.COUNT)


static func shift(week: int) -> int:
	return posmod(week, ShiftTable.COUNT)


static func nature(week: int) -> int:
	return posmod(week, NatureTable.COUNT)


static func board(week: int) -> String:
	return "%s_%d" % [GameConfig.LEADERBOARD_WEEKLY, week]


## The daily dig: the first two layers, fixed kit, the same mine for everybody that day.
static func start_daily(date: Dictionary) -> MineSim:
	var year: int = date["year"]
	var month: int = date["month"]
	var day: int = date["day"]
	var day_seed: int = SimRng.daily_seed(year, month, day)
	var kind: int = NatureTable.DAILY[(day + month) % NatureTable.DAILY.size()]
	var world: MineWorld = MineWorld.generate_charted(day_seed, kind)
	var sim: MineSim = MineSim.new(day_seed, UpgradeTable.DAILY_LEVELS, world)
	sim.goal_layer = DemoRules.goal_layer(true)
	return sim


static func daily_board(date: String) -> String:
	return "%s_%s" % [GameConfig.LEADERBOARD_DAILY, date]


static func start(week: int) -> MineSim:
	var world: MineWorld = MineWorld.generate_charted(world_seed(week), nature(week))
	var levels: Dictionary = UpgradeTable.WEEKLY_LEVELS.duplicate()
	# A short cable comes a size longer, else it ends above the next winch.
	if CableTable.LENGTH[cable(week)] < SHORT:
		levels[UpgradeTable.CABLE] += 1
	var sim: MineSim = MineSim.new(world_seed(week), levels, world, cable(week), shift(week))
	sim.begin_at_station()
	return sim
