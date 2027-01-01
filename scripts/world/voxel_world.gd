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

var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var foliage_mat: ShaderMaterial
var focus_target: Node3D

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

	var atlas_tex := load("res://assets/textures/terrain_atlas.png") as Texture2D
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://assets/shaders/voxel_terrain.gdshader")
	terrain_mat.set_shader_parameter("atlas_tex", atlas_tex)

	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://assets/shaders/water_animated.gdshader")

	foliage_mat = ShaderMaterial.new()
	foliage_mat.shader = load("res://assets/shaders/foliage_wind.gdshader")

func preload_around(world_pos: Vector3, radius: int = 2) -> void:
	var pc := Vector2i(floori(world_pos.x / CS), floori(world_pos.z / CS))
	for cx in range(pc.x - radius, pc.x + radius + 1):
		for cz in range(pc.y - radius, pc.y + radius + 1):
			var c := Vector2i(cx, cz)
			if not chunks.has(c):
				_generate_chunk(c)
	for c in chunks.keys():
		if chunks[c]["dirty"]:
			_rebuild_chunk(c)

func _process(_delta: float) -> void:
	if focus_target == null:
		return
	var pc := Vector2i(floori(focus_target.global_position.x / CS), floori(focus_target.global_position.z / CS))
	var rad := GameState.view_distance_chunks
	var work := 0
	for r in range(0, rad + 1):
		for cx in range(pc.x - r, pc.x + r + 1):
			for cz in range(pc.y - r, pc.y + r + 1):
				if work >= 2:
					break
				var c := Vector2i(cx, cz)
				if not chunks.has(c):
					_generate_chunk(c)
					work += 1
				elif chunks[c]["dirty"]:
					_rebuild_chunk(c)
					work += 1
	# Liberar chunks muy lejanos para mantener memoria baja en Android
	var to_remove: Array[Vector2i] = []
	for c in chunks.keys():
		if abs(c.x - pc.x) > rad + 2 or abs(c.y - pc.y) > rad + 2:
			to_remove.append(c)
	for c in to_remove:
		var node: Node3D = chunks[c]["root"]
		if is_instance_valid(node):
			node.queue_free()
		chunks.erase(c)

func terrain_height(wx: int, wz: int) -> int:
	var h1 := (noise_height.get_noise_2d(wx, wz) + 1.0) * 5.8
	var h2 := (noise_detail.get_noise_2d(wx, wz) + 1.0) * 1.9
	return clampi(int(4.0 + h1 + h2), 3, CH - 8)

func _idx(x: int, y: int, z: int) -> int:
	return x + z * CS + y * CS * CS

func _hash2(x: int, z: int) -> float:
	var n := (x * 374761393 + z * 668265263) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

func _generate_chunk(coord: Vector2i) -> void:
	var data := PackedInt32Array()
	data.resize(CS * CH * CS)
	var ox := coord.x * CS
	var oz := coord.y * CS
	var plants: Array = [] # [Vector3, Color, height]

	for x in CS:
		for z in CS:
			var wx := ox + x
			var wz := oz + z
			var h := terrain_height(wx, wz)
			for y in range(h):
				if y > 1 and y < h - 3 and noise_cave.get_noise_3d(wx, y * 1.3, wz) > 0.44:
					continue
				var id := B.STONE
				if y == h - 1:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.GRASS
				elif y >= h - 3:
					id = B.SAND if h <= WATER_LEVEL + 1 else B.DIRT
				elif y <= 5 and _hash2(wx * 3 + y, wz * 5 - y) > 0.94:
					id = B.PRISM
				data[_idx(x, y, z)] = pack_v(id, 0, Shape.FULL)

			# Vegetacion y 3 tipos variados de arboles sobre pasto seco
			if h > WATER_LEVEL + 1 and x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3:
				var rnd := _hash2(wx * 13, wz * 17)
				if rnd > 0.986 and h + 8 < CH:
					_stamp_tree(data, x, h, z, int(rnd * 1000.0) % 3)
				elif rnd > 0.87 and rnd < 0.94:
					var flower_col := Color("#5EA34B")
					if rnd > 0.925: flower_col = Color("#F4B942")
					elif rnd > 0.915: flower_col = Color("#E05A6D")
					elif rnd > 0.905: flower_col = Color("#2EC4B6")
					plants.append([Vector3(wx + 0.5, h, wz + 0.5), flower_col, 0.55 if rnd <= 0.905 else 0.42])

	# Aplicar ediciones guardadas en este chunk
	for key in world_edits.keys():
		var p: PackedStringArray = key.split(",")
		var ex := int(p[0]); var ey := int(p[1]); var ez := int(p[2])
		if ex >= ox and ex < ox + CS and ez >= oz and ez < oz + CS and ey >= 0 and ey < CH:
			data[_idx(ex - ox, ey, ez - oz)] = int(world_edits[key])

	var root := Node3D.new()
	add_child(root)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.material_override = terrain_mat
	root.add_child(mesh_inst)

	var body := StaticBody3D.new()
	mesh_inst.add_child(body)
	var col := CollisionShape3D.new()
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
	for off in [Vector2i(-1,0), Vector2i(1,0), Vector2i(0,-1), Vector2i(0,1)]:
		var nb: Vector2i = coord + off
		if chunks.has(nb):
			chunks[nb]["dirty"] = true

