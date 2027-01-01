extends Node3D
class_name VoxelWorld

signal village_discovered(center: Vector3)

const CS := 16
const CH := 48
const WATER_LEVEL := 24
const ATLAS_TILES := 32.0
const FOLIAGE_TILES := 8.0
const VILLAGE_REGION := 180

enum B {
	AIR = 0, GRASS = 1, DIRT = 2, STONE = 3, LOG = 4, PLANKS = 5,
	LEAVES = 6, SAND = 7, PRISM = 8, BRICK = 9, SNOW = 10, CAMPFIRE = 11,
	ORE_C = 12, ORE_FE = 13, ORE_CU = 14, ORE_SN = 15, ORE_AU = 16,
	ORE_AG = 17, ORE_SI = 18, ORE_S = 19, ORE_AL = 20, ORE_TI = 21, ORE_LI = 22,
	CRAFT_TABLE = 23, FURNACE = 24, CHEST = 25, BED = 26, LANTERN_BLK = 27,
	CHAIR = 28, TABLE = 29, PATH = 30, GLASS = 31
}

enum Shape {
	FULL = 0, V_NORTH = 1, V_SOUTH = 2, V_WEST = 3, V_EAST = 4, DUAL_NS = 5, DUAL_WE = 6
}

# Tile indices in 1024x32 terrain_atlas.png
const BLOCK_INFO := {
	1:  { "top": 0,  "side": 1,  "bot": 2,  "hard": 0.60, "min_tier": 0, "tool": "hand" }, # Césped
	2:  { "top": 2,  "side": 2,  "bot": 2,  "hard": 0.50, "min_tier": 0, "tool": "hand" }, # Tierra
	3:  { "top": 3,  "side": 3,  "bot": 3,  "hard": 1.80, "min_tier": 1, "tool": "pick" }, # Piedra
	4:  { "top": 10, "side": 4,  "bot": 10, "hard": 1.60, "min_tier": 0, "tool": "axe"  }, # Tronco
	5:  { "top": 5,  "side": 5,  "bot": 5,  "hard": 1.40, "min_tier": 0, "tool": "axe"  }, # Tablones
	6:  { "top": 6,  "side": 6,  "bot": 6,  "hard": 0.35, "min_tier": 0, "tool": "hand" }, # Hojas
	7:  { "top": 7,  "side": 7,  "bot": 7,  "hard": 0.45, "min_tier": 0, "tool": "hand" }, # Arena
	8:  { "top": 8,  "side": 8,  "bot": 8,  "hard": 4.50, "min_tier": 4, "tool": "pick" }, # Cristal Prisma
	9:  { "top": 9,  "side": 9,  "bot": 9,  "hard": 2.00, "min_tier": 1, "tool": "pick" }, # Ladrillo
	10: { "top": 11, "side": 11, "bot": 11, "hard": 0.40, "min_tier": 0, "tool": "hand" }, # Nieve
	11: { "top": 12, "side": 12, "bot": 4,  "hard": 0.85, "min_tier": 0, "tool": "axe"  }, # Fogata
	12: { "top": 13, "side": 13, "bot": 13, "hard": 2.10, "min_tier": 1, "tool": "pick" }, # Carbón (C)
	13: { "top": 14, "side": 14, "bot": 14, "hard": 2.80, "min_tier": 2, "tool": "pick" }, # Hierro (Fe)
	14: { "top": 15, "side": 15, "bot": 15, "hard": 2.50, "min_tier": 2, "tool": "pick" }, # Cobre (Cu)
	15: { "top": 16, "side": 16, "bot": 16, "hard": 2.50, "min_tier": 2, "tool": "pick" }, # Estaño (Sn)
	16: { "top": 17, "side": 17, "bot": 17, "hard": 3.50, "min_tier": 3, "tool": "pick" }, # Oro (Au)
	17: { "top": 18, "side": 18, "bot": 18, "hard": 3.30, "min_tier": 3, "tool": "pick" }, # Plata (Ag)
	18: { "top": 19, "side": 19, "bot": 19, "hard": 2.45, "min_tier": 2, "tool": "pick" }, # Silicio (Si)
	19: { "top": 20, "side": 20, "bot": 20, "hard": 3.20, "min_tier": 3, "tool": "pick" }, # Azufre (S)
	20: { "top": 21, "side": 21, "bot": 21, "hard": 3.30, "min_tier": 3, "tool": "pick" }, # Aluminio (Al)
	21: { "top": 22, "side": 22, "bot": 22, "hard": 4.60, "min_tier": 4, "tool": "pick" }, # Titanio (Ti)
	22: { "top": 23, "side": 23, "bot": 23, "hard": 4.30, "min_tier": 4, "tool": "pick" }, # Litio (Li)
	23: { "top": 24, "side": 5,  "bot": 5,  "hard": 1.30, "min_tier": 0, "tool": "axe"  }, # Mesa Crafteo
	24: { "top": 9,  "side": 25, "bot": 9,  "hard": 2.00, "min_tier": 1, "tool": "pick" }, # Horno
	25: { "top": 26, "side": 26, "bot": 5,  "hard": 1.35, "min_tier": 0, "tool": "axe"  }, # Cofre
	26: { "top": 27, "side": 27, "bot": 5,  "hard": 0.75, "min_tier": 0, "tool": "hand" }, # Cama
	27: { "top": 28, "side": 28, "bot": 28, "hard": 0.90, "min_tier": 0, "tool": "pick" }, # Farol
	28: { "top": 29, "side": 29, "bot": 29, "hard": 1.00, "min_tier": 0, "tool": "axe"  }, # Silla
	29: { "top": 29, "side": 29, "bot": 29, "hard": 1.00, "min_tier": 0, "tool": "axe"  }, # Mesa
	30: { "top": 30, "side": 30, "bot": 2,  "hard": 1.40, "min_tier": 1, "tool": "pick" }, # Camino
	31: { "top": 31, "side": 31, "bot": 31, "hard": 0.55, "min_tier": 0, "tool": "hand" }  # Cristal
}

