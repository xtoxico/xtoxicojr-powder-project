class_name Elements
extends Object

## Definición de todos los elementos de "xtoxicojr powder project".
## Para añadir un elemento nuevo:
##   1. Añade una constante con el siguiente número libre.
##   2. Añade sus datos en el diccionario DATA y en PALETTE_ORDER.
##   3. Añade su comportamiento en scripts/voxel_world.gd.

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

enum Category {
	EMPTY,
	SOLID,
	POWDER,
	LIQUID,
	GAS,
}

const DATA: Dictionary = {
	EMPTY: {
		"name": "Borrar",
		"key": "0",
		"category": Category.EMPTY,
		"color": Color(0.25, 0.25, 0.28, 1.0),
		"variation": 0.0,
		"density": 0,
		"flammable": false,
		"explosive": false,
	},
	SAND: {
		"name": "Arena",
		"key": "1",
		"category": Category.POWDER,
		"color": Color(0.92, 0.78, 0.42, 1.0),
		"variation": 0.08,
		"density": 3,
		"flammable": false,
		"explosive": false,
	},
	STONE: {
		"name": "Piedra",
		"key": "2",
		"category": Category.SOLID,
		"color": Color(0.50, 0.53, 0.58, 1.0),
		"variation": 0.07,
		"density": 10,
		"flammable": false,
		"explosive": false,
	},
	WATER: {
		"name": "Agua",
		"key": "3",
		"category": Category.LIQUID,
		"color": Color(0.18, 0.56, 0.92, 1.0),
		"variation": 0.05,
		"density": 2,
		"flammable": false,
		"explosive": false,
	},
	WOOD: {
		"name": "Madera",
		"key": "4",
		"category": Category.SOLID,
		"color": Color(0.49, 0.30, 0.16, 1.0),
		"variation": 0.07,
		"density": 8,
		"flammable": true,
		"explosive": false,
	},
	FIRE: {
		"name": "Fuego",
		"key": "5",
		"category": Category.GAS,
		"color": Color(1.0, 0.38, 0.10, 1.0),
		"variation": 0.18,
		"density": 1,
		"flammable": false,
		"explosive": false,
	},
	SMOKE: {
		"name": "Humo",
		"key": "6",
		"category": Category.GAS,
		"color": Color(0.32, 0.34, 0.38, 1.0),
		"variation": 0.06,
		"density": 1,
		"flammable": false,
		"explosive": false,
	},
	LAVA: {
		"name": "Lava",
		"key": "7",
		"category": Category.LIQUID,
		"color": Color(0.96, 0.24, 0.04, 1.0),
		"variation": 0.14,
		"density": 4,
		"flammable": false,
		"explosive": false,
	},
	TNT: {
		"name": "TNT",
		"key": "8",
		"category": Category.SOLID,
		"color": Color(0.84, 0.14, 0.18, 1.0),
		"variation": 0.06,
		"density": 9,
		"flammable": false,
		"explosive": true,
	},
	ICE: {
		"name": "Hielo",
		"key": "9",
		"category": Category.SOLID,
		"color": Color(0.64, 0.89, 0.98, 1.0),
		"variation": 0.05,
		"density": 7,
		"flammable": false,
		"explosive": false,
	},
	PLANT: {
		"name": "Planta",
		"key": "P",
		"category": Category.SOLID,
		"color": Color(0.22, 0.72, 0.28, 1.0),
		"variation": 0.10,
		"density": 6,
		"flammable": true,
		"explosive": false,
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
	EMPTY,
]


static func get_color(element_id: int, seed_byte: int) -> Color:
	var info: Dictionary = DATA.get(element_id, DATA[EMPTY])
	var base: Color = info["color"]
	var variation: float = info["variation"]
	if variation <= 0.0:
		return base
	var offset: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * variation
	if element_id == FIRE:
		return Color(
			clampf(base.r + offset * 0.4, 0.75, 1.0),
			clampf(base.g + offset * 1.4, 0.12, 0.88),
			clampf(base.b + offset * 0.3, 0.02, 0.25),
			1.0
		)
	if element_id == LAVA:
		return Color(
			clampf(base.r + offset * 0.3, 0.82, 1.0),
			clampf(base.g + offset * 1.6, 0.08, 0.62),
			clampf(base.b + offset * 0.2, 0.0, 0.12),
			1.0
		)
	return Color(
		clampf(base.r + offset, 0.0, 1.0),
		clampf(base.g + offset, 0.0, 1.0),
		clampf(base.b + offset, 0.0, 1.0),
		1.0
	)


static func get_element_name(element_id: int) -> String:
	return DATA.get(element_id, DATA[EMPTY])["name"]


static func is_flammable(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["flammable"]


static func is_explosive(element_id: int) -> bool:
	return DATA.get(element_id, DATA[EMPTY])["explosive"]


static func get_density(element_id: int) -> int:
	return DATA.get(element_id, DATA[EMPTY])["density"]
