extends Node3D
class_name VoxelWorld

const CS := 16
const CH := 32
const WATER_LEVEL := 7
const ATLAS_TILES := 16.0

enum B {
	AIR = 0, GRASS = 1, DIRT = 2, STONE = 3, LOG = 4, PLANKS = 5,
	LEAVES = 6, SAND = 7, PRISM = 8, BRICK = 9, SNOW = 10
}

enum Shape {
	FULL = 0, V_NORTH = 1, V_SOUTH = 2, V_WEST = 3, V_EAST = 4, DUAL_NS = 5, DUAL_WE = 6
}

# Tile indices in 512x32 terrain_atlas.png: top, side, bot, hardness
const BLOCK_INFO := {
	1: { "name": "Césped", "top": 0, "side": 1, "bot": 2, "hard": 0.45, "color": Color("#689E4E") },
	2: { "name": "Tierra", "top": 2, "side": 2, "bot": 2, "hard": 0.42, "color": Color("#865C3E") },
	3: { "name": "Piedra", "top": 3, "side": 3, "bot": 3, "hard": 1.10, "color": Color("#707A88") },
	4: { "name": "Tronco", "top": 10, "side": 4, "bot": 10, "hard": 0.80, "color": Color("#72482E") },
	5: { "name": "Madera", "top": 5, "side": 5, "bot": 5, "hard": 0.68, "color": Color("#B0764A") },
	6: { "name": "Hojas", "top": 6, "side": 6, "bot": 6, "hard": 0.28, "color": Color("#4C8642") },
	7: { "name": "Arena", "top": 7, "side": 7, "bot": 7, "hard": 0.38, "color": Color("#D8C692") },
	8: { "name": "Prisma", "top": 8, "side": 8, "bot": 8, "hard": 1.30, "color": Color("#40B2AA") },
	9: { "name": "Ladrillo", "top": 9, "side": 9, "bot": 9, "hard": 1.00, "color": Color("#7C8694") },
	10: { "name": "Nieve", "top": 11, "side": 11, "bot": 11, "hard": 0.35, "color": Color("#E2EEF6") }
}

var noise_height := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()
var noise_cave := FastNoiseLite.new()

var chunks: Dictionary = {} # Vector2i -> Dictionary
var world_edits: Dictionary = {} # "x,y,z" -> int

var terrain_mat: Material
var water_mat: Material
var foliage_mat: Material
var focus_target: Node3D = null

var enable_collision: bool = true
var view_radius_override: int = -1
var max_chunks_per_frame: int = 2
var built_chunk_count: int = 0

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
	noise_cave.frequency = 0.095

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
		fb.roughness = 0.88
		terrain_mat = fb

	var w_shader_res: Resource = load("res://assets/shaders/water_animated.gdshader")
	if w_shader_res is Shader:
		var wm := ShaderMaterial.new()
		wm.shader = w_shader_res as Shader
		water_mat = wm
	else:
		var wfb := StandardMaterial3D.new()
		wfb.albedo_color = Color(0.16, 0.56, 0.62, 0.75)
		wfb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water_mat = wfb

	var f_shader_res: Resource = load("res://assets/shaders/foliage_wind.gdshader")
	if f_shader_res is Shader:
		var fm := ShaderMaterial.new()
		fm.shader = f_shader_res as Shader
		foliage_mat = fm
	else:
		var ffb := StandardMaterial3D.new()
		ffb.vertex_color_use_as_albedo = true
		ffb.cull_mode = BaseMaterial3D.CULL_DISABLED
		foliage_mat = ffb

func _make_fallback_atlas() -> Texture2D:
	var img := Image.create(16, 1, false, Image.FORMAT_RGBA8)
	var cols: Array[Color] = [
		Color("#689E4E"), Color("#689E4E"), Color("#865C3E"), Color("#707A88"),
		Color("#72482E"), Color("#B0764A"), Color("#4C8642"), Color("#D8C692"),
		Color("#40B2AA"), Color("#7C8694"), Color("#8A5A3A"), Color("#E2EEF6"),
		Color("#707A88"), Color("#707A88"), Color("#707A88"), Color("#707A88")
	]
	for i in range(16):
		img.set_pixel(i, 0, cols[i])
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

