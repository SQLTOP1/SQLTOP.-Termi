extends Node3D
class_name VoxelWorld

signal village_discovered(center: Vector3)
signal dungeon_discovered(center: Vector3)

const CS := 16
const CH := 56
const WATER_LEVEL := 24
const ATLAS_TILES := 39.0
const FOLIAGE_TILES := 8.0
const VILLAGE_REGION := 180
const DUNGEON_REGION := 210

enum Biome {
	MEADOW = 0,
	AUTUMN = 1,
	SNOW_PEAKS = 2,
	DESERT = 3
}

enum B {
	AIR = 0, GRASS = 1, DIRT = 2, STONE = 3, LOG = 4, PLANKS = 5,
	LEAVES = 6, SAND = 7, PRISM = 8, BRICK = 9, SNOW = 10, CAMPFIRE = 11,
	ORE_C = 12, ORE_FE = 13, ORE_CU = 14, ORE_SN = 15, ORE_AU = 16,
	ORE_AG = 17, ORE_SI = 18, ORE_S = 19, ORE_AL = 20, ORE_TI = 21, ORE_LI = 22,
	CRAFT_TABLE = 23, FURNACE = 24, CHEST = 25, BED = 26, LANTERN_BLK = 27,
	CHAIR = 28, TABLE = 29, PATH = 30, GLASS = 31, WATER = 32, BEDROCK = 33, BOOKSHELF = 34,
	AUTUMN_LEAVES = 35, PINE_LEAVES = 36, SANDSTONE = 37, CACTUS = 38, GLOW_SHROOM = 39
}

enum Shape {
	FULL = 0, V_NORTH = 1, V_SOUTH = 2, V_WEST = 3, V_EAST = 4, DUAL_NS = 5, DUAL_WE = 6
}

# Tile indices in 1248x32 terrain_atlas.png (39 tiles)
const BLOCK_INFO := {
	1:  { "top": 0,  "side": 1,  "bot": 2,  "hard": 0.60, "min_tier": 0, "tool": "shovel" }, # Césped
	2:  { "top": 2,  "side": 2,  "bot": 2,  "hard": 0.50, "min_tier": 0, "tool": "shovel" }, # Tierra
	3:  { "top": 3,  "side": 3,  "bot": 3,  "hard": 1.80, "min_tier": 1, "tool": "pick"   }, # Piedra
	4:  { "top": 10, "side": 4,  "bot": 10, "hard": 1.60, "min_tier": 0, "tool": "axe"    }, # Tronco
	5:  { "top": 5,  "side": 5,  "bot": 5,  "hard": 1.40, "min_tier": 0, "tool": "axe"    }, # Tablones
	6:  { "top": 6,  "side": 6,  "bot": 6,  "hard": 0.35, "min_tier": 0, "tool": "hand"   }, # Hojas Verdes
	7:  { "top": 7,  "side": 7,  "bot": 7,  "hard": 0.45, "min_tier": 0, "tool": "shovel" }, # Arena
	8:  { "top": 8,  "side": 8,  "bot": 8,  "hard": 4.50, "min_tier": 4, "tool": "pick"   }, # Cristal Prisma
	9:  { "top": 9,  "side": 9,  "bot": 9,  "hard": 2.00, "min_tier": 1, "tool": "pick"   }, # Piedra Labrada
	10: { "top": 11, "side": 11, "bot": 11, "hard": 0.40, "min_tier": 0, "tool": "shovel" }, # Nieve
	11: { "top": 12, "side": 12, "bot": 4,  "hard": 0.85, "min_tier": 0, "tool": "axe"    }, # Fogata
	12: { "top": 13, "side": 13, "bot": 13, "hard": 2.10, "min_tier": 1, "tool": "pick"   }, # Carbón (C)
	13: { "top": 14, "side": 14, "bot": 14, "hard": 2.80, "min_tier": 2, "tool": "pick"   }, # Hierro (Fe)
	14: { "top": 15, "side": 15, "bot": 15, "hard": 2.50, "min_tier": 2, "tool": "pick"   }, # Cobre (Cu)
	15: { "top": 16, "side": 16, "bot": 16, "hard": 2.50, "min_tier": 2, "tool": "pick"   }, # Estaño (Sn)
	16: { "top": 17, "side": 17, "bot": 17, "hard": 3.50, "min_tier": 3, "tool": "pick"   }, # Oro (Au)
	17: { "top": 18, "side": 18, "bot": 18, "hard": 3.30, "min_tier": 3, "tool": "pick"   }, # Plata (Ag)
	18: { "top": 19, "side": 19, "bot": 19, "hard": 2.45, "min_tier": 2, "tool": "pick"   }, # Silicio (Si)
	19: { "top": 20, "side": 20, "bot": 20, "hard": 3.20, "min_tier": 3, "tool": "pick"   }, # Azufre (S)
	20: { "top": 21, "side": 21, "bot": 21, "hard": 3.30, "min_tier": 3, "tool": "pick"   }, # Aluminio (Al)
	21: { "top": 22, "side": 22, "bot": 22, "hard": 4.60, "min_tier": 4, "tool": "pick"   }, # Titanio (Ti)
	22: { "top": 23, "side": 23, "bot": 23, "hard": 4.30, "min_tier": 4, "tool": "pick"   }, # Litio (Li)
	23: { "top": 24, "side": 5,  "bot": 5,  "hard": 1.30, "min_tier": 0, "tool": "axe"    }, # Mesa Crafteo
	24: { "top": 9,  "side": 25, "bot": 9,  "hard": 2.00, "min_tier": 1, "tool": "pick"   }, # Horno
	25: { "top": 26, "side": 26, "bot": 5,  "hard": 1.35, "min_tier": 0, "tool": "axe"    }, # Cofre
	26: { "top": 27, "side": 27, "bot": 5,  "hard": 0.75, "min_tier": 0, "tool": "hand"   }, # Cama
	27: { "top": 28, "side": 28, "bot": 28, "hard": 0.90, "min_tier": 0, "tool": "pick"   }, # Farol
	28: { "top": 29, "side": 29, "bot": 29, "hard": 1.00, "min_tier": 0, "tool": "axe"    }, # Silla
	29: { "top": 29, "side": 29, "bot": 29, "hard": 1.00, "min_tier": 0, "tool": "axe"    }, # Mesa
	30: { "top": 30, "side": 30, "bot": 2,  "hard": 1.40, "min_tier": 1, "tool": "pick"   }, # Camino
	31: { "top": 31, "side": 31, "bot": 31, "hard": 0.55, "min_tier": 0, "tool": "hand"   }, # Vidrio
	32: { "top": 31, "side": 31, "bot": 31, "hard": 99.0, "min_tier": 99, "tool": "none"  }, # Agua
	33: { "top": 32, "side": 32, "bot": 32, "hard": 9999.0, "min_tier": 99, "tool": "none"}, # Bedrock
	34: { "top": 5,  "side": 33, "bot": 5,  "hard": 1.25, "min_tier": 0, "tool": "axe"    }, # Estantería
	35: { "top": 34, "side": 34, "bot": 34, "hard": 0.35, "min_tier": 0, "tool": "hand"   }, # Hojas Otoño
	36: { "top": 35, "side": 35, "bot": 35, "hard": 0.38, "min_tier": 0, "tool": "hand"   }, # Hojas Pino
	37: { "top": 36, "side": 36, "bot": 36, "hard": 1.45, "min_tier": 1, "tool": "pick"   }, # Arenisca
	38: { "top": 37, "side": 37, "bot": 37, "hard": 0.50, "min_tier": 0, "tool": "hand"   }, # Cactus
	39: { "top": 38, "side": 38, "bot": 38, "hard": 0.30, "min_tier": 0, "tool": "hand"   }  # Seta Bioluminiscente
}

var noise_height := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()
var noise_cave := FastNoiseLite.new()
var noise_temp := FastNoiseLite.new()
var noise_humid := FastNoiseLite.new()
var noise_ore := FastNoiseLite.new()

var chunks: Dictionary = {} # Vector2i -> Dictionary
var world_edits: Dictionary = {} # "x,y,z" -> int
var chest_storage: Dictionary = {} # "x,y,z" -> Array[Dictionary]
var light_fx_nodes: Dictionary = {} # "x,y,z" -> Node3D
var discovered_villages: Array[Vector2] = []
var _spawned_village_keys: Dictionary = {}
var discovered_dungeons: Array[Vector2] = []
var _spawned_dungeon_keys: Dictionary = {}
var _world_seed_i: int = 42026

# Pool de nodos de chunks para RAM estable y cero tirones GC
var _chunk_node_pool: Array[Dictionary] = []

# WorkerThreadPool async state (protegido por Mutex)
var _mutex := Mutex.new()
var _in_flight: Dictionary = {} # Vector2i -> true
var _ready_queue: Array[Dictionary] = []
var _shutting_down: bool = false

