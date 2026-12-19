class_name Elements
extends Object

## Definición de todos los elementos de "xtoxicojr powder project" (v0.3).

const EMPTY: int = 0
const SAND: int = 1
const STONE: int = 2
const WATER: int = 3
const WOOD: int = 4
const FIRE: int = 5
const SMOKE: int = 6
const LAVA: int = 7
const TNT: int = 8
const ICE: int = 9
const PLANT: int = 10
const CLONE: int = 11
const VOID: int = 12
const ACID: int = 13
const GLASS: int = 14
const METAL: int = 15
const SPARK: int = 16
const OIL: int = 17
const GUNPOWDER: int = 18
const NITROGEN: int = 19

enum Category {
	EMPTY,
	SOLID,
	POWDER,
	LIQUID,
	GAS,
	SPECIAL,
}

const DATA: Dictionary = {
	EMPTY: {
		"name": "Borrar",
		"key": "0",
		"category": Category.EMPTY,
		"color": Color(0.25, 0.25, 0.28, 1.0),
		"variation": 0.0,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": true,
	},
	SAND: {
		"name": "Arena",
		"key": "1",
		"category": Category.POWDER,
		"color": Color(0.92, 0.78, 0.42, 1.0),
		"variation": 0.08,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	STONE: {
		"name": "Piedra",
		"key": "2",
		"category": Category.SOLID,
		"color": Color(0.50, 0.53, 0.58, 1.0),
		"variation": 0.07,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	WATER: {
		"name": "Agua",
		"key": "3",
		"category": Category.LIQUID,
		"color": Color(0.18, 0.56, 0.92, 1.0),
		"variation": 0.05,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	WOOD: {
		"name": "Madera",
		"key": "4",
		"category": Category.SOLID,
		"color": Color(0.49, 0.30, 0.16, 1.0),
		"variation": 0.07,
		"flammable": true,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	FIRE: {
		"name": "Fuego",
		"key": "5",
		"category": Category.GAS,
		"color": Color(1.0, 0.42, 0.10, 1.0),
		"variation": 0.18,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	SMOKE: {
		"name": "Humo",
		"key": "6",
		"category": Category.GAS,
		"color": Color(0.32, 0.34, 0.38, 1.0),
		"variation": 0.06,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": true,
	},
	LAVA: {
		"name": "Lava",
		"key": "7",
		"category": Category.LIQUID,
		"color": Color(1.0, 0.28, 0.04, 1.0),
		"variation": 0.15,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	TNT: {
		"name": "TNT",
		"key": "8",
		"category": Category.SOLID,
		"color": Color(0.84, 0.14, 0.18, 1.0),
		"variation": 0.06,
		"flammable": false,
		"explosive": true,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	ICE: {
		"name": "Hielo",
		"key": "9",
		"category": Category.SOLID,
		"color": Color(0.64, 0.89, 0.98, 1.0),
		"variation": 0.05,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	PLANT: {
		"name": "Planta",
		"key": "P",
		"category": Category.SOLID,
		"color": Color(0.22, 0.72, 0.28, 1.0),
		"variation": 0.10,
		"flammable": true,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	CLONE: {
		"name": "Clonador",
		"key": "K",
		"category": Category.SPECIAL,
		"color": Color(0.98, 0.84, 0.16, 1.0),
		"variation": 0.05,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	VOID: {
		"name": "Agujero N.",
		"key": "V",
		"category": Category.SPECIAL,
		"color": Color(0.14, 0.04, 0.22, 1.0),
		"variation": 0.04,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	ACID: {
		"name": "Ácido",
		"key": "X",
		"category": Category.LIQUID,
		"color": Color(0.42, 0.98, 0.18, 1.0),
		"variation": 0.10,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	GLASS: {
		"name": "Vidrio",
		"key": "G",
		"category": Category.SOLID,
		"color": Color(0.70, 0.92, 0.98, 0.36),
		"variation": 0.03,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": true,
		"acid_proof": true,
	},
	METAL: {
		"name": "Metal",
		"key": "T",
		"category": Category.SOLID,
		"color": Color(0.62, 0.67, 0.74, 1.0),
		"variation": 0.05,
		"flammable": false,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	SPARK: {
		"name": "Chispa",
		"key": "Y",
		"category": Category.GAS,
		"color": Color(1.0, 0.96, 0.35, 1.0),
		"variation": 0.12,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
	OIL: {
		"name": "Aceite",
		"key": "O",
		"category": Category.LIQUID,
		"color": Color(0.28, 0.19, 0.11, 1.0),
		"variation": 0.05,
		"flammable": true,
		"explosive": false,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	GUNPOWDER: {
		"name": "Pólvora",
		"key": "B",
		"category": Category.POWDER,
		"color": Color(0.22, 0.22, 0.25, 1.0),
		"variation": 0.06,
		"flammable": false,
		"explosive": true,
		"emissive": false,
		"translucent": false,
		"acid_proof": false,
	},
	NITROGEN: {
		"name": "Nitrógeno",
		"key": "N",
		"category": Category.LIQUID,
		"color": Color(0.45, 0.84, 1.0, 1.0),
		"variation": 0.08,
		"flammable": false,
		"explosive": false,
		"emissive": true,
		"translucent": false,
		"acid_proof": true,
	},
}

const PALETTE_ORDER: Array[int] = [
	SAND,
	STONE,
	WATER,
	WOOD,
	FIRE,
	SMOKE,
	LAVA,
	TNT,
	ICE,
	PLANT,
	CLONE,
	VOID,
	ACID,
	GLASS,
	METAL,
	SPARK,
	OIL,
	GUNPOWDER,
	NITROGEN,
	EMPTY,
]


static func get_color(element_id: int, seed_byte: int, aux: int = 0) -> Color:
	var info: Dictionary = DATA.get(element_id, DATA[EMPTY])
	var base: Color = info["color"]
	var variation: float = info["variation"]

	# Metal electrificado brilla amarillo eléctrico intenso
	if element_id == METAL and aux >= 4:
		return Color(1.0, 0.94, 0.35, 1.0)
	if element_id == METAL and aux > 0:
		return Color(0.75, 0.78, 0.62, 1.0)

	# Clonador cambia ligeramente de tono al memorizar un elemento
	if element_id == CLONE and aux != EMPTY and DATA.has(aux):
		var target_col: Color = DATA[aux]["color"]
		return base.lerp(target_col, 0.42)

	if variation <= 0.0:
		return base
	var offset: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * variation
	if element_id == FIRE:
		return Color(
			clampf(base.r + offset * 0.4, 0.75, 1.0),
			clampf(base.g + offset * 1.4, 0.14, 0.90),
			clampf(base.b + offset * 0.3, 0.02, 0.25),
			1.0
		)
	if element_id == LAVA:
		return Color(
			clampf(base.r + offset * 0.3, 0.85, 1.0),
			clampf(base.g + offset * 1.6, 0.10, 0.68),
			clampf(base.b + offset * 0.2, 0.0, 0.12),
			1.0
		)
	if element_id == GLASS:
		return Color(
			clampf(base.r + offset, 0.5, 1.0),
			clampf(base.g + offset, 0.7, 1.0),
			clampf(base.b + offset, 0.8, 1.0),
			base.a
		)
	return Color(
		clampf(base.r + offset, 0.0, 1.0),
		clampf(base.g + offset, 0.0, 1.0),
		clampf(base.b + offset, 0.0, 1.0),
		1.0
	)


static func is_emissive(element_id: int, aux: int = 0) -> bool:
	if element_id == METAL and aux >= 4:
		return true
	return DATA.get(element_id, DATA[EMPTY])["emissive"]


static func is_translucent(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["translucent"]


static func is_flammable(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["flammable"]


static func is_explosive(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["explosive"]


static func is_acid_proof(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["acid_proof"]
