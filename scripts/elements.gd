class_name Elements
extends Object

## Definición de todos los elementos de "xtoxicojr powder project".
## Para añadir un elemento nuevo:
##   1. Añade una constante con el siguiente número libre.
##   2. Añade sus datos en el diccionario DATA.
##   3. (Opcional) Añade su comportamiento en scripts/voxel_world.gd.

const EMPTY: int = 0
const SAND: int = 1
const STONE: int = 2
const WATER: int = 3
const WOOD: int = 4
const FIRE: int = 5
const SMOKE: int = 6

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
	},
	SAND: {
		"name": "Arena",
		"key": "1",
		"category": Category.POWDER,
		"color": Color(0.92, 0.78, 0.42, 1.0),
		"variation": 0.08,
		"density": 3,
		"flammable": false,
	},
	STONE: {
		"name": "Piedra",
		"key": "2",
		"category": Category.SOLID,
		"color": Color(0.50, 0.53, 0.58, 1.0),
		"variation": 0.07,
		"density": 10,
		"flammable": false,
	},
	WATER: {
		"name": "Agua",
		"key": "3",
		"category": Category.LIQUID,
		"color": Color(0.18, 0.56, 0.92, 1.0),
		"variation": 0.05,
		"density": 2,
		"flammable": false,
	},
	WOOD: {
		"name": "Madera",
		"key": "4",
		"category": Category.SOLID,
		"color": Color(0.49, 0.30, 0.16, 1.0),
		"variation": 0.07,
		"density": 8,
		"flammable": true,
	},
	FIRE: {
		"name": "Fuego",
		"key": "5",
		"category": Category.GAS,
		"color": Color(1.0, 0.38, 0.10, 1.0),
		"variation": 0.18,
		"density": 1,
		"flammable": false,
	},
	SMOKE: {
		"name": "Humo",
		"key": "6",
		"category": Category.GAS,
		"color": Color(0.32, 0.34, 0.38, 1.0),
		"variation": 0.06,
		"density": 1,
		"flammable": false,
	},
}

const PALETTE_ORDER: Array[int] = [
	SAND,
	STONE,
	WATER,
	WOOD,
	FIRE,
	SMOKE,
	EMPTY,
]


static func get_color(element_id: int, seed_byte: int) -> Color:
	var info: Dictionary = DATA.get(element_id, DATA[EMPTY])
	var base: Color = info["color"]
	var variation: float = info["variation"]
	if variation <= 0.0:
		return base
	# Convertimos seed_byte (0..255) en un desplazamiento estable entre -variation y +variation
	var offset: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * variation
	if element_id == FIRE:
		# El fuego oscila entre amarillo brillante y rojo intenso
		return Color(
			clampf(base.r + offset * 0.4, 0.75, 1.0),
			clampf(base.g + offset * 1.4, 0.12, 0.88),
			clampf(base.b + offset * 0.3, 0.02, 0.25),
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


static func get_density(element_id: int) -> int:
	return DATA.get(element_id, DATA[EMPTY])["density"]
