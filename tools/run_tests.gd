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

	# 7. Auto-actualizador semver + Retos de 118 elementos (acumulado y en 10 segundos)
	if not AppUpdater.is_newer_version("1.0.1", "1.0.0") or not AppUpdater.is_newer_version("v2.0.0", "1.0.0"):
		_fail("AppUpdater.is_newer_version falló en versión mayor"); return
	if AppUpdater.is_newer_version("1.0.0", "1.0.0") or AppUpdater.is_newer_version("0.9.9", "1.0.0"):
		_fail("AppUpdater.is_newer_version falló en versión igual/menor"); return
	print("[OK] Auto-actualizador SemVer (v%s)" % AppUpdater.APP_VERSION)

	# 8. Retos: conseguir los 118 elementos (colección + todos a la vez en máx 10s)
	world.resize_world(32, 32, 32, false)
	world.clear_world(false)
	world.reset_missions()
	var idx_z: int = 1
	for x in range(1, 20):
		for z in range(1, 20):
			if idx_z <= PeriodicTable.MAX_Z:
				world.set_voxel(x, 2, z, PeriodicTable.z_to_id(idx_z))
				idx_z += 1
	world._scan_chem_collection()
	if int(world.mission_progress.get("all_elements", 0)) < 118:
		_fail("Reto all_elements no alcanzó 118 (actual=%d)" % int(world.mission_progress.get("all_elements", 0))); return
	if int(world.mission_progress.get("all_elements_10s", 0)) < 118:
		_fail("Reto all_elements_10s no alcanzó 118 en <10s (actual=%d)" % int(world.mission_progress.get("all_elements_10s", 0))); return
	world.reset_missions()
	print("[OK] Retos Químicos (all_elements + all_elements_10s = 118/118)")

	print("=== ALL REGRESSION TESTS PASSED ===")
	quit(0)


