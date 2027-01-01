extends RefCounted
class_name TexFactory

static var _mob_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}
static var _drop_block_mesh_cache: Dictionary = {}
static var _drop_nugget_mesh: ArrayMesh = null
static var _drop_nugget_mat_cache: Dictionary = {}
static var _drop_flat_mat_cache: Dictionary = {}
static var _shared_atlas_mat: StandardMaterial3D = null
static var _drop_atlas_mat: StandardMaterial3D = null

static func _hash(x: int, y: int, seed_v: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

static func _jitter(c: Color, amt: float, x: int, y: int, s: int) -> Color:
	var d: float = (_hash(x, y, s) - 0.5) * 2.0 * amt
	return Color(clampf(c.r + d, 0.0, 1.0), clampf(c.g + d, 0.0, 1.0), clampf(c.b + d, 0.0, 1.0), c.a)

static func get_item_name(id: int) -> String:
	match id:
		1: return "Césped"
		2: return "Tierra"
		3: return "Piedra"
		4: return "Tronco"
		5: return "Tablones"
		6: return "Hojas"
		7: return "Arena"
		8: return "Cristal de Prisma"
		9: return "Piedra Labrada"
		10: return "Nieve"
		11: return "Fogata"
		12: return "Mena Carbón (C)"
		13: return "Mena Hierro (Fe)"
		14: return "Mena Cobre (Cu)"
		15: return "Mena Estaño (Sn)"
		16: return "Mena Oro (Au)"
		17: return "Mena Plata (Ag)"
		18: return "Mena Silicio (Si)"
		19: return "Mena Azufre (S)"
		20: return "Mena Aluminio (Al)"
		21: return "Mena Titanio (Ti)"
		22: return "Mena Litio (Li)"
		23: return "Carne Cruda"
		24: return "Palos"
		25: return "Plumas"
		26: return "Carne Asada"
		27: return "Lana"
		28: return "Cuero"
		29: return "Fogata"
		30: return "Trozo de Carbón (C)"
		31: return "Pepita de Hierro (Fe)"
		32: return "Pepita de Cobre (Cu)"
		33: return "Pepita de Estaño (Sn)"
		34: return "Pepita de Oro (Au)"
		35: return "Pepita de Plata (Ag)"
		36: return "Cristal de Silicio (Si)"
		37: return "Azufre Crudo (S)"
		38: return "Pepita de Aluminio (Al)"
		39: return "Pepita de Titanio (Ti)"
		40: return "Pepita de Litio (Li)"
		41: return "Lingote Hierro (Fe)"
		42: return "Lingote Cobre (Cu)"
		43: return "Lingote Estaño (Sn)"
		44: return "Lingote Oro (Au)"
		45: return "Lingote Plata (Ag)"
		46: return "Silicio Refinado (Si)"
		47: return "Lingote Aluminio (Al)"
		48: return "Lingote Titanio (Ti)"
		49: return "Celda Litio (Li)"
		50: return "Lingote Bronce"
		51: return "Lingote Acero"
		52: return "Aleación Titanio"
		53: return "Vidrio Transparente"
		54: return "Pólvora (S+C)"
		55: return "Antorcha"
		56: return "Antorcha de Prisma"
		60: return "Espada Madera"
		61: return "Espada Piedra"
		62: return "Espada Cobre"
		63: return "Espada Bronce"
		64: return "Espada Hierro"
		65: return "Espada Acero"
		66: return "Espada Titanio"
		67: return "Espada Oro"
		68: return "Espada Prisma"
		70: return "Pico Madera"
		71: return "Pico Piedra"
		72: return "Pico Cobre"
		73: return "Pico Bronce"
		74: return "Pico Hierro"
		75: return "Pico Acero"
		76: return "Pico Titanio"
		77: return "Pico Oro"
		78: return "Pico Prisma"
		80: return "Hacha Madera"
		81: return "Hacha Piedra"
		82: return "Hacha Cobre"
		83: return "Hacha Bronce"
		84: return "Hacha Hierro"
		85: return "Hacha Acero"
		86: return "Hacha Titanio"
		87: return "Hacha Oro"
		88: return "Escudo Reforzado"
		89: return "Hacha Prisma"
		90: return "Mesa de Crafteo"
		91: return "Horno Metalúrgico"
		92: return "Cofre Almacén"
		93: return "Cama Funcional"
		94: return "Farol Luminoso"
		95: return "Silla de Madera"
		96: return "Mesa de Madera"
		97: return "Escalera de Mano"
		98: return "Escaleras"
		99: return "Losa de Construcción"
		100: return "Valla de Madera"
		101: return "Puerta de Madera"
		102: return "Puerta de Hierro"
		103: return "Bloque de Hierro"
		104: return "Bloque de Oro"
		105: return "Bloque de Cobre"
		106: return "Bloque de Bronce"
		107: return "Bloque de Acero"
		108: return "Bloque de Titanio"
		109: return "Estantería"
		110: return "Pala Madera"
		111: return "Pala Piedra"
		112: return "Pala Bronce"
		113: return "Pala Hierro"
		114: return "Pala Acero"
		115: return "Pala Titanio"
		120: return "Azada Madera"
		121: return "Azada Piedra"
		122: return "Azada Bronce"
		123: return "Azada Hierro"
		124: return "Azada Acero"
		125: return "Azada Titanio"
		126: return "Arco de Caza"
		127: return "Flechas"
		128: return "Cubo de Hierro"
		130: return "Casco de Cuero"
		131: return "Peto de Cuero"
		132: return "Pantalones Cuero"
		133: return "Botas de Cuero"
		134: return "Casco de Hierro"
		135: return "Peto de Hierro"
		136: return "Pantalones Hierro"
		137: return "Botas de Hierro"
		138: return "Casco de Acero"
		139: return "Peto de Acero"
		140: return "Pantalones Acero"
		141: return "Botas de Acero"
		142: return "Casco de Titanio"
		143: return "Peto de Titanio"
		144: return "Pantalones Titanio"
		145: return "Botas de Titanio"
		146: return "Pan Artesanal"
		147: return "Núcleo de Prisma"
		148: return "Bastón de Prisma"
		149: return "Botas de Viento"
		150: return "Amuleto Aéreo"
		151: return "Anillo de Minero"
		152: return "Tinte Rojo"
		153: return "Tinte Amarillo"
		154: return "Tinte Cian Prisma"
		155: return "Piedra de Hogar"
		_: return "Ítem"

static func get_tier_color(tier: int) -> Color:
	match tier:
		0: return Color("#A87444") # Madera
		1: return Color("#8E98A8") # Piedra
		2: return Color("#D27842") # Cobre
		3: return Color("#C89B48") # Bronce
		4: return Color("#CFD8E4") # Hierro
		5: return Color("#6E7B90") # Acero
		6: return Color("#78D8F0") # Titanio
		7: return Color("#F4C838") # Oro
		_: return Color("#34ECE2") # Prisma

static func get_item_color(id: int) -> Color:
	match id:
		1: return Color("#4A7D3A")
		2: return Color("#6E4A2E")
		3: return Color("#727984")
		4: return Color("#6C4A30")
		5: return Color("#AA7A4B")
		6: return Color("#386A30")
		7: return Color("#CCBA8A")
		8: return Color("#34CFC6")
		9: return Color("#7E8694")
		10: return Color("#DCE8F2")
		11, 29: return Color("#F2882A")
		23: return Color("#C94A52")
		24: return Color("#9E6B40")
		25: return Color("#F4F0E8")
		26: return Color("#8C4828")
		27: return Color("#ECE6D8")
		28: return Color("#9E5B34")
		30, 12: return Color("#30343E")
		31, 13, 41, 102, 103, 128: return Color("#C89D82")
		32, 14, 42, 105: return Color("#D27842")
		33, 15, 43: return Color("#B4C0CA")
		34, 16, 44, 104: return Color("#F0C236")
		35, 17, 45: return Color("#DCE6F2")
		36, 18, 46: return Color("#7CA4CE")
		37, 19: return Color("#E2D436")
		38, 20, 47: return Color("#C2CCD8")
		39, 21, 48: return Color("#7C90B2")
		40, 22, 49: return Color("#DF82BA")
		50, 106: return Color("#C89B48")
		51, 107: return Color("#687488")
		52, 108: return Color("#78D8F0")
		53: return Color("#B8F2FA")
		54: return Color("#5A5E68")
		55: return Color("#F4B942")
		56: return Color("#2EC4B6")
		88: return Color("#8E643C")
		90, 95, 96, 97, 98, 99, 100, 101: return Color("#A87644")
		91: return Color("#6E7480")
		92: return Color("#A8703B")
		93: return Color("#C63E4A")
		94: return Color("#F8CF62")
		109: return Color("#966238")
		126, 127: return Color("#9C6838")
		130, 131, 132, 133: return Color("#9A5B32")
		134, 135, 136, 137: return Color("#CED8E4")
		138, 139, 140, 141: return Color("#6E7C94")
		142, 143, 144, 145: return Color("#74DCF4")
		146: return Color("#D8A04C")
		147: return Color("#46FFF4")
		148: return Color("#68E8FF")
		149: return Color("#56D896")
		150: return Color("#88D4FF")
		151: return Color("#F4C442")
		152: return Color("#D93838")
		153: return Color("#F2C938")
		154: return Color("#38E8E2")
		155: return Color("#7896FF")
		_:
			if id >= 60 and id <= 68: return get_tier_color(id - 60)
			if id >= 70 and id <= 78: return get_tier_color(id - 70)
			if id >= 80 and id <= 89:
				if id == 89: return get_tier_color(8)
				return get_tier_color(id - 80)
			if id >= 110 and id <= 115: return get_tier_color([0, 1, 3, 4, 5, 6][id - 110])
			if id >= 120 and id <= 125: return get_tier_color([0, 1, 3, 4, 5, 6][id - 120])
			return Color("#8892A2")

# --- MATERIALES Y MALLAS 3D COMPARTIDAS PARA DROPS RECONOCIBLES (CERO LAG) ---
static func get_shared_atlas_material() -> StandardMaterial3D:
	if _shared_atlas_mat != null:
		return _shared_atlas_mat
	var mat := StandardMaterial3D.new()
	var res: Resource = load("res://assets/textures/terrain_atlas.png")
	if res is Texture2D:
		mat.albedo_texture = res as Texture2D
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.86
	mat.vertex_color_use_as_albedo = true
	_shared_atlas_mat = mat
	return mat

static func get_drop_block_material() -> StandardMaterial3D:
	if _drop_atlas_mat != null:
		return _drop_atlas_mat
	var mat := StandardMaterial3D.new()
	var res: Resource = load("res://assets/textures/terrain_atlas.png")
	if res is Texture2D:
		mat.albedo_texture = res as Texture2D
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1.18, 1.18, 1.16, 1.0)
	mat.roughness = 0.78
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(0.18, 0.17, 0.16, 1.0)
	mat.emission_energy_multiplier = 0.32
	_drop_atlas_mat = mat
	return mat