var noise_height := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()
var noise_cave := FastNoiseLite.new()
var noise_entrance := FastNoiseLite.new()

var chunks: Dictionary = {} # Vector2i -> Dictionary
var world_edits: Dictionary = {} # "x,y,z" -> int
var chest_storage: Dictionary = {} # "x,y,z" -> Array[Dictionary]
var light_fx_nodes: Dictionary = {} # "x,y,z" -> Node3D
var discovered_villages: Array[Vector2] = []
var _spawned_village_keys: Dictionary = {}

var terrain_mat: Material
var water_mat: Material
var foliage_mat: Material
var focus_target: Node3D = null

var enable_collision: bool = true
var view_radius_override: int = -1
var max_chunks_per_frame: int = 1
var built_chunk_count: int = 0
var _village_check_t: float = 0.0

static func pack_v(a: int, b: int = 0, s: int = 0) -> int:
	return (a & 0xFF) | ((b & 0xFF) << 8) | ((s & 0xF) << 16)

static func un_a(v: int) -> int: return v & 0xFF
static func un_b(v: int) -> int: return (v >> 8) & 0xFF
static func un_s(v: int) -> int: return (v >> 16) & 0xF

func _ready() -> void:
	noise_height.seed = 42026
	noise_height.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_height.frequency = 0.022

	noise_detail.seed = 88412
	noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_detail.frequency = 0.065

	noise_cave.seed = 19937
	noise_cave.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_cave.frequency = 0.088

	noise_entrance.seed = 73319
	noise_entrance.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_entrance.frequency = 0.032

	var atlas_res: Resource = load("res://assets/textures/terrain_atlas.png")
	var atlas_tex: Texture2D = atlas_res as Texture2D if atlas_res is Texture2D else _make_fallback_atlas()

	var t_shader_res: Resource = load("res://assets/shaders/voxel_terrain.gdshader")
	if t_shader_res is Shader:
		var sm := ShaderMaterial.new()
		sm.shader = t_shader_res as Shader
		sm.set_shader_parameter("atlas_tex", atlas_tex)
		terrain_mat = sm
	else:
		var fb := StandardMaterial3D.new()
		fb.albedo_texture = atlas_tex
		fb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		fb.vertex_color_use_as_albedo = true
		fb.roughness = 0.92
		terrain_mat = fb

	var w_shader_res: Resource = load("res://assets/shaders/water_animated.gdshader")
	if w_shader_res is Shader:
		var wm := ShaderMaterial.new()
		wm.shader = w_shader_res as Shader
		water_mat = wm
	else:
		var wfb := StandardMaterial3D.new()
		wfb.albedo_color = Color(0.18, 0.58, 0.68, 0.74)
		wfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water_mat = wfb

	# Follaje 100% libre de caras negras en Android GLES3: StandardMaterial3D con ALPHA_SCISSOR (0.5) + CULL_DISABLED + normales UP
	var f_tex_res: Resource = load("res://assets/textures/foliage_atlas.png")
	var fmat := StandardMaterial3D.new()
	if f_tex_res is Texture2D:
		fmat.albedo_texture = f_tex_res as Texture2D
	fmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	fmat.alpha_scissor_threshold = 0.5
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	fmat.vertex_color_use_as_albedo = true
	fmat.roughness = 0.92
	foliage_mat = fmat

func _make_fallback_atlas() -> Texture2D:
	var img := Image.create_empty(32, 1, false, Image.FORMAT_RGBA8)
	for i in range(32):
		img.set_pixel(i, 0, Color("#689452") if i < 2 else Color("#787E8A"))
	return ImageTexture.create_from_image(img)

func preload_around(world_pos: Vector3, radius: int = 1) -> void:
	var pc := Vector2i(floori(world_pos.x / float(CS)), floori(world_pos.z / float(CS)))
	for cx in range(pc.x - radius, pc.x + radius + 1):
		for cz in range(pc.y - radius, pc.y + radius + 1):
			var c := Vector2i(cx, cz)
			if not chunks.has(c):
				_generate_chunk(c)
	for c_key in chunks.keys():
		var c: Vector2i = c_key
		if chunks[c]["dirty"]:
			_rebuild_chunk(c)

func _process(delta: float) -> void:
	if focus_target == null or not is_instance_valid(focus_target):
		return
	var fpos: Vector3 = focus_target.global_position
	var pc := Vector2i(floori(fpos.x / float(CS)), floori(fpos.z / float(CS)))
	var rad: int = view_radius_override if view_radius_override >= 0 else GameState.view_distance_chunks

	# Cola priorizada por distancia: máximo 1 chunk por frame
	var best_dirty := Vector2i(99999, 99999)
	var best_dirty_d: int = 999999
	var best_new := Vector2i(99999, 99999)
	var best_new_d: int = 999999

	for cx in range(pc.x - rad, pc.x + rad + 1):
		for cz in range(pc.y - rad, pc.y + rad + 1):
			var dx: int = cx - pc.x
			var dz: int = cz - pc.y
			var d2: int = dx * dx + dz * dz
			var c := Vector2i(cx, cz)
			if not chunks.has(c):
				if d2 < best_new_d:
					best_new_d = d2
					best_new = c
			elif chunks[c]["dirty"]:
				if d2 < best_dirty_d:
					best_dirty_d = d2
					best_dirty = c

	var work: int = 0
	if best_dirty_d < 999999 and work < max_chunks_per_frame:
		_rebuild_chunk(best_dirty)
		work += 1
	if best_new_d < 999999 and work < max_chunks_per_frame:
		_generate_chunk(best_new)
		work += 1

	# Detectar descubrimiento de aldea rara cercana
	_village_check_t += delta
	if _village_check_t >= 1.2:
		_village_check_t = 0.0
		_check_nearby_village(fpos)

	var to_remove: Array[Vector2i] = []
	for c_key in chunks.keys():
		var c: Vector2i = c_key
		if abs(c.x - pc.x) > rad + 2 or abs(c.y - pc.y) > rad + 2:
			to_remove.append(c)
	for c in to_remove:
		var node: Node3D = chunks[c]["root"]
		if is_instance_valid(node):
			node.queue_free()
		chunks.erase(c)

