class_name BalancePool
extends RefCounted
## Plays many bot careers at once for the balance reports: a career is plain data, so every
## one gets a thread of its own.


## Runs job(at) for 0 .. count - 1 on the worker threads and waits for all of them. The
## variable BALANCE_THREADS keeps it to fewer threads, for several reports side by side.
static func run(job: Callable, count: int) -> void:
	if count <= 0:
		return
	var threads: int = OS.get_environment("BALANCE_THREADS").to_int()
	var group: int = WorkerThreadPool.add_group_task(job, count, threads if threads > 0 else -1)
	WorkerThreadPool.wait_for_group_task_completion(group)


static func middle(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


static func mean(values: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for value: float in values:
		sum += value
	return sum / float(maxi(values.size(), 1))


## The purse at layers 2 to 5 and at the end, the mean of the careers that came there.
static func purse(careers: Array[Career]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for at: int in Career.LAYERS:
		var seen: PackedFloat32Array = PackedFloat32Array()
		for career: Career in careers:
			if career.purse[at] >= 0:
				seen.append(float(career.purse[at]))
		parts.append("%6d" % roundi(mean(seen)) if not seen.is_empty() else "     -")
	return " ".join(parts)


## One line per cell of the matrix.
static func line(label: String, careers: Array[Career]) -> String:
	var minutes: PackedFloat32Array = PackedFloat32Array()
	var losses: int = 0
	var won: int = 0
	var left: int = 0
	var still: int = 0
	for career: Career in careers:
		minutes.append(career.minutes())
		losses += career.losses
		won += 1 if career.won else 0
		left += career.abandoned
		still = maxi(still, career.longest_still)
	var count: float = float(maxi(careers.size(), 1))
	return (
		"%-22s %5.1f %5.1f  %2d/%2d  %.2f  %.2f  %5.1f  %s"
		% [
			label,
			mean(minutes),
			middle(minutes),
			won,
			careers.size(),
			float(losses) / count,
			float(left) / count,
			float(still) / 60.0,
			purse(careers)
		]
	)
