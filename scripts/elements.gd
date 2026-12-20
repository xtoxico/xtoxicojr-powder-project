class_name Elements
extends Object

## Definición de todos los elementos de "xtoxicojr powder project" (v0.6 Ultimate).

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
const GPUMP: int = 20
const MAGNET: int = 21
const IRON_DUST: int = 22
const PLUTONIUM: int = 23
const NEUTRON: int = 24
const GRAPHITE: int = 25
const LASER: int = 26
const PHOTON: int = 27
const MIRROR: int = 28
const BATTERY: int = 29
const SWITCH: int = 30
const LED: int = 31
const SNOW: int = 32
const FIREWORK: int = 33
const ANT: int = 34
const VIRUS: int = 35
const CURE: int = 36
const NOTE_BLOCK: int = 37
const DELAY: int = 38
const NOT_GATE: int = 39
const CANNON: int = 40
const EVENT_HORIZON: int = 41
const LIGHT_BLOCK: int = 42
const ANTI_VOID: int = 43
const ROTARY_MOTOR: int = 44
const STAR_CORE: int = 45
const PLANET_CORE: int = 46
const PLASMA: int = 47
const THRUSTER: int = 48

const AMBIENT_TEMP: float = 22.0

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
		"name": "Borrar", "key": "0", "tab": "all",
		"category": Category.EMPTY, "color": Color(0.25, 0.25, 0.28, 1.0), "variation": 0.0,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.05,
	},
	SAND: {
		"name": "Arena", "key": "1", "tab": "basic",
		"category": Category.POWDER, "color": Color(0.92, 0.78, 0.42, 1.0), "variation": 0.08,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.14,
	},
	STONE: {
		"name": "Piedra", "key": "2", "tab": "basic",
		"category": Category.SOLID, "color": Color(0.50, 0.53, 0.58, 1.0), "variation": 0.07,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.16,
	},
	WATER: {
		"name": "Agua", "key": "3", "tab": "basic",
		"category": Category.LIQUID, "color": Color(0.18, 0.56, 0.92, 1.0), "variation": 0.05,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 20.0, "conductivity": 0.25,
	},
	WOOD: {
		"name": "Madera", "key": "4", "tab": "basic",
		"category": Category.SOLID, "color": Color(0.49, 0.30, 0.16, 1.0), "variation": 0.07,
		"flammable": true, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.08,
	},
	FIRE: {
		"name": "Fuego", "key": "5", "tab": "basic",
		"category": Category.GAS, "color": Color(1.0, 0.42, 0.10, 1.0), "variation": 0.18,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 850.0, "conductivity": 0.35,
	},
	SMOKE: {
		"name": "Humo", "key": "6", "tab": "basic",
		"category": Category.GAS, "color": Color(0.32, 0.34, 0.38, 1.0), "variation": 0.06,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 120.0, "conductivity": 0.10,
	},
	LAVA: {
		"name": "Lava", "key": "7", "tab": "basic",
		"category": Category.LIQUID, "color": Color(1.0, 0.28, 0.04, 1.0), "variation": 0.15,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 1250.0, "conductivity": 0.30,
	},
	TNT: {
		"name": "TNT", "key": "8", "tab": "basic",
		"category": Category.SOLID, "color": Color(0.84, 0.14, 0.18, 1.0), "variation": 0.06,
		"flammable": false, "explosive": true, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.12,
	},
	ICE: {
		"name": "Hielo", "key": "9", "tab": "basic",
		"category": Category.SOLID, "color": Color(0.64, 0.89, 0.98, 1.0), "variation": 0.05,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": -18.0, "conductivity": 0.22,
	},
	SNOW: {
		"name": "Nieve", "key": "", "tab": "basic",
		"category": Category.POWDER, "color": Color(0.92, 0.96, 1.0, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": -8.0, "conductivity": 0.15,
	},
	PLANT: {
		"name": "Planta", "key": "P", "tab": "life",
		"category": Category.SOLID, "color": Color(0.22, 0.72, 0.28, 1.0), "variation": 0.10,
		"flammable": true, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.10,
	},
	OIL: {
		"name": "Aceite", "key": "O", "tab": "basic",
		"category": Category.LIQUID, "color": Color(0.28, 0.19, 0.11, 1.0), "variation": 0.05,
		"flammable": true, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.14,
	},
	GUNPOWDER: {
		"name": "Pólvora", "key": "B", "tab": "basic",
		"category": Category.POWDER, "color": Color(0.22, 0.22, 0.25, 1.0), "variation": 0.06,
		"flammable": false, "explosive": true, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.12,
	},
	ACID: {
		"name": "Ácido", "key": "X", "tab": "lab",
		"category": Category.LIQUID, "color": Color(0.42, 0.98, 0.18, 1.0), "variation": 0.10,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 35.0, "conductivity": 0.20,
	},
	GLASS: {
		"name": "Vidrio", "key": "G", "tab": "lab",
		"category": Category.SOLID, "color": Color(0.70, 0.92, 0.98, 0.36), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": true,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.10,
	},
	NITROGEN: {
		"name": "Nitrógeno", "key": "N", "tab": "lab",
		"category": Category.LIQUID, "color": Color(0.45, 0.84, 1.0, 1.0), "variation": 0.08,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": -196.0, "conductivity": 0.42,
	},
	CLONE: {
		"name": "Clonador", "key": "K", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.98, 0.84, 0.16, 1.0), "variation": 0.05,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.05,
	},
	VOID: {
		"name": "Agujero N.", "key": "V", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.18, 0.04, 0.30, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.02,
	},
	EVENT_HORIZON: {
		"name": "Horizonte", "key": "", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.02, 0.01, 0.04, 1.0), "variation": 0.01,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": -260.0, "conductivity": 0.01,
	},
	LIGHT_BLOCK: {
		"name": "Bloque Luz", "key": "", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(1.0, 0.88, 0.48, 1.0), "variation": 0.10,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 220.0, "conductivity": 0.05,
	},
	ANTI_VOID: {
		"name": "Anti-Aguj. N.", "key": "", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.88, 0.96, 1.0, 1.0), "variation": 0.06,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": -180.0, "conductivity": 0.05,
	},
	ROTARY_MOTOR: {
		"name": "Motor Giro 3D", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.24, 0.78, 0.92, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 25.0, "conductivity": 0.35,
	},
	STAR_CORE: {
		"name": "Estrella 3D", "key": "", "tab": "nuclear",
		"category": Category.SPECIAL, "color": Color(1.0, 0.92, 0.42, 1.0), "variation": 0.12,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 2800.0, "conductivity": 0.45,
	},
	PLANET_CORE: {
		"name": "Núcleo Planeta", "key": "", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.22, 0.68, 0.94, 1.0), "variation": 0.06,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 25.0, "conductivity": 0.25,
	},
	PLASMA: {
		"name": "Plasma", "key": "", "tab": "nuclear",
		"category": Category.GAS, "color": Color(0.72, 0.28, 1.0, 1.0), "variation": 0.18,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": true, "default_temp": 2400.0, "conductivity": 0.65,
	},
	THRUSTER: {
		"name": "Propulsor 3D", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.88, 0.36, 0.16, 1.0), "variation": 0.05,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 45.0, "conductivity": 0.30,
	},
	GPUMP: {
		"name": "Bomba Grav.", "key": "U", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.68, 0.28, 0.98, 1.0), "variation": 0.06,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.08,
	},
	MAGNET: {
		"name": "Imán", "key": "I", "tab": "lab",
		"category": Category.SPECIAL, "color": Color(0.92, 0.16, 0.42, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.35,
	},
	IRON_DUST: {
		"name": "Hierro Polvo", "key": "J", "tab": "lab",
		"category": Category.POWDER, "color": Color(0.48, 0.50, 0.56, 1.0), "variation": 0.08,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": true, "default_temp": 22.0, "conductivity": 0.50,
	},
	METAL: {
		"name": "Metal", "key": "T", "tab": "tech",
		"category": Category.SOLID, "color": Color(0.62, 0.67, 0.74, 1.0), "variation": 0.05,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 22.0, "conductivity": 0.55,
	},
	SPARK: {
		"name": "Chispa", "key": "Z", "tab": "tech",
		"category": Category.GAS, "color": Color(1.0, 0.96, 0.35, 1.0), "variation": 0.12,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": true, "default_temp": 1600.0, "conductivity": 0.40,
	},
	BATTERY: {
		"name": "Batería", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.74, 0.94, 0.18, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 28.0, "conductivity": 0.30,
	},
	SWITCH: {
		"name": "Interruptor", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.75, 0.42, 0.18, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.25,
	},
	LED: {
		"name": "LED RGB", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.24, 0.28, 0.34, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.20,
	},
	NOTE_BLOCK: {
		"name": "Nota Musical", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.86, 0.36, 0.92, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.20,
	},
	DELAY: {
		"name": "Temporizador", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.28, 0.62, 0.88, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.20,
	},
	NOT_GATE: {
		"name": "Puerta NOT", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.95, 0.48, 0.18, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.20,
	},
	CANNON: {
		"name": "Cañón", "key": "", "tab": "tech",
		"category": Category.SPECIAL, "color": Color(0.26, 0.28, 0.36, 1.0), "variation": 0.03,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.30,
	},
	PLUTONIUM: {
		"name": "Plutonio", "key": "", "tab": "nuclear",
		"category": Category.POWDER, "color": Color(0.28, 0.88, 0.34, 1.0), "variation": 0.10,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 65.0, "conductivity": 0.35,
	},
	NEUTRON: {
		"name": "Neutrón", "key": "", "tab": "nuclear",
		"category": Category.GAS, "color": Color(0.55, 0.95, 1.0, 1.0), "variation": 0.10,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 180.0, "conductivity": 0.10,
	},
	GRAPHITE: {
		"name": "Grafito", "key": "", "tab": "nuclear",
		"category": Category.SOLID, "color": Color(0.20, 0.22, 0.28, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.40,
	},
	LASER: {
		"name": "Láser", "key": "", "tab": "nuclear",
		"category": Category.SPECIAL, "color": Color(0.96, 0.12, 0.28, 1.0), "variation": 0.04,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 30.0, "conductivity": 0.20,
	},
	PHOTON: {
		"name": "Fotón", "key": "", "tab": "nuclear",
		"category": Category.GAS, "color": Color(1.0, 0.22, 0.32, 1.0), "variation": 0.12,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 450.0, "conductivity": 0.05,
	},
	MIRROR: {
		"name": "Espejo", "key": "", "tab": "nuclear",
		"category": Category.SOLID, "color": Color(0.84, 0.92, 1.0, 1.0), "variation": 0.02,
		"flammable": false, "explosive": false, "emissive": false, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.25,
	},
	FIREWORK: {
		"name": "Fuego Artif.", "key": "", "tab": "life",
		"category": Category.GAS, "color": Color(1.0, 0.32, 0.78, 1.0), "variation": 0.15,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 40.0, "conductivity": 0.10,
	},
	ANT: {
		"name": "Hormiga 3D", "key": "", "tab": "life",
		"category": Category.SPECIAL, "color": Color(0.95, 0.52, 0.12, 1.0), "variation": 0.08,
		"flammable": true, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 25.0, "conductivity": 0.10,
	},
	VIRUS: {
		"name": "Virus", "key": "", "tab": "life",
		"category": Category.SPECIAL, "color": Color(0.78, 0.12, 0.88, 1.0), "variation": 0.12,
		"flammable": true, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": false, "magnetic": false, "default_temp": 30.0, "conductivity": 0.10,
	},
	CURE: {
		"name": "Cura", "key": "", "tab": "life",
		"category": Category.LIQUID, "color": Color(0.16, 0.96, 0.82, 1.0), "variation": 0.06,
		"flammable": false, "explosive": false, "emissive": true, "translucent": false,
		"acid_proof": true, "magnetic": false, "default_temp": 22.0, "conductivity": 0.20,
	},
}

const PALETTE_ORDER: Array[int] = [
	SAND, STONE, WATER, WOOD, FIRE, SMOKE, LAVA, TNT, ICE, SNOW, OIL, GUNPOWDER,
	ACID, GLASS, NITROGEN, CLONE, VOID, ANTI_VOID, EVENT_HORIZON, LIGHT_BLOCK, PLANET_CORE, GPUMP, MAGNET, IRON_DUST,
	METAL, SPARK, BATTERY, SWITCH, LED, NOTE_BLOCK, DELAY, NOT_GATE, CANNON, ROTARY_MOTOR, THRUSTER,
	PLUTONIUM, NEUTRON, GRAPHITE, LASER, PHOTON, MIRROR, STAR_CORE, PLASMA,
	PLANT, FIREWORK, ANT, VIRUS, CURE,
	EMPTY,
]

const DIR_6: Array[Vector3i] = [
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0),
	Vector3i(0, -1, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]

const NOTE_NAMES: Array[String] = ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si", "Do+"]

static var _lut_ready: bool = false
static var _lut_conductivity: PackedFloat32Array = PackedFloat32Array()
static var _lut_default_temp: PackedFloat32Array = PackedFloat32Array()
static var _lut_flags: PackedByteArray = PackedByteArray() # bit0=valid, 1=flam, 2=expl, 3=emiss, 4=trans, 5=acid_proof, 6=mag


static func ensure_luts() -> void:
	if _lut_ready:
		return
	_lut_conductivity.resize(256)
	_lut_default_temp.resize(256)
	_lut_flags.resize(256)
	_lut_conductivity.fill(0.1)
	_lut_default_temp.fill(AMBIENT_TEMP)
	_lut_flags.fill(0)
	for eid in range(256):
		if DATA.has(eid):
			var info: Dictionary = DATA[eid]
			_lut_conductivity[eid] = float(info.get("conductivity", 0.1))
			_lut_default_temp[eid] = float(info.get("default_temp", AMBIENT_TEMP))
			var f: int = 1
			if bool(info["flammable"]): f |= 2
			if bool(info["explosive"]): f |= 4
			if bool(info["emissive"]): f |= 8
			if bool(info["translucent"]): f |= 16
			if bool(info["acid_proof"]): f |= 32
			if bool(info["magnetic"]): f |= 64
			_lut_flags[eid] = f
		elif PeriodicTable.is_chem_id(eid):
			var z: int = PeriodicTable.id_to_z(eid)
			var fam: int = PeriodicTable.get_family(z)
			_lut_conductivity[eid] = 0.55 if PeriodicTable.is_conductive_metal(z) else 0.14
			_lut_default_temp[eid] = 65.0 if PeriodicTable.is_radioactive(z) else AMBIENT_TEMP
			var f: int = 1
			if z == 1 or z == 12 or z == 15 or z == 16 or fam == PeriodicTable.FAM_ALKALI: f |= 2
			if z == 1 or z == 19 or z == 37 or z == 55 or z == 87: f |= 4
			if PeriodicTable.is_radioactive(z): f |= 8
			if z == 6 or z == 77 or z == 78 or z == 79 or fam == PeriodicTable.FAM_NOBLE or fam == PeriodicTable.FAM_HALOGEN: f |= 32
			if PeriodicTable.is_ferromagnetic(z): f |= 64
			_lut_flags[eid] = f
	_lut_ready = true
	refresh_custom_luts()


static func refresh_custom_luts() -> void:
	if not _lut_ready:
		ensure_luts()
		return
	CustomElements.ensure_loaded()
	for z in range(CustomElements.MIN_Z, CustomElements.MAX_Z + 1):
		var eid: int = CustomElements.z_to_id(z)
		var e: Dictionary = CustomElements.get_entry(z)
		_lut_conductivity[eid] = 0.55 if bool(e["conductive"]) else 0.14
		_lut_default_temp[eid] = 65.0 if bool(e["radioactive"]) else AMBIENT_TEMP
		var f: int = 1
		if bool(e["flammable"]): f |= 2
		if bool(e["explosive"]): f |= 4
		if bool(e["emissive"]) or bool(e["radioactive"]): f |= 8
		if bool(e["acid_proof"]): f |= 32
		if bool(e["magnetic"]): f |= 64
		_lut_flags[eid] = f


static func is_special_block(element_id: int) -> bool:
	return (
		element_id == CLONE or element_id == GPUMP or element_id == MAGNET
		or element_id == BATTERY or element_id == SWITCH or element_id == LED
		or element_id == LASER or element_id == MIRROR or element_id == CANNON
		or element_id == NOTE_BLOCK or element_id == DELAY or element_id == NOT_GATE
		or element_id == ROTARY_MOTOR or element_id == THRUSTER or element_id == PLANET_CORE
	)


static func is_blackhole_part(element_id: int) -> bool:
	return element_id == VOID or element_id == ANTI_VOID or element_id == EVENT_HORIZON or element_id == LIGHT_BLOCK


static func fusion_next_z(element_id: int) -> int:
	## Devuelve el número atómico Z resultante de fusionar 2 partículas iguales de element_id.
	if CustomElements.is_custom_id(element_id):
		var cz: int = CustomElements.id_to_z(element_id)
		return mini(cz + 1, CustomElements.MAX_Z)
	if PeriodicTable.is_chem_id(element_id):
		return PeriodicTable.id_to_z(element_id) + 1 # Og-118 -> 119!
	# Mapeo científico de materiales clásicos a su elemento base + 1
	match element_id:
		SAND, GLASS, LAVA: return 15     # Si(14) -> P(15)
		WATER, ICE, SNOW: return 9       # O(8) -> F(9)
		WOOD, PLANT, OIL, GRAPHITE: return 7 # C(6) -> N(7)
		STONE: return 21                 # Ca(20) -> Sc(21)
		IRON_DUST, METAL: return 27      # Fe(26) -> Co(27)
		NITROGEN, TNT: return 8          # N(7) -> O(8)
		GUNPOWDER: return 17             # S(16) -> Cl(17)
		ACID: return 18                  # Cl(17) -> Ar(18)
		PLUTONIUM: return 95             # Pu(94) -> Am(95)
		_: return 2                      # H(1) -> He(2)


static func is_valid_id(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 1) != 0


static func get_default_temp(element_id: int) -> float:
	if element_id < 0 or element_id > 255:
		return AMBIENT_TEMP
	if not _lut_ready: ensure_luts()
	return _lut_default_temp[element_id]


static func get_conductivity(element_id: int) -> float:
	if element_id < 0 or element_id > 255:
		return 0.1
	if not _lut_ready: ensure_luts()
	return _lut_conductivity[element_id]


static func is_magnetic(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 64) != 0


static func get_thermal_color(temp_c: float) -> Color:
	if temp_c <= -100.0:
		var t: float = clampf((temp_c + 250.0) / 150.0, 0.0, 1.0)
		return Color(0.05, 0.08, 0.38).lerp(Color(0.08, 0.38, 0.92), t)
	if temp_c <= 0.0:
		var t: float = clampf((temp_c + 100.0) / 100.0, 0.0, 1.0)
		return Color(0.08, 0.38, 0.92).lerp(Color(0.10, 0.85, 0.95), t)
	if temp_c <= 50.0:
		var t: float = clampf(temp_c / 50.0, 0.0, 1.0)
		return Color(0.10, 0.85, 0.95).lerp(Color(0.18, 0.78, 0.34), t)
	if temp_c <= 350.0:
		var t: float = clampf((temp_c - 50.0) / 300.0, 0.0, 1.0)
		return Color(0.18, 0.78, 0.34).lerp(Color(1.0, 0.88, 0.14), t)
	if temp_c <= 950.0:
		var t: float = clampf((temp_c - 350.0) / 600.0, 0.0, 1.0)
		return Color(1.0, 0.88, 0.14).lerp(Color(1.0, 0.18, 0.06), t)
	var t_hi: float = clampf((temp_c - 950.0) / 850.0, 0.0, 1.0)
	return Color(1.0, 0.18, 0.06).lerp(Color(1.0, 0.98, 0.92), t_hi)


static func get_anti_color(base_col: Color) -> Color:
	# Paleta invertida + halo neón violeta-cian característica de la Antimateria!
	var inv := Color(
		clampf(1.0 - base_col.r * 0.82, 0.14, 1.0),
		clampf(1.0 - base_col.g * 0.85, 0.10, 1.0),
		clampf(1.0 - base_col.b * 0.70 + 0.18, 0.25, 1.0),
		base_col.a
	)
	return inv.lerp(Color(0.88, 0.22, 1.0, base_col.a), 0.28)


static func get_color(element_id: int, seed_byte: int, aux: int = 0, temp_c: float = AMBIENT_TEMP, is_anti: bool = false) -> Color:
	if is_anti and element_id != EMPTY and not is_blackhole_part(element_id):
		return get_anti_color(get_color(element_id, seed_byte, aux, temp_c, false))
	if CustomElements.is_custom_id(element_id):
		var cz: int = CustomElements.id_to_z(element_id)
		var base_cc: Color = CustomElements.get_color(cz, aux)
		var off_cc: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * 0.06
		var cc := Color(
			clampf(base_cc.r + off_cc, 0.0, 1.0),
			clampf(base_cc.g + off_cc, 0.0, 1.0),
			clampf(base_cc.b + off_cc, 0.0, 1.0),
			1.0
		)
		if temp_c > 450.0:
			cc = cc.lerp(Color(1.0, 0.32, 0.06, 1.0), clampf((temp_c - 450.0) / 900.0, 0.0, 0.65))
		return cc
	if PeriodicTable.is_chem_id(element_id):
		var z: int = PeriodicTable.id_to_z(element_id)
		var base_c: Color = PeriodicTable.get_color(z, aux)
		var off_c: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * 0.05
		var c := Color(
			clampf(base_c.r + off_c, 0.0, 1.0),
			clampf(base_c.g + off_c, 0.0, 1.0),
			clampf(base_c.b + off_c, 0.0, 1.0),
			1.0
		)
		if temp_c > 450.0 and not PeriodicTable.is_radioactive(z):
			c = c.lerp(Color(1.0, 0.32, 0.06, 1.0), clampf((temp_c - 450.0) / 900.0, 0.0, 0.75))
		return c

	var info: Dictionary = DATA.get(element_id, DATA[EMPTY])
	var base: Color = info["color"]
	var variation: float = info["variation"]

	if element_id == METAL and aux >= 4:
		return Color(1.0, 0.94, 0.35, 1.0)
	if element_id == METAL and aux > 0:
		return Color(0.75, 0.78, 0.62, 1.0)
	if element_id == SWITCH:
		return Color(0.22, 0.95, 0.45, 1.0) if aux >= 1 else base
	if element_id == LED:
		if aux > 0:
			return Color.from_hsv(float(seed_byte) / 255.0, 0.88, 1.0, 1.0)
		return base
	if element_id == SPARK and aux > 0:
		# Chispas de colores para fuegos artificiales!
		return Color.from_hsv(float(aux) / 255.0, 0.92, 1.0, 1.0)
	if element_id == NOTE_BLOCK:
		var note_hue: float = float(aux & 7) / 8.0
		return Color.from_hsv(note_hue, 0.80, 1.0 if aux >= 8 else 0.72, 1.0)
	if element_id == DELAY:
		return Color(0.25, 0.95, 1.0, 1.0) if aux > 0 else base
	if element_id == NOT_GATE:
		return Color(1.0, 0.65, 0.22, 1.0) if aux == 0 else Color(0.32, 0.22, 0.18, 1.0)
	if element_id == VOID:
		# Singularidad: más brillante y violeta-blanco conforme crece de nivel!
		var lv: int = clampi(aux, 1, 6)
		return Color(0.18 + lv * 0.08, 0.04 + lv * 0.03, 0.30 + lv * 0.10, 1.0)
	if element_id == LIGHT_BLOCK:
		# Disco de acreción / Anillo de Einstein estilo Gargantúa (dorado) o Anti-Gargantúa (azul-violeta eléctrico!)
		if aux == 3:
			var t_anti: float = float(seed_byte) / 255.0
			return Color(0.24, 0.72, 1.0, 1.0).lerp(Color(0.85, 0.35, 1.0, 1.0), t_anti) # Anillo Anti-Agujero Negro!
		if aux == 2:
			return Color(1.0, 0.97, 0.86, 1.0) # Halo superior/inferior del Anillo de Einstein (blanco-dorado)
		if aux == 1:
			var t_ring: float = float(seed_byte) / 255.0
			return Color(1.0, 0.52, 0.12, 1.0).lerp(Color(1.0, 0.94, 0.66, 1.0), t_ring) # Disco ecuatorial Gargantúa
		return Color(1.0, 0.92, 0.62, 1.0)
	if element_id == EVENT_HORIZON and aux == 1:
		return Color(0.88, 0.95, 1.0, 1.0) # Horizonte blanco-azulado del Anti-Agujero Negro!
	if element_id == ROTARY_MOTOR:
		var axis_m: int = aux % 3
		if axis_m == 1: return Color(0.22, 0.92, 0.65, 1.0)
		if axis_m == 2: return Color(0.96, 0.64, 0.22, 1.0)
		return base
	if element_id == PLASMA:
		var tp: float = float(seed_byte) / 255.0
		return Color(0.58, 0.18, 1.0, 1.0).lerp(Color(0.24, 0.92, 1.0, 1.0), tp)
	if element_id == STAR_CORE:
		var ts: float = float(seed_byte) / 255.0
		return Color(1.0, 0.68, 0.16, 1.0).lerp(Color(1.0, 0.98, 0.86, 1.0), ts)
	if element_id == GPUMP:
		if aux == 1: return Color(0.14, 0.88, 0.96, 1.0)
		if aux == 2: return Color(0.98, 0.36, 0.84, 1.0)
		if aux == 3: return Color(0.98, 0.72, 0.18, 1.0)
		return base
	if element_id == MAGNET:
		return Color(0.18, 0.54, 1.0, 1.0) if aux == 1 else base
	if element_id == CLONE and aux != EMPTY:
		if DATA.has(aux):
			return base.lerp(DATA[aux]["color"], 0.42)
		if PeriodicTable.is_chem_id(aux):
			return base.lerp(PeriodicTable.get_color(PeriodicTable.id_to_z(aux), 0), 0.48)
		if CustomElements.is_custom_id(aux):
			return base.lerp(CustomElements.get_color(CustomElements.id_to_z(aux), 0), 0.48)
	if element_id == FIREWORK:
		return Color.from_hsv(float(seed_byte) / 255.0, 0.90, 1.0, 1.0)

	var col: Color = base
	if variation > 0.0:
		var offset: float = (float(seed_byte) / 255.0 * 2.0 - 1.0) * variation
		if element_id == FIRE:
			col = Color(clampf(base.r + offset * 0.4, 0.75, 1.0), clampf(base.g + offset * 1.4, 0.14, 0.90), clampf(base.b + offset * 0.3, 0.02, 0.25), 1.0)
		elif element_id == LAVA:
			col = Color(clampf(base.r + offset * 0.3, 0.85, 1.0), clampf(base.g + offset * 1.6, 0.10, 0.68), clampf(base.b + offset * 0.2, 0.0, 0.12), 1.0)
		elif element_id == GLASS:
			col = Color(clampf(base.r + offset, 0.5, 1.0), clampf(base.g + offset, 0.7, 1.0), clampf(base.b + offset, 0.8, 1.0), base.a)
		else:
			col = Color(clampf(base.r + offset, 0.0, 1.0), clampf(base.g + offset, 0.0, 1.0), clampf(base.b + offset, 0.0, 1.0), 1.0)

	if temp_c > 450.0 and not bool(info["emissive"]) and not bool(info["translucent"]):
		var glow_t: float = clampf((temp_c - 450.0) / 900.0, 0.0, 0.75)
		col = col.lerp(Color(1.0, 0.32, 0.06, 1.0), glow_t)

	return col


static func is_emissive(element_id: int, aux: int = 0, temp_c: float = AMBIENT_TEMP, is_anti: bool = false) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if is_anti and element_id != EMPTY:
		return true
	if element_id == EVENT_HORIZON and aux == 1:
		return true
	if not _lut_ready: ensure_luts()
	if (_lut_flags[element_id] & 8) != 0:
		return true
	if CustomElements.is_custom_id(element_id):
		var cz: int = CustomElements.id_to_z(element_id)
		var ce: Dictionary = CustomElements.get_entry(cz)
		if bool(ce["emissive"]) or bool(ce["radioactive"]): return true
		if aux >= 4 and bool(ce["conductive"]): return true
		return temp_c > 650.0
	if element_id > PeriodicTable.CHEM_BASE and element_id <= PeriodicTable.CHEM_BASE + PeriodicTable.MAX_Z:
		var z: int = element_id - PeriodicTable.CHEM_BASE
		if aux > 0:
			if PeriodicTable.get_family(z) == PeriodicTable.FAM_NOBLE: return true
			if aux >= 4 and PeriodicTable.is_conductive_metal(z): return true
		return temp_c > 650.0
	if element_id == METAL and aux >= 4: return true
	if element_id == SWITCH and aux >= 1: return true
	if element_id == LED and aux > 0: return true
	if element_id == NOTE_BLOCK and aux >= 8: return true
	if element_id == DELAY and aux > 0: return true
	if element_id == NOT_GATE and aux == 0: return true
	if temp_c > 650.0 and (_lut_flags[element_id] & 16) == 0: return true
	return false


static func is_translucent(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 16) != 0


static func is_flammable(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 2) != 0


static func is_explosive(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 4) != 0


static func is_acid_proof(element_id: int) -> bool:
	if element_id < 0 or element_id > 255:
		return false
	if not _lut_ready: ensure_luts()
	return (_lut_flags[element_id] & 32) != 0


static func get_element_name(element_id: int) -> String:
	if CustomElements.is_custom_id(element_id):
		var cz: int = CustomElements.id_to_z(element_id)
		var ce: Dictionary = CustomElements.get_entry(cz)
		return "%s (%s-#%d)" % [str(ce["name"]), str(ce["symbol"]), cz]
	if PeriodicTable.is_chem_id(element_id):
		var z: int = PeriodicTable.id_to_z(element_id)
		return "%s (%s-%d)" % [PeriodicTable.get_name(z), PeriodicTable.get_symbol(z), z]
	return DATA.get(element_id, DATA[EMPTY])["name"]