func terrain_height(wx: int, wz: int) -> int:
	var h1: float = (noise_height.get_noise_2d(float(wx), float(wz)) + 1.0) * 6.0
	var h2: float = (noise_detail.get_noise_2d(float(wx), float(wz)) + 1.0) * 2.0
	return clampi(int(21.0 + h1 + h2), 18, CH - 10)

func _idx(x: int, y: int, z: int) -> int:
	return x + z * CS + y * CS * CS

func _hash2(x: int, z: int) -> float:
	var n: int = (x * 374761393 + z * 668265263) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

# Aldeas procedurales RARAS: mínimo a 125 bloques del spawn, máx 1 por región de 180x180
func get_village_center_for_region(rx: int, rz: int) -> Dictionary:
	var roll: float = _hash2(rx * 97 + 13, rz * 131 + 29)
	if roll > 0.32:
		return {}
	var vx: int = rx * VILLAGE_REGION + 35 + int(_hash2(rx * 17, rz * 31) * float(VILLAGE_REGION - 70))
	var vz: int = rz * VILLAGE_REGION + 35 + int(_hash2(rx * 43, rz * 59) * float(VILLAGE_REGION - 70))
	# Nunca cerca del punto de aparición inicial (mínimo 125 bloques)
	var dist_spawn: float = Vector2(float(vx - 8), float(vz - 8)).length()
	if dist_spawn < 125.0:
		return {}
	var vh: int = terrain_height(vx, vz)
	if vh <= WATER_LEVEL + 1:
		return {}
	return { "x": vx, "z": vz, "y": vh, "key": "%d,%d" % [rx, rz] }

func _check_nearby_village(pos: Vector3) -> void:
	var rx: int = floori(pos.x / float(VILLAGE_REGION))
	var rz: int = floori(pos.z / float(VILLAGE_REGION))
	for ox in range(-1, 2):
		for oz in range(-1, 2):
			var info: Dictionary = get_village_center_for_region(rx + ox, rz + oz)
			if info.is_empty():
				continue
			var vc2: Vector2 = Vector2(float(int(info["x"])), float(int(info["z"])))
			if Vector2(pos.x, pos.z).distance_to(vc2) < 42.0:
				var k: String = str(info["key"])
				if not _spawned_village_keys.has(k):
					_spawned_village_keys[k] = true
					discovered_villages.append(vc2)
					emit_signal("village_discovered", Vector3(vc2.x, float(int(info["y"])), vc2.y))

func _pick_underground_ore(wx: int, y: int, wz: int, depth: int) -> int:
	# Regla estricta: minerales PROHIBIDOS en superficie o capa de tierra (< 3 bloques de profundidad)
	if depth < 3 or y <= 0:
		return B.STONE
	# Agrupación natural en pequeñas vetas 3D de 2x2x2 bloques
	var vx: int = floori(float(wx) * 0.5)
	var vy: int = floori(float(y) * 0.5)
	var vz: int = floori(float(wz) * 0.5)
	var vein_roll: float = _hash2(vx * 17 + vy * 37, vz * 23 - vy * 29)
	if vein_roll < 0.78:
		return B.STONE
	var micro: float = _hash2(wx * 7 + y * 19, wz * 11 - y * 23)
	if micro < 0.36:
		return B.STONE
	# Capa profunda (20-36 bloques bajo superficie): Cristales Prisma raros
	if depth >= 20 and vein_roll > 0.972:
		return B.PRISM
	for sym in ElementsDB.ELEMENTS.keys():
		var e: Dictionary = ElementsDB.ELEMENTS[sym]
		var dmin: int = int(e["depth_min"])
		var dmax: int = int(e["depth_max"])
		if depth >= dmin and depth <= dmax:
			var r2: float = _hash2(vx * 13 + int(e["z"]) * 31 + vy * 7, vz * 19 + int(e["z"]) * 11)
			if r2 > float(e["rarity"]):
				return int(e["ore_block"])
	return B.STONE