func _stamp_tree(data: PackedInt32Array, x: int, h: int, z: int, style: int) -> void:
	var trunk_h := 4 + style # 4, 5 o 6 bloques de alto
	for ty in range(trunk_h):
		data[_idx(x, h + ty, z)] = pack_v(B.LOG, 0, Shape.FULL)
	if style == 2:
		# Estilo pino de dos niveles
		for ly in range(trunk_h - 2, trunk_h + 2):
			var r := 2 if ly <= trunk_h - 1 else 1
			for lx in range(-r, r + 1):
				for lz in range(-r, r + 1):
					if abs(lx) + abs(lz) <= r + 1 and h + ly < CH:
						if un_a(data[_idx(x + lx, h + ly, z + lz)]) == B.AIR:
							data[_idx(x + lx, h + ly, z + lz)] = pack_v(B.LEAVES, 0, Shape.FULL)
	else:
		# Copa frondosa redondeada o alta
		for ly in range(trunk_h - 1, trunk_h + 2):
			for lx in range(-2, 3):
				for lz in range(-2, 3):
					if abs(lx) + abs(lz) + abs(ly - trunk_h) <= (3 if style == 0 else 4) and h + ly < CH:
						if un_a(data[_idx(x + lx, h + ly, z + lz)]) == B.AIR:
							data[_idx(x + lx, h + ly, z + lz)] = pack_v(B.LEAVES, 0, Shape.FULL)

func get_voxel(pos: Vector3i) -> int:
	if pos.y < 0 or pos.y >= CH:
		return 0
	var c := Vector2i(floori(float(pos.x) / CS), floori(float(pos.z) / CS))
	if not chunks.has(c):
		return 0
	return chunks[c]["data"][_idx(posmod(pos.x, CS), pos.y, posmod(pos.z, CS))]

func set_voxel(pos: Vector3i, packed: int, save_edit: bool = true) -> void:
	if pos.y < 0 or pos.y >= CH:
		return
	var c := Vector2i(floori(float(pos.x) / CS), floori(float(pos.z) / CS))
	if not chunks.has(c):
		return
	var lx := posmod(pos.x, CS)
	var lz := posmod(pos.z, CS)
	chunks[c]["data"][_idx(lx, pos.y, lz)] = packed
	chunks[c]["dirty"] = true
	if save_edit:
		world_edits["%d,%d,%d" % [pos.x, pos.y, pos.z]] = packed
	if lx == 0 and chunks.has(c + Vector2i(-1, 0)): chunks[c + Vector2i(-1, 0)]["dirty"] = true
	if lx == CS - 1 and chunks.has(c + Vector2i(1, 0)): chunks[c + Vector2i(1, 0)]["dirty"] = true
	if lz == 0 and chunks.has(c + Vector2i(0, -1)): chunks[c + Vector2i(0, -1)]["dirty"] = true
	if lz == CS - 1 and chunks.has(c + Vector2i(0, 1)): chunks[c + Vector2i(0, 1)]["dirty"] = true

func get_ground_y(wx: float, wz: float) -> float:
	var ix := floori(wx); var iz := floori(wz)
	for y in range(CH - 2, 0, -1):
		if un_a(get_voxel(Vector3i(ix, y, iz))) != B.AIR:
			return float(y + 1)
	return float(terrain_height(ix, iz))

