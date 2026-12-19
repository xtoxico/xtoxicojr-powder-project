extends SceneTree

## Suite de tests headless de regresión para "xtoxicojr powder project" (v0.7+).
## Uso: godot --headless --path . --script tools/run_tests.gd

func _initialize() -> void:
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	call_deferred("_run_all", scene)


func _count_mat(world: VoxelWorld, mat: int) -> int:
	var c: int = 0
	for i in range(world.grid.size()):
		if world.grid[i] == mat:
			c += 1
	return c


func _fail(msg: String) -> void:
	push_error("TEST FAILED: " + msg)
	quit(1)


func _run_all(scene: Node) -> void:
	var world: VoxelWorld = scene.get_node("VoxelWorld")
	var cam: CameraRig = scene.get_node("CameraRig")

	# 1. Integridad de los 118 elementos de la Tabla Periódica
	var seen := {}
	for z in range(1, PeriodicTable.MAX_Z + 1):
		var cid: int = PeriodicTable.z_to_id(z)
		if not Elements.is_valid_id(cid):
			_fail("ID químico inválido para Z=%d" % z); return
		var key := "%d_%d" % [PeriodicTable.get_row(z), PeriodicTable.get_col(z)]
		if seen.has(key):
			_fail("Celda duplicada %s en Tabla Periódica" % key); return
		seen[key] = z
	if seen.size() != 118:
		_fail("Se esperaban 118 elementos, encontrados %d" % seen.size()); return
	print("[OK] Tabla Periódica (118 elementos)")

	# 2. Todas las plantillas
	for tpl in SaveManager.TEMPLATES:
		world.load_template(tpl["id"])
	print("[OK] %d plantillas cargadas" % SaveManager.TEMPLATES.size())

	# 3. Control F3 Reacciones OFF vs ON (Uranio -> Bario + Sodio + Agua)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_reactions_enabled(false)
	world.set_voxel(5, 5, 5, PeriodicTable.z_to_id(11)) # Na
	world.paint_brush(Vector3i(5, 5, 5), 1, Elements.WATER, VoxelWorld.BRUSH_CUBE, false)
	world.set_voxel(15, 5, 5, Elements.NEUTRON, 0)
	world.set_voxel(16, 5, 5, PeriodicTable.z_to_id(92)) # U
	for _t in range(3): world._simulate_step()
	if world.get_voxel(5, 5, 5) != PeriodicTable.z_to_id(11) or world.get_voxel(16, 5, 5) != PeriodicTable.z_to_id(92):
		_fail("Hubo reacción con reactions_enabled=false"); return

	world.set_reactions_enabled(true)
	world.set_voxel(15, 5, 5, Elements.NEUTRON, 0)
	world._simulate_step()
	world._simulate_step()
	if _count_mat(world, PeriodicTable.z_to_id(56)) < 1:
		_fail("Uranio no transmutó a Bario (Ba-56)"); return
	if world.get_voxel(5, 5, 5) == PeriodicTable.z_to_id(11):
		_fail("Sodio + Agua no reaccionó"); return
	print("[OK] F3 Reacciones OFF/ON + Transmutación Uranio + Sodio/Agua")

	# 4. Termodinámica (°C): Arena -> Vidrio (1600°C) y Galio sólido -> líquido (40°C)
	world.clear_world(false)
	world.set_gravity_dir(-1)
	world.set_voxel(10, 0, 10, Elements.SAND)
	world.temp[world._idx(10, 0, 10)] = 1600.0
	world.set_voxel(20, 5, 10, PeriodicTable.z_to_id(31)) # Ga
	world.temp[world._idx(20, 5, 10)] = 40.0
	world._simulate_step()
	world._simulate_step()
	if _count_mat(world, Elements.GLASS) < 1:
		_fail("Arena no fundió en Vidrio a 1600°C"); return
	if world.get_voxel(20, 5, 10) == PeriodicTable.z_to_id(31):
		_fail("Galio no se fundió a 40°C"); return
	print("[OK] Termodinámica (°C): Arena->Vidrio y fusión del Galio")

	# 5. Estampas 3D, Redimensionado de mapas, Modo Volar y Guardado v5
	world.clear_world(false)
	world.set_voxel(4, 0, 4, Elements.GLASS)
	world.set_voxel(5, 0, 4, Elements.TNT)
	var cap: Dictionary = StampManager.capture_from_world("Test Stamp", world)
	if not cap.get("ok", false):
		_fail("Captura de estampa falló"); return
	world.paste_stamp(Vector3i(15, 5, 15), cap)
	if world.get_voxel(14, 5, 15) != Elements.GLASS:
		_fail("Pegado de estampa falló"); return

	cam.toggle_camera_mode()
	if cam.camera_mode != CameraRig.CAM_FLY:
		_fail("Modo Volar falló"); return
	cam.reset_camera()

	world.resize_world(44, 44, 44, true)
	var sres: Dictionary = world.save_creation_as("Test Suite World", "", "Papá")
	var sid: String = sres["id"]
	world.resize_world(24, 24, 24, false)
	if not world.load_saved_creation(sid) or world.size_x != 44 or world.current_author != "Papá":
		_fail("Guardado/Carga v5 con tamaño y autor falló"); return
	SaveManager.delete_creation(sid)
	print("[OK] Estampas 3D, Modo Volar, Redimensionado y Guardado v5")

	# 6. Mecánicas mejoradas (Agujero Negro succión 3D + Supermasivo, Vidrio grueso, Nieve, H+O->Agua, Cura, Cañón)
	if not _run_mechanics_suite(world, "Native" if world.is_native_accel_active() else "GDScript"):
		return
	if world.is_native_accel_active():
		var saved_native: Variant = world._native_accel
		world._native_accel = null
		var ok_gd: bool = _run_mechanics_suite(world, "GDScript-Fallback")
		world._native_accel = saved_native
		if not ok_gd:
			return

	# 7. Auto-actualizador semver
	if not AppUpdater.is_newer_version("0.8.1", "0.8.0") or not AppUpdater.is_newer_version("v1.0.0", "0.8.0"):
		_fail("AppUpdater.is_newer_version falló en versión mayor"); return
	if AppUpdater.is_newer_version("0.8.0", "0.8.0") or AppUpdater.is_newer_version("0.7.9", "0.8.0"):
		_fail("AppUpdater.is_newer_version falló en versión igual/menor"); return
	print("[OK] Auto-actualizador SemVer (v%s)" % AppUpdater.APP_VERSION)

	print("=== ALL REGRESSION TESTS PASSED ===")
	quit(0)


