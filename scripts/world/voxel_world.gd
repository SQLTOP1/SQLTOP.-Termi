extends Node3D
class_name VoxelWorld

const CS := 16
const CH := 32
const WATER_LEVEL := 7
const ATLAS_TILES := 16.0
const FOLIAGE_TILES := 8.0

enum B {
	AIR = 0, GRASS = 1, DIRT = 2, STONE = 3, LOG = 4, PLANKS = 5,
	LEAVES = 6, SAND = 7, PRISM = 8, BRICK = 9, SNOW = 10, CAMPFIRE = 11
}

enum Shape {
	FULL = 0, V_NORTH = 1, V_SOUTH = 2, V_WEST = 3, V_EAST = 4, DUAL_NS = 5, DUAL_WE = 6
}

# Tile indices in 512x32 terrain_atlas.png: top, side, bot, hardness
const BLOCK_INFO := {
	1:  { "name": "Césped", "top": 0, "side": 1, "bot": 2, "hard": 0.45, "color": Color("#5A8E44") },
	2:  { "name": "Tierra", "top": 2, "side": 2, "bot": 2, "hard": 0.42, "color": Color("#785438") },
	3:  { "name": "Piedra", "top": 3, "side": 3, "bot": 3, "hard": 1.05, "color": Color("#747B85") },
	4:  { "name": "Tronco", "top": 10, "side": 4, "bot": 10, "hard": 0.78, "color": Color("#6C4A30") },
	5:  { "name": "Tablones", "top": 5, "side": 5, "bot": 5, "hard": 0.65, "color": Color("#AA7A4B") },
	6:  { "name": "Hojas", "top": 6, "side": 6, "bot": 6, "hard": 0.26, "color": Color("#447A38") },
	7:  { "name": "Arena", "top": 7, "side": 7, "bot": 7, "hard": 0.36, "color": Color("#CCBA8A") },
	8:  { "name": "Cristal Prisma", "top": 8, "side": 8, "bot": 8, "hard": 1.25, "color": Color("#34CFC6") },
	9:  { "name": "Ladrillo", "top": 9, "side": 9, "bot": 9, "hard": 0.95, "color": Color("#7E8694") },
	10: { "name": "Nieve", "top": 11, "side": 11, "bot": 11, "hard": 0.34, "color": Color("#DCE8F2") },
	11: { "name": "Fogata", "top": 12, "side": 12, "bot": 4, "hard": 0.55, "color": Color("#F2882A") }
}

var noise_height := FastNoiseLite.new()
var noise_detail := FastNoiseLite.new()
var noise_cave := FastNoiseLite.new()

var chunks: Dictionary = {} # Vector2i -> Dictionary
var world_edits: Dictionary = {} # "x,y,z" -> int
var campfire_nodes: Dictionary = {} # "x,y,z" -> Node3D

var terrain_mat: Material
var water_mat: Material
var foliage_mat: Material
var focus_target: Node3D = null

var enable_collision: bool = true
var view_radius_override: int = -1
var max_chunks_per_frame: int = 1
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

	var f_tex_res: Resource = load("res://assets/textures/foliage_atlas.png")
	var f_shader_res: Resource = load("res://assets/shaders/foliage_wind.gdshader")
	if f_shader_res is Shader and f_tex_res is Texture2D:
		var fm := ShaderMaterial.new()
		fm.shader = f_shader_res as Shader
		fm.set_shader_parameter("foliage_tex", f_tex_res as Texture2D)
		foliage_mat = fm
	else:
		var ffb := StandardMaterial3D.new()
		if f_tex_res is Texture2D:
			ffb.albedo_texture = f_tex_res as Texture2D
		ffb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		ffb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		ffb.alpha_scissor_threshold = 0.45
		ffb.cull_mode = BaseMaterial3D.CULL_DISABLED
		foliage_mat = ffb