func _is_opaque(wx: int, wy: int, wz: int) -> bool:
	if wy < 0: return true
	if wy >= CH: return false
	var c := Vector2i(floori(float(wx) / CS), floori(float(wz) / CS))
	if not chunks.has(c):
		return wy < terrain_height(wx, wz)
	var v: int = chunks[c]["data"][_idx(posmod(wx, CS), wy, posmod(wz, CS))]
	var a := un_a(v)
	return a != B.AIR and a != B.LEAVES and un_s(v) == Shape.FULL

func _ao(s1: int, s2: int, corner: int) -> float:
	if s1 == 1 and s2 == 1:
		return 0.56
	return 1.0 - float(s1 + s2 + corner) * 0.13

func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, tile: int, shade: float, a0: float, a1: float, a2: float, a3: float) -> void:
	var u0 := (float(tile) + 0.015) / ATLAS_TILES
	var u1 := (float(tile) + 0.985) / ATLAS_TILES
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
	var o := Vector3(x, y, z)
	if not _is_opaque(x, y + 1, z):
		var w := 1 if _is_opaque(x-1,y+1,z) else 0
		var e := 1 if _is_opaque(x+1,y+1,z) else 0
		var n := 1 if _is_opaque(x,y+1,z-1) else 0
		var s := 1 if _is_opaque(x,y+1,z+1) else 0
		_quad(st, o+Vector3(0,1,1), o+Vector3(1,1,1), o+Vector3(1,1,0), o+Vector3(0,1,0), Vector3.UP, info["top"], 1.0,
			_ao(w,s,1 if _is_opaque(x-1,y+1,z+1) else 0), _ao(e,s,1 if _is_opaque(x+1,y+1,z+1) else 0),
			_ao(e,n,1 if _is_opaque(x+1,y+1,z-1) else 0), _ao(w,n,1 if _is_opaque(x-1,y+1,z-1) else 0))
	if not _is_opaque(x, y - 1, z):
		_quad(st, o, o+Vector3(1,0,0), o+Vector3(1,0,1), o+Vector3(0,0,1), Vector3.DOWN, info["bot"], 0.64, 1,1,1,1)
	if not _is_opaque(x, y, z + 1):
		_quad(st, o+Vector3(0,0,1), o+Vector3(1,0,1), o+Vector3(1,1,1), o+Vector3(0,1,1), Vector3.BACK, info["side"], 0.88, 1,1,1,1)
	if not _is_opaque(x, y, z - 1):
		_quad(st, o+Vector3(1,0,0), o, o+Vector3(0,1,0), o+Vector3(1,1,0), Vector3.FORWARD, info["side"], 0.88, 1,1,1,1)
	if not _is_opaque(x + 1, y, z):
		_quad(st, o+Vector3(1,0,1), o+Vector3(1,0,0), o+Vector3(1,1,0), o+Vector3(1,1,1), Vector3.RIGHT, info["side"], 0.82, 1,1,1,1)
	if not _is_opaque(x - 1, y, z):
		_quad(st, o, o+Vector3(0,0,1), o+Vector3(0,1,1), o+Vector3(0,1,0), Vector3.LEFT, info["side"], 0.82, 1,1,1,1)

func _emit_slab(st: SurfaceTool, o: Vector3, s: Vector3, id: int) -> void:
	var info: Dictionary = BLOCK_INFO.get(id, BLOCK_INFO[5])
	_quad(st, o+Vector3(0,s.y,s.z), o+Vector3(s.x,s.y,s.z), o+Vector3(s.x,s.y,0), o+Vector3(0,s.y,0), Vector3.UP, info["top"], 1.0, 1,1,1,1)
	_quad(st, o, o+Vector3(s.x,0,0), o+Vector3(s.x,0,s.z), o+Vector3(0,0,s.z), Vector3.DOWN, info["bot"], 0.65, 1,1,1,1)
	_quad(st, o+Vector3(0,0,s.z), o+Vector3(s.x,0,s.z), o+Vector3(s.x,s.y,s.z), o+Vector3(0,s.y,s.z), Vector3.BACK, info["side"], 0.88, 1,1,1,1)
	_quad(st, o+Vector3(s.x,0,0), o, o+Vector3(0,s.y,0), o+Vector3(s.x,s.y,0), Vector3.FORWARD, info["side"], 0.88, 1,1,1,1)
	_quad(st, o+Vector3(s.x,0,s.z), o+Vector3(s.x,0,0), o+Vector3(s.x,s.y,0), o+Vector3(s.x,s.y,s.z), Vector3.RIGHT, info["side"], 0.82, 1,1,1,1)
	_quad(st, o, o+Vector3(0,0,s.z), o+Vector3(0,s.y,s.z), o+Vector3(0,s.y,0), Vector3.LEFT, info["side"], 0.82, 1,1,1,1)