func _generate_chunk(coord: Vector2i) -> void:
	var data := PackedInt32Array()
	data.resize(CS * CH * CS)
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS
	var plants: Array = [] # [Vector3, int tile_idx, float height]

	# Verificar si este chunk forma parte de una aldea rara
	var rx: int = floori(float(ox + 8) / float(VILLAGE_REGION))
	var rz: int = floori(float(oz + 8) / float(VILLAGE_REGION))
	var v_info: Dictionary = get_village_center_for_region(rx, rz)
	var has_village: bool = false
	var vx: int = 0; var vz: int = 0; var vy: int = 10
	if not v_info.is_empty():
		vx = int(v_info["x"]); vz = int(v_info["z"]); vy = int(v_info["y"])
		if abs(ox + 8 - vx) <= 28 and abs(oz + 8 - vz) <= 28:
			has_village = true

	for x in range(CS):
		for z in range(CS):
			var wx: int = ox + x
			var wz: int = oz + z
			var h: int = terrain_height(wx, wz)
			if has_village and abs(wx - vx) <= 18 and abs(wz - vz) <= 18:
				h = vy

			# Entradas naturales a cuevas/cavernas desde la superficie (lejos del spawn y aldeas)
			var dist_spawn_sq: int = (wx - 8) * (wx - 8) + (wz - 8) * (wz - 8)
			var is_cave_mouth: bool = false
			if not has_village and dist_spawn_sq > 400 and h > WATER_LEVEL + 2:
				var ent_n: float = noise_entrance.get_noise_2d(float(wx), float(wz))
				if ent_n > 0.63:
					is_cave_mouth = true

			for y in range(h):
				# Suelo base sólido en y == 0 (nadie cae al vacío)
				if y > 0 and not has_village:
					if is_cave_mouth and y >= 5:
						# Boca de caverna natural que desciende hacia las vetas subterráneas
						var mouth_carve: float = noise_cave.get_noise_3d(float(wx) * 0.85, float(y) * 0.9, float(wz) * 0.85)
						if y >= h - 6 or mouth_carve > 0.08:
							continue
					elif y < h - 3 and noise_cave.get_noise_3d(float(wx), float(y) * 1.15, float(wz)) > 0.42:
						continue
				var depth: int = (h - 1) - y
				var id: int = B.STONE
				if y == h - 1:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.GRASS
				elif depth <= 2:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.DIRT
				else:
					id = _pick_underground_ore(wx, y, wz, depth)
				data[_idx(x, y, z)] = pack_v(id, 0, Shape.FULL)

			if not has_village and not is_cave_mouth and h > WATER_LEVEL + 1 and x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3:
				var rnd: float = _hash2(wx * 13, wz * 17)
				if rnd > 0.985 and h + 8 < CH:
					_stamp_tree(data, x, h, z, int(rnd * 1000.0) % 3)
				elif rnd > 0.85 and rnd < 0.95:
					var tile_i: int = 0
					var ph: float = 0.72
					if rnd > 0.935:
						tile_i = 4; ph = 0.62
					elif rnd > 0.920:
						tile_i = 3; ph = 0.52
					elif rnd > 0.905:
						tile_i = 2; ph = 0.58
					elif rnd > 0.890:
						tile_i = 1; ph = 0.64
					plants.append([Vector3(float(wx) + 0.5, float(h), float(wz) + 0.5), tile_i, ph])

	if has_village:
		_stamp_village_into_chunk(data, ox, oz, vx, vy, vz)

	# Aplicar ediciones guardadas
	for key_raw in world_edits.keys():
		var key: String = str(key_raw)
		var p: PackedStringArray = key.split(",")
		if p.size() < 3:
			continue
		var ex: int = int(p[0]); var ey: int = int(p[1]); var ez: int = int(p[2])
		if ex >= ox and ex < ox + CS and ez >= oz and ez < oz + CS and ey >= 0 and ey < CH:
			var packed_val: int = int(world_edits[key_raw])
			data[_idx(ex - ox, ey, ez - oz)] = packed_val
			var bid: int = un_a(packed_val)
			if bid == B.CAMPFIRE or bid == B.FURNACE or bid == B.LANTERN_BLK:
				place_light_fx(Vector3i(ex, ey, ez), bid)

	var root := Node3D.new()
	add_child(root)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.material_override = terrain_mat
	root.add_child(mesh_inst)

	var col: CollisionShape3D = null
	if enable_collision:
		var body := StaticBody3D.new()
		mesh_inst.add_child(body)
		col = CollisionShape3D.new()
		body.add_child(col)

	var water_inst := MeshInstance3D.new()
	water_inst.material_override = water_mat
	root.add_child(water_inst)

	var plant_inst := MeshInstance3D.new()
	plant_inst.material_override = foliage_mat
	root.add_child(plant_inst)

	chunks[coord] = {
		"data": data, "root": root, "mesh": mesh_inst, "col": col,
		"water": water_inst, "plants_mesh": plant_inst, "plants": plants, "dirty": true
	}

	var offsets: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for off: Vector2i in offsets:
		var nb: Vector2i = coord + off
		if chunks.has(nb):
			chunks[nb]["dirty"] = true

func _set_in_chunk(data: PackedInt32Array, ox: int, oz: int, wx: int, wy: int, wz: int, bid: int) -> void:
	if wx >= ox and wx < ox + CS and wz >= oz and wz < oz + CS and wy >= 0 and wy < CH:
		data[_idx(wx - ox, wy, wz - oz)] = pack_v(bid, 0, Shape.FULL)
		if bid == B.CAMPFIRE or bid == B.FURNACE or bid == B.LANTERN_BLK:
			place_light_fx(Vector3i(wx, wy, wz), bid)

func _stamp_village_into_chunk(data: PackedInt32Array, ox: int, oz: int, vx: int, vy: int, vz: int) -> void:
	# Plaza central + caminos en cruz
	for d in range(-14, 15):
		for w in range(-1, 2):
			_set_in_chunk(data, ox, oz, vx + d, vy - 1, vz + w, B.PATH)
			_set_in_chunk(data, ox, oz, vx + w, vy - 1, vz + d, B.PATH)
	# Fogata y Horno comunitarios en la plaza
	_set_in_chunk(data, ox, oz, vx, vy, vz, B.CAMPFIRE)
	_set_in_chunk(data, ox, oz, vx + 2, vy, vz, B.FURNACE)
	_set_in_chunk(data, ox, oz, vx - 2, vy, vz, B.CRAFT_TABLE)
	# Faroles en la plaza
	for lp in [Vector2i(-4, -4), Vector2i(4, -4), Vector2i(-4, 4), Vector2i(4, 4)]:
		var lx: int = vx + lp.x
		var lz: int = vz + lp.y
		_set_in_chunk(data, ox, oz, lx, vy, lz, B.LOG)
		_set_in_chunk(data, ox, oz, lx, vy + 1, lz, B.LOG)
		_set_in_chunk(data, ox, oz, lx, vy + 2, lz, B.LANTERN_BLK)

	# 4 casas de madera/piedra alrededor de la plaza
	var houses: Array = [
		Vector2i(vx - 11, vz - 11),
		Vector2i(vx + 6,  vz - 11),
		Vector2i(vx - 11, vz + 6),
		Vector2i(vx + 6,  vz + 6)
	]
	for h_raw in houses:
		var hc: Vector2i = h_raw
		for hx in range(5):
			for hz in range(5):
				_set_in_chunk(data, ox, oz, hc.x + hx, vy - 1, hc.y + hz, B.BRICK)
				for hy in range(4):
					var is_wall: bool = (hx == 0 or hx == 4 or hz == 0 or hz == 4)
					var is_door: bool = (hx == 2 and (hz == 0 or hz == 4) and hy < 2)
					if hy == 3:
						_set_in_chunk(data, ox, oz, hc.x + hx, vy + hy, hc.y + hz, B.LOG if (hx == 0 or hx == 4) else B.PLANKS)
					elif is_wall and not is_door:
						var mat_b: int = B.BRICK if hy == 0 else (B.GLASS if (hy == 1 and (hx == 2 or hz == 2)) else B.PLANKS)
						_set_in_chunk(data, ox, oz, hc.x + hx, vy + hy, hc.y + hz, mat_b)
		# Muebles interiores (cama + cofre)
		_set_in_chunk(data, ox, oz, hc.x + 1, vy, hc.y + 1, B.BED)
		_set_in_chunk(data, ox, oz, hc.x + 3, vy, hc.y + 1, B.CHEST)