func _process(_delta: float) -> void:
	if focus_target == null or not is_instance_valid(focus_target):
		return
	var pc := Vector2i(floori(focus_target.global_position.x / float(CS)), floori(focus_target.global_position.z / float(CS)))
	var rad: int = view_radius_override if view_radius_override >= 0 else GameState.view_distance_chunks
	var work: int = 0
	for r in range(0, rad + 1):
		for cx in range(pc.x - r, pc.x + r + 1):
			for cz in range(pc.y - r, pc.y + r + 1):
				if work >= max_chunks_per_frame:
					break
				var c := Vector2i(cx, cz)
				if not chunks.has(c):
					_generate_chunk(c)
					work += 1
				elif chunks[c]["dirty"]:
					_rebuild_chunk(c)
					work += 1
			if work >= max_chunks_per_frame:
				break
		if work >= max_chunks_per_frame:
			break
	# Liberar chunks muy lejanos para mantener memoria baja en Android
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
	var h1: float = (noise_height.get_noise_2d(float(wx), float(wz)) + 1.0) * 5.8
	var h2: float = (noise_detail.get_noise_2d(float(wx), float(wz)) + 1.0) * 1.9
	return clampi(int(4.0 + h1 + h2), 3, CH - 8)

func _idx(x: int, y: int, z: int) -> int:
	return x + z * CS + y * CS * CS

func _hash2(x: int, z: int) -> float:
	var n: int = (x * 374761393 + z * 668265263) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

func _generate_chunk(coord: Vector2i) -> void:
	var data := PackedInt32Array()
	data.resize(CS * CH * CS)
	var ox: int = coord.x * CS
	var oz: int = coord.y * CS
	var plants: Array = [] # [Vector3, Color, float]

	for x in range(CS):
		for z in range(CS):
			var wx: int = ox + x
			var wz: int = oz + z
			var h: int = terrain_height(wx, wz)
			for y in range(h):
				if y > 1 and y < h - 3 and noise_cave.get_noise_3d(float(wx), float(y) * 1.3, float(wz)) > 0.44:
					continue
				var id: int = B.STONE
				if y == h - 1:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.GRASS
				elif y >= h - 3:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.DIRT
				elif y <= 5 and _hash2(wx * 3 + y, wz * 5 - y) > 0.94:
					id = B.PRISM
				data[_idx(x, y, z)] = pack_v(id, 0, Shape.FULL)

			# Vegetación y 3 tipos variados de árboles sobre pasto seco
			if h > WATER_LEVEL + 1 and x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3:
				var rnd: float = _hash2(wx * 13, wz * 17)
				if rnd > 0.986 and h + 8 < CH:
					_stamp_tree(data, x, h, z, int(rnd * 1000.0) % 3)
				elif rnd > 0.87 and rnd < 0.94:
					var flower_col := Color("#5EA34B")
					if rnd > 0.925:
						flower_col = Color("#F4B942")
					elif rnd > 0.915:
						flower_col = Color("#E05A6D")
					elif rnd > 0.905:
						flower_col = Color("#2EC4B6")
					plants.append([Vector3(float(wx) + 0.5, float(h), float(wz) + 0.5), flower_col, 0.55 if rnd <= 0.905 else 0.42])

	# Aplicar ediciones guardadas en este chunk
	for key_raw in world_edits.keys():
		var key: String = str(key_raw)
		var p: PackedStringArray = key.split(",")
		if p.size() < 3:
			continue
		var ex: int = int(p[0])
		var ey: int = int(p[1])
		var ez: int = int(p[2])
		if ex >= ox and ex < ox + CS and ez >= oz and ez < oz + CS and ey >= 0 and ey < CH:
			data[_idx(ex - ox, ey, ez - oz)] = int(world_edits[key_raw])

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

	# Sincronizar vecinos ya cargados para sellar bordes y garantizar CERO huecos
	var offsets: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for off: Vector2i in offsets:
		var nb: Vector2i = coord + off
		if chunks.has(nb):
			chunks[nb]["dirty"] = true

