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

	print("=== ALL REGRESSION TESTS PASSED ===")
	quit(0)
