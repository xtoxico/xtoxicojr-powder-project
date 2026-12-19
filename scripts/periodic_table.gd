class_name PeriodicTable
extends Object

## Tabla Periódica completa (118 elementos reales, Z = 1..118).
## Cada elemento químico se mapea a un ID único en la rejilla: CHEM_BASE + Z (101..218).

const CHEM_BASE: int = 100
const MAX_Z: int = 118

# Familias químicas
const FAM_NONMETAL: int = 0
const FAM_NOBLE: int = 1
const FAM_ALKALI: int = 2
const FAM_ALKALINE: int = 3
const FAM_METALLOID: int = 4
const FAM_HALOGEN: int = 5
const FAM_POST_TRANS: int = 6
const FAM_TRANSITION: int = 7
const FAM_LANTHANIDE: int = 8
const FAM_ACTINIDE: int = 9

# Estados físicos a temperatura ambiente (22 °C)
const STATE_SOLID: int = 0
const STATE_LIQUID: int = 1
const STATE_GAS: int = 2

const FAMILY_NAMES: Array[String] = [
	"No metal",
	"Gas noble",
	"Metal alcalino",
	"Alcalinotérreo",
	"Metaloide",
	"Halógeno",
	"Metal post-transición",
	"Metal de transición",
	"Lantánido",
	"Actínido",
]

const FAMILY_COLORS: Array[Color] = [
	Color(0.26, 0.76, 0.42, 1.0), # No metal
	Color(0.58, 0.46, 0.96, 1.0), # Gas noble
	Color(0.92, 0.34, 0.32, 1.0), # Metal alcalino
	Color(0.94, 0.60, 0.24, 1.0), # Alcalinotérreo
	Color(0.24, 0.72, 0.72, 1.0), # Metaloide
	Color(0.76, 0.88, 0.22, 1.0), # Halógeno
	Color(0.46, 0.66, 0.82, 1.0), # Post-transición
	Color(0.64, 0.68, 0.76, 1.0), # Transición
	Color(0.84, 0.50, 0.76, 1.0), # Lantánido
	Color(0.32, 0.88, 0.38, 1.0), # Actínido (radiactivo!)
]