static func _add_drop_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, tile: int, shade: float) -> void:
	var pad_u: float = 2.0 / 36.0
	var u0: float = (float(tile) + pad_u) / VoxelWorld.ATLAS_TILES
	var u1: float = (float(tile) + 1.0 - pad_u) / VoxelWorld.ATLAS_TILES
	var v0: float = pad_u
	var v1: float = 1.0 - pad_u
	var c := Color(shade, shade, shade, 1.0)
	st.set_normal(n)
	st.set_color(c); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_color(c); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
	st.set_color(c); st.set_uv(Vector2(u1, v1)); st.add_vertex(p1)
	st.set_color(c); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_color(c); st.set_uv(Vector2(u0, v0)); st.add_vertex(p3)
	st.set_color(c); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)

static func get_drop_block_mesh(block_id: int) -> ArrayMesh:
	if _drop_block_mesh_cache.has(block_id):
		return _drop_block_mesh_cache[block_id] as ArrayMesh
	var info: Dictionary = VoxelWorld.BLOCK_INFO.get(block_id, VoxelWorld.BLOCK_INFO[3])
	var top_t: int = int(info["top"])
	var side_t: int = int(info["side"])
	var bot_t: int = int(info["bot"])
	var h: float = 0.15
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_drop_quad(st, Vector3(-h, h, h), Vector3(h, h, h), Vector3(h, h, -h), Vector3(-h, h, -h), Vector3.UP, top_t, 1.0)
	_add_drop_quad(st, Vector3(-h, -h, -h), Vector3(h, -h, -h), Vector3(h, -h, h), Vector3(-h, -h, h), Vector3.DOWN, bot_t, 0.72)
	_add_drop_quad(st, Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(h, h, h), Vector3(-h, h, h), Vector3.BACK, side_t, 0.92)
	_add_drop_quad(st, Vector3(h, -h, -h), Vector3(-h, -h, -h), Vector3(-h, h, -h), Vector3(h, h, -h), Vector3.FORWARD, side_t, 0.92)
	_add_drop_quad(st, Vector3(h, -h, h), Vector3(h, -h, -h), Vector3(h, h, -h), Vector3(h, h, h), Vector3.RIGHT, side_t, 0.86)
	_add_drop_quad(st, Vector3(-h, -h, -h), Vector3(-h, -h, h), Vector3(-h, h, h), Vector3(-h, h, -h), Vector3.LEFT, side_t, 0.86)
	var mesh: ArrayMesh = st.commit()
	_drop_block_mesh_cache[block_id] = mesh
	return mesh

