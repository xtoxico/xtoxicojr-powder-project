extends SceneTree

## Benchmark headless de simulación y renderizado para "xtoxicojr powder project".
## Uso: godot --headless --path . --script tools/benchmark.gd

func _initialize() -> void:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	call_deferred("_run_bench", scene)


func _fill_stress_scene(world: VoxelWorld, sx: int, sy: int, sz: int) -> void:
	world.resize_world(sx, sy, sz, false)
	world.clear_world(false)
	world.set_gravity_dir(-1)
	world.set_reactions_enabled(true)
	# Suelo de piedra + piscina de agua + montaña de arena + núcleo caliente de lava y uranio
	var cx: int = sx / 2
	var cz: int = sz / 2
	var h_stone: int = maxi(4, sy / 5)
	for y in range(h_stone):
		for z in range(2, sz - 2):
			for x in range(2, sx - 2):
				world.set_voxel(x, y, z, Elements.STONE)
	for y in range(h_stone, mini(sy - 4, h_stone + sy / 3)):
		for z in range(4, sz - 4):
			for x in range(4, cx - 2):
				world.set_voxel(x, y, z, Elements.WATER)
			for x in range(cx + 2, sx - 4):
				if ((x + y + z) & 1) == 0:
					world.set_voxel(x, y, z, Elements.SAND)
				else:
					world.set_voxel(x, y, z, Elements.OIL)
	# Núcleo térmico (lava + uranio)
	for dy in range(-2, 3):
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var tx: int = cx + dx
				var ty: int = h_stone + 4 + dy
				var tz: int = cz + dz
				if world._in_bounds(tx, ty, tz):
					world.set_voxel(tx, ty, tz, Elements.LAVA if abs(dx) + abs(dz) <= 2 else PeriodicTable.z_to_id(92))
	world._rebuild_multimesh()


func _bench_case(world: VoxelWorld, label: String, sx: int, sy: int, sz: int, ticks: int) -> void:
	_fill_stress_scene(world, sx, sy, sz)
	# Warmup
	world._simulate_step()
	world._rebuild_multimesh()

	var sim_us: int = 0
	var render_us: int = 0
	for _i in range(ticks):
		var t0: int = Time.get_ticks_usec()
		world._simulate_step()
		var t1: int = Time.get_ticks_usec()
		world._rebuild_multimesh()
		var t2: int = Time.get_ticks_usec()
		sim_us += (t1 - t0)
		render_us += (t2 - t1)

	var avg_sim: float = float(sim_us) / float(ticks) / 1000.0
	var avg_ren: float = float(render_us) / float(ticks) / 1000.0
	var vis_total: int = world._opaque_mm.visible_instance_count + world._emissive_mm.visible_instance_count + world._glass_mm.visible_instance_count
	print("[BENCH] %-22s | voxels=%6d | vis=%6d | sim=%6.2f ms | render=%6.2f ms | total=%6.2f ms" % [
		label, world._voxel_count, vis_total, avg_sim, avg_ren, avg_sim + avg_ren
	])


func _run_bench(scene: Node) -> void:
	var world: VoxelWorld = scene.get_node("VoxelWorld")
	var has_native: bool = world.has_method("is_native_accel_active") and world.is_native_accel_active()
	print("=== POWDER BENCHMARK (native_accel=%s) ===" % str(has_native))
	_bench_case(world, "Normal 32x32x32", 32, 32, 32, 20)
	_bench_case(world, "Grande 44x44x44", 44, 44, 44, 15)
	_bench_case(world, "Enorme 56x40x56", 56, 40, 56, 12)
	if has_native:
		_bench_case(world, "Desktop 64x64x64", 64, 64, 64, 10)
		_bench_case(world, "Desktop 80x64x80", 80, 64, 80, 8)
		_bench_case(world, "Desktop 96x64x96", 96, 64, 96, 6)
	print("=== END BENCHMARK ===")
	quit(0)