# Formato compacto por elemento (índice 0 = Z=1 .. índice 117 = Z=118):
# [Z, Símbolo, Nombre, Columna(1..18), Fila(1..9; 8=Lantánidos, 9=Actínidos), Familia, Estado, PuntoFusión(°C)]
const RAW_ELEMENTS: Array = [
	[1, "H", "Hidrógeno", 1, 1, 0, 2, -259],
	[2, "He", "Helio", 18, 1, 1, 2, -272],
	[3, "Li", "Litio", 1, 2, 2, 0, 180],
	[4, "Be", "Berilio", 2, 2, 3, 0, 1287],
	[5, "B", "Boro", 13, 2, 4, 0, 2076],
	[6, "C", "Carbono", 14, 2, 0, 0, 3550],
	[7, "N", "Nitrógeno (Gas)", 15, 2, 0, 2, -210],
	[8, "O", "Oxígeno", 16, 2, 0, 2, -219],
	[9, "F", "Flúor", 17, 2, 5, 2, -220],
	[10, "Ne", "Neón", 18, 2, 1, 2, -249],
	[11, "Na", "Sodio", 1, 3, 2, 0, 98],
	[12, "Mg", "Magnesio", 2, 3, 3, 0, 650],
	[13, "Al", "Aluminio", 13, 3, 6, 0, 660],
	[14, "Si", "Silicio", 14, 3, 4, 0, 1414],
	[15, "P", "Fósforo", 15, 3, 0, 0, 44],
	[16, "S", "Azufre", 16, 3, 0, 0, 115],
	[17, "Cl", "Cloro", 17, 3, 5, 2, -101],
	[18, "Ar", "Argón", 18, 3, 1, 2, -189],
	[19, "K", "Potasio", 1, 4, 2, 0, 64],
	[20, "Ca", "Calcio", 2, 4, 3, 0, 842],
	[21, "Sc", "Escandio", 3, 4, 7, 0, 1541],
	[22, "Ti", "Titanio", 4, 4, 7, 0, 1668],
	[23, "V", "Vanadio", 5, 4, 7, 0, 1910],
	[24, "Cr", "Cromo", 6, 4, 7, 0, 1907],
	[25, "Mn", "Manganeso", 7, 4, 7, 0, 1246],
	[26, "Fe", "Hierro", 8, 4, 7, 0, 1538],
	[27, "Co", "Cobalto", 9, 4, 7, 0, 1495],
	[28, "Ni", "Níquel", 10, 4, 7, 0, 1455],
	[29, "Cu", "Cobre", 11, 4, 7, 0, 1085],
	[30, "Zn", "Zinc", 12, 4, 7, 0, 420],
	[31, "Ga", "Galio", 13, 4, 6, 0, 30],
	[32, "Ge", "Germanio", 14, 4, 4, 0, 938],
	[33, "As", "Arsénico", 15, 4, 4, 0, 817],
	[34, "Se", "Selenio", 16, 4, 0, 0, 221],
	[35, "Br", "Bromo", 17, 4, 5, 1, -7],
	[36, "Kr", "Kriptón", 18, 4, 1, 2, -157],
	[37, "Rb", "Rubidio", 1, 5, 2, 0, 39],
	[38, "Sr", "Estroncio", 2, 5, 3, 0, 777],
	[39, "Y", "Itrio", 3, 5, 7, 0, 1526],
	[40, "Zr", "Circonio", 4, 5, 7, 0, 1855],
	[41, "Nb", "Niobio", 5, 5, 7, 0, 2477],
	[42, "Mo", "Molibdeno", 6, 5, 7, 0, 2623],
	[43, "Tc", "Tecnecio", 7, 5, 7, 0, 2157],
	[44, "Ru", "Rutenio", 8, 5, 7, 0, 2334],
	[45, "Rh", "Rodio", 9, 5, 7, 0, 1964],
	[46, "Pd", "Paladio", 10, 5, 7, 0, 1555],
	[47, "Ag", "Plata", 11, 5, 7, 0, 962],
	[48, "Cd", "Cadmio", 12, 5, 7, 0, 321],
	[49, "In", "Indio", 13, 5, 6, 0, 157],
	[50, "Sn", "Estaño", 14, 5, 6, 0, 232],
	[51, "Sb", "Antimonio", 15, 5, 4, 0, 631],
	[52, "Te", "Telurio", 16, 5, 4, 0, 450],
	[53, "I", "Yodo", 17, 5, 5, 0, 114],
	[54, "Xe", "Xenón", 18, 5, 1, 2, -112],
	[55, "Cs", "Cesio", 1, 6, 2, 0, 29],
	[56, "Ba", "Bario", 2, 6, 3, 0, 727],
	[57, "La", "Lantano", 4, 8, 8, 0, 920],
	[58, "Ce", "Cerio", 5, 8, 8, 0, 795],
	[59, "Pr", "Praseodimio", 6, 8, 8, 0, 935],
	[60, "Nd", "Neodimio", 7, 8, 8, 0, 1024],
	[61, "Pm", "Prometio", 8, 8, 8, 0, 1042],
	[62, "Sm", "Samario", 9, 8, 8, 0, 1072],
	[63, "Eu", "Europio", 10, 8, 8, 0, 826],
	[64, "Gd", "Gadolinio", 11, 8, 8, 0, 1312],
	[65, "Tb", "Terbio", 12, 8, 8, 0, 1356],
	[66, "Dy", "Disprosio", 13, 8, 8, 0, 1407],
	[67, "Ho", "Holmio", 14, 8, 8, 0, 1461],
	[68, "Er", "Erbio", 15, 8, 8, 0, 1529],
	[69, "Tm", "Tulio", 16, 8, 8, 0, 1545],
	[70, "Yb", "Iterbio", 17, 8, 8, 0, 824],
	[71, "Lu", "Lutecio", 18, 8, 8, 0, 1652],
	[72, "Hf", "Hafnio", 4, 6, 7, 0, 2233],
	[73, "Ta", "Tantalio", 5, 6, 7, 0, 3017],
	[74, "W", "Tungsteno", 6, 6, 7, 0, 3422],
	[75, "Re", "Renio", 7, 6, 7, 0, 3186],
	[76, "Os", "Osmio", 8, 6, 7, 0, 3033],
	[77, "Ir", "Iridio", 9, 6, 7, 0, 2446],
	[78, "Pt", "Platino", 10, 6, 7, 0, 1768],
	[79, "Au", "Oro", 11, 6, 7, 0, 1064],
	[80, "Hg", "Mercurio", 12, 6, 7, 1, -39],
	[81, "Tl", "Talio", 13, 6, 6, 0, 304],
	[82, "Pb", "Plomo", 14, 6, 6, 0, 327],
	[83, "Bi", "Bismuto", 15, 6, 6, 0, 271],
	[84, "Po", "Polonio", 16, 6, 6, 0, 254],
	[85, "At", "Astato", 17, 6, 5, 0, 302],
	[86, "Rn", "Radón", 18, 6, 1, 2, -71],
	[87, "Fr", "Francio", 1, 7, 2, 0, 27],
	[88, "Ra", "Radio", 2, 7, 3, 0, 700],
	[89, "Ac", "Actinio", 4, 9, 9, 0, 1050],
	[90, "Th", "Torio", 5, 9, 9, 0, 1750],
	[91, "Pa", "Protactinio", 6, 9, 9, 0, 1568],
	[92, "U", "Uranio", 7, 9, 9, 0, 1132],
	[93, "Np", "Neptunio", 8, 9, 9, 0, 644],
	[94, "Pu", "Plutonio (Pu)", 9, 9, 9, 0, 640],
	[95, "Am", "Americio", 10, 9, 9, 0, 1176],
	[96, "Cm", "Curio", 11, 9, 9, 0, 1345],
	[97, "Bk", "Berkelio", 12, 9, 9, 0, 986],
	[98, "Cf", "Californio", 13, 9, 9, 0, 900],
	[99, "Es", "Einstenio", 14, 9, 9, 0, 860],
	[100, "Fm", "Fermio", 15, 9, 9, 0, 1527],
	[101, "Md", "Mendelevio", 16, 9, 9, 0, 827],
	[102, "No", "Nobelio", 17, 9, 9, 0, 827],
	[103, "Lr", "Lawrencio", 18, 9, 9, 0, 1627],
	[104, "Rf", "Rutherfordio", 4, 7, 7, 0, 2100],
	[105, "Db", "Dubnio", 5, 7, 7, 0, 2100],
	[106, "Sg", "Seaborgio", 6, 7, 7, 0, 2100],
	[107, "Bh", "Bohrio", 7, 7, 7, 0, 2100],
	[108, "Hs", "Hasio", 8, 7, 7, 0, 2100],
	[109, "Mt", "Meitnerio", 9, 7, 7, 0, 2100],
	[110, "Ds", "Darmstatio", 10, 7, 7, 0, 2100],
	[111, "Rg", "Roentgenio", 11, 7, 7, 0, 2100],
	[112, "Cn", "Copernicio", 12, 7, 7, 1, 10],
	[113, "Nh", "Nihonio", 13, 7, 6, 0, 430],
	[114, "Fl", "Flerovio", 14, 7, 6, 0, 70],
	[115, "Mc", "Moscovio", 15, 7, 6, 0, 400],
	[116, "Lv", "Livermorio", 16, 7, 6, 0, 400],
	[117, "Ts", "Teneso", 17, 7, 5, 0, 400],
	[118, "Og", "Oganesón", 18, 7, 1, 0, 50],
]