func _stamp_tree(data: PackedInt32Array, x: int, h: int, z: int, style: int) -> void:
	var trunk_h: int = 4 + style # 4, 5 o 6 bloques de alto
	for ty in range(trunk_h):
		if h + ty < CH:
			data[_idx(x, h + ty, z)] = pack_v(B.LOG, 0, Shape.FULL)
	if style == 2:
		# Estilo pino de dos niveles
		for ly in range(trunk_h - 2, trunk_h + 2):
			var r: int = 2 if ly <= trunk_h - 1 else 1
			for lx in range(-r, r + 1):
				for lz in range(-r, r + 1):
					if abs(lx) + abs(lz) <= r + 1 and h + ly >= 0 and h + ly < CH:
						if un_a(data[_idx(x + lx, h + ly, z + lz)]) == B.AIR:
							data[_idx(x + lx, h + ly, z + lz)] = pack_v(B.LEAVES, 0, Shape.FULL)
	else:
		# Copa frondosa redondeada o alta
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
	var lx: int = posmod(pos.x, CS)
	var lz: int = posmod(pos.z, CS)
	chunks[c]["data"][_idx(lx, pos.y, lz)] = packed
	chunks[c]["dirty"] = true
	if save_edit:
		world_edits["%d,%d,%d" % [pos.x, pos.y, pos.z]] = packed
	if lx == 0 and chunks.has(c + Vector2i(-1, 0)):
		chunks[c + Vector2i(-1, 0)]["dirty"] = true
	if lx == CS - 1 and chunks.has(c + Vector2i(1, 0)):
		chunks[c + Vector2i(1, 0)]["dirty"] = true
	if lz == 0 and chunks.has(c + Vector2i(0, -1)):
		chunks[c + Vector2i(0, -1)]["dirty"] = true
	if lz == CS - 1 and chunks.has(c + Vector2i(0, 1)):
		chunks[c + Vector2i(0, 1)]["dirty"] = true

func get_ground_y(wx: float, wz: float) -> float:
	var ix: int = floori(wx)
	var iz: int = floori(wz)
	for y in range(CH - 2, 0, -1):
		if un_a(get_voxel(Vector3i(ix, y, iz))) != B.AIR:
			return float(y + 1)
	return float(terrain_height(ix, iz))

func _is_opaque(wx: int, wy: int, wz: int) -> bool:
	if wy < 0:
		return true
	if wy >= CH:
		return false
	var c := Vector2i(floori(float(wx) / float(CS)), floori(float(wz) / float(CS)))
	if not chunks.has(c):
		return wy < terrain_height(wx, wz)
	var v: int = chunks[c]["data"][_idx(posmod(wx, CS), wy, posmod(wz, CS))]
	var a: int = un_a(v)
	return a != B.AIR and a != B.LEAVES and un_s(v) == Shape.FULL

func _ao(s1: int, s2: int, corner: int) -> float:
	if s1 == 1 and s2 == 1:
		return 0.56
	return 1.0 - float(s1 + s2 + corner) * 0.13

func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, tile: int, shade: float, a0: float, a1: float, a2: float, a3: float) -> void:
	var u0: float = (float(tile) + 0.015) / ATLAS_TILES
	var u1: float = (float(tile) + 0.985) / ATLAS_TILES
	var c0 := Color(shade * a0, shade * a0, shade * a0)
	var c1 := Color(shade * a1, shade * a1, shade * a1)
	var c2 := Color(shade * a2, shade * a2, shade * a2)
	var c3 := Color(shade * a3, shade * a3, shade * a3)
	# Godot 4 front faces use CLOCKWISE winding: (p0, p2, p1) and (p0, p3, p2)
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

	# Hierba alta 3D y flores en cruz con shader de viento (tipado estricto Godot 4.3)
	var pst := SurfaceTool.new()
	pst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_plants: bool = false
	var plants: Array = ch["plants"]
	var diags: Array[Vector3] = [Vector3(0.32, 0.0, 0.32), Vector3(-0.32, 0.0, 0.32)]
	for item_raw in plants:
		var item: Array = item_raw
		var pos: Vector3 = item[0]
		var col: Color = item[1]
		var ph: float = float(item[2])
		if un_a(get_voxel(Vector3i(floori(pos.x), int(pos.y), floori(pos.z)))) != B.AIR:
			continue
		has_plants = true
		for diag: Vector3 in diags:
			var p0: Vector3 = pos - diag
			var p1: Vector3 = pos + diag
			var p2: Vector3 = p1 + Vector3(0.0, ph, 0.0)
			var p3: Vector3 = p0 + Vector3(0.0, ph, 0.0)
			pst.set_normal(Vector3.UP)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(0.0, 0.0)); pst.add_vertex(p0)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(1.0, 0.0)); pst.add_vertex(p1)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(1.0, 1.0)); pst.add_vertex(p2)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(0.0, 0.0)); pst.add_vertex(p0)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(1.0, 1.0)); pst.add_vertex(p2)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(0.0, 1.0)); pst.add_vertex(p3)
	var plant_node: MeshInstance3D = ch["plants_mesh"]
	plant_node.mesh = pst.commit() if has_plants else null
	ch["dirty"] = false
	built_chunk_count += 1