func _stamp_tree(data: PackedInt32Array, x: int, h: int, z: int, style: int) -> void:
	var trunk_h: int = 4 + style
	for ty in range(trunk_h):
		if h + ty < CH:
			data[_idx(x, h + ty, z)] = pack_v(B.LOG, 0, Shape.FULL)
	if style == 2:
		for ly in range(trunk_h - 2, trunk_h + 2):
			var r: int = 2 if ly <= trunk_h - 1 else 1
			for lx in range(-r, r + 1):
				for lz in range(-r, r + 1):
					if abs(lx) + abs(lz) <= r + 1 and h + ly >= 0 and h + ly < CH:
						if un_a(data[_idx(x + lx, h + ly, z + lz)]) == B.AIR:
							data[_idx(x + lx, h + ly, z + lz)] = pack_v(B.LEAVES, 0, Shape.FULL)
	else:
		for ly in range(trunk_h - 1, trunk_h + 2):
			for lx in range(-2, 3):
				for lz in range(-2, 3):
					if abs(lx) + abs(lz) + abs(ly - trunk_h) <= (3 if style == 0 else 4) and h + ly >= 0 and h + ly < CH:
						if un_a(data[_idx(x + lx, h + ly, z + lz)]) == B.AIR:
							data[_idx(x + lx, h + ly, z + lz)] = pack_v(B.LEAVES, 0, Shape.FULL)

func get_voxel(pos: Vector3i) -> int:
	if pos.y < 0 or pos.y >= CH:
		return 0
	var c := Vector2i(floori(float(pos.x) / float(CS)), floori(float(pos.z) / float(CS)))
	if not chunks.has(c):
		return 0
	return chunks[c]["data"][_idx(posmod(pos.x, CS), pos.y, posmod(pos.z, CS))]

func set_voxel(pos: Vector3i, packed: int, save_edit: bool = true) -> void:
	if pos.y < 0 or pos.y >= CH:
		return
	var c := Vector2i(floori(float(pos.x) / float(CS)), floori(float(pos.z) / float(CS)))
	if not chunks.has(c):
		return
	var prev_id: int = un_a(chunks[c]["data"][_idx(posmod(pos.x, CS), pos.y, posmod(pos.z, CS))])
	var new_id: int = un_a(packed)
	if (prev_id == B.CAMPFIRE or prev_id == B.FURNACE or prev_id == B.LANTERN_BLK) and new_id != prev_id:
		remove_light_fx(pos)
	if new_id == B.CAMPFIRE or new_id == B.FURNACE or new_id == B.LANTERN_BLK:
		place_light_fx(pos, new_id)

	var lx: int = posmod(pos.x, CS)
	var lz: int = posmod(pos.z, CS)
	chunks[c]["data"][_idx(lx, pos.y, lz)] = packed
	chunks[c]["dirty"] = true
	if save_edit:
		world_edits["%d,%d,%d" % [pos.x, pos.y, pos.z]] = packed
	if lx == 0 and chunks.has(c + Vector2i(-1, 0)): chunks[c + Vector2i(-1, 0)]["dirty"] = true
	if lx == CS - 1 and chunks.has(c + Vector2i(1, 0)): chunks[c + Vector2i(1, 0)]["dirty"] = true
	if lz == 0 and chunks.has(c + Vector2i(0, -1)): chunks[c + Vector2i(0, -1)]["dirty"] = true
	if lz == CS - 1 and chunks.has(c + Vector2i(0, 1)): chunks[c + Vector2i(0, 1)]["dirty"] = true

func place_campfire_fx(cell: Vector3i) -> void:
	place_light_fx(cell, B.CAMPFIRE)

func place_light_fx(cell: Vector3i, bid: int) -> void:
	var key: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if light_fx_nodes.has(key):
		return
	var fx := Node3D.new()
	fx.position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.45, float(cell.z) + 0.5)
	add_child(fx)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.4, 0.0)
	light.light_color = Color("#FFAA44") if bid != B.LANTERN_BLK else Color("#FFE288")
	light.light_energy = 2.2 if bid == B.CAMPFIRE else 1.7
	light.omni_range = 10.5
	light.shadow_enabled = false
	fx.add_child(light)

	if bid == B.CAMPFIRE:
		var flame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.32, 0.40, 0.32)
		flame.mesh = fm
		flame.position = Vector3(0.0, 0.15, 0.0)
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color("#FFAE38")
		flame.material_override = fmat
		fx.add_child(flame)

		var smoke := CPUParticles3D.new()
		smoke.position = Vector3(0.0, 0.35, 0.0)
		smoke.amount = 8
		smoke.lifetime = 1.5
		smoke.direction = Vector3(0.0, 1.0, 0.0)
		smoke.spread = 16.0
		smoke.initial_velocity_min = 0.7
		smoke.initial_velocity_max = 1.2
		smoke.gravity = Vector3(0.0, 0.35, 0.0)
		var sm := BoxMesh.new()
		sm.size = Vector3(0.13, 0.13, 0.13)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.75, 0.74, 0.78, 0.62)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material = smat
		smoke.mesh = sm
		fx.add_child(smoke)

	light_fx_nodes[key] = fx

func remove_light_fx(cell: Vector3i) -> void:
	var key: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if light_fx_nodes.has(key):
		var n: Node3D = light_fx_nodes[key]
		if is_instance_valid(n):
			n.queue_free()
		light_fx_nodes.erase(key)