func _run_mechanics_suite(world: VoxelWorld, tag: String) -> bool:
	# 6a. Agujero Negro Gargantúa compuesto: genera Horizonte + Anillo de Einstein y chupa materia + sólidos
	world.resize_world(32, 32, 32, false)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_reactions_enabled(true)
	world.set_voxel(16, 16, 16, Elements.VOID, 1)
	world.paint_brush(Vector3i(11, 16, 16), 1, Elements.SAND, VoxelWorld.BRUSH_SPHERE, false)
	world.set_voxel(19, 16, 16, Elements.STONE)
	world.set_voxel(16, 16, 19, Elements.CLONE, 0) # Bloque especial solitario: debe respetarse!
	var before_sand: int = _count_mat(world, Elements.SAND)
	for _t in range(18):
		world._simulate_step()
	var after_sand: int = _count_mat(world, Elements.SAND)
	if after_sand >= before_sand:
		_fail("[%s] Agujero Negro no absorbió arena a distancia (antes=%d, después=%d)" % [tag, before_sand, after_sand]); return false
	if _count_mat(world, Elements.EVENT_HORIZON) < 4 or _count_mat(world, Elements.LIGHT_BLOCK) < 4:
		_fail("[%s] Agujero Negro Gargantúa no formó Horizonte + Anillo de Einstein" % tag); return false
	if world.get_voxel(16, 16, 19) != Elements.CLONE:
		_fail("[%s] Agujero Negro destruyó un Clonador solitario cuando no estaba rodeado" % tag); return false

	# 6b. Agujero Negro rodeado de bloques especiales: rompe el cerco y SE LOS TRAGA!
	world.clear_world(false)
	world.set_voxel(16, 16, 16, Elements.VOID, 1)
	for off in [Vector3i(2,0,0), Vector3i(-2,0,0), Vector3i(0,2,0), Vector3i(0,-2,0), Vector3i(0,0,2), Vector3i(0,0,-2)]:
		world.set_voxel(16 + off.x, 16 + off.y, 16 + off.z, Elements.CLONE, 0)
	for _t in range(16):
		world._simulate_step()
	if _count_mat(world, Elements.CLONE) >= 6:
		_fail("[%s] Agujero Negro rodeado de Clonadores no se los tragó" % tag); return false

	# 6b2. Muerte del Agujero Negro con fusión por pares iguales: Og-118 + Og-118 -> #119!
	world.clear_world(false)
	CustomElements.delete_z(119, false)
	var discovered_log: Array[int] = []
	var disc_cb := func(z: int) -> void: discovered_log.append(z)
	world.new_particle_discovered.connect(disc_cb)
	world.set_voxel(16, 16, 16, Elements.VOID, 1)
	world.life[world._idx(16, 16, 16)] = 4 # A punto de morir tras tragar Og-118
	world.set_voxel(17, 16, 16, PeriodicTable.z_to_id(118))
	world.set_voxel(15, 16, 16, PeriodicTable.z_to_id(118))
	world.set_voxel(16, 17, 16, PeriodicTable.z_to_id(118))
	world.set_voxel(16, 15, 16, PeriodicTable.z_to_id(118))
	world._simulate_step() # Traga los 4 Og-118
	world.life[world._idx(16, 16, 16)] = 2 # Forzar muerte por inanición ahora
	for _t in range(10):
		world._simulate_step()
	world.new_particle_discovered.disconnect(disc_cb)
	if _count_mat(world, CustomElements.z_to_id(119)) < 1:
		_fail("[%s] Explosión del Agujero Negro no fusionó Og-118 + Og-118 -> #119" % tag); return false
	if not discovered_log.has(119):
		_fail("[%s] No se disparó new_particle_discovered(119) para partícula nueva" % tag); return false
	# Registrar #119 y verificar que la 2ª vez NO dispara de nuevo new_particle_discovered
	CustomElements.register_or_update(119, {"name": "Testonio", "symbol": "Ts", "state": 1, "emissive": true}, false)
	world.notify_custom_elements_updated()
	discovered_log.clear()
	world.new_particle_discovered.connect(disc_cb)
	world.clear_world(false)
	world.set_voxel(16, 16, 16, Elements.VOID, 1)
	world.set_voxel(17, 16, 16, PeriodicTable.z_to_id(118))
	world.set_voxel(15, 16, 16, PeriodicTable.z_to_id(118))
	world._simulate_step()
	world.life[world._idx(16, 16, 16)] = 2
	for _t in range(10):
		world._simulate_step()
	world.new_particle_discovered.disconnect(disc_cb)
	if discovered_log.has(119):
		_fail("[%s] Se disparó el modal de nombrado aunque #119 ya existía" % tag); return false
	CustomElements.delete_z(119, false)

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
	world.set_voxel(10, 11, 10, PeriodicTable.z_to_id(1)) # H
	world.set_voxel(10, 9, 10, PeriodicTable.z_to_id(1))  # H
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

	# 6g. Antimateria: Anti-Hierro + Hierro -> aniquilación E=mc²
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(10, 10, 10, PeriodicTable.z_to_id(26), -1, true) # Anti-Fe
	world.set_voxel(11, 10, 10, PeriodicTable.z_to_id(26), -1, false) # Fe normal
	world._simulate_step()
	world._simulate_step()
	if world.get_voxel(10, 10, 10) == PeriodicTable.z_to_id(26) and world.get_voxel(11, 10, 10) == PeriodicTable.z_to_id(26):
		_fail("[%s] Antimateria + Materia no se aniquilaron" % tag); return false

	# 6h. Anti-Agujero Negro convierte H-1 comido en Anti-H-1 al explotar
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(16, 16, 16, Elements.ANTI_VOID, 1)
	world.set_voxel(17, 16, 16, PeriodicTable.z_to_id(1))
	world.set_voxel(15, 16, 16, PeriodicTable.z_to_id(1))
	world._simulate_step()
	world.life[world._idx(16, 16, 16)] = 2
	for _t in range(10):
		world._simulate_step()
	var anti_h_found: int = 0
	for k in range(world.grid.size()):
		if world.grid[k] == PeriodicTable.z_to_id(1) and world.matter_flags[k] == 1:
			anti_h_found += 1
	if anti_h_found < 1:
		_fail("[%s] Anti-Agujero Negro no convirtió H-1 en Anti-H-1" % tag); return false

	# 6i. Motor Rotatorio energizado rota brazo de madera 90° alrededor del eje Y
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(16, 10, 16, Elements.ROTARY_MOTOR, 0) # Eje Y ↻
	world.set_voxel(16, 9, 16, Elements.BATTERY)
	world.set_voxel(17, 10, 16, Elements.WOOD)
	world.set_voxel(18, 10, 16, Elements.WOOD)
	for _t in range(6):
		world._simulate_step()
	if world.get_voxel(16, 10, 17) != Elements.WOOD and world.get_voxel(16, 10, 15) != Elements.WOOD:
		_fail("[%s] Motor Rotatorio no giró el brazo de madera 90°" % tag); return false

	# 6j. Núcleo Estelar fusiona H-1 -> He-2 y colapsa en Supernova -> Agujero Negro
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(16, 16, 16, Elements.STAR_CORE)
	world.set_voxel(17, 16, 16, PeriodicTable.z_to_id(1))
	world.set_voxel(15, 16, 16, PeriodicTable.z_to_id(1))
	for _t in range(14):
		world._simulate_step()
	if _count_mat(world, PeriodicTable.z_to_id(2)) < 1:
		_fail("[%s] Núcleo Estelar no fusionó H-1 en He-2" % tag); return false
	world.life[world._idx(16, 16, 16)] = 1
	for _t in range(8):
		world._simulate_step()
	if _count_mat(world, Elements.VOID) < 1:
		_fail("[%s] Núcleo Estelar agotado no colapsó en Agujero Negro (Supernova)" % tag); return false

	# 6k. Núcleo Planeta atrae arena en 360° en gravedad 0G
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(16, 16, 16, Elements.PLANET_CORE)
	world.set_voxel(22, 16, 16, Elements.SAND)
	for _t in range(14):
		world._simulate_step()
	if world.get_voxel(22, 16, 16) == Elements.SAND:
		_fail("[%s] Núcleo Planeta no atrajo arena en 0G" % tag); return false

	# 6l. Plasma por gas > 2000°C + Plasma energiza Metal (Tokamak)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(10, 10, 10, PeriodicTable.z_to_id(1))
	world.temp[world._idx(10, 10, 10)] = 2300.0
	world._simulate_step()
	world._simulate_step()
	if _count_mat(world, Elements.PLASMA) < 1:
		_fail("[%s] Gas H-1 a 2300°C no se ionizó en Plasma" % tag); return false

	# 6m. Propulsor 3D energizado empuja hacia arriba (+Y)
	world.clear_world(false)
	world.set_gravity_dir(0)
	world.set_voxel(16, 10, 16, Elements.THRUSTER, 2) # +Y
	world.set_voxel(17, 10, 16, Elements.BATTERY)
	world.set_voxel(16, 11, 16, Elements.METAL)
	for _t in range(8):
		world._simulate_step()
	if world.get_voxel(16, 10, 16) == Elements.THRUSTER:
		_fail("[%s] Propulsor 3D energizado no se desplazó hacia +Y" % tag); return false

	print("[OK] Mecánicas v1.0 (%s): Gargantúa, Anti-Void/Antimateria, Motor 3D, Estrella/Supernova, Planeta 360°, Plasma, Propulsor" % tag)
	return true
