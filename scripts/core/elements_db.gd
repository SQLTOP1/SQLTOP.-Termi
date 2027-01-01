extends RefCounted
class_name ElementsDB

# Arquitectura extensible de la Tabla Periódica (lista para ampliar a los 118 elementos)
# Cada entrada: z (número atómico), symbol, name, color, ore_block, raw_id, ingot_id, min_y, max_y, rarity
const ELEMENTS := {
	"Li": { "z": 3,  "symbol": "Li", "name": "Litio",    "color": Color("#D67CB0"), "ore_block": 22, "raw_id": 40, "ingot_id": 49, "min_y": 2, "max_y": 8,  "rarity": 0.965 },
	"C":  { "z": 6,  "symbol": "C",  "name": "Carbón",   "color": Color("#30343E"), "ore_block": 12, "raw_id": 30, "ingot_id": 30, "min_y": 2, "max_y": 16, "rarity": 0.915 },
	"Al": { "z": 13, "symbol": "Al", "name": "Aluminio", "color": Color("#B6C0CC"), "ore_block": 20, "raw_id": 38, "ingot_id": 47, "min_y": 2, "max_y": 12, "rarity": 0.950 },
	"Si": { "z": 14, "symbol": "Si", "name": "Silicio",  "color": Color("#7698BA"), "ore_block": 18, "raw_id": 36, "ingot_id": 46, "min_y": 3, "max_y": 14, "rarity": 0.942 },
	"S":  { "z": 16, "symbol": "S",  "name": "Azufre",   "color": Color("#DACC30"), "ore_block": 19, "raw_id": 37, "ingot_id": 37, "min_y": 2, "max_y": 11, "rarity": 0.952 },
	"Ti": { "z": 22, "symbol": "Ti", "name": "Titanio",  "color": Color("#72809C"), "ore_block": 21, "raw_id": 39, "ingot_id": 48, "min_y": 1, "max_y": 6,  "rarity": 0.974 },
	"Fe": { "z": 26, "symbol": "Fe", "name": "Hierro",   "color": Color("#BA8E72"), "ore_block": 13, "raw_id": 31, "ingot_id": 41, "min_y": 2, "max_y": 14, "rarity": 0.930 },
	"Cu": { "z": 29, "symbol": "Cu", "name": "Cobre",    "color": Color("#C6703E"), "ore_block": 14, "raw_id": 32, "ingot_id": 42, "min_y": 3, "max_y": 15, "rarity": 0.934 },
	"Ag": { "z": 47, "symbol": "Ag", "name": "Plata",    "color": Color("#C4CEDB"), "ore_block": 17, "raw_id": 35, "ingot_id": 45, "min_y": 2, "max_y": 9,  "rarity": 0.960 },
	"Sn": { "z": 50, "symbol": "Sn", "name": "Estaño",   "color": Color("#A8B2BA"), "ore_block": 15, "raw_id": 33, "ingot_id": 43, "min_y": 3, "max_y": 13, "rarity": 0.946 },
	"Au": { "z": 79, "symbol": "Au", "name": "Oro",      "color": Color("#EABC2E"), "ore_block": 16, "raw_id": 34, "ingot_id": 44, "min_y": 1, "max_y": 7,  "rarity": 0.968 }
}

# Recetas del Horno de Fundición y Aleaciones Químicas
# mat2 = 0 significa fundición pura; mat2 > 0 significa aleación de 2 materiales
const SMELT_RECIPES := [
	# Fundición pura
	{ "mat1": 31, "mat2": 0,  "out": 41, "qty": 1, "label": "Lingote de Hierro (Fe)",    "formula": "Fe bruto + Combustible" },
	{ "mat1": 32, "mat2": 0,  "out": 42, "qty": 1, "label": "Lingote de Cobre (Cu)",     "formula": "Cu bruto + Combustible" },
	{ "mat1": 33, "mat2": 0,  "out": 43, "qty": 1, "label": "Lingote de Estaño (Sn)",    "formula": "Sn bruto + Combustible" },
	{ "mat1": 34, "mat2": 0,  "out": 44, "qty": 1, "label": "Lingote de Oro (Au)",       "formula": "Au bruto + Combustible" },
	{ "mat1": 35, "mat2": 0,  "out": 45, "qty": 1, "label": "Lingote de Plata (Ag)",     "formula": "Ag bruto + Combustible" },
	{ "mat1": 36, "mat2": 0,  "out": 46, "qty": 1, "label": "Cristal de Silicio (Si)",   "formula": "Si bruto + Combustible" },
	{ "mat1": 38, "mat2": 0,  "out": 47, "qty": 1, "label": "Lingote de Aluminio (Al)",  "formula": "Al bruto + Combustible" },
	{ "mat1": 39, "mat2": 0,  "out": 48, "qty": 1, "label": "Lingote de Titanio (Ti)",   "formula": "Ti bruto + Combustible" },
	{ "mat1": 40, "mat2": 0,  "out": 49, "qty": 1, "label": "Celda de Litio (Li)",       "formula": "Li bruto + Combustible" },
	{ "mat1": 23, "mat2": 0,  "out": 26, "qty": 1, "label": "Carne Asada",               "formula": "Carne Cruda + Combustible" },
	# Aleaciones químicas realistas
	{ "mat1": 42, "mat2": 43, "out": 50, "qty": 2, "label": "Aleación: Bronce (Cu+Sn)",  "formula": "Cu + Sn + Combustible" },
	{ "mat1": 41, "mat2": 30, "out": 51, "qty": 1, "label": "Aleación: Acero (Fe+C)",    "formula": "Fe + C + Combustible" },
	{ "mat1": 48, "mat2": 47, "out": 52, "qty": 2, "label": "Aleación Titanio (Ti+Al)",  "formula": "Ti + Al + Combustible" },
	{ "mat1": 46, "mat2": 30, "out": 53, "qty": 2, "label": "Cristal Reforzado (Si+C)",  "formula": "Si + C + Combustible" },
	{ "mat1": 37, "mat2": 30, "out": 54, "qty": 2, "label": "Pólvora (S+C)",             "formula": "S + C + Combustible" }
]

const FUELS: Array[int] = [30, 4, 5] # Carbón (C), Tronco, Tablones

static func get_ore_drop_id(block_id: int) -> int:
	for k in ELEMENTS.keys():
		var e: Dictionary = ELEMENTS[k]
		if int(e["ore_block"]) == block_id:
			return int(e["raw_id"])
	return block_id

static func get_symbol_for_item(item_id: int) -> String:
	for k in ELEMENTS.keys():
		var e: Dictionary = ELEMENTS[k]
		if int(e["raw_id"]) == item_id or int(e["ingot_id"]) == item_id or int(e["ore_block"]) == item_id:
			return str(e["symbol"])
	match item_id:
		8: return "Pr"
		50: return "CuSn"
		51: return "FeC"
		52: return "TiAl"
		53: return "SiC"
		54: return "SC"
		_: return ""