func _make_fallback_atlas() -> Texture2D:
	var img := Image.create(16, 1, false, Image.FORMAT_RGBA8)
	var cols: Array[Color] = [
		Color("#5A8E44"), Color("#5A8E44"), Color("#785438"), Color("#747B85"),
		Color("#6C4A30"), Color("#AA7A4B"), Color("#447A38"), Color("#CCBA8A"),
		Color("#34CFC6"), Color("#7E8694"), Color("#8A5A3A"), Color("#DCE8F2"),
		Color("#F2882A"), Color("#747B85"), Color("#747B85"), Color("#747B85")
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

	# Cola priorizada por distancia al jugador: máximo 1 chunk por frame (cero tirones en Android)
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
	var plants: Array = [] # [Vector3, int tile_idx, float height]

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

			# Vegetación pixel-art 16x16 (hierba, flores, setas luminosas, cristales) y 3 estilos de árboles
			if h > WATER_LEVEL + 1 and x >= 2 and x <= CS - 3 and z >= 2 and z <= CS - 3:
				var rnd: float = _hash2(wx * 13, wz * 17)
				if rnd > 0.985 and h + 8 < CH:
					_stamp_tree(data, x, h, z, int(rnd * 1000.0) % 3)
				elif rnd > 0.85 and rnd < 0.95:
					var tile_i: int = 0
					var ph: float = 0.72
					if rnd > 0.935:
						tile_i = 4; ph = 0.62 # Cristal prisma pequeño
					elif rnd > 0.920:
						tile_i = 3; ph = 0.52 # Seta luminosa cian
					elif rnd > 0.905:
						tile_i = 2; ph = 0.58 # Flor carmesí
					elif rnd > 0.890:
						tile_i = 1; ph = 0.64 # Flor dorada
					plants.append([Vector3(float(wx) + 0.5, float(h), float(wz) + 0.5), tile_i, ph])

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
			var packed_val: int = int(world_edits[key_raw])
			data[_idx(ex - ox, ey, ez - oz)] = packed_val
			if un_a(packed_val) == B.CAMPFIRE:
				place_campfire_fx(Vector3i(ex, ey, ez))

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
	if prev_id == B.CAMPFIRE and new_id != B.CAMPFIRE:
		remove_campfire_fx(pos)
	elif new_id == B.CAMPFIRE:
		place_campfire_fx(pos)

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

func place_campfire_fx(cell: Vector3i) -> void:
	var key: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if campfire_nodes.has(key):
		return
	var cf := Node3D.new()
	cf.position = Vector3(float(cell.x) + 0.5, float(cell.y) + 0.35, float(cell.z) + 0.5)
	add_child(cf)

	var flame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.32, 0.42, 0.32)
	flame.mesh = fm
	flame.position = Vector3(0.0, 0.25, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color("#FFAE38")
	flame.material_override = fmat
	cf.add_child(flame)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.65, 0.0)
	light.light_color = Color("#FF9B38")
	light.light_energy = 2.4
	light.omni_range = 11.0
	light.shadow_enabled = false
	cf.add_child(light)

	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0.0, 0.45, 0.0)
	smoke.amount = 10
	smoke.lifetime = 1.6
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 18.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.3
	smoke.gravity = Vector3(0.0, 0.35, 0.0)
	var sm := BoxMesh.new()
	sm.size = Vector3(0.14, 0.14, 0.14)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.74, 0.78, 0.65)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	smoke.mesh = sm
	cf.add_child(smoke)

	campfire_nodes[key] = cf

func remove_campfire_fx(cell: Vector3i) -> void:
	var key: String = "%d,%d,%d" % [cell.x, cell.y, cell.z]
	if campfire_nodes.has(key):
		var n: Node3D = campfire_nodes[key]
		if is_instance_valid(n):
			n.queue_free()
		campfire_nodes.erase(key)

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

# Tala realista (Timber): al romper el tronco base, cae el árbol entero en cascada
func chop_tree_timber(base_cell: Vector3i, player_ref: PlayerController) -> void:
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
	var leaves_to_clear: Dictionary = {}
	for i in range(logs.size()):
		var lc: Vector3i = logs[i]
		for ly in range(-1, 3):
			for lx in range(-2, 3):
				for lz in range(-2, 3):
					var lpos := lc + Vector3i(lx, ly, lz)
					if un_a(get_voxel(lpos)) == B.LEAVES:
						leaves_to_clear[lpos] = true

		var delay: float = float(i + 1) * 0.055
		var drop_cell: Vector3i = lc
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if un_a(get_voxel(drop_cell)) == B.LOG:
				set_voxel(drop_cell, 0, true)
				var wp := Vector3(float(drop_cell.x) + 0.5, float(drop_cell.y) + 0.5, float(drop_cell.z) + 0.5)
				spawn_block_particles(wp, Color("#6C4A30"), 8)
				spawn_drop(B.LOG, 1, wp, player_ref)
		)

	var leaf_delay: float = float(logs.size() + 1) * 0.055
	var leaf_cells: Array[Vector3i] = []
	for k in leaves_to_clear.keys():
		leaf_cells.append(k as Vector3i)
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
	return a != B.AIR and a != B.LEAVES and a != B.CAMPFIRE and un_s(v) == Shape.FULL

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

	# Vegetación pixel-art 16x16 con alpha scissor (hierba, flores, setas luminosas, cristales)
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
			pst.set_color(Color(0.86, 0.86, 0.86)); pst.set_uv(Vector2(u0, 0.98)); pst.add_vertex(p0)
			pst.set_color(Color(0.86, 0.86, 0.86)); pst.set_uv(Vector2(u1, 0.98)); pst.add_vertex(p1)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u1, 0.02)); pst.add_vertex(p2)
			pst.set_color(Color(0.86, 0.86, 0.86)); pst.set_uv(Vector2(u0, 0.98)); pst.add_vertex(p0)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u1, 0.02)); pst.add_vertex(p2)
			pst.set_color(Color.WHITE); pst.set_uv(Vector2(u0, 0.02)); pst.add_vertex(p3)
	var plant_node: MeshInstance3D = ch["plants_mesh"]
	plant_node.mesh = pst.commit() if has_plants else null
	ch["dirty"] = false
	built_chunk_count += 1