func get_chest_items(cell: Vector3i) -> Array:
	var key: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if not chest_storage.has(key):
		var slots: Array = []
		for i in range(12):
			slots.append({ "id": 0, "count": 0 })
		chest_storage[key] = slots
	var arr_c: Array = chest_storage[key]
	return arr_c

func spawn_drop(item_id: int, qty: int, world_pos: Vector3, player_ref: PlayerController = null) -> void:
	var drop := ItemDrop.new()
	add_child(drop)
	drop.setup(item_id, qty, self, player_ref, world_pos)

func spawn_block_particles(pos: Vector3, col: Color, amt: int = 10) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.90
	p.amount = amt
	p.lifetime = 0.55
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 85.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0.0, -13.0, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.13, 0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	p.mesh = bm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(0.75).timeout.connect(p.queue_free)

func chop_tree_timber(base_cell: Vector3i, player_ref: PlayerController, speed_mult: float = 1.0) -> void:
	var logs: Array[Vector3i] = []
	var queue: Array[Vector3i] = [base_cell + Vector3i(0, 1, 0)]
	var visited: Dictionary = {}
	while not queue.is_empty() and logs.size() < 20:
		var cur: Vector3i = queue.pop_front()
		if visited.has(cur):
			continue
		visited[cur] = true
		if un_a(get_voxel(cur)) == B.LOG:
			logs.append(cur)
			for dy in range(0, 2):
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						if dx == 0 and dy == 0 and dz == 0:
							continue
						var nxt := cur + Vector3i(dx, dy, dz)
						if not visited.has(nxt) and nxt.y >= base_cell.y:
							queue.append(nxt)
	if logs.is_empty():
		return

	GameState.play_sfx("timber")
	var step_d: float = maxf(0.02, 0.055 / speed_mult)
	var leaves_to_clear: Dictionary = {}
	for i in range(logs.size()):
		var lc: Vector3i = logs[i]
		for ly in range(-1, 3):
			for lx in range(-2, 3):
				for lz in range(-2, 3):
					var lpos := lc + Vector3i(lx, ly, lz)
					if un_a(get_voxel(lpos)) == B.LEAVES:
						leaves_to_clear[lpos] = true
		var delay: float = float(i + 1) * step_d
		var drop_cell: Vector3i = lc
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if un_a(get_voxel(drop_cell)) == B.LOG:
				set_voxel(drop_cell, 0, true)
				var wp := Vector3(float(drop_cell.x) + 0.5, float(drop_cell.y) + 0.5, float(drop_cell.z) + 0.5)
				spawn_block_particles(wp, Color("#6C4A30"), 8)
				spawn_drop(B.LOG, 1, wp, player_ref)
		)

	var leaf_delay: float = float(logs.size() + 1) * step_d
	var leaf_cells: Array[Vector3i] = []
	for k in leaves_to_clear.keys():
		var k_v: Vector3i = k
		leaf_cells.append(k_v)
	get_tree().create_timer(leaf_delay).timeout.connect(func() -> void:
		var burst_count: int = 0
		for lcell: Vector3i in leaf_cells:
			if un_a(get_voxel(lcell)) == B.LEAVES:
				set_voxel(lcell, 0, true)
				if burst_count < 6:
					var lp := Vector3(float(lcell.x) + 0.5, float(lcell.y) + 0.5, float(lcell.z) + 0.5)
					spawn_block_particles(lp, Color("#447A38"), 6)
					burst_count += 1
	)

func get_ground_y(wx: float, wz: float) -> float:
	var ix: int = floori(wx)
	var iz: int = floori(wz)
	for y in range(CH - 2, 0, -1):
		if un_a(get_voxel(Vector3i(ix, y, iz))) != B.AIR:
			return float(y + 1)
	return float(terrain_height(ix, iz))

func get_top_block_color(wx: int, wz: int) -> Color:
	var c := Vector2i(floori(float(wx) / float(CS)), floori(float(wz) / float(CS)))
	if not chunks.has(c):
		var h: int = terrain_height(wx, wz)
		if h <= WATER_LEVEL: return Color("#2A7EA0")
		if h == WATER_LEVEL + 1: return Color("#CCBA8A")
		return Color("#5A8E44")
	var lx: int = posmod(wx, CS)
	var lz: int = posmod(wz, CS)
	var data: PackedInt32Array = chunks[c]["data"]
	for y in range(CH - 2, 0, -1):
		var bid: int = un_a(data[_idx(lx, y, lz)])
		if bid != B.AIR:
			if y < WATER_LEVEL: return Color("#2A7EA0")
			if bid == B.LEAVES or bid == B.LOG: return Color("#2E6428")
			if bid == B.PATH or bid == B.BRICK or bid == B.PLANKS: return Color("#C8AE86")
			return TexFactory.get_item_color(bid)
	return Color("#2A7EA0")

func _is_opaque(wx: int, wy: int, wz: int) -> bool:
	if wy < 0: return true
	if wy >= CH: return false
	var c := Vector2i(floori(float(wx) / float(CS)), floori(float(wz) / float(CS)))
	if not chunks.has(c):
		return wy < terrain_height(wx, wz)
	var v: int = chunks[c]["data"][_idx(posmod(wx, CS), wy, posmod(wz, CS))]
	var a: int = un_a(v)
	return a != B.AIR and a != B.LEAVES and a != B.CAMPFIRE and a != B.BED and a != B.CHAIR and a != B.TABLE and a != B.GLASS and un_s(v) == Shape.FULL

func _ao(s1: int, s2: int, corner: int) -> float:
	if s1 == 1 and s2 == 1:
		return 0.58
	return 1.0 - float(s1 + s2 + corner) * 0.12