# Colores especiales icónicos para elementos famosos
const SPECIAL_COLORS: Dictionary = {
	1: Color(0.86, 0.94, 1.0, 1.0),   # H
	2: Color(1.0, 0.86, 0.92, 1.0),   # He
	6: Color(0.16, 0.17, 0.20, 1.0),  # C
	8: Color(0.42, 0.78, 1.0, 1.0),   # O
	10: Color(1.0, 0.36, 0.16, 1.0),  # Ne
	11: Color(0.82, 0.84, 0.88, 1.0), # Na
	15: Color(0.96, 0.92, 0.65, 1.0), # P
	16: Color(0.95, 0.90, 0.18, 1.0), # S
	17: Color(0.68, 0.94, 0.28, 1.0), # Cl
	26: Color(0.54, 0.56, 0.62, 1.0), # Fe
	29: Color(0.82, 0.45, 0.24, 1.0), # Cu
	31: Color(0.76, 0.82, 0.90, 1.0), # Ga
	35: Color(0.58, 0.16, 0.12, 1.0), # Br
	47: Color(0.88, 0.90, 0.94, 1.0), # Ag
	74: Color(0.36, 0.38, 0.44, 1.0), # W
	79: Color(0.98, 0.80, 0.18, 1.0), # Au (Oro!)
	80: Color(0.80, 0.84, 0.90, 1.0), # Hg (Mercurio!)
	82: Color(0.38, 0.40, 0.48, 1.0), # Pb (Plomo)
	92: Color(0.26, 0.92, 0.32, 1.0), # U (Uranio!)
	94: Color(0.22, 0.98, 0.50, 1.0), # Pu (Plutonio!)
}


