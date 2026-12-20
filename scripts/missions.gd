class_name Missions
extends Object

## Sistema de Desafíos Científicos con medallas para "xtoxicojr powder project".

const SAVE_PATH: String = "user://missions.json"

const DEFINITIONS: Array[Dictionary] = [
	{
		"id": "glass_alchemist",
		"title": "Alquimista del Vidrio",
		"desc": "Funde 3 bloques de Arena en Vidrio calentándolos a 1500 °C+.",
		"target": 3,
	},
	{
		"id": "electric_boom",
		"title": "Ingeniero Eléctrico",
		"desc": "Detona TNT o Pólvora usando corriente eléctrica por Metal.",
		"target": 1,
	},
	{
		"id": "nuclear_fission",
		"title": "Físico Nuclear",
		"desc": "Provoca una reacción de fisión (Neutrón + Plutonio).",
		"target": 1,
	},
	{
		"id": "laser_mirror",
		"title": "Maestro del Láser",
		"desc": "Haz rebotar un rayo Láser en un Espejo.",
		"target": 1,
	},
	{
		"id": "cryo_master",
		"title": "Científico del Frío",
		"desc": "Congela 5 bloques de Agua en Hielo con Nitrógeno o Frío.",
		"target": 5,
	},
	{
		"id": "gravity_lift",
		"title": "Arquitecto Gravitatorio",
		"desc": "Eleva 10 partículas con una Bomba de Gravedad.",
		"target": 10,
	},
	{
		"id": "magnet_lord",
		"title": "Señor de los Imanes",
		"desc": "Atrae 10 partículas magnéticas con un Imán.",
		"target": 10,
	},
	{
		"id": "night_leds",
		"title": "Iluminador Nocturno",
		"desc": "Enciende un LED RGB con electricidad en Modo Noche.",
		"target": 1,
	},
	{
		"id": "chemistry_master",
		"title": "Master de Química",
		"desc": "Fusiona Oganesón (Og-118) en un Agujero Negro para descubrir una partícula nueva (#119+).",
		"target": 1,
	},
	{
		"id": "antimatter_lab",
		"title": "Físico del CERN",
		"desc": "Provoca una aniquilación Materia + Antimateria (E = mc²).",
		"target": 1,
	},
	{
		"id": "star_architect",
		"title": "Forjador de Estrellas",
		"desc": "Haz que un Núcleo Estelar fusione Hidrógeno en Helio o colapse en Supernova.",
		"target": 1,
	},
	{
		"id": "tokamak_engineer",
		"title": "Ingeniero Tokamak",
		"desc": "Crea Plasma ionizado (>2000 °C) y genera electricidad en Metal.",
		"target": 1,
	},
	{
		"id": "all_elements",
		"title": "Coleccionista de la Tabla",
		"desc": "Consigue tener o crear los 118 elementos químicos de la Tabla Periódica.",
		"target": 118,
	},
	{
		"id": "all_elements_10s",
		"title": "Big Bang en 10 Segundos",
		"desc": "Consigue que los 118 elementos químicos aparezcan al mismo tiempo (ventana máx. 10 s).",
		"target": 118,
	},
]


static func load_progress() -> Dictionary:
	var prog: Dictionary = {}
	for d in DEFINITIONS:
		prog[d["id"]] = 0
	var path: String = ProfileManager.get_profile_file("missions")
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				for k in parsed.keys():
					if prog.has(k):
						prog[k] = int(parsed[k])
	return prog


static func save_progress(prog: Dictionary) -> void:
	var path: String = ProfileManager.get_profile_file("missions")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(prog))
		f.close()


static func get_definition(mission_id: String) -> Dictionary:
	for d in DEFINITIONS:
		if d["id"] == mission_id:
			return d
	return {}


static func count_completed(prog: Dictionary) -> int:
	var done: int = 0
	for d in DEFINITIONS:
		if int(prog.get(d["id"], 0)) >= int(d["target"]):
			done += 1
	return done