func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, tile: int, shade: float, a0: float, a1: float, a2: float, a3: float) -> void:
	var u0: float = (float(tile) + 0.015) / ATLAS_TILES
	var u1: float = (float(tile) + 0.985) / ATLAS_TILES
	var c0 := Color(shade * a0, shade * a0, shade * a0)
	var c1 := Color(shade * a1, shade * a1, shade * a1)
	var c2 := Color(shade * a2, shade * a2, shade * a2)
	var c3 := Color(shade * a3, shade * a3, shade * a3)
	st.set_normal(n)
	st.set_color(c0); st.set_uv(Vector2(u0, 0.985)); st.add_vertex(p0)
	st.set_color(c2); st.set_uv(Vector2(u1, 0.015)); st.add_vertex(p2)
	st.set_color(c1); st.set_uv(Vector2(u1, 0.985)); st.add_vertex(p1)
	st.set_color(c0); st.set_uv(Vector2(u0, 0.985)); st.add_vertex(p0)
	st.set_color(c3); st.set_uv(Vector2(u0, 0.015)); st.add_vertex(p3)
	st.set_color(c2); st.set_uv(Vector2(u1, 0.015)); st.add_vertex(p2)

func _emit_cube(st: SurfaceTool, x: int, y: int, z: int, id: int) -> void:
	var info: Dictionary = BLOCK_INFO.get(id, BLOCK_INFO[3])
	var top_t: int = int(info["top"])
	var side_t: int = int(info["side"])
	var bot_t: int = int(info["bot"])
	var o := Vector3(float(x), float(y), float(z))
	if id == B.CAMPFIRE:
		_emit_slab(st, o + Vector3(0.08, 0.0, 0.08), Vector3(0.84, 0.34, 0.84), id)
		return
	if id == B.BED:
		_emit_slab(st, o + Vector3(0.04, 0.0, 0.04), Vector3(0.92, 0.48, 0.92), id)
		return
	if id == B.CHAIR:
		_emit_slab(st, o + Vector3(0.16, 0.0, 0.16), Vector3(0.68, 0.48, 0.68), id)
		_emit_slab(st, o + Vector3(0.16, 0.48, 0.16), Vector3(0.68, 0.50, 0.16), id)
		return
	if id == B.TABLE:
		_emit_slab(st, o + Vector3(0.05, 0.72, 0.05), Vector3(0.90, 0.16, 0.90), id)
		_emit_slab(st, o + Vector3(0.10, 0.0, 0.10), Vector3(0.14, 0.72, 0.14), id)
		_emit_slab(st, o + Vector3(0.76, 0.0, 0.10), Vector3(0.14, 0.72, 0.14), id)
		_emit_slab(st, o + Vector3(0.10, 0.0, 0.76), Vector3(0.14, 0.72, 0.14), id)
		_emit_slab(st, o + Vector3(0.76, 0.0, 0.76), Vector3(0.14, 0.72, 0.14), id)
		return

	if not _is_opaque(x, y + 1, z):
		var w: int = 1 if _is_opaque(x - 1, y + 1, z) else 0
		var e: int = 1 if _is_opaque(x + 1, y + 1, z) else 0
		var n: int = 1 if _is_opaque(x, y + 1, z - 1) else 0
		var s: int = 1 if _is_opaque(x, y + 1, z + 1) else 0
		_quad(st, o + Vector3(0, 1, 1), o + Vector3(1, 1, 1), o + Vector3(1, 1, 0), o + Vector3(0, 1, 0), Vector3.UP, top_t, 1.0,
			_ao(w, s, 1 if _is_opaque(x - 1, y + 1, z + 1) else 0), _ao(e, s, 1 if _is_opaque(x + 1, y + 1, z + 1) else 0),
			_ao(e, n, 1 if _is_opaque(x + 1, y + 1, z - 1) else 0), _ao(w, n, 1 if _is_opaque(x - 1, y + 1, z - 1) else 0))
	if not _is_opaque(x, y - 1, z):
		_quad(st, o, o + Vector3(1, 0, 0), o + Vector3(1, 0, 1), o + Vector3(0, 0, 1), Vector3.DOWN, bot_t, 0.64, 1.0, 1.0, 1.0, 1.0)
	if not _is_opaque(x, y, z + 1):
		_quad(st, o + Vector3(0, 0, 1), o + Vector3(1, 0, 1), o + Vector3(1, 1, 1), o + Vector3(0, 1, 1), Vector3.BACK, side_t, 0.88, 1.0, 1.0, 1.0, 1.0)
	if not _is_opaque(x, y, z - 1):
		_quad(st, o + Vector3(1, 0, 0), o, o + Vector3(0, 1, 0), o + Vector3(1, 1, 0), Vector3.FORWARD, side_t, 0.88, 1.0, 1.0, 1.0, 1.0)
	if not _is_opaque(x + 1, y, z):
		_quad(st, o + Vector3(1, 0, 1), o + Vector3(1, 0, 0), o + Vector3(1, 1, 0), o + Vector3(1, 1, 1), Vector3.RIGHT, side_t, 0.82, 1.0, 1.0, 1.0, 1.0)
	if not _is_opaque(x - 1, y, z):
		_quad(st, o, o + Vector3(0, 0, 1), o + Vector3(0, 1, 1), o + Vector3(0, 1, 0), Vector3.LEFT, side_t, 0.82, 1.0, 1.0, 1.0, 1.0)