static func _append_box_to_st(st: SurfaceTool, center: Vector3, half: Vector3, shade: float) -> void:
	var c := Color(shade, shade, shade, 1.0)
	var x0: float = center.x - half.x; var x1: float = center.x + half.x
	var y0: float = center.y - half.y; var y1: float = center.y + half.y
	var z0: float = center.z - half.z; var z1: float = center.z + half.z
	var faces: Array = [
		[Vector3(x0,y1,z1), Vector3(x1,y1,z1), Vector3(x1,y1,z0), Vector3(x0,y1,z0), Vector3.UP],
		[Vector3(x0,y0,z0), Vector3(x1,y0,z0), Vector3(x1,y0,z1), Vector3(x0,y0,z1), Vector3.DOWN],
		[Vector3(x0,y0,z1), Vector3(x1,y0,z1), Vector3(x1,y1,z1), Vector3(x0,y1,z1), Vector3.BACK],
		[Vector3(x1,y0,z0), Vector3(x0,y0,z0), Vector3(x0,y1,z0), Vector3(x1,y1,z0), Vector3.FORWARD],
		[Vector3(x1,y0,z1), Vector3(x1,y0,z0), Vector3(x1,y1,z0), Vector3(x1,y1,z1), Vector3.RIGHT],
		[Vector3(x0,y0,z0), Vector3(x0,y0,z1), Vector3(x0,y1,z1), Vector3(x0,y1,z0), Vector3.LEFT]
	]
	for f_raw in faces:
		var f: Array = f_raw
		var p0: Vector3 = f[0]; var p1: Vector3 = f[1]; var p2: Vector3 = f[2]; var p3: Vector3 = f[3]; var n: Vector3 = f[4]
		st.set_normal(n)
		st.set_color(c); st.add_vertex(p0)
		st.set_color(c); st.add_vertex(p2)
		st.set_color(c); st.add_vertex(p1)
		st.set_color(c); st.add_vertex(p0)
		st.set_color(c); st.add_vertex(p3)
		st.set_color(c); st.add_vertex(p2)