func _rebuild_chunk(coord: Vector2i) -> void:
	var ch: Dictionary = chunks[coord]
	var data: PackedInt32Array = ch["data"]
	var ox := coord.x * CS
	var oz := coord.y * CS

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wst := SurfaceTool.new()
	wst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_water := false

	for y in CH:
		for z in CS:
			for x in CS:
				var v := data[_idx(x, y, z)]
				var a := un_a(v)
				var wx := ox + x
				var wz := oz + z
				if a == B.AIR:
					if y == WATER_LEVEL and un_a(data[_idx(x, y - 1, z)]) == B.AIR:
						has_water = true
						var wo := Vector3(wx, float(WATER_LEVEL) + 0.85, wz)
						wst.set_normal(Vector3.UP)
						wst.add_vertex(wo + Vector3(0, 0, 1))
						wst.add_vertex(wo + Vector3(1, 0, 0))
						wst.add_vertex(wo + Vector3(1, 0, 1))
						wst.add_vertex(wo + Vector3(0, 0, 1))
						wst.add_vertex(wo)
						wst.add_vertex(wo + Vector3(1, 0, 0))
					continue
				var b := un_b(v)
				var s := un_s(v)
				if s == Shape.FULL: _emit_cube(st, wx, y, wz, a)
				elif s == Shape.V_NORTH: _emit_slab(st, Vector3(wx, y, wz), Vector3(1, 1, 0.5), a)
				elif s == Shape.V_SOUTH: _emit_slab(st, Vector3(wx, y, wz + 0.5), Vector3(1, 1, 0.5), a)
				elif s == Shape.V_WEST:  _emit_slab(st, Vector3(wx, y, wz), Vector3(0.5, 1, 1), a)
				elif s == Shape.V_EAST:  _emit_slab(st, Vector3(wx + 0.5, y, wz), Vector3(0.5, 1, 1), a)
				elif s == Shape.DUAL_NS:
					_emit_slab(st, Vector3(wx, y, wz), Vector3(1, 1, 0.5), a)
					_emit_slab(st, Vector3(wx, y, wz + 0.5), Vector3(1, 1, 0.5), b)
				elif s == Shape.DUAL_WE:
					_emit_slab(st, Vector3(wx, y, wz), Vector3(0.5, 1, 1), a)
					_emit_slab(st, Vector3(wx + 0.5, y, wz), Vector3(0.5, 1, 1), b)

	var arr_mesh := st.commit()
	ch["mesh"].mesh = arr_mesh
	if arr_mesh.get_surface_count() > 0:
		ch["col"].shape = arr_mesh.create_trimesh_shape()
	else:
		ch["col"].shape = null

	ch["water"].mesh = wst.commit() if has_water else null

	# Hierba alta 3D y flores en cruz con shader de viento
	var pst := SurfaceTool.new()
	pst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plants: Array = ch["plants"]
	for item in plants:
		var pos: Vector3 = item[0]
		var col: Color = item[1]
		var ph: float = item[2]
		if un_a(get_voxel(Vector3i(floori(pos.x), int(pos.y), floori(pos.z)))) != B.AIR:
			continue
		for diag in [Vector3(0.32, 0, 0.32), Vector3(-0.32, 0, 0.32)]:
			var p0 := pos - diag
			var p1 := pos + diag
			var p2 := p1 + Vector3(0, ph, 0)
			var p3 := p0 + Vector3(0, ph, 0)
			pst.set_normal(Vector3.UP)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(0, 0)); pst.add_vertex(p0)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(1, 0)); pst.add_vertex(p1)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(1, 1)); pst.add_vertex(p2)
			pst.set_color(col * 0.78); pst.set_uv(Vector2(0, 0)); pst.add_vertex(p0)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(1, 1)); pst.add_vertex(p2)
			pst.set_color(col * 1.10); pst.set_uv(Vector2(0, 1)); pst.add_vertex(p3)
	ch["plants_mesh"].mesh = pst.commit() if plants.size() > 0 else null
	ch["dirty"] = false