func _run_mechanics_suite(world: VoxelWorld, tag: String) -> bool:
	# 6a. Agujero Negro atrae y absorbe materia móvil a distancia (radio 6)
	world.resize_world(32, 32, 32, false)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_reactions_enabled(true)
	world.set_voxel(16, 16, 16, Elements.VOID, 0)
	world.paint_brush(Vector3i(11, 16, 16), 1, Elements.SAND, VoxelWorld.BRUSH_SPHERE, false)
	var before_sand: int = _count_mat(world, Elements.SAND)
	for _t in range(25):
		world._simulate_step()
	var after_sand: int = _count_mat(world, Elements.SAND)
	if after_sand >= before_sand:
		_fail("[%s] Agujero Negro no absorbió arena a distancia (antes=%d, después=%d)" % [tag, before_sand, after_sand]); return false

	# 6b. Agujero Negro Supermasivo devora sólidos cercanos por fuerzas de marea
	world.clear_world(false)
	world.set_voxel(16, 16, 16, Elements.VOID, 1)
	for x in range(13, 20):
		for z in range(13, 20):
			if x != 16 or z != 16:
				world.set_voxel(x, 16, z, Elements.STONE)
	var before_stone: int = _count_mat(world, Elements.STONE)
	for _t in range(35):
		world._simulate_step()
	var after_stone: int = _count_mat(world, Elements.STONE)
	if after_stone >= before_stone - 10:
		_fail("[%s] Agujero Negro Supermasivo no desgarró sólidos cercanos (antes=%d, después=%d)" % [tag, before_stone, after_stone]); return false

	# 6c. Láser (Fotón) atraviesa pared de vidrio de 3 bloques de grosor
	world.clear_world(false)
	world.set_voxel(10, 10, 10, Elements.PHOTON, 0) # +X
	world.set_voxel(11, 10, 10, Elements.GLASS)
	world.set_voxel(12, 10, 10, Elements.GLASS)
	world.set_voxel(13, 10, 10, Elements.GLASS)
	world._simulate_step()
	var photon_past: bool = (world.get_voxel(14, 10, 10) == Elements.PHOTON or world.get_voxel(15, 10, 10) == Elements.PHOTON)
	if not photon_past:
		_fail("[%s] Fotón no atravesó pared de vidrio de 3 bloques" % tag); return false

	# 6d. Nieve flota sobre agua fría contenida
	world.clear_world(false)
	world.set_gravity_dir(-1)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx != 0 or dz != 0:
				world.set_voxel(10 + dx, 0, 10 + dz, Elements.STONE)
				world.set_voxel(10 + dx, 1, 10 + dz, Elements.STONE)
	world.set_voxel(10, 0, 10, Elements.WATER)
	world.temp[world._idx(10, 0, 10)] = 2.0
	world.set_voxel(10, 1, 10, Elements.SNOW)
	for _t in range(10):
		world._simulate_step()
	if world.get_voxel(10, 0, 10) == Elements.SNOW:
		_fail("[%s] La nieve se hundió bajo el agua" % tag); return false

	# 6e. Hidrógeno + Oxígeno + Fuego -> Agua (2H2 + O2 -> 2H2O)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(10, 10, 10, PeriodicTable.z_to_id(8)) # O
	world.set_voxel(11, 10, 10, PeriodicTable.z_to_id(1)) # H
	world.set_voxel(9, 10, 10, Elements.FIRE)
	world._simulate_step()
	if _count_mat(world, Elements.WATER) < 1:
		_fail("[%s] O-8 + H-1 + Fuego no sintetizó Agua" % tag); return false

	# 6f. Cura en cadena erradica plaga de Virus
	world.clear_world(false)
	world.set_gravity_dir(0)
	for x in range(10, 16):
		world.set_voxel(x, 10, 10, Elements.VIRUS)
	world.set_voxel(9, 10, 10, Elements.CURE)
	for _t in range(25):
		world._simulate_step()
	if _count_mat(world, Elements.VIRUS) >= 6:
		_fail("[%s] La Cura no neutralizó el Virus" % tag); return false

	print("[OK] Mecánicas mejoradas (%s): Agujero Negro 3D/Supermasivo, Vidrio grueso, Nieve, H+O->Agua, Cura" % tag)
	return true