static func get_drop_nugget_mesh() -> ArrayMesh:
	if _drop_nugget_mesh != null:
		return _drop_nugget_mesh
	# Pepita / cristal 3D facetado compuesto por 3 sub-bloques orgánicos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box_to_st(st, Vector3(0.0, 0.0, 0.0), Vector3(0.11, 0.08, 0.09), 1.0)
	_append_box_to_st(st, Vector3(0.07, 0.04, 0.04), Vector3(0.06, 0.07, 0.06), 1.08)
	_append_box_to_st(st, Vector3(-0.06, -0.02, -0.05), Vector3(0.06, 0.05, 0.06), 0.88)
	_drop_nugget_mesh = st.commit()
	return _drop_nugget_mesh

static func get_drop_nugget_mat(item_id: int) -> StandardMaterial3D:
	if _drop_nugget_mat_cache.has(item_id):
		return _drop_nugget_mat_cache[item_id] as StandardMaterial3D
	var col: Color = get_item_color(item_id)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.52 if item_id != 30 and item_id != 37 else 0.12
	mat.roughness = 0.34 if item_id != 30 else 0.72
	if item_id == 8 or item_id == 34 or item_id == 40 or item_id == 44 or item_id == 49:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.55 if item_id == 8 else 0.28
	_drop_nugget_mat_cache[item_id] = mat
	return mat

static func get_drop_flat_mat(item_id: int) -> StandardMaterial3D:
	if _drop_flat_mat_cache.has(item_id):
		return _drop_flat_mat_cache[item_id] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_item_icon(item_id)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.72
	if item_id == 55 or item_id == 56 or item_id == 29 or item_id == 94:
		mat.emission_enabled = true
		mat.emission = get_item_color(item_id)
		mat.emission_energy_multiplier = 0.45
	_drop_flat_mat_cache[item_id] = mat
	return mat