func _emit_slab(st: SurfaceTool, o: Vector3, s: Vector3, id: int) -> void:
	var info: Dictionary = BLOCK_INFO.get(id, BLOCK_INFO[5])
	var top_t: int = int(info["top"])
	var side_t: int = int(info["side"])
	var bot_t: int = int(info["bot"])
	_quad(st, o + Vector3(0, s.y, s.z), o + Vector3(s.x, s.y, s.z), o + Vector3(s.x, s.y, 0), o + Vector3(0, s.y, 0), Vector3.UP, top_t, 1.0, 1.0, 1.0, 1.0, 1.0)
	_quad(st, o, o + Vector3(s.x, 0, 0), o + Vector3(s.x, 0, s.z), o + Vector3(0, 0, s.z), Vector3.DOWN, bot_t, 0.65, 1.0, 1.0, 1.0, 1.0)
	_quad(st, o + Vector3(0, 0, s.z), o + Vector3(s.x, 0, s.z), o + Vector3(s.x, s.y, s.z), o + Vector3(0, s.y, s.z), Vector3.BACK, side_t, 0.88, 1.0, 1.0, 1.0, 1.0)
	_quad(st, o + Vector3(s.x, 0, 0), o, o + Vector3(0, s.y, 0), o + Vector3(s.x, s.y, 0), Vector3.FORWARD, side_t, 0.88, 1.0, 1.0, 1.0, 1.0)
	_quad(st, o + Vector3(s.x, 0, s.z), o + Vector3(s.x, 0, 0), o + Vector3(s.x, s.y, 0), o + Vector3(s.x, s.y, s.z), Vector3.RIGHT, side_t, 0.82, 1.0, 1.0, 1.0, 1.0)
	_quad(st, o, o + Vector3(0, 0, s.z), o + Vector3(0, s.y, s.z), o + Vector3(0, s.y, 0), Vector3.LEFT, side_t, 0.82, 1.0, 1.0, 1.0, 1.0)

func _rebuild_chunk(coord: Vector2i) -> void:
	if not chunks.has(coord):
		return
	var ch: Dictionary = chunks[coord]
	var data: PackedInt32Array = ch["data"]
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wst := SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_water: bool = false

	for y in range(CH):
		for z in range(CS):
			for x in range(CS):
				var v: int = data[_idx(x, y, z)]
				var a: int = un_a(v)
				var wx: int = ox + x
				var wz: int = oz + z
				if a == B.AIR:
					if y == WATER_LEVEL and y > 0 and un_a(data[_idx(x, y - 1, z)]) == B.AIR:
						has_water = true
						var wo := Vector3(float(wx), float(WATER_LEVEL) + 0.85, float(wz))
						wst.set_normal(Vector3.UP)
						wst.add_vertex(wo + Vector3(0, 0, 1))
						wst.add_vertex(wo + Vector3(1, 0, 0))
						wst.add_vertex(wo + Vector3(1, 0, 1))
						wst.add_vertex(wo + Vector3(0, 0, 1))
						wst.add_vertex(wo)
						wst.add_vertex(wo + Vector3(1, 0, 0))
					continue
				var b: int = un_b(v)
				var s: int = un_s(v)
				if s == Shape.FULL:
					_emit_cube(st, wx, y, wz, a)
				elif s == Shape.V_NORTH:
					_emit_slab(st, Vector3(float(wx), float(y), float(wz)), Vector3(1.0, 1.0, 0.5), a)
				elif s == Shape.V_SOUTH:
					_emit_slab(st, Vector3(float(wx), float(y), float(wz) + 0.5), Vector3(1.0, 1.0, 0.5), a)
				elif s == Shape.V_WEST:
					_emit_slab(st, Vector3(float(wx), float(y), float(wz)), Vector3(0.5, 1.0, 1.0), a)
				elif s == Shape.V_EAST:
					_emit_slab(st, Vector3(float(wx) + 0.5, float(y), float(wz)), Vector3(0.5, 1.0, 1.0), a)
				elif s == Shape.DUAL_NS:
					_emit_slab(st, Vector3(float(wx), float(y), float(wz)), Vector3(1.0, 1.0, 0.5), a)
					_emit_slab(st, Vector3(float(wx), float(y), float(wz) + 0.5), Vector3(1.0, 1.0, 0.5), b)
				elif s == Shape.DUAL_WE:
					_emit_slab(st, Vector3(float(wx), float(y), float(wz)), Vector3(0.5, 1.0, 1.0), a)
					_emit_slab(st, Vector3(float(wx) + 0.5, float(y), float(wz)), Vector3(0.5, 1.0, 1.0), b)

	var arr_mesh: ArrayMesh = st.commit()
	var mesh_node: MeshInstance3D = ch["mesh"]
	mesh_node.mesh = arr_mesh
	if enable_collision and ch["col"] != null:
		var col_node: CollisionShape3D = ch["col"]
		if arr_mesh.get_surface_count() > 0:
			col_node.shape = arr_mesh.create_trimesh_shape()
		else:
			col_node.shape = null

	var water_node: MeshInstance3D = ch["water"]
	water_node.mesh = wst.commit() if has_water else null

	# Follaje verde vivo desde cualquier ángulo (normales UP + Color.WHITE + ALPHA_SCISSOR)
	var pst := SurfaceTool.new()
	pst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_plants: bool = false
	var plants: Array = ch["plants"]
	var diags: Array[Vector3] = [Vector3(0.36, 0.0, 0.36), Vector3(-0.36, 0.0, 0.36)]
	for item_raw in plants:
		var item: Array = item_raw
		var pos: Vector3 = item[0]
		var tile_i: int = int(item[1])
		var ph: float = float(item[2])
		if un_a(get_voxel(Vector3i(floori(pos.x), int(pos.y), floori(pos.z)))) != B.AIR:
			continue
		has_plants = true
		var u0: float = (float(tile_i) + 0.02) / FOLIAGE_TILES
		var u1: float = (float(tile_i) + 0.98) / FOLIAGE_TILES
		for diag: Vector3 in diags:
			var p0: Vector3 = pos - diag
			var p1: Vector3 = pos + diag
			var p2: Vector3 = p1 + Vector3(0.0, ph, 0.0)
			var p3: Vector3 = p0 + Vector3(0.0, ph, 0.0)
			pst.set_normal(Vector3.UP)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u0, 0.98)); pst.add_vertex(p0)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u1, 0.98)); pst.add_vertex(p1)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u1, 0.02)); pst.add_vertex(p2)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u0, 0.98)); pst.add_vertex(p0)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u1, 0.02)); pst.add_vertex(p2)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u0, 0.02)); pst.add_vertex(p3)
	var plant_node: MeshInstance3D = ch["plants_mesh"]
	plant_node.mesh = pst.commit() if has_plants else null
	ch["dirty"] = false
	built_chunk_count += 1