static func is_chem_id(element_id: int) -> bool:
	return element_id > CHEM_BASE and element_id <= CHEM_BASE + MAX_Z


static func id_to_z(element_id: int) -> int:
	return element_id - CHEM_BASE


static func z_to_id(z: int) -> int:
	return CHEM_BASE + clampi(z, 1, MAX_Z)


static func get_raw(z: int) -> Array:
	if z < 1 or z > MAX_Z:
		return RAW_ELEMENTS[0]
	return RAW_ELEMENTS[z - 1]


static func get_symbol(z: int) -> String:
	return str(get_raw(z)[1])


static func get_name(z: int) -> String:
	return str(get_raw(z)[2])


static func get_col(z: int) -> int:
	return int(get_raw(z)[3])


static func get_row(z: int) -> int:
	return int(get_raw(z)[4])


static func get_family(z: int) -> int:
	return int(get_raw(z)[5])


static func get_state(z: int) -> int:
	return int(get_raw(z)[6])


static func get_melting_point(z: int) -> float:
	return float(get_raw(z)[7])


static func is_radioactive(z: int) -> bool:
	return z >= 84 or z == 43 or z == 61


static func is_conductive_metal(z: int) -> bool:
	var fam: int = get_family(z)
	return fam == FAM_TRANSITION or fam == FAM_POST_TRANS or fam == FAM_ALKALI or fam == FAM_ALKALINE or fam == FAM_LANTHANIDE or fam == FAM_ACTINIDE


static func is_ferromagnetic(z: int) -> bool:
	return z == 26 or z == 27 or z == 28 or z == 60 or z == 64


static func get_color(z: int, aux: int = 0) -> Color:
	# Metal electrificado o Gas noble brillando como tubo de Neón!
	var fam: int = get_family(z)
	if fam == FAM_NOBLE and aux > 0:
		match z:
			2: return Color(1.0, 0.72, 0.85, 1.0)
			10: return Color(1.0, 0.28, 0.08, 1.0)
			18: return Color(0.65, 0.35, 1.0, 1.0)
			36: return Color(0.75, 0.92, 1.0, 1.0)
			54: return Color(0.32, 0.62, 1.0, 1.0)
			_: return Color(0.85, 0.45, 1.0, 1.0)
	if is_conductive_metal(z) and aux >= 4:
		return Color(1.0, 0.94, 0.35, 1.0)
	if SPECIAL_COLORS.has(z):
		return SPECIAL_COLORS[z]
	return FAMILY_COLORS[clampi(fam, 0, FAMILY_COLORS.size() - 1)]


static func get_behavior_hint(z: int) -> String:
	var fam: int = get_family(z)
	if z == 1: return "Gas ultraligero e inflamable: ¡explota con fuego o chispas!"
	if z == 6: return "Absorbe neutrones y resiste temperaturas extremas (3550 °C)."
	if z == 8: return "Gas que aviva el fuego y explosiones."
	if z == 15: return "Fósforo reactivo: se incendia solo a 44 °C!"
	if z == 31: return "Metal sólido que se derrite en líquido a solo 30 °C."
	if z == 79: return "Metal precioso noble, conductor y resistente al ácido."
	if z == 80: return "Metal líquido plateado, muy denso y conductor eléctrico."
	if z == 92: return "Radiactivo: emite neutrones y se fisiona en Bario (Ba) + Kriptón (Kr) o Plomo (Pb)!"
	if z == 94: return "Fisión nuclear en cadena de altísima energía!"
	if fam == FAM_ALKALI: return "Metal alcalino: ¡reacciona y EXPLOTA al tocar Agua!"
	if fam == FAM_NOBLE: return "Gas noble inerte: ¡brilla como un tubo de Neón al recibir electricidad!"
	if fam == FAM_HALOGEN: return "Halógeno muy reactivo y corrosivo (ataca metales y orgánicos)."
	if is_radioactive(z): return "Radiactivo: emite neutrones y decae poco a poco en elementos más estables."
	if is_ferromagnetic(z): return "Metal ferromagnético: conducirá electricidad y será atraído por Imanes."
	if fam == FAM_TRANSITION or fam == FAM_POST_TRANS: return "Metal conductor eléctrico con punto de fusión real."
	if fam == FAM_ALKALINE: return "Metal reactivo que arde con brillo intenso al calentarse."
	return "Elemento químico real (%s, fusión %d °C)." % [FAMILY_NAMES[fam], int(get_melting_point(z))]