var terrain_mat: Material = null
var water_mat: Material = null
var foliage_mat: StandardMaterial3D = null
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
	_world_seed_i = GameState.world_seed if GameState.world_seed != 0 else 42026
	noise_height.seed = _world_seed_i
	noise_height.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_height.frequency = 0.018

	noise_detail.seed = _world_seed_i + 46386
	noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_detail.frequency = 0.055

	noise_cave.seed = _world_seed_i + 19937
	noise_cave.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_cave.frequency = 0.072

	noise_temp.seed = _world_seed_i + 51509
	noise_temp.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_temp.frequency = 0.0065

	noise_humid.seed = _world_seed_i + 90217
	noise_humid.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_humid.frequency = 0.0070

	noise_ore.seed = _world_seed_i + 73319
	noise_ore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_ore.frequency = 0.22

	# Shader ligero GL Compatibility para Greedy Meshing real sobre terrain_atlas.png
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform sampler2D atlas_tex : source_color, filter_nearest, repeat_disable;
uniform float atlas_tiles = 39.0;
void fragment() {
	float tile_w = 1.0 / atlas_tiles;
	vec2 local_uv = fract(UV) * 0.96 + 0.02;
	vec2 atlas_uv = vec2((UV2.x + local_uv.x) * tile_w, local_uv.y);
	vec3 tex_col = texture(atlas_tex, atlas_uv).rgb;
	ALBEDO = tex_col * COLOR.rgb;
	ROUGHNESS = 0.88;
	if (UV2.y > 0.5) {
		EMISSION = tex_col * 0.55;
	}
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	var atlas_res: Resource = load("res://assets/textures/terrain_atlas.png")
	if atlas_res is Texture2D:
		smat.set_shader_parameter("atlas_tex", atlas_res)
	smat.set_shader_parameter("atlas_tiles", ATLAS_TILES)
	terrain_mat = smat

	var wsh := Shader.new()
	wsh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wpos.x * 1.45 + TIME * 1.9) * cos(wpos.z * 1.35 + TIME * 1.5) * 0.055;
	VERTEX.y += wave;
}
void fragment() {
	float r1 = sin(wpos.x * 2.6 + TIME * 2.2) * cos(wpos.z * 2.4 - TIME * 1.8);
	float r2 = sin((wpos.x + wpos.z) * 3.8 - TIME * 2.8);
	float shimmer = smoothstep(0.55, 0.96, (r1 * 0.55 + r2 * 0.45) * 0.5 + 0.5);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 deep_col = vec3(0.10, 0.46, 0.64);
	vec3 sky_refl = vec3(0.58, 0.88, 0.98);
	ALBEDO = mix(deep_col, sky_refl, clamp(fres * 0.55 + shimmer * 0.28, 0.0, 0.85));
	ROUGHNESS = 0.14;
	SPECULAR = 0.65;
	ALPHA = clamp(0.70 + fres * 0.18, 0.66, 0.88);
}
"""
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	water_mat = wmat

	var f_tex_res: Resource = load("res://assets/textures/foliage_atlas.png")
	foliage_mat = StandardMaterial3D.new()
	if f_tex_res is Texture2D:
		foliage_mat.albedo_texture = f_tex_res as Texture2D
	foliage_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	foliage_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	foliage_mat.alpha_scissor_threshold = 0.5
	foliage_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foliage_mat.albedo_color = Color(1.0, 0.99, 0.94, 1.0)

func _exit_tree() -> void:
	_mutex.lock()
	_shutting_down = true
	_ready_queue.clear()
	_in_flight.clear()
	_mutex.unlock()

func get_biome_at(wx: int, wz: int) -> int:
	# Zona inicial alrededor del spawn siempre es Pradera verde acogedora
	if (wx - 8) * (wx - 8) + (wz - 8) * (wz - 8) < 900:
		return Biome.MEADOW
	var temp: float = noise_temp.get_noise_2d(float(wx), float(wz))
	var humid: float = noise_humid.get_noise_2d(float(wx), float(wz))
	if temp < -0.22:
		return Biome.SNOW_PEAKS
	if temp > 0.24 and humid < 0.08:
		return Biome.DESERT
	if humid > 0.12 and temp >= -0.22 and temp <= 0.24:
		return Biome.AUTUMN
	return Biome.MEADOW

func get_biome_name(b: int) -> String:
	match b:
		Biome.AUTUMN: return "Bosque Otoñal"
		Biome.SNOW_PEAKS: return "Montañas Nevadas"
		Biome.DESERT: return "Desierto Árido"
		_: return "Pradera Verde"

func terrain_height(wx: int, wz: int) -> int:
	var b: int = get_biome_at(wx, wz)
	var base_n: float = (noise_height.get_noise_2d(float(wx), float(wz)) + 1.0) * 0.5
	var det_n: float = (noise_detail.get_noise_2d(float(wx), float(wz)) + 1.0) * 0.5
	var h: float = 22.0 + base_n * 10.0 + det_n * 3.0
	if b == Biome.SNOW_PEAKS:
		var temp: float = noise_temp.get_noise_2d(float(wx), float(wz))
		var peak_w: float = clampf((-temp - 0.22) * 3.2, 0.0, 1.0)
		h += peak_w * (11.0 + base_n * 10.0)
	elif b == Biome.DESERT:
		h = 23.0 + base_n * 7.5 + det_n * 2.2
	return clampi(int(h), 18, CH - 10)

func preload_around(world_pos: Vector3, radius: int = 0) -> void:
	var pc := Vector2i(floori(world_pos.x / float(CS)), floori(world_pos.z / float(CS)))
	for cx in range(pc.x - radius, pc.x + radius + 1):
		for cz in range(pc.y - radius, pc.y + radius + 1):
			var c := Vector2i(cx, cz)
			if not chunks.has(c):
				var edits_snap: Dictionary = _snapshot_edits_for_chunk(c)
				var payload: Dictionary = _build_chunk_payload(c, edits_snap, enable_collision)
				_apply_chunk_payload(payload)

func is_chunk_ready(world_pos: Vector3) -> bool:
	var c := Vector2i(floori(world_pos.x / float(CS)), floori(world_pos.z / float(CS)))
	if not chunks.has(c):
		return false
	return not bool(chunks[c]["dirty"])

func is_water_at(pos: Variant) -> bool:
	if pos is Vector3i:
		return un_a(get_voxel(pos as Vector3i)) == B.WATER
	if pos is Vector3:
		var v3: Vector3 = pos as Vector3
		return un_a(get_voxel(Vector3i(floori(v3.x), floori(v3.y), floori(v3.z)))) == B.WATER
	return false

func has_fire_near(pos: Vector3, radius: float = 8.5) -> bool:
	var r2: float = radius * radius
	for k in light_fx_nodes.keys():
		var n: Node3D = light_fx_nodes[k]
		if is_instance_valid(n) and n.global_position.distance_squared_to(pos) <= r2:
			return true
	return false

func _process(delta: float) -> void:
	# Modulación día/noche en hierba alta (siempre verde vibrante de día, nunca negra)
	if foliage_mat != null:
		var ang: float = GameState.time_of_day * TAU
		var day_f: float = clampf((sin(ang) + 0.18) * 1.4, 0.0, 1.0)
		foliage_mat.albedo_color = Color(0.32, 0.42, 0.36, 1.0).lerp(Color(0.98, 1.0, 0.94, 1.0), day_f)

	# 1. Aplicar máximo 1 chunk terminado desde WorkerThreadPool al árbol principal por frame (60 FPS sin tirones)
	var finished_payload: Dictionary = {}
	_mutex.lock()
	if not _ready_queue.is_empty():
		finished_payload = _ready_queue.pop_front()
	_mutex.unlock()
	if not finished_payload.is_empty():
		_apply_chunk_payload(finished_payload)

	if focus_target == null or not is_instance_valid(focus_target):
		return

	var fpos: Vector3 = focus_target.global_position
	var pc := Vector2i(floori(fpos.x / float(CS)), floori(fpos.z / float(CS)))
	var rad: int = view_radius_override if view_radius_override >= 0 else clampi(GameState.view_distance_chunks, 2, 4)

	# 2. Encolar el chunk más cercano faltante en WorkerThreadPool (hasta 2 tareas concurrentes)
	_mutex.lock()
	var active_tasks: int = _in_flight.size()
	_mutex.unlock()

	if active_tasks < 2:
		var best_new := Vector2i(99999, 99999)
		var best_d: int = 999999
		for cx in range(pc.x - rad, pc.x + rad + 1):
			for cz in range(pc.y - rad, pc.y + rad + 1):
				var c := Vector2i(cx, cz)
				if chunks.has(c):
					continue
				_mutex.lock()
				var busy: bool = _in_flight.has(c)
				_mutex.unlock()
				if busy:
					continue
				var dx: int = cx - pc.x
				var dz: int = cz - pc.y
				var d2: int = dx * dx + dz * dz
				if d2 < best_d:
					best_d = d2
					best_new = c

		if best_d < 999999:
			_dispatch_chunk_worker(best_new)

	# 3. Reciclar chunks lejanos al pool de nodos cada 1.2s + checar aldeas
	_village_check_t += delta
	if _village_check_t >= 1.2:
		_village_check_t = 0.0
		_check_nearby_village(fpos)
		var to_remove: Array[Vector2i] = []
		for c_key in chunks.keys():
			var c: Vector2i = c_key
			if abs(c.x - pc.x) > rad + 1 or abs(c.y - pc.y) > rad + 1:
				to_remove.append(c)
		for c in to_remove:
			_recycle_chunk(c)

func _dispatch_chunk_worker(coord: Vector2i) -> void:
	var edits_snap: Dictionary = _snapshot_edits_for_chunk(coord)
	var nb_snap: Dictionary = _snapshot_neighbor_borders(coord)
	var do_col: bool = enable_collision
	_mutex.lock()
	_in_flight[coord] = true
	_mutex.unlock()
	WorkerThreadPool.add_task(func() -> void:
		var payload: Dictionary = _build_chunk_payload(coord, edits_snap, do_col, nb_snap)
		_mutex.lock()
		_in_flight.erase(coord)
		if not _shutting_down:
			_ready_queue.append(payload)
		_mutex.unlock()
	)

func _snapshot_edits_for_chunk(coord: Vector2i) -> Dictionary:
	var snap: Dictionary = {}
	if world_edits.is_empty():
		return snap
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS
	for k in world_edits.keys():
		var parts: PackedStringArray = str(k).split(",")
		if parts.size() == 3:
			var ex: int = int(parts[0])
			var ez: int = int(parts[2])
			if ex >= ox and ex < ox + CS and ez >= oz and ez < oz + CS:
				snap[k] = world_edits[k]
	return snap

func _extract_border_slice(data: PackedInt32Array, side: String) -> PackedByteArray:
	var sl := PackedByteArray()
	sl.resize(CS * CH)
	for y in range(CH):
		for i in range(CS):
			var v: int = 0
			if side == "px":
				v = data[_idx(0, y, i)]
			elif side == "nx":
				v = data[_idx(CS - 1, y, i)]
			elif side == "pz":
				v = data[_idx(i, y, 0)]
			else: # nz
				v = data[_idx(i, y, CS - 1)]
			if _is_block_opaque_val(v):
				sl[y * CS + i] = 1
	return sl

func _snapshot_neighbor_borders(coord: Vector2i) -> Dictionary:
	var nb: Dictionary = {}
	var c_px := Vector2i(coord.x + 1, coord.y)
	var c_nx := Vector2i(coord.x - 1, coord.y)
	var c_pz := Vector2i(coord.x, coord.y + 1)
	var c_nz := Vector2i(coord.x, coord.y - 1)
	if chunks.has(c_px):
		nb["px"] = _extract_border_slice(chunks[c_px]["data"], "px")
	if chunks.has(c_nx):
		nb["nx"] = _extract_border_slice(chunks[c_nx]["data"], "nx")
	if chunks.has(c_pz):
		nb["pz"] = _extract_border_slice(chunks[c_pz]["data"], "pz")
	if chunks.has(c_nz):
		nb["nz"] = _extract_border_slice(chunks[c_nz]["data"], "nz")
	return nb

func _is_procedural_opaque_at(wx: int, y: int, wz: int) -> bool:
	if y <= 1:
		return true
	var h: int = terrain_height(wx, wz)
	if y > h:
		return false
	var depth: int = h - y
	if y >= 6 and y <= 18 and depth >= 5:
		var cn: float = noise_cave.get_noise_3d(float(wx), float(y) * 1.15, float(wz))
		if cn > 0.34:
			return false
	return true

func _acquire_chunk_nodes() -> Dictionary:
	if not _chunk_node_pool.is_empty():
		var reused: Dictionary = _chunk_node_pool.pop_back()
		var root_n: Node3D = reused["root"]
		root_n.visible = true
		return reused

	var root := Node3D.new()
	add_child(root)

	var mesh_node := MeshInstance3D.new()
	mesh_node.material_override = terrain_mat
	root.add_child(mesh_node)

	var water_node := MeshInstance3D.new()
	water_node.material_override = water_mat
	root.add_child(water_node)

	var plant_node := MeshInstance3D.new()
	plant_node.material_override = foliage_mat
	root.add_child(plant_node)

	var col_node: CollisionShape3D = null
	if enable_collision:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		col_node = CollisionShape3D.new()
		body.add_child(col_node)
		root.add_child(body)

	return {
		"root": root,
		"mesh": mesh_node,
		"water": water_node,
		"plants_mesh": plant_node,
		"col": col_node,
		"cave_lights": []
	}

func _recycle_chunk(coord: Vector2i) -> void:
	if not chunks.has(coord):
		return
	var ch: Dictionary = chunks[coord]
	var mesh_node: MeshInstance3D = ch["mesh"]
	mesh_node.mesh = null
	var water_node: MeshInstance3D = ch["water"]
	water_node.mesh = null
	var plant_node: MeshInstance3D = ch["plants_mesh"]
	plant_node.mesh = null
	if ch["col"] != null:
		var col_node: CollisionShape3D = ch["col"]
		col_node.shape = null
	var cl_list: Array = ch.get("cave_lights", [])
	for ln in cl_list:
		if is_instance_valid(ln):
			(ln as Node).queue_free()
	ch["cave_lights"] = []

	var root_n: Node3D = ch["root"]
	if _chunk_node_pool.size() < 40 and is_instance_valid(root_n):
		root_n.visible = false
		_chunk_node_pool.append({
			"root": root_n,
			"mesh": mesh_node,
			"water": water_node,
			"plants_mesh": plant_node,
			"col": ch["col"],
			"cave_lights": []
		})
	elif is_instance_valid(root_n):
		root_n.queue_free()
	chunks.erase(coord)

func _apply_chunk_payload(payload: Dictionary) -> void:
	var coord: Vector2i = payload["coord"]
	var ch: Dictionary = {}
	if chunks.has(coord):
		ch = chunks[coord]
		var old_lights: Array = ch.get("cave_lights", [])
		for ln in old_lights:
			if is_instance_valid(ln):
				(ln as Node).queue_free()
		ch["cave_lights"] = []
	else:
		ch = _acquire_chunk_nodes()
		chunks[coord] = ch

	ch["data"] = payload["data"]
	ch["plants"] = payload["plants"]
	ch["dirty"] = false

	# Asignar ArrayMesh de terreno (Greedy Meshed)
	var t_arrs: Array = payload["terrain_arrays"]
	var mesh_node: MeshInstance3D = ch["mesh"]
	if not t_arrs.is_empty():
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t_arrs)
		mesh_node.mesh = am
	else:
		mesh_node.mesh = null

	# Asignar agua superficial
	var w_arrs: Array = payload["water_arrays"]
	var water_node: MeshInstance3D = ch["water"]
	if not w_arrs.is_empty():
		var wm := ArrayMesh.new()
		wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, w_arrs)
		water_node.mesh = wm
	else:
		water_node.mesh = null

	# Asignar follaje
	var p_arrs: Array = payload["plant_arrays"]
	var plant_node: MeshInstance3D = ch["plants_mesh"]
	if not p_arrs.is_empty():
		var pm := ArrayMesh.new()
		pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p_arrs)
		plant_node.mesh = pm
	else:
		plant_node.mesh = null

	# Colisión ConcavePolygonShape3D directa (súper rápida)
	if enable_collision and ch["col"] != null:
		var col_faces: PackedVector3Array = payload["col_faces"]
		var col_node: CollisionShape3D = ch["col"]
		if col_faces.size() >= 3:
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(col_faces)
			col_node.shape = shape
		else:
			col_node.shape = null

	# Luces bioluminiscentes ligeras en cuevas (sin sombras, máx 2 por chunk)
	var root_n: Node3D = ch["root"]
	var cave_l_pos: Array = payload["cave_light_positions"]
	var new_lights: Array = []
	for lp_raw in cave_l_pos:
		var lp: Vector3 = lp_raw
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.light_color = Color("#48F0E8") if (int(lp.x + lp.z) % 2 == 0) else Color("#B47CFF")
		ol.light_energy = 1.65
		ol.omni_range = 9.5
		ol.shadow_enabled = false
		root_n.add_child(ol)
		new_lights.append(ol)
	ch["cave_lights"] = new_lights

	# Cofres con botín en ruinas del desierto
	var ruin_chests: Array = payload["ruin_chests"]
	for rc_raw in ruin_chests:
		var rc: Vector3i = rc_raw
		var ck: String = "%d,%d,%d" % [rc.x, rc.y, rc.z]
		if not chest_storage.has(ck):
			chest_storage[ck] = [
				{ "id": 44, "count": 2 }, # Lingotes de Oro
				{ "id": 8,  "count": 2 }, # Cristales Prisma
				{ "id": 41, "count": 4 }, # Lingotes de Hierro
				{ "id": 146, "count": 3 } # Pan
			]

	built_chunk_count += 1

func _idx(x: int, y: int, z: int) -> int:
	return x + z * CS + y * CS * CS

func _hash2(x: int, z: int) -> float:
	var n: int = (x * 374761393 + z * 668265263 + _world_seed_i * 1597334677) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

func get_village_center_for_region(rx: int, rz: int) -> Dictionary:
	var roll: float = _hash2(rx * 97 + 13, rz * 131 + 29)
	if roll > 0.32:
		return {}
	var vx: int = rx * VILLAGE_REGION + 35 + int(_hash2(rx * 17, rz * 31) * float(VILLAGE_REGION - 70))
	var vz: int = rz * VILLAGE_REGION + 35 + int(_hash2(rx * 43, rz * 59) * float(VILLAGE_REGION - 70))
	var dist_spawn: float = Vector2(float(vx - 8), float(vz - 8)).length()
	if dist_spawn < 125.0:
		return {}
	if get_biome_at(vx, vz) != Biome.MEADOW:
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

	# Detectar Mazmorra del Guardián de Prisma cercana
	var drx: int = floori(pos.x / float(DUNGEON_REGION))
	var drz: int = floori(pos.z / float(DUNGEON_REGION))
	for dox in range(-1, 2):
		for doz in range(-1, 2):
			var dinfo: Dictionary = get_dungeon_center_for_region(drx + dox, drz + doz)
			if dinfo.is_empty():
				continue
			var dc2: Vector2 = Vector2(float(int(dinfo["x"])), float(int(dinfo["z"])))
			if Vector2(pos.x, pos.z).distance_to(dc2) < 52.0:
				var dk: String = str(dinfo["key"])
				if not _spawned_dungeon_keys.has(dk):
					_spawned_dungeon_keys[dk] = true
					discovered_dungeons.append(dc2)
					emit_signal("dungeon_discovered", Vector3(dc2.x, 10.0, dc2.y))

func get_dungeon_center_for_region(rx: int, rz: int) -> Dictionary:
	var roll: float = _hash2(rx * 163 + 41, rz * 197 + 67)
	if roll > 0.36:
		return {}
	var dx: int = rx * DUNGEON_REGION + 45 + int(_hash2(rx * 29, rz * 53) * float(DUNGEON_REGION - 90))
	var dz: int = rz * DUNGEON_REGION + 45 + int(_hash2(rx * 71, rz * 89) * float(DUNGEON_REGION - 90))
	var dist_spawn: float = Vector2(float(dx - 8), float(dz - 8)).length()
	if dist_spawn < 78.0:
		return {}
	var dh: int = terrain_height(dx, dz)
	if dh <= WATER_LEVEL + 2:
		return {}
	return { "x": dx, "z": dz, "y": dh, "key": "d_%d,%d" % [rx, rz] }

func _pick_underground_ore(wx: int, y: int, wz: int, depth: int, biome: int) -> int:
	if depth < 3 or y <= 1:
		return B.STONE
	var fx: float = float(wx)
	var fy: float = float(y)
	var fz: float = float(wz)

	# Vetas agrupadas 3D con ruido Simplex (calibración realista sin confeti)
	# Titanio y Prisma: y = 2..14 (~0.25% del volumen)
	if y >= 2 and y <= 14:
		var n_ti: float = noise_ore.get_noise_3d(fx + 113.0, fy * 1.15, fz - 71.0)
		var ti_th: float = 0.72 if biome == Biome.SNOW_PEAKS else 0.77
		if n_ti > ti_th:
			return B.ORE_TI
		var n_pr: float = noise_ore.get_noise_3d(fx - 211.0, fy * 1.2, fz + 149.0)
		if n_pr > 0.78:
			return B.PRISM
		var n_li: float = noise_ore.get_noise_3d(fx + 331.0, fy * 1.15, fz + 257.0)
		if n_li > 0.79:
			return B.ORE_LI

	# Plata y Oro: y = 4..24 (~0.5% del volumen)
	if y >= 4 and y <= 24:
		var n_au: float = noise_ore.get_noise_3d(fx + 419.0, fy * 1.1, fz - 313.0)
		if n_au > 0.73:
			return B.ORE_AU
		var n_ag: float = noise_ore.get_noise_3d(fx - 521.0, fy * 1.1, fz + 401.0)
		if n_ag > 0.73:
			return B.ORE_AG
		var n_s: float = noise_ore.get_noise_3d(fx + 613.0, fy * 1.1, fz + 509.0)
		if n_s > 0.76:
			return B.ORE_S
		var n_al: float = noise_ore.get_noise_3d(fx - 701.0, fy * 1.1, fz - 617.0)
		if n_al > 0.76:
			return B.ORE_AL

	# Hierro: y = 4..36 (~1.2% del volumen)
	if y >= 4 and y <= 36:
		var n_fe: float = noise_ore.get_noise_3d(fx + 811.0, fy * 1.05, fz - 727.0)
		var fe_th: float = 0.65 if biome == Biome.SNOW_PEAKS else 0.68
		if n_fe > fe_th:
			return B.ORE_FE

	# Cobre y Estaño: y = 6..44 (~1.5% cada uno) + Silicio raro
	if y >= 6 and y <= 44:
		var n_cu: float = noise_ore.get_noise_3d(fx - 919.0, fy, fz + 829.0)
		if n_cu > 0.66:
			return B.ORE_CU
		var n_sn: float = noise_ore.get_noise_3d(fx + 1031.0, fy, fz - 941.0)
		if n_sn > 0.66:
			return B.ORE_SN
		var n_si: float = noise_ore.get_noise_3d(fx - 1151.0, fy, fz - 1061.0)
		if n_si > 0.76:
			return B.ORE_SI

	# Carbón: y = 6..52 (~2.2% del volumen)
	if y >= 6 and y <= 52:
		var n_c: float = noise_ore.get_noise_3d(fx + 1277.0, fy * 0.95, fz + 1187.0)
		if n_c > 0.62:
			return B.ORE_C

	return B.STONE

# ==============================================================================
# PURE WORKER-THREAD CHUNK GENERATION + 2D GREEDY MESHING (100% THREAD-SAFE)
# ==============================================================================
func _build_chunk_payload(coord: Vector2i, edits_snap: Dictionary, do_col: bool, nb_snap: Dictionary = {}) -> Dictionary:
	var data := PackedInt32Array()
	data.resize(CS * CH * CS)
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS
	var plants: Array = []
	var cave_lights: Array = []
	var ruin_chests: Array = []

	for z in range(CS):
		var wz: int = oz + z
		for x in range(CS):
			var wx: int = ox + x
			var biome: int = get_biome_at(wx, wz)
			var h: int = terrain_height(wx, wz)

			# Capa indestructible de Bedrock en y = 0 y y = 1
			data[_idx(x, 0, z)] = pack_v(B.BEDROCK)
			data[_idx(x, 1, z)] = pack_v(B.BEDROCK)

			for y in range(2, h + 1):
				var blk: int = B.STONE
				var depth: int = h - y

				# Cuevas bioluminiscentes amplias (y = 6..18, nunca rompen Bedrock ni superficie)
				if y >= 6 and y <= 18 and depth >= 5:
					var cn: float = noise_cave.get_noise_3d(float(wx), float(y) * 1.15, float(wz))
					if cn > 0.34:
						data[_idx(x, y, z)] = pack_v(B.AIR)
						continue

				if y == h:
					if biome == Biome.DESERT:
						blk = B.SAND
					elif biome == Biome.SNOW_PEAKS:
						blk = B.SNOW if h >= 30 else (B.STONE if h >= 27 else B.GRASS)
					elif h <= WATER_LEVEL + 1:
						blk = B.SAND
					else:
						blk = B.GRASS
				elif depth <= 2:
					if biome == Biome.DESERT:
						blk = B.SAND if depth == 1 else B.SANDSTONE
					elif biome == Biome.SNOW_PEAKS and h >= 28:
						blk = B.STONE
					elif h <= WATER_LEVEL + 1:
						blk = B.SAND
					else:
						blk = B.DIRT
				else:
					blk = _pick_underground_ore(wx, y, wz, depth, biome)
				data[_idx(x, y, z)] = pack_v(blk)

			# Agua SOLO en superficie abierta bajo el nivel del mar (nunca en túneles subterráneos)
			if h < WATER_LEVEL:
				for wy in range(h + 1, WATER_LEVEL + 1):
					data[_idx(x, wy, z)] = pack_v(B.WATER)

			# Decoración de cuevas bioluminiscentes (cristales de Prisma y setas luminosas en el piso)
			for cy in range(6, 17):
				if un_a(data[_idx(x, cy, z)]) == B.AIR and un_a(data[_idx(x, cy - 1, z)]) == B.STONE:
					var cr: float = _hash2(wx * 31 + cy * 17, wz * 47 - cy * 11)
					if cr < 0.018:
						data[_idx(x, cy, z)] = pack_v(B.PRISM)
						if cave_lights.size() < 2:
							cave_lights.append(Vector3(float(wx) + 0.5, float(cy) + 0.7, float(wz) + 0.5))
					elif cr < 0.044:
						data[_idx(x, cy, z)] = pack_v(B.GLOW_SHROOM)
						if cave_lights.size() < 2:
							cave_lights.append(Vector3(float(wx) + 0.5, float(cy) + 0.6, float(wz) + 0.5))

			# Vegetación y árboles por bioma
			if h > WATER_LEVEL + 1 and h < CH - 9:
				var r_tree: float = _hash2(wx * 13 + 7, wz * 29 + 11)
				if biome == Biome.DESERT:
					if x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3 and r_tree < 0.011:
						var ch_h: int = 2 + (int(r_tree * 1000.0) % 2)
						for cty in range(1, ch_h + 1):
							data[_idx(x, h + cty, z)] = pack_v(B.CACTUS)
				elif biome == Biome.SNOW_PEAKS:
					if x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3 and h <= 36 and r_tree < 0.014:
						_place_pine_tree(data, x, h + 1, z)
				elif biome == Biome.AUTUMN:
					if x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3 and r_tree < 0.022:
						_place_leaf_tree(data, x, h + 1, z, B.AUTUMN_LEAVES)
					elif r_tree > 0.76:
						var p_tile: int = int(_hash2(wx + 3, wz + 5) * 4.0) % 4
						plants.append([Vector3(float(wx) + 0.5, float(h + 1), float(wz) + 0.5), p_tile, 0.72])
				else: # MEADOW
					if x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3 and r_tree < 0.016 and (wx < 5 or wx > 12 or wz < 5 or wz > 12):
						_place_leaf_tree(data, x, h + 1, z, B.LEAVES)
					elif r_tree > 0.72:
						var p_tile: int = int(_hash2(wx + 3, wz + 5) * 8.0) % 8
						plants.append([Vector3(float(wx) + 0.5, float(h + 1), float(wz) + 0.5), p_tile, 0.76])

	# Pequeña ruina antigua en Desierto con cofre de botín (1 cada ~12 chunks de desierto)
	var center_biome: int = get_biome_at(ox + 8, oz + 8)
	if center_biome == Biome.DESERT and _hash2(coord.x * 19 + 5, coord.y * 37 + 9) < 0.14:
		var rh: int = terrain_height(ox + 8, oz + 8)
		if rh > WATER_LEVEL + 1 and rh < CH - 8:
			_stamp_desert_ruin(data, ox, oz, rh, ruin_chests)

	# Estampar aldeas en Pradera
	var rx: int = floori(float(ox + 8) / float(VILLAGE_REGION))
	var rz: int = floori(float(oz + 8) / float(VILLAGE_REGION))
	for drox in range(-1, 2):
		for droz in range(-1, 2):
			var vinfo: Dictionary = get_village_center_for_region(rx + drox, rz + droz)
			if not vinfo.is_empty():
				var vx: int = int(vinfo["x"])
				var vz: int = int(vinfo["z"])
				if abs(vx - (ox + 8)) <= 24 and abs(vz - (oz + 8)) <= 24:
					_stamp_village_into_chunk(data, ox, oz, vx, int(vinfo["y"]), vz)

	# Estampar Mazmorra del Guardián de Prisma (templo antiguo + cámara subterránea luminosa)
	var drx2: int = floori(float(ox + 8) / float(DUNGEON_REGION))
	var drz2: int = floori(float(oz + 8) / float(DUNGEON_REGION))
	for ddox in range(-1, 2):
		for ddoz in range(-1, 2):
			var dinfo2: Dictionary = get_dungeon_center_for_region(drx2 + ddox, drz2 + ddoz)
			if not dinfo2.is_empty():
				var dgx: int = int(dinfo2["x"])
				var dgz: int = int(dinfo2["z"])
				if abs(dgx - (ox + 8)) <= 22 and abs(dgz - (oz + 8)) <= 22:
					_stamp_prism_dungeon_into_chunk(data, ox, oz, dgx, int(dinfo2["y"]), dgz, cave_lights)

	# Aplicar ediciones guardadas del jugador en este chunk
	for k in edits_snap.keys():
		var parts: PackedStringArray = str(k).split(",")
		if parts.size() == 3:
			var ex: int = int(parts[0]) - ox
			var ey: int = int(parts[1])
			var ez: int = int(parts[2]) - oz
			if ex >= 0 and ex < CS and ez >= 0 and ez < CS and ey >= 2 and ey < CH:
				data[_idx(ex, ey, ez)] = int(edits_snap[k])

	return _build_meshes_from_data(coord, data, plants, cave_lights, ruin_chests, do_col, nb_snap)

func _place_leaf_tree(data: PackedInt32Array, x: int, y0: int, z: int, leaf_blk: int) -> void:
	for ty in range(4):
		if y0 + ty < CH:
			data[_idx(x, y0 + ty, z)] = pack_v(B.LOG)
	for dy in range(2, 5):
		var rad: int = 2 if dy < 4 else 1
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if abs(dx) == rad and abs(dz) == rad and dy == 4:
					continue
				var lx: int = x + dx; var ly: int = y0 + dy; var lz: int = z + dz
				if lx >= 0 and lx < CS and lz >= 0 and lz < CS and ly < CH:
					if un_a(data[_idx(lx, ly, lz)]) == B.AIR:
						data[_idx(lx, ly, lz)] = pack_v(leaf_blk)

func _place_pine_tree(data: PackedInt32Array, x: int, y0: int, z: int) -> void:
	for ty in range(6):
		if y0 + ty < CH:
			data[_idx(x, y0 + ty, z)] = pack_v(B.LOG)
	for dy in range(2, 7):
		var rad: int = 2 if dy <= 3 else (1 if dy <= 5 else 0)
		for dx in range(-rad, rad + 1):
			for dz in range(-rad, rad + 1):
				if rad == 2 and abs(dx) == 2 and abs(dz) == 2:
					continue
				var lx: int = x + dx; var ly: int = y0 + dy; var lz: int = z + dz
				if lx >= 0 and lx < CS and lz >= 0 and lz < CS and ly < CH:
					if un_a(data[_idx(lx, ly, lz)]) == B.AIR:
						data[_idx(lx, ly, lz)] = pack_v(B.PINE_LEAVES)

func _stamp_desert_ruin(data: PackedInt32Array, ox: int, oz: int, rh: int, ruin_chests: Array) -> void:
	# Plataforma 5x5 de arenisca + 4 columnas rotas + cofre de botín en el centro
	for dx in range(6, 11):
		for dz in range(6, 11):
			data[_idx(dx, rh, dz)] = pack_v(B.SANDSTONE)
			for cy in range(1, 5):
				if rh + cy < CH:
					data[_idx(dx, rh + cy, dz)] = pack_v(B.AIR)
	for px in [6, 10]:
		for pz in [6, 10]:
			var ph: int = 3 if (px == 6) else 2
			for cy in range(1, ph + 1):
				if rh + cy < CH:
					data[_idx(px, rh + cy, pz)] = pack_v(B.SANDSTONE)
	data[_idx(8, rh + 1, 8)] = pack_v(B.CHEST)
	ruin_chests.append(Vector3i(ox + 8, rh + 1, oz + 8))

func _set_if_in_chunk(data: PackedInt32Array, ox: int, oz: int, wx: int, wy: int, wz: int, val: int) -> void:
	var lx: int = wx - ox
	var lz: int = wz - oz
	if lx >= 0 and lx < CS and lz >= 0 and lz < CS and wy >= 2 and wy < CH:
		data[_idx(lx, wy, lz)] = val

func _stamp_village_into_chunk(data: PackedInt32Array, ox: int, oz: int, vx: int, vy: int, vz: int) -> void:
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			_set_if_in_chunk(data, ox, oz, vx + dx, vy, vz + dz, pack_v(B.PATH))
			for cy in range(1, 6):
				_set_if_in_chunk(data, ox, oz, vx + dx, vy + cy, vz + dz, pack_v(B.AIR))
	for py in range(1, 4):
		_set_if_in_chunk(data, ox, oz, vx, vy + py, vz, pack_v(B.LOG))
	_set_if_in_chunk(data, ox, oz, vx, vy + 4, vz, pack_v(B.LANTERN_BLK))

	var houses: Array = [
		[vx + 9, vz + 2],
		[vx - 11, vz + 2],
		[vx - 2, vz - 11]
	]
	for h_raw in houses:
		var hpos: Array = h_raw
		var hx: int = int(hpos[0])
		var hz: int = int(hpos[1])
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				_set_if_in_chunk(data, ox, oz, hx + dx, vy, hz + dz, pack_v(B.BRICK))
				var is_wall: bool = (abs(dx) == 2 or abs(dz) == 2)
				var is_door: bool = (dz == 2 and dx == 0)
				for cy in range(1, 4):
					if is_wall and not (is_door and cy <= 2):
						var blk: int = B.LOG if (abs(dx) == 2 and abs(dz) == 2) else (B.GLASS if (cy == 2 and (dx == 0 or dz == 0)) else B.PLANKS)
						_set_if_in_chunk(data, ox, oz, hx + dx, vy + cy, hz + dz, pack_v(blk))
					else:
						_set_if_in_chunk(data, ox, oz, hx + dx, vy + cy, hz + dz, pack_v(B.AIR))
				_set_if_in_chunk(data, ox, oz, hx + dx, vy + 4, hz + dz, pack_v(B.PLANKS))
		_set_if_in_chunk(data, ox, oz, hx - 1, vy + 1, hz - 1, pack_v(B.BED))
		_set_if_in_chunk(data, ox, oz, hx + 1, vy + 1, hz - 1, pack_v(B.CHEST))
		_set_if_in_chunk(data, ox, oz, hx, vy + 3, hz, pack_v(B.LANTERN_BLK))

func _stamp_prism_dungeon_into_chunk(data: PackedInt32Array, ox: int, oz: int, dgx: int, surf_y: int, dgz: int, cave_lights: Array) -> void:
	# 1. Templo antiguo en superficie (ruina 7x7 con 4 pilares de Prisma luminosos)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			_set_if_in_chunk(data, ox, oz, dgx + dx, surf_y, dgz + dz, pack_v(B.BRICK))
			for cy in range(1, 7):
				_set_if_in_chunk(data, ox, oz, dgx + dx, surf_y + cy, dgz + dz, pack_v(B.AIR))
	for px in [-3, 3]:
		for pz in [-3, 3]:
			for cy in range(1, 5):
				var blk: int = B.PRISM if cy == 4 else B.BRICK
				_set_if_in_chunk(data, ox, oz, dgx + px, surf_y + cy, dgz + pz, pack_v(blk))
	# 2. Entrada subterránea con escalera de piedra labrada hacia la arena (y = 8..surf_y)
	var step_i: int = 0
	for sy in range(surf_y, 8, -1):
		for ex in range(-1, 2):
			for ez in range(-1, 2):
				_set_if_in_chunk(data, ox, oz, dgx + ex, sy, dgz + ez, pack_v(B.AIR))
		var side_x: int = -1 if (step_i % 2 == 0) else 1
		_set_if_in_chunk(data, ox, oz, dgx + side_x, sy, dgz - 1, pack_v(B.BRICK))
		if sy % 4 == 0:
			_set_if_in_chunk(data, ox, oz, dgx - 2, sy, dgz, pack_v(B.PRISM))
		step_i += 1
	# 3. Cámara subterránea del Guardián de Prisma (13x7x13 en y = 8..15)
	for ax in range(-6, 7):
		for az in range(-6, 7):
			_set_if_in_chunk(data, ox, oz, dgx + ax, 8, dgz + az, pack_v(B.BRICK))
			_set_if_in_chunk(data, ox, oz, dgx + ax, 15, dgz + az, pack_v(B.BRICK))
			var wall: bool = (abs(ax) == 6 or abs(az) == 6)
			for ay in range(9, 15):
				if wall:
					var wblk: int = B.PRISM if ((abs(ax) == 6 and az == 0) or (abs(az) == 6 and ax == 0)) and ay == 11 else B.BRICK
					_set_if_in_chunk(data, ox, oz, dgx + ax, ay, dgz + az, pack_v(wblk))
				else:
					_set_if_in_chunk(data, ox, oz, dgx + ax, ay, dgz + az, pack_v(B.AIR))
	# Pilares de cristal en las 4 esquinas interiores de la arena
	for cx in [-4, 4]:
		for cz in [-4, 4]:
			for ay in range(9, 14):
				_set_if_in_chunk(data, ox, oz, dgx + cx, ay, dgz + cz, pack_v(B.PRISM if ay == 11 else B.BRICK))
	if dgx >= ox and dgx < ox + CS and dgz >= oz and dgz < oz + CS:
		cave_lights.append(Vector3(float(dgx) + 0.5, 12.5, float(dgz) + 0.5))

func _is_block_opaque_val(v: int) -> bool:
	var a: int = un_a(v)
	if a == B.AIR or a == B.WATER or a == B.GLASS or a == B.CAMPFIRE or a == B.BED or a == B.CHAIR or a == B.TABLE or a == B.GLOW_SHROOM:
		return false
	return un_s(v) == Shape.FULL

func _build_meshes_from_data(coord: Vector2i, data: PackedInt32Array, plants: Array, cave_lights: Array, ruin_chests: Array, do_col: bool, nb_snap: Dictionary = {}) -> Dictionary:
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS

	# Mapa local O(1) de opacidad
	var opaque := PackedByteArray()
	opaque.resize(CS * CH * CS)
	for i in range(CS * CH * CS):
		if _is_block_opaque_val(data[i]):
			opaque[i] = 1

	var has_px: bool = nb_snap.has("px")
	var has_nx: bool = nb_snap.has("nx")
	var has_pz: bool = nb_snap.has("pz")
	var has_nz: bool = nb_snap.has("nz")
	var nb_px: PackedByteArray = nb_snap["px"] if has_px else PackedByteArray()
	var nb_nx: PackedByteArray = nb_snap["nx"] if has_nx else PackedByteArray()
	var nb_pz: PackedByteArray = nb_snap["pz"] if has_pz else PackedByteArray()
	var nb_nz: PackedByteArray = nb_snap["nz"] if has_nz else PackedByteArray()

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()

	var w_verts := PackedVector3Array()
	var w_norms := PackedVector3Array()
	var col_faces := PackedVector3Array()

	# === 1. GREEDY MESHING 2D EN CARAS +Y (ARRIBA) Y -Y (ABAJO) + AGUA ===
	var mask_up := PackedInt32Array(); mask_up.resize(CS * CS)
	var mask_dn := PackedInt32Array(); mask_dn.resize(CS * CS)
	var mask_w := PackedByteArray(); mask_w.resize(CS * CS)

	for y in range(CH):
		mask_up.fill(-1)
		mask_dn.fill(-1)
		mask_w.fill(0)
		var y_off: int = y * CS * CS

		for z in range(CS):
			var z_off: int = y_off + z * CS
			for x in range(CS):
				var v: int = data[z_off + x]
				var a: int = un_a(v)
				if a == B.AIR:
					continue
				if a == B.WATER:
					if y + 1 >= CH or un_a(data[_idx(x, y + 1, z)]) != B.WATER:
						mask_w[z * CS + x] = 1
					continue
				if opaque[z_off + x] == 1:
					var info: Dictionary = BLOCK_INFO.get(a, BLOCK_INFO[3])
					var emit_bit: int = 1024 if (a == B.PRISM or a == B.LANTERN_BLK) else 0
					if y + 1 >= CH or opaque[_idx(x, y + 1, z)] == 0:
						mask_up[z * CS + x] = int(info["top"]) | emit_bit
					if y > 0 and opaque[_idx(x, y - 1, z)] == 0:
						mask_dn[z * CS + x] = int(info["bot"]) | emit_bit
				else:
					# Bloques especiales (muebles, vidrio, losas verticales, seta luminosa)
					_emit_special_block(verts, norms, uvs, uv2s, cols, col_faces, ox + x, y, oz + z, v, do_col)

		# Greedy merge +Y
		_greedy_emit_y(mask_up, y + 1, ox, oz, true, verts, norms, uvs, uv2s, cols, col_faces, do_col)
		# Greedy merge -Y
		_greedy_emit_y(mask_dn, y, ox, oz, false, verts, norms, uvs, uv2s, cols, col_faces, do_col)
		# Greedy merge Water surface
		_greedy_emit_water(mask_w, y, ox, oz, w_verts, w_norms)

	# === 2. GREEDY MESHING 2D EN CARAS +Z (SUR) Y -Z (NORTE) ===
	var mask_z := PackedInt32Array(); mask_z.resize(CS * CH)
	for z in range(CS):
		# +Z
		mask_z.fill(-1)
		for y in range(CH):
			var y_off: int = y * CS * CS + z * CS
			for x in range(CS):
				if opaque[y_off + x] == 1:
					var exposed: bool = false
					if z == CS - 1:
						exposed = (nb_pz[y * CS + x] == 0) if has_pz else (not _is_procedural_opaque_at(ox + x, y, oz + CS))
					else:
						exposed = (opaque[y_off + CS + x] == 0)
					if exposed:
						var a: int = un_a(data[y_off + x])
						var info: Dictionary = BLOCK_INFO.get(a, BLOCK_INFO[3])
						var eb: int = 1024 if (a == B.PRISM or a == B.LANTERN_BLK) else 0
						mask_z[y * CS + x] = int(info["side"]) | eb
		_greedy_emit_z(mask_z, oz + z + 1, ox, true, verts, norms, uvs, uv2s, cols, col_faces, do_col)

		# -Z
		mask_z.fill(-1)
		for y in range(CH):
			var y_off: int = y * CS * CS + z * CS
			for x in range(CS):
				if opaque[y_off + x] == 1:
					var exposed: bool = false
					if z == 0:
						exposed = (nb_nz[y * CS + x] == 0) if has_nz else (not _is_procedural_opaque_at(ox + x, y, oz - 1))
					else:
						exposed = (opaque[y_off - CS + x] == 0)
					if exposed:
						var a: int = un_a(data[y_off + x])
						var info: Dictionary = BLOCK_INFO.get(a, BLOCK_INFO[3])
						var eb: int = 1024 if (a == B.PRISM or a == B.LANTERN_BLK) else 0
						mask_z[y * CS + x] = int(info["side"]) | eb
		_greedy_emit_z(mask_z, oz + z, ox, false, verts, norms, uvs, uv2s, cols, col_faces, do_col)

	# === 3. GREEDY MESHING 2D EN CARAS +X (ESTE) Y -X (OESTE) ===
	var mask_x := PackedInt32Array(); mask_x.resize(CS * CH)
	for x in range(CS):
		# +X
		mask_x.fill(-1)
		for y in range(CH):
			var y_off: int = y * CS * CS + x
			for z in range(CS):
				if opaque[y_off + z * CS] == 1:
					var exposed: bool = false
					if x == CS - 1:
						exposed = (nb_px[y * CS + z] == 0) if has_px else (not _is_procedural_opaque_at(ox + CS, y, oz + z))
					else:
						exposed = (opaque[y_off + z * CS + 1] == 0)
					if exposed:
						var a: int = un_a(data[y_off + z * CS])
						var info: Dictionary = BLOCK_INFO.get(a, BLOCK_INFO[3])
						var eb: int = 1024 if (a == B.PRISM or a == B.LANTERN_BLK) else 0
						mask_x[y * CS + z] = int(info["side"]) | eb
		_greedy_emit_x(mask_x, ox + x + 1, oz, true, verts, norms, uvs, uv2s, cols, col_faces, do_col)

		# -X
		mask_x.fill(-1)
		for y in range(CH):
			var y_off: int = y * CS * CS + x
			for z in range(CS):
				if opaque[y_off + z * CS] == 1:
					var exposed: bool = false
					if x == 0:
						exposed = (nb_nx[y * CS + z] == 0) if has_nx else (not _is_procedural_opaque_at(ox - 1, y, oz + z))
					else:
						exposed = (opaque[y_off + z * CS - 1] == 0)
					if exposed:
						var a: int = un_a(data[y_off + z * CS])
						var info: Dictionary = BLOCK_INFO.get(a, BLOCK_INFO[3])
						var eb: int = 1024 if (a == B.PRISM or a == B.LANTERN_BLK) else 0
						mask_x[y * CS + z] = int(info["side"]) | eb
		_greedy_emit_x(mask_x, ox + x, oz, false, verts, norms, uvs, uv2s, cols, col_faces, do_col)

	var t_arrs: Array = []
	if not verts.is_empty():
		t_arrs.resize(Mesh.ARRAY_MAX)
		t_arrs[Mesh.ARRAY_VERTEX] = verts
		t_arrs[Mesh.ARRAY_NORMAL] = norms
		t_arrs[Mesh.ARRAY_TEX_UV] = uvs
		t_arrs[Mesh.ARRAY_TEX_UV2] = uv2s
		t_arrs[Mesh.ARRAY_COLOR] = cols

	var w_arrs: Array = []
	if not w_verts.is_empty():
		w_arrs.resize(Mesh.ARRAY_MAX)
		w_arrs[Mesh.ARRAY_VERTEX] = w_verts
		w_arrs[Mesh.ARRAY_NORMAL] = w_norms

	# Follaje
	var p_verts := PackedVector3Array()
	var p_norms := PackedVector3Array()
	var p_uvs := PackedVector2Array()
	var diags: Array[Vector3] = [Vector3(0.36, 0.0, 0.36), Vector3(-0.36, 0.0, 0.36)]
	for item_raw in plants:
		var item: Array = item_raw
		var pos: Vector3 = item[0]
		var lx: int = floori(pos.x) - ox
		var ly: int = int(pos.y)
		var lz: int = floori(pos.z) - oz
		if lx < 0 or lx >= CS or lz < 0 or lz >= CS or ly < 0 or ly >= CH:
			continue
		if un_a(data[_idx(lx, ly, lz)]) != B.AIR:
			continue
		var tile_i: int = int(item[1])
		var ph: float = float(item[2])
		var u0: float = (float(tile_i) + 0.02) / FOLIAGE_TILES
		var u1: float = (float(tile_i) + 0.98) / FOLIAGE_TILES
		for diag: Vector3 in diags:
			var p0: Vector3 = pos - diag
			var p1: Vector3 = pos + diag
			var p2: Vector3 = p1 + Vector3(0.0, ph, 0.0)
			var p3: Vector3 = p0 + Vector3(0.0, ph, 0.0)
			p_verts.append(p0); p_verts.append(p1); p_verts.append(p2)
			p_verts.append(p0); p_verts.append(p2); p_verts.append(p3)
			for _k in range(6): p_norms.append(Vector3.UP)
			p_uvs.append(Vector2(u0, 0.98)); p_uvs.append(Vector2(u1, 0.98)); p_uvs.append(Vector2(u1, 0.02))
			p_uvs.append(Vector2(u0, 0.98)); p_uvs.append(Vector2(u1, 0.02)); p_uvs.append(Vector2(u0, 0.02))

	var p_arrs: Array = []
	if not p_verts.is_empty():
		p_arrs.resize(Mesh.ARRAY_MAX)
		p_arrs[Mesh.ARRAY_VERTEX] = p_verts
		p_arrs[Mesh.ARRAY_NORMAL] = p_norms
		p_arrs[Mesh.ARRAY_TEX_UV] = p_uvs

	return {
		"coord": coord,
		"data": data,
		"plants": plants,
		"cave_light_positions": cave_lights,
		"ruin_chests": ruin_chests,
		"terrain_arrays": t_arrs,
		"water_arrays": w_arrs,
		"plant_arrays": p_arrs,
		"col_faces": col_faces
	}

func _push_quad(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, w_span: float, h_span: float, tile_packed: int, shade: float, add_col: bool) -> void:
	var tile_idx: float = float(tile_packed & 0x3FF)
	var emit_f: float = 1.0 if (tile_packed & 1024) != 0 else 0.0
	var uv2_v := Vector2(tile_idx, emit_f)
	var c := Color(shade, shade, shade, 1.0)
	verts.append(p0); verts.append(p2); verts.append(p1)
	verts.append(p0); verts.append(p3); verts.append(p2)
	for _i in range(6):
		norms.append(n)
		uv2s.append(uv2_v)
		cols.append(c)
	uvs.append(Vector2(0.0, h_span)); uvs.append(Vector2(w_span, 0.0)); uvs.append(Vector2(w_span, h_span))
	uvs.append(Vector2(0.0, h_span)); uvs.append(Vector2(0.0, 0.0)); uvs.append(Vector2(w_span, 0.0))
	if add_col:
		col_faces.append(p0); col_faces.append(p2); col_faces.append(p1)
		col_faces.append(p0); col_faces.append(p3); col_faces.append(p2)

func _greedy_emit_y(mask: PackedInt32Array, y_plane: int, ox: int, oz: int, is_up: bool, verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, do_col: bool) -> void:
	var fy: float = float(y_plane)
	for gz in range(CS):
		var gx: int = 0
		while gx < CS:
			var key: int = mask[gz * CS + gx]
			if key < 0:
				gx += 1
				continue
			var gw: int = 1
			while gx + gw < CS and mask[gz * CS + gx + gw] == key:
				gw += 1
			var gd: int = 1
			var grow: bool = true
			while gz + gd < CS and grow:
				for tx in range(gx, gx + gw):
					if mask[(gz + gd) * CS + tx] != key:
						grow = false
						break
				if grow:
					gd += 1
			for tz in range(gz, gz + gd):
				for tx in range(gx, gx + gw):
					mask[tz * CS + tx] = -1
			var x0: float = float(ox + gx); var x1: float = float(ox + gx + gw)
			var z0: float = float(oz + gz); var z1: float = float(oz + gz + gd)
			if is_up:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(x0, fy, z1), Vector3(x1, fy, z1), Vector3(x1, fy, z0), Vector3(x0, fy, z0), Vector3.UP, float(gw), float(gd), key, 1.0, do_col)
			else:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(x0, fy, z0), Vector3(x1, fy, z0), Vector3(x1, fy, z1), Vector3(x0, fy, z1), Vector3.DOWN, float(gw), float(gd), key, 0.64, do_col)
			gx += gw

func _greedy_emit_z(mask: PackedInt32Array, z_plane: int, ox: int, is_south: bool, verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, do_col: bool) -> void:
	var fz: float = float(z_plane)
	for gy in range(CH):
		var gx: int = 0
		while gx < CS:
			var key: int = mask[gy * CS + gx]
			if key < 0:
				gx += 1
				continue
			var gw: int = 1
			while gx + gw < CS and mask[gy * CS + gx + gw] == key:
				gw += 1
			var gh: int = 1
			var grow: bool = true
			while gy + gh < CH and grow:
				for tx in range(gx, gx + gw):
					if mask[(gy + gh) * CS + tx] != key:
						grow = false
						break
				if grow:
					gh += 1
			for ty in range(gy, gy + gh):
				for tx in range(gx, gx + gw):
					mask[ty * CS + tx] = -1
			var x0: float = float(ox + gx); var x1: float = float(ox + gx + gw)
			var y0: float = float(gy); var y1: float = float(gy + gh)
			if is_south:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(x0, y0, fz), Vector3(x1, y0, fz), Vector3(x1, y1, fz), Vector3(x0, y1, fz), Vector3.BACK, float(gw), float(gh), key, 0.88, do_col)
			else:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(x1, y0, fz), Vector3(x0, y0, fz), Vector3(x0, y1, fz), Vector3(x1, y1, fz), Vector3.FORWARD, float(gw), float(gh), key, 0.88, do_col)
			gx += gw

func _greedy_emit_x(mask: PackedInt32Array, x_plane: int, oz: int, is_east: bool, verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, do_col: bool) -> void:
	var fx: float = float(x_plane)
	for gy in range(CH):
		var gz: int = 0
		while gz < CS:
			var key: int = mask[gy * CS + gz]
			if key < 0:
				gz += 1
				continue
			var gw: int = 1
			while gz + gw < CS and mask[gy * CS + gz + gw] == key:
				gw += 1
			var gh: int = 1
			var grow: bool = true
			while gy + gh < CH and grow:
				for tz in range(gz, gz + gw):
					if mask[(gy + gh) * CS + tz] != key:
						grow = false
						break
				if grow:
					gh += 1
			for ty in range(gy, gy + gh):
				for tz in range(gz, gz + gw):
					mask[ty * CS + tz] = -1
			var z0: float = float(oz + gz); var z1: float = float(oz + gz + gw)
			var y0: float = float(gy); var y1: float = float(gy + gh)
			if is_east:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(fx, y0, z1), Vector3(fx, y0, z0), Vector3(fx, y1, z0), Vector3(fx, y1, z1), Vector3.RIGHT, float(gw), float(gh), key, 0.82, do_col)
			else:
				_push_quad(verts, norms, uvs, uv2s, cols, col_faces, Vector3(fx, y0, z0), Vector3(fx, y0, z1), Vector3(fx, y1, z1), Vector3(fx, y1, z0), Vector3.LEFT, float(gw), float(gh), key, 0.82, do_col)
			gz += gw

func _greedy_emit_water(mask: PackedByteArray, y: int, ox: int, oz: int, w_verts: PackedVector3Array, w_norms: PackedVector3Array) -> void:
	var fy: float = float(y) + 0.86
	for gz in range(CS):
		var gx: int = 0
		while gx < CS:
			if mask[gz * CS + gx] == 0:
				gx += 1
				continue
			var gw: int = 1
			while gx + gw < CS and mask[gz * CS + gx + gw] == 1:
				gw += 1
			var gd: int = 1
			var grow: bool = true
			while gz + gd < CS and grow:
				for tx in range(gx, gx + gw):
					if mask[(gz + gd) * CS + tx] == 0:
						grow = false
						break
				if grow:
					gd += 1
			for tz in range(gz, gz + gd):
				for tx in range(gx, gx + gw):
					mask[tz * CS + tx] = 0
			var x0: float = float(ox + gx); var x1: float = float(ox + gx + gw)
			var z0: float = float(oz + gz); var z1: float = float(oz + gz + gd)
			w_verts.append(Vector3(x0, fy, z1)); w_verts.append(Vector3(x1, fy, z0)); w_verts.append(Vector3(x1, fy, z1))
			w_verts.append(Vector3(x0, fy, z1)); w_verts.append(Vector3(x0, fy, z0)); w_verts.append(Vector3(x1, fy, z0))
			for _k in range(6): w_norms.append(Vector3.UP)
			gx += gw

func _emit_box(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, o: Vector3, s: Vector3, blk: int, do_col: bool, emit_flag: bool = false) -> void:
	var info: Dictionary = BLOCK_INFO.get(blk, BLOCK_INFO[5])
	var eb: int = 1024 if emit_flag else 0
	var top_t: int = int(info["top"]) | eb
	var side_t: int = int(info["side"]) | eb
	var bot_t: int = int(info["bot"]) | eb
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0, s.y, s.z), o + Vector3(s.x, s.y, s.z), o + Vector3(s.x, s.y, 0), o + Vector3(0, s.y, 0), Vector3.UP, 1.0, 1.0, top_t, 1.0, do_col)
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o, o + Vector3(s.x, 0, 0), o + Vector3(s.x, 0, s.z), o + Vector3(0, 0, s.z), Vector3.DOWN, 1.0, 1.0, bot_t, 0.68, do_col)
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0, 0, s.z), o + Vector3(s.x, 0, s.z), o + Vector3(s.x, s.y, s.z), o + Vector3(0, s.y, s.z), Vector3.BACK, 1.0, 1.0, side_t, 0.88, do_col)
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(s.x, 0, 0), o, o + Vector3(0, s.y, 0), o + Vector3(s.x, s.y, 0), Vector3.FORWARD, 1.0, 1.0, side_t, 0.88, do_col)
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(s.x, 0, s.z), o + Vector3(s.x, 0, 0), o + Vector3(s.x, s.y, 0), o + Vector3(s.x, s.y, s.z), Vector3.RIGHT, 1.0, 1.0, side_t, 0.82, do_col)
	_push_quad(verts, norms, uvs, uv2s, cols, col_faces, o, o + Vector3(0, 0, s.z), o + Vector3(0, s.y, s.z), o + Vector3(0, s.y, 0), Vector3.LEFT, 1.0, 1.0, side_t, 0.82, do_col)

func _emit_special_block(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, col_faces: PackedVector3Array, wx: int, y: int, wz: int, v: int, do_col: bool) -> void:
	var a: int = un_a(v)
	var s: int = un_s(v)
	var o := Vector3(float(wx), float(y), float(wz))
	if s == Shape.FULL:
		if a == B.CAMPFIRE:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.08, 0.0, 0.08), Vector3(0.84, 0.34, 0.84), a, do_col, true)
		elif a == B.GLOW_SHROOM:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.38, 0.0, 0.38), Vector3(0.24, 0.34, 0.24), B.SNOW, false, false)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.18, 0.32, 0.18), Vector3(0.64, 0.28, 0.64), a, false, true)
		elif a == B.BED:
			# Cama real de 2 bloques de largo (estructura madera + 4 patas + cabecera + almohada blanca + edredón carmesí)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.05, 0.0, 0.05), Vector3(0.14, 0.20, 0.14), B.WOOD, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.81, 0.0, 0.05), Vector3(0.14, 0.20, 0.14), B.WOOD, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.05, 0.0, 1.81), Vector3(0.14, 0.20, 0.14), B.WOOD, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.81, 0.0, 1.81), Vector3(0.14, 0.20, 0.14), B.WOOD, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.04, 0.18, 0.04), Vector3(0.92, 0.16, 1.92), B.PLANKS, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.04, 0.34, 0.04), Vector3(0.92, 0.44, 0.14), B.WOOD, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.10, 0.34, 0.20), Vector3(0.80, 0.20, 0.42), B.SNOW, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.06, 0.34, 0.62), Vector3(0.88, 0.22, 1.32), a, do_col)
		elif a == B.CHAIR:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.16, 0.0, 0.16), Vector3(0.68, 0.48, 0.68), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.16, 0.48, 0.16), Vector3(0.68, 0.50, 0.16), a, do_col)
		elif a == B.TABLE:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.05, 0.72, 0.05), Vector3(0.90, 0.16, 0.90), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.10, 0.0, 0.10), Vector3(0.14, 0.72, 0.14), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.76, 0.0, 0.10), Vector3(0.14, 0.72, 0.14), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.10, 0.0, 0.76), Vector3(0.14, 0.72, 0.14), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.76, 0.0, 0.76), Vector3(0.14, 0.72, 0.14), a, do_col)
		else: # GLASS
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o, Vector3.ONE, a, do_col)
	else:
		var b: int = un_b(v)
		if s == Shape.V_NORTH: _emit_box(verts, norms, uvs, uv2s, cols, col_faces, o, Vector3(1.0, 1.0, 0.5), a, do_col)
		elif s == Shape.V_SOUTH: _emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.0, 0.0, 0.5), Vector3(1.0, 1.0, 0.5), a, do_col)
		elif s == Shape.V_WEST: _emit_box(verts, norms, uvs, uv2s, cols, col_faces, o, Vector3(0.5, 1.0, 1.0), a, do_col)
		elif s == Shape.V_EAST: _emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.5, 0.0, 0.0), Vector3(0.5, 1.0, 1.0), a, do_col)
		elif s == Shape.DUAL_NS:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o, Vector3(1.0, 1.0, 0.5), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.0, 0.0, 0.5), Vector3(1.0, 1.0, 0.5), b, do_col)
		elif s == Shape.DUAL_WE:
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o, Vector3(0.5, 1.0, 1.0), a, do_col)
			_emit_box(verts, norms, uvs, uv2s, cols, col_faces, o + Vector3(0.5, 0.0, 0.0), Vector3(0.5, 1.0, 1.0), b, do_col)

# ==============================================================================
# PUBLIC VOXEL API (INSTANT EDITS, DROPS, PARTICLES, CHESTS, SAVE/LOAD)
# ==============================================================================
func get_voxel(pos: Vector3i) -> int:
	if pos.y < 0 or pos.y >= CH:
		return 0
	var c := Vector2i(floori(float(pos.x) / float(CS)), floori(float(pos.z) / float(CS)))
	if not chunks.has(c):
		return 0
	var lx: int = pos.x - c.x * CS
	var lz: int = pos.z - c.y * CS
	var data: PackedInt32Array = chunks[c]["data"]
	return data[_idx(lx, pos.y, lz)]

func set_voxel(pos: Vector3i, val: int, record_edit: bool = true) -> void:
	if pos.y <= 1 or pos.y >= CH:
		return # Bedrock (y=0..1) es 100% indestructible
	var c := Vector2i(floori(float(pos.x) / float(CS)), floori(float(pos.z) / float(CS)))
	if not chunks.has(c):
		return
	var lx: int = pos.x - c.x * CS
	var lz: int = pos.z - c.y * CS
	var ch: Dictionary = chunks[c]
	var data: PackedInt32Array = ch["data"]
	var old_a: int = un_a(data[_idx(lx, pos.y, lz)])
	if old_a == B.BEDROCK:
		return
	data[_idx(lx, pos.y, lz)] = val
	if record_edit:
		world_edits["%d,%d,%d" % [pos.x, pos.y, pos.z]] = val

	var k: String = "%d,%d,%d" % [pos.x, pos.y, pos.z]
	var new_a: int = un_a(val)
	if new_a == B.AIR and light_fx_nodes.has(k):
		var fn: Node3D = light_fx_nodes[k]
		if is_instance_valid(fn):
			fn.queue_free()
		light_fx_nodes.erase(k)
	elif new_a == B.CAMPFIRE:
		place_campfire_fx(pos)
	elif new_a == B.LANTERN_BLK or new_a == B.FURNACE:
		_place_light_fx(pos, Color("#FFAA44") if new_a == B.FURNACE else Color("#FFE29A"), 8.5, 1.8)

	# Reconstruir inmediatamente este chunk y el chunk vecino afectado si se editó un borde
	_rebuild_chunk_sync(c)
	if lx == 0:
		_rebuild_chunk_sync(Vector2i(c.x - 1, c.y))
	elif lx == CS - 1:
		_rebuild_chunk_sync(Vector2i(c.x + 1, c.y))
	if lz == 0:
		_rebuild_chunk_sync(Vector2i(c.x, c.y - 1))
	elif lz == CS - 1:
		_rebuild_chunk_sync(Vector2i(c.x, c.y + 1))

func _rebuild_chunk_sync(coord: Vector2i) -> void:
	if not chunks.has(coord):
		return
	var ch: Dictionary = chunks[coord]
	var data: PackedInt32Array = ch["data"]
	var nb_snap: Dictionary = _snapshot_neighbor_borders(coord)
	var payload: Dictionary = _build_meshes_from_data(coord, data, ch["plants"], [], [], enable_collision, nb_snap)
	_apply_chunk_payload(payload)

func get_ground_y(wx: float, wz: float) -> float:
	var ix: int = floori(wx)
	var iz: int = floori(wz)
	for y in range(CH - 1, 1, -1):
		var a: int = un_a(get_voxel(Vector3i(ix, y, iz)))
		if a != B.AIR and a != B.WATER and a != B.LEAVES and a != B.AUTUMN_LEAVES and a != B.PINE_LEAVES:
			return float(y + 1)
	return float(terrain_height(ix, iz) + 1)

func get_top_block_color(wx: int, wz: int) -> Color:
	var c := Vector2i(floori(float(wx) / float(CS)), floori(float(wz) / float(CS)))
	if chunks.has(c):
		var lx: int = wx - c.x * CS
		var lz: int = wz - c.y * CS
		var data: PackedInt32Array = chunks[c]["data"]
		for y in range(CH - 1, 1, -1):
			var a: int = un_a(data[_idx(lx, y, lz)])
			if a != B.AIR:
				match a:
					B.WATER: return Color("#2D7FA8")
					B.GRASS: return Color("#539B43")
					B.SAND, B.SANDSTONE: return Color("#D8C284")
					B.SNOW: return Color("#E8F2F8")
					B.LEAVES: return Color("#387832")
					B.AUTUMN_LEAVES: return Color("#D4762A")
					B.PINE_LEAVES: return Color("#245238")
					B.CACTUS: return Color("#4A8F3F")
					B.LOG, B.PLANKS: return Color("#8C5D34")
					B.PATH: return Color("#A69274")
					_: return Color("#787E88")
	var b: int = get_biome_at(wx, wz)
	var h: int = terrain_height(wx, wz)
	if h < WATER_LEVEL: return Color("#2D7FA8")
	if b == Biome.DESERT: return Color("#D8C284")
	if b == Biome.SNOW_PEAKS and h >= 30: return Color("#E8F2F8")
	if b == Biome.AUTUMN: return Color("#C67E32")
	return Color("#539B43")

func place_campfire_fx(cell: Vector3i) -> void:
	set_voxel_raw_if_air(cell, pack_v(B.CAMPFIRE))
	_place_light_fx(cell, Color("#FF882E"), 10.5, 2.2, true)

func set_voxel_raw_if_air(pos: Vector3i, val: int) -> void:
	if un_a(get_voxel(pos)) == B.AIR:
		set_voxel(pos, val, false)

func _place_light_fx(cell: Vector3i, col: Color, rng: float, eng: float, with_smoke: bool = false) -> void:
	var k: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if light_fx_nodes.has(k) and is_instance_valid(light_fx_nodes[k]):
		return
	var holder := Node3D.new()
	holder.position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.55, float(cell.z) + 0.5)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = eng
	l.omni_range = rng
	l.shadow_enabled = false
	holder.add_child(l)
	if with_smoke:
		var p := CPUParticles3D.new()
		p.amount = 10
		p.lifetime = 1.1
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 22.0
		p.gravity = Vector3(0.0, 1.2, 0.0)
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 1.2
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.11, 0.11)
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.albedo_color = Color("#FFAA33")
		bm.material = pm
		p.mesh = bm
		holder.add_child(p)
	add_child(holder)
	light_fx_nodes[k] = holder

func spawn_drop(item_id: int, qty: int, world_pos: Vector3, player_ref: PlayerController = null) -> void:
	var drop := ItemDrop.new()
	add_child(drop)
	drop.setup(item_id, qty, self, player_ref, world_pos + Vector3(0.0, 0.25, 0.0))

func spawn_block_particles(world_pos: Vector3, col: Color, count: int = 10) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.48
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 75.0
	p.gravity = Vector3(0.0, -14.0, 0.0)
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 4.2
	var bm := BoxMesh.new()
	bm.size = Vector3(0.11, 0.11, 0.11)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	p.mesh = bm
	add_child(p)
	p.global_position = world_pos
	p.emitting = true
	get_tree().create_timer(0.75).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)

func get_chest_items(cell: Vector3i) -> Array:
	var k: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if not chest_storage.has(k):
		chest_storage[k] = []
	return chest_storage[k] as Array

func find_nearby_chests(pos: Vector3, radius: float = 6.0) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var r_i: int = ceili(radius)
	var cx: int = floori(pos.x)
	var cy: int = floori(pos.y)
	var cz: int = floori(pos.z)
	var r2: float = radius * radius
	for dx in range(-r_i, r_i + 1):
		for dy in range(-r_i, r_i + 1):
			for dz in range(-r_i, r_i + 1):
				var cell := Vector3i(cx + dx, cy + dy, cz + dz)
				if cell.y < 1 or cell.y >= CH:
					continue
				var center := Vector3(float(cell.x) + 0.5, float(cell.y) + 0.5, float(cell.z) + 0.5)
				if center.distance_squared_to(pos) <= r2:
					if un_a(get_voxel(cell)) == B.CHEST:
						found.append(cell)
	return found

func serialize_world_edits() -> Dictionary:
	return { "edits": world_edits.duplicate(), "chests": chest_storage.duplicate(true) }

func deserialize_world_edits(d: Dictionary) -> void:
	if d.has("edits") and d["edits"] is Dictionary:
		world_edits = (d["edits"] as Dictionary).duplicate()
	if d.has("chests") and d["chests"] is Dictionary:
		chest_storage = (d["chests"] as Dictionary).duplicate(true)

func chop_tree_timber(start_cell: Vector3i, p: PlayerController, _axe_spd: float = 1.0) -> void:
	var queue: Array[Vector3i] = [start_cell + Vector3i(0, 1, 0)]
	var visited: Dictionary = {}
	var felled: int = 0
	while not queue.is_empty() and felled < 14:
		var cur: Vector3i = queue.pop_front()
		if visited.has(cur):
			continue
		visited[cur] = true
		if un_a(get_voxel(cur)) == B.LOG:
			set_voxel(cur, 0, true)
			felled += 1
			var bp: Vector3 = Vector3(float(cur.x) + 0.5, float(cur.y) + 0.5, float(cur.z) + 0.5)
			spawn_block_particles(bp, Color("#7A5232"), 6)
			if not GameState.creative_mode and p != null:
				spawn_drop(B.LOG, 1, bp, p)
			queue.append(cur + Vector3i(0, 1, 0))
			queue.append(cur + Vector3i(1, 0, 0))
			queue.append(cur + Vector3i(-1, 0, 0))
			queue.append(cur + Vector3i(0, 0, 1))
			queue.append(cur + Vector3i(0, 0, -1))
	if felled > 0:
		GameState.play_sfx("timber")