static func get_mob_texture(key: String) -> ImageTexture:
	if _mob_cache.has(key):
		return _mob_cache[key] as ImageTexture
	# Texturas pixel-art procedurales 32x32 limpias (cero tintes azules)
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var v_grad: float = float(y) / 31.0
		for x in range(32):
			var c: Color = Color.WHITE
			var fur_streak: float = (_hash(x, y / 2, 101) - 0.5) * 0.07
			match key:
				"sheep_wool":
					var cx: int = x % 6
					var cy: int = (y + (x / 6) * 3) % 6
					var base_w: Color = Color("#FAF4E4") if not (cx == 0 or cy == 0) else Color("#E5D8C0")
					if cx == 2 and cy == 2: base_w = Color("#FFFDF4")
					c = _jitter(base_w, 0.025, x, y, 11)
				"sheep_face":
					var sf_col: Color = Color("#928374") if y < 18 else Color("#7B6D60")
					c = _jitter(sf_col, 0.03, x, y, 12)
				"cow_hide":
					# Pelaje marrón castaño cálido con manchas crema/blancas amplias y sombreado suave
					var d1: float = Vector2(float(x) - 8.5, float(y) - 9.5).length()
					var d2: float = Vector2(float(x) - 22.5, float(y) - 20.5).length()
					var d3: float = Vector2(float(x) - 24.0, float(y) - 7.5).length()
					var is_white_spot: bool = (d1 < 6.8 or d2 < 7.2 or d3 < 4.8)
					var base_cow: Color = Color("#FCF5E6") if is_white_spot else (Color("#945C34") if y < 18 else Color("#7D4B28"))
					c = _jitter(base_cow, 0.025, x, y, 15)
					c = Color(clampf(c.r + fur_streak * 0.5, 0.0, 1.0), clampf(c.g + fur_streak * 0.4, 0.0, 1.0), clampf(c.b + fur_streak * 0.3, 0.0, 1.0), 1.0)
				"cow_face":
					var cf_spot: bool = Vector2(float(x) - 16.0, float(y) - 10.0).length() < 4.8
					c = _jitter(Color("#FCF5E6") if cf_spot else Color("#8B5530"), 0.025, x, y, 16)
				"cow_snout":
					c = _jitter(Color("#D8ACA8"), 0.03, x, y, 18)
				"pig_skin":
					c = _jitter(Color("#F0A6AA"), 0.03, x, y, 19)
				"pig_snout":
					c = _jitter(Color("#DF8B93"), 0.025, x, y, 20)
				"chicken_feather":
					var is_rim: bool = (y % 6 == 5) or ((x + (y / 6) * 3) % 6 == 0)
					c = _jitter(Color("#FAF6EE") if not is_rim else Color("#E4DDD0"), 0.025, x, y, 25)
				"chicken_comb":
					c = _jitter(Color("#D93838"), 0.03, x, y, 26)
				"deer_fur":
					var base_d: Color = Color("#B47A4A")
					var sp1: float = Vector2(float(x) - 9.0, float(y) - 10.0).length()
					var sp2: float = Vector2(float(x) - 22.0, float(y) - 18.0).length()
					if sp1 < 2.2 or sp2 < 2.2:
						base_d = Color("#EFE0C4")
					c = _jitter(base_d, 0.035, x, y, 21)
				"deer_dark":
					c = _jitter(Color("#4E3220"), 0.03, x, y, 22)
				"fox_fur":
					c = _jitter(Color("#E06A24"), 0.035, x, y, 31)
				"fox_cream":
					c = _jitter(Color("#F6EFE4"), 0.025, x, y, 33)
				"bird_feather":
					var is_r: bool = (y % 6 == 5)
					c = _jitter(Color("#F2EDE4") if not is_r else Color("#D4C6AE"), 0.03, x, y, 41)
				"cat_orange":
					var is_tabby: bool = (y % 8 == 2 or y % 8 == 3) and ((x + y) % 3 != 0)
					var base_c: Color = Color("#F59638") if not is_tabby else Color("#C6641A")
					c = _jitter(base_c, 0.03, x, y, 51)
					c = Color(clampf(c.r + fur_streak, 0.0, 1.0), clampf(c.g + fur_streak * 0.7, 0.0, 1.0), clampf(c.b + fur_streak * 0.3, 0.0, 1.0), 1.0)
				"cat_head":
					var base_ch: Color = Color("#F5983C")
					c = _jitter(base_ch, 0.025, x, y, 56)
				"cat_cream":
					c = _jitter(Color("#FFF2DF"), 0.02, x, y, 52)
				"cat_pink":
					c = _jitter(Color("#F4A4AC"), 0.025, x, y, 55)
				"sporeling_cap":
					var ds1: float = Vector2(float(x) - 8.0, float(y) - 9.0).length()
					var ds2: float = Vector2(float(x) - 22.0, float(y) - 20.0).length()
					var base_sp: Color = Color("#58F4E8") if (ds1 < 4.2 or ds2 < 3.8) else Color("#B8327A")
					c = _jitter(base_sp, 0.04, x, y, 61)
				"sporeling_body":
					c = _jitter(Color("#DDF4D8"), 0.035, x, y, 62)
				"oreback_shell_cu":
					var vein_cu: bool = ((x + y) % 9 == 0) or ((x * 2 - y) % 13 == 0)
					c = _jitter(Color("#E07E3E") if vein_cu else Color("#464C58"), 0.04, x, y, 63)
				"oreback_shell_fe":
					var vein_fe: bool = ((x + y) % 9 == 0) or ((x * 2 - y) % 13 == 0)
					c = _jitter(Color("#D6DEE8") if vein_fe else Color("#3E4452"), 0.04, x, y, 64)
				"umbrax_body":
					var crack_u: bool = ((x + y * 2) % 15 == 0) or (x == 16 and y % 3 != 0)
					c = _jitter(Color("#9A4CFF") if crack_u else Color("#1D1B2C"), 0.035, x, y, 65)
				"quartz_crystal":
					var facet: bool = ((x + y) % 7 == 0)
					c = _jitter(Color("#E8FCFF") if facet else Color("#72E4F8"), 0.035, x, y, 66)
				"cinderkin_rock":
					var magma: bool = ((x * 3 + y * 2) % 13 == 0) or ((x - y * 2) % 17 == 0)
					c = _jitter(Color("#FF6E22") if magma else Color("#2E2626"), 0.04, x, y, 67)
				"ash_armor":
					c = _jitter(Color("#2E3A4E"), 0.04, x, y, 68)
					if x == 15 or x == 16 or y == 15:
						c = Color("#34E8DC")
				"boss_bark":
					var groove: bool = (x % 5 == 0 or (x + y / 4) % 9 == 0)
					c = _jitter(Color("#4A3528") if not groove else Color("#2C1E14"), 0.05, x, y, 71)
					if (x >= 14 and x <= 17) and y >= 8 and y <= 23: c = Color("#F4B942")
				"boss_moss":
					c = _jitter(Color("#468640"), 0.05, x, y, 72)
				"villager_robe":
					var fold: bool = (x % 6 == 0)
					c = _jitter(Color("#3C727E") if not fold else Color("#2C5862"), 0.04, x, y, 81)
				"villager_skin":
					c = _jitter(Color("#E4B690"), 0.03, x, y, 82)
				"villager_hat":
					var weave: bool = ((x + y) % 4 == 0)
					c = _jitter(Color("#CFA458") if not weave else Color("#B4883E"), 0.04, x, y, 84)
				_:
					c = _jitter(Color("#8892A0"), 0.05, x, y, 99)
			img.set_pixel(x, y, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_mob_cache[key] = tex
	return tex

static func make_mob_mat(tex_key: String, tint: Color = Color.WHITE, unshaded: bool = false, emit_col: Color = Color.BLACK) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_mob_texture(tex_key)
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.80
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emit_col != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emit_col
		mat.emission_energy_multiplier = 0.35 if not unshaded else 1.2
	return mat

static func get_item_icon(id: int) -> ImageTexture:
	if _icon_cache.has(id):
		return _icon_cache[id] as ImageTexture
	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col: Color = get_item_color(id)

	if (id >= 1 and id <= 22) or id == 53 or (id >= 90 and id <= 109):
		var top_c: Color = col.lightened(0.16)
		var side_c: Color = col.darkened(0.18)
		if id == 1:
			top_c = Color("#638C45"); side_c = Color("#7A5538")
		elif id >= 12 and id <= 22:
			top_c = Color("#747B85"); side_c = Color("#626872")
		for y in range(2, 14):
			for x in range(2, 14):
				var is_b: bool = (x == 2 or x == 13 or y == 2 or y == 13)
				var c: Color = side_c if y >= 6 else top_c
				if id >= 12 and id <= 22 and ((x in [4, 5, 10, 11] and y in [4, 5, 9, 10]) or (x == 7 and y == 7)):
					c = col
				elif id == 8 and ((x >= 5 and x <= 7 and y >= 5 and y <= 7) or (x >= 9 and x <= 11 and y >= 8 and y <= 11)):
					c = Color("#7AF8F0")
				elif id == 91 and x >= 5 and x <= 10 and y >= 8 and y <= 12:
					c = Color("#F8962E")
				elif id == 92 and x >= 7 and x <= 8 and y >= 6 and y <= 8:
					c = Color("#F4C442")
				elif id == 93 and y < 6:
					c = Color("#EFECE4")
				elif id == 94 and x >= 5 and x <= 10 and y >= 5 and y <= 10:
					c = Color("#FFE478")
				elif id == 109 and y >= 4 and y <= 11 and y != 8 and x >= 4 and x <= 11:
					c = [Color("#BA3A3A"), Color("#387AB2"), Color("#429A54"), Color("#D6A238")][(x + y / 4) % 4]
				if is_b: c = c.darkened(0.45)
				img.set_pixel(x, y, _jitter(c, 0.04, x, y, id * 7))
	elif id >= 30 and id <= 40:
		# Pepitas de minerales crudos (silueta orgánica brillante con borde oscuro)
		for y in range(3, 13):
			for x in range(3, 13):
				var d: float = absf(float(x) - 7.5) + absf(float(y) - 7.5)
				if d < 5.8:
					var c: Color = col.lightened(0.28) if (x < 8 and y < 8) else col.darkened(0.14)
					if d > 4.6: c = col.darkened(0.46)
					img.set_pixel(x, y, _jitter(c, 0.04, x, y, id))
	elif id >= 41 and id <= 52:
		# Lingotes / Aleaciones
		for y in range(5, 12):
			var pad: int = 2 if y >= 8 else 3
			for x in range(pad, 16 - pad):
				var is_b: bool = (x == pad or x == 15 - pad or y == 5 or y == 11)
				var c: Color = col.lightened(0.25) if y <= 7 else col.darkened(0.12)
				if is_b: c = col.darkened(0.48)
				img.set_pixel(x, y, _jitter(c, 0.03, x, y, id))
	elif id == 54:
		for y in range(6, 13):
			for x in range(4, 12):
				if absf(float(x) - 7.5) + float(12 - y) < 5.5:
					img.set_pixel(x, y, _jitter(Color("#5A5E68"), 0.09, x, y, 54))
	elif id == 55 or id == 56:
		var fl1: Color = Color("#FFE066") if id == 55 else Color("#7AF8F0")
		var fl2: Color = Color("#F28828") if id == 55 else Color("#2EC4B6")
		for y in range(6, 15):
			img.set_pixel(7, y, Color("#7A4E2D")); img.set_pixel(8, y, Color("#5E3A20"))
		for y in range(2, 6):
			for x in range(6, 10):
				img.set_pixel(x, y, fl1 if y <= 3 else fl2)
	elif id >= 60 and id <= 68:
		# Espadas con trazo grueso, filo luminoso y alto contraste
		var hi_s: Color = col.lightened(0.32)
		var mid_s: Color = col.lightened(0.16)
		var sh_s: Color = col.darkened(0.24)
		for i in range(5, 14):
			img.set_pixel(i, 15 - i, hi_s)
			img.set_pixel(i - 1, 15 - i, mid_s)
			if i < 13:
				img.set_pixel(i, 16 - i, sh_s)
		img.set_pixel(14, 1, hi_s); img.set_pixel(13, 1, hi_s); img.set_pixel(14, 2, mid_s)
		img.set_pixel(4, 11, Color("#9B6434")); img.set_pixel(3, 12, Color("#845228")); img.set_pixel(2, 13, Color("#E8B93C")); img.set_pixel(2, 14, Color("#C9962B"))
		img.set_pixel(3, 9, Color("#F8CA4D")); img.set_pixel(4, 10, Color("#FFE278")); img.set_pixel(5, 11, Color("#F8CA4D")); img.set_pixel(6, 12, Color("#F8CA4D")); img.set_pixel(7, 13, Color("#C8922E"))
	elif id >= 70 and id <= 78:
		# Picos con mango doble y cabeza luminosa gruesa
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#B47A46"))
			img.set_pixel(i - 1, 15 - i, Color("#7A4E2A"))
		for x in range(3, 13):
			img.set_pixel(x, 2, col.lightened(0.38)); img.set_pixel(x, 3, col.lightened(0.16)); img.set_pixel(x, 4, col.darkened(0.22))
		for y in range(3, 11):
			img.set_pixel(11, y, col.lightened(0.26)); img.set_pixel(12, y, col.lightened(0.14)); img.set_pixel(13, y, col.darkened(0.22))
	elif id >= 80 and id <= 89 and id != 88:
		# Hachas con mango doble y filo brillante
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#B47A46"))
			img.set_pixel(i - 1, 15 - i, Color("#7A4E2A"))
		for y in range(2, 10):
			for x in range(7, 14):
				var ax_c: Color = col.lightened(0.38) if x >= 11 else (col.lightened(0.14) if x >= 9 else col.darkened(0.20))
				img.set_pixel(x, y, ax_c)
	elif id >= 110 and id <= 115:
		# Palas con trazo grueso y pala luminosa
		for i in range(2, 11):
			img.set_pixel(i, 15 - i, Color("#B47A46"))
			img.set_pixel(i + 1, 15 - i, Color("#7A4E2A"))
		for y in range(2, 8):
			for x in range(8, 14):
				var sh_c: Color = col.lightened(0.38) if (x >= 11 or y <= 3) else col.lightened(0.04)
				img.set_pixel(x, y, sh_c)
	elif id >= 120 and id <= 125:
		# Azadas con mango doble y hoja definida
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#B47A46"))
			img.set_pixel(i - 1, 15 - i, Color("#7A4E2A"))
		for x in range(4, 13):
			img.set_pixel(x, 2, col.lightened(0.38)); img.set_pixel(x, 3, col.lightened(0.16)); img.set_pixel(x, 4, col.darkened(0.20))
		img.set_pixel(4, 5, col.lightened(0.18)); img.set_pixel(5, 5, col.darkened(0.16))
	elif id == 126:
		# Arco brillante y bien definido
		for y in range(2, 14):
			img.set_pixel(4, y, Color("#F4F0E4"))
			var bx: int = 12 if (y >= 5 and y <= 10) else (10 if (y == 3 or y == 4 or y == 11 or y == 12) else 7)
			img.set_pixel(bx, y, Color("#C68646")); img.set_pixel(bx - 1, y, Color("#985E2C")); img.set_pixel(bx - 2, y, Color("#6C4220"))
	elif id == 127:
		# Flecha de alto contraste
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#C68A4E"))
			img.set_pixel(i, 14 - i, Color("#8E5A2C"))
		img.set_pixel(13, 2, Color("#EAF2FA")); img.set_pixel(12, 2, Color("#C4CEDB")); img.set_pixel(13, 3, Color("#C4CEDB")); img.set_pixel(11, 2, Color("#EAF2FA")); img.set_pixel(13, 4, Color("#9BA8B8"))
		img.set_pixel(2, 12, Color("#FFFDF6")); img.set_pixel(3, 13, Color("#FFFDF6")); img.set_pixel(4, 13, Color("#D8D2C6"))
	elif id == 128:
		# Cubo de Hierro
		for y in range(4, 14):
			var w: int = 4 if y < 10 else 3
			for x in range(8 - w, 8 + w):
				img.set_pixel(x, y, Color("#C8D4E2") if (x == 8 - w or x == 7 + w or y == 13) else Color("#8E9BAE"))
	elif id >= 130 and id <= 145:
		# Armaduras (0=Casco, 1=Peto, 2=Pantalones, 3=Botas)
		var part: int = (id - 130) % 4
		if part == 0:
			for y in range(3, 11):
				for x in range(3, 13):
					if not (y >= 8 and x >= 6 and x <= 9):
						img.set_pixel(x, y, col.lightened(0.14) if y < 6 else col.darkened(0.16))
		elif part == 1:
			for y in range(3, 14):
				for x in range(3, 13):
					if not (y < 5 and x >= 6 and x <= 9):
						img.set_pixel(x, y, col.lightened(0.12) if x < 8 else col.darkened(0.14))
		elif part == 2:
			for y in range(3, 14):
				for x in range(4, 12):
					if not (y > 7 and (x == 7 or x == 8)):
						img.set_pixel(x, y, col.lightened(0.10) if y < 7 else col.darkened(0.16))
		else:
			for y in range(7, 14):
				for x in range(3, 7): img.set_pixel(x, y, col.darkened(0.10))
				for x in range(9, 13): img.set_pixel(x, y, col.darkened(0.10))
	elif id == 88:
		for y in range(2, 14):
			var w: int = 4 if y < 10 else (14 - y)
			for x in range(8 - w, 8 + w):
				var is_b: bool = (x == 8 - w or x == 7 + w or y == 2 or y == 13)
				img.set_pixel(x, y, Color("#C8D2DE") if is_b else Color("#8A5E36"))
	elif id == 23 or id == 26:
		var meat: Color = Color("#C94A52") if id == 23 else Color("#8C4828")
		var hi: Color = Color("#E88C90") if id == 23 else Color("#C47242")
		for y in range(4, 13):
			for x in range(3, 13):
				if absf(float(x) - 7.5) + absf(float(y) - 8.0) < 6.2:
					img.set_pixel(x, y, hi if (x >= 6 and x <= 9 and y >= 6 and y <= 8) else meat)
	elif id == 146:
		# Pan
		for y in range(5, 12):
			for x in range(2, 14):
				if absf(float(x) - 7.5) * 0.65 + absf(float(y) - 8.0) < 4.8:
					img.set_pixel(x, y, Color("#E6B458") if y < 8 else Color("#B47A34"))
	elif id == 24:
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#9E6B40"))
			img.set_pixel(i, 14 - i, Color("#784E2C"))
	elif id == 25:
		# Pluma
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#F6F2EA"))
			if i >= 6: img.set_pixel(i - 1, 15 - i, Color("#DFD8CC"))
	elif id == 27 or id == 28:
		for y in range(3, 13):
			for x in range(3, 13):
				img.set_pixel(x, y, _jitter(col, 0.06, x, y, id))
	elif id == 29:
		for x in range(2, 14):
			img.set_pixel(x, 12, Color("#6E482C")); img.set_pixel(x, 13, Color("#4E321E"))
		for y in range(5, 12):
			for x in range(5, 11):
				if absf(float(x) - 7.5) + float(11 - y) * 0.6 < 4.5:
					img.set_pixel(x, y, Color("#FFE26A") if y >= 8 else Color("#F26C22"))

	elif id == 147:
		# Núcleo de Prisma (cristal luminoso romboidal)
		for y in range(2, 14):
			for x in range(2, 14):
				var md: float = absf(float(x) - 7.5) + absf(float(y) - 7.5)
				if md <= 5.8:
					if md <= 2.2:
						img.set_pixel(x, y, Color("#FFFFFF"))
					elif md <= 4.0:
						img.set_pixel(x, y, Color("#56FFF5") if (x + y) % 2 == 0 else Color("#28D8E4"))
					else:
						img.set_pixel(x, y, Color("#8A44F6"))
	elif id == 148:
		# Bastón de Prisma (vara oscura con cristal cian-violeta luminoso)
		for i in range(2, 11):
			img.set_pixel(i, 15 - i, Color("#62422A"))
			img.set_pixel(i + 1, 15 - i, Color("#422A18"))
		img.set_pixel(10, 5, Color("#F4C842")); img.set_pixel(11, 6, Color("#F4C842"))
		for y in range(2, 6):
			for x in range(10, 14):
				var c_st: Color = Color("#FFFFFF") if (x == 11 and y == 3) else (Color("#46FFF4") if (x + y) % 2 == 0 else Color("#9C54FF"))
				img.set_pixel(x, y, c_st)
	elif id == 149:
		# Botas de Viento (botas verde esmeralda con alas blancas)
		for y in range(6, 14):
			for x in range(3, 7): img.set_pixel(x, y, Color("#3CA872") if y < 12 else Color("#245E42"))
			for x in range(9, 13): img.set_pixel(x, y, Color("#3CA872") if y < 12 else Color("#245E42"))
		img.set_pixel(2, 7, Color("#F4F8FF")); img.set_pixel(1, 6, Color("#D6F2FF"))
		img.set_pixel(13, 7, Color("#F4F8FF")); img.set_pixel(14, 6, Color("#D6F2FF"))
	elif id == 150:
		# Amuleto Aéreo (colgante dorado con gema celeste)
		for x in range(5, 11):
			img.set_pixel(x, 3, Color("#E8B838"))
		img.set_pixel(5, 4, Color("#E8B838")); img.set_pixel(10, 4, Color("#E8B838"))
		for y in range(5, 13):
			for x in range(5, 11):
				var md2: float = absf(float(x) - 7.5) + absf(float(y) - 8.5)
				if md2 <= 3.6:
					img.set_pixel(x, y, Color("#FFFFFF") if md2 <= 1.2 else (Color("#78E8FF") if md2 <= 2.4 else Color("#E8B838")))
	elif id == 151:
		# Anillo de Minero (aro dorado con gema ámbar brillante)
		for y in range(4, 13):
			for x in range(4, 12):
				var dx: float = float(x) - 7.5
				var dy: float = float(y) - 8.5
				var r2: float = dx * dx + dy * dy
				if r2 >= 5.0 and r2 <= 13.5:
					img.set_pixel(x, y, Color("#F6C844") if y < 9 else Color("#B88420"))
		img.set_pixel(7, 3, Color("#FF7834")); img.set_pixel(8, 3, Color("#FFE266")); img.set_pixel(7, 4, Color("#FFE266")); img.set_pixel(8, 4, Color("#FF7834"))
	elif id >= 152 and id <= 154:
		# Tintes recolectables de flores (montículo de pigmento + brillo)
		for y in range(4, 14):
			for x in range(3, 13):
				var dx: float = float(x) - 7.5
				var dy: float = float(y) - 9.0
				if (dx * dx) / 20.0 + (dy * dy) / 14.0 <= 1.0:
					var c_dye: Color = col.lightened(0.22) if (y < 8 and x < 8) else (col.darkened(0.22) if y > 11 else col)
					img.set_pixel(x, y, _jitter(c_dye, 0.05, x, y, id))
		img.set_pixel(6, 6, Color("#FFFFFF"))
		img.set_pixel(7, 5, col.lightened(0.35))
	elif id == 155:
		# Piedra de Hogar (piedra rúnica azul-violeta con espiral luminosa)
		for y in range(2, 14):
			for x in range(3, 13):
				var dx: float = float(x) - 7.5
				var dy: float = float(y) - 7.5
				if (dx * dx) / 22.0 + (dy * dy) / 30.0 <= 1.0:
					img.set_pixel(x, y, Color("#3B4870") if (y > 9 or x > 9) else Color("#586BA2"))
		for p_xy in [[7, 5], [8, 5], [9, 6], [9, 7], [8, 8], [7, 8], [6, 9], [6, 10], [7, 10], [8, 10]]:
			img.set_pixel(int(p_xy[0]), int(p_xy[1]), Color("#56FFF5"))
		img.set_pixel(7, 7, Color("#FFFFFF"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache[id] = tex
	return tex
