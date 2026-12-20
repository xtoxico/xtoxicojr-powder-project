class_name ReactionsCodex
extends Object

## Enciclopedia / Guía interactiva de Reacciones Científicas descubiertas por perfil.

const DEFINITIONS: Array[Dictionary] = [
	{"id": "sand_to_glass", "title": "Alquimia del Vidrio", "formula": "Arena + Calor (≥1500 °C) → Vidrio", "hint": "Calienta Arena con Lava, Láser o Pincel Calor hasta 1500 °C."},
	{"id": "water_freeze", "title": "Criogenia", "formula": "Agua + Nitrógeno / Frío (≤0 °C) → Hielo", "hint": "Mezcla Agua con Nitrógeno líquido o enfríala por debajo de 0 °C."},
	{"id": "water_boil", "title": "Ebullición", "formula": "Agua + Calor (≥100 °C) → Vapor", "hint": "Hierve Agua con Lava, Fuego o un reactor caliente."},
	{"id": "lava_stone", "title": "Obsidiana Volcánica", "formula": "Lava + Agua → Piedra + Vapor", "hint": "Vierte Agua sobre Lava o deja enfriar la Lava bajo 480 °C."},
	{"id": "alkali_water", "title": "Reacción Alcalina", "formula": "Na / K / Cs + Agua → ¡Explosión!", "hint": "Deja caer Sodio (Na-11) o Potasio (K-19) en Agua."},
	{"id": "h2_o2_water", "title": "Síntesis del Agua", "formula": "2H₂ + O₂ + Fuego → Agua", "hint": "Mezcla Hidrógeno (H-1) y Oxígeno (O-8) y enciéndelos con Fuego."},
	{"id": "uranium_fission", "title": "Fisión Nuclear", "formula": "Neutrón + Uranio (U-92) → Bario + Kriptón", "hint": "Dispara Neutrones sobre Uranio (U-92) o Plutonio."},
	{"id": "gallium_melt", "title": "Metal Fundible en Mano", "formula": "Galio (Ga-31) + 30 °C → Galio líquido", "hint": "Calienta Galio (Ga-31) por encima de 30 °C."},
	{"id": "neon_glow", "title": "Tubo de Neón", "formula": "Electricidad + Gas Noble (Ne/Ar/Xe) → Brillo Neón", "hint": "Conecta una Batería a Neón (Ne-10) o Argón (Ar-18)."},
	{"id": "acid_dissolve", "title": "Corrosión Ácida", "formula": "Ácido + Material → Humo", "hint": "Suelta Ácido sobre Piedra, Metal o Madera (el Vidrio resiste)."},
	{"id": "plant_grow", "title": "Fotosíntesis 3D", "formula": "Planta + Agua → Crecimiento ramificado", "hint": "Riega Planta con Agua para verla crecer en 3D."},
	{"id": "cure_virus", "title": "Antídoto en Cadena", "formula": "Cura + Virus → Planta / Limpieza", "hint": "Aplica Cura líquida sobre una plaga de Virus."},
	{"id": "laser_bounce", "title": "Óptica Láser", "formula": "Láser + Espejo → Rayo reflejado", "hint": "Apunta un Láser hacia un Espejo (gira con Shift+Clic)."},
	{"id": "bh_fusion", "title": "Nucleosíntesis de Agujero Negro", "formula": "Gargantúa + Pares Z + Muerte → Z + 1", "hint": "Alimenta un Agujero Negro con pares iguales y déjalo morir explotando."},
	{"id": "new_particle", "title": "Master de Química (#119+)", "formula": "Og-118 + Og-118 en Gargantúa → Partícula Nueva", "hint": "Alimenta un Agujero Negro con Oganesón (Og-118) y espera su explosión final."},
	{"id": "antimatter_boom", "title": "Aniquilación E = mc²", "formula": "Antielemento + Materia Normal → Gamma + Explosión", "hint": "Activa el Modo Anti- y haz chocar cualquier antielemento con materia normal."},
	{"id": "anti_bh_invert", "title": "Inversión Anti-Agujero Negro", "formula": "Anti-Agujero Negro + Materia → Antimateria", "hint": "Alimenta un Anti-Agujero Negro para crear antielementos del mismo Z."},
	{"id": "star_fusion", "title": "Fusión Estelar", "formula": "Estrella + Hidrógeno (H-1) → Helio (He-2)", "hint": "Rodea un Núcleo Estelar con Hidrógeno (H-1)."},
	{"id": "supernova_birth", "title": "Supernova → Gargantúa", "formula": "Muerte de Estrella → Supernova + Agujero Negro", "hint": "Deja que un Núcleo Estelar agote su combustible y colapse."},
	{"id": "plasma_tokamak", "title": "Plasma Tokamak", "formula": "Gas + Calor (≥2000 °C) → Plasma eléctrico", "hint": "Calienta gas (H, He, Ne) a 2000 °C+ y atrápalo con Imanes junto a Metal."},
	{"id": "planet_gravity", "title": "Mini-Planeta 360°", "formula": "Núcleo Planetario + Agua/Arena → Planeta en órbita", "hint": "Coloca un Núcleo Planetario en 0G y rodéalo de Arena y Agua."},
	{"id": "rotary_gear", "title": "Ingeniería Rotatoria", "formula": "Electricidad + Motor Rotatorio → Giro 3D", "hint": "Conecta una Batería a un Motor Rotatorio con bloques sólidos pegados."},
	{"id": "rocket_launch", "title": "Despegue Espacial", "formula": "Propulsor + Combustible (H/O/Aceite) → Empuje", "hint": "Activa un Propulsor con electricidad junto a Hidrógeno o Aceite."},
	{"id": "metal_quench", "title": "Templado de Metal", "formula": "Metal fundido (>300 °C) + Agua → Vapor + Enfriado", "hint": "Funde Oro o Hierro y échale Agua encima."},
]


static func load_discovered() -> Dictionary:
	var path: String = ProfileManager.get_profile_file("codex")
	var out: Dictionary = {}
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				out = parsed
	return out


static func save_discovered(disc: Dictionary) -> void:
	var path: String = ProfileManager.get_profile_file("codex")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(disc))
		f.close()


static func count_discovered(disc: Dictionary) -> int:
	var c: int = 0
	for d in DEFINITIONS:
		if bool(disc.get(str(d["id"]), false)):
			c += 1
	return c


static func get_definition(rid: String) -> Dictionary:
	for d in DEFINITIONS:
		if str(d["id"]) == rid:
			return d
	return {}
