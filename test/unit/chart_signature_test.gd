extends GdUnitTestSuite
## ChartSignature: the six bars of a chart say what makes its mine different.


func test_every_nature_stands_out_where_it_should() -> void:
	var loud: Dictionary[int, ChartSignature.Part] = {
		NatureTable.HOLLOW: ChartSignature.Part.OPEN,
		NatureTable.FAULTED: ChartSignature.Part.PLATES,
		NatureTable.DROWNED: ChartSignature.Part.WATER,
		NatureTable.IRON: ChartSignature.Part.MAGNETS,
		NatureTable.BURNING: ChartSignature.Part.HEAT,
		NatureTable.LIVING: ChartSignature.Part.LIVING,
	}
	for base: int in 4:
		var seed_value: int = 300 + base * 71
		var plain: PackedFloat32Array = ChartSignature.measure(
			MineWorld.generate_charted(seed_value)
		)
		for nature: int in loud:
			var part: int = loud[nature]
			var world: MineWorld = MineWorld.generate_charted(seed_value, nature)
			var shares: PackedFloat32Array = ChartSignature.measure(world)
			assert_int(shares.size()).is_equal(ChartSignature.Part.size())
			assert_float(shares[part]).is_greater(plain[part] + 0.1)
			for share: float in shares:
				assert_float(share).is_between(0.0, 1.0)
