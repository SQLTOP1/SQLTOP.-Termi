extends Node3D
class_name MobSpawner

var world: VoxelWorld = null
var sky: SkyController = null
var player: PlayerController = null
var _populated_villages: Dictionary = {}
var _populated_dungeons: Dictionary = {}
var _spawn_timer: float = 1.8
var _boss_spawned: bool = false

const PASSIVE_POOL: Array[String] = ["sheep", "cow", "pig", "chicken", "deer", "fox"]
const DAY_TERRITORIAL_POOL: Array[String] = ["sporeling", "oreback"]
const NIGHT_HOSTILE_POOL: Array[String] = ["umbrax", "quartz_sentinel"]
const MAX_PASSIVE := 12
const MAX_HOSTILE := 4 # Límite estricto: máximo 4 enemigos hostiles activos a la vez
const MIN_HOSTILE_DIST := 15.0 # Prohibido spawnear a menos de 14 bloques del jugador

func spawn_initial_ecosystem(center: Vector3) -> void:
	if world == null:
		return
	# Fiel gato naranja compañero Tomate justo al lado del jugador
	_spawn("orange_cat", center + Vector3(2.2, 0.0, 2.2), center, true)

	# Primeros animales pasivos visibles inmediatamente en el chunk inicial
	_spawn("sheep", center + Vector3(-4.2, 0.0, 3.6), center, true)
	_spawn("cow", center + Vector3(4.8, 0.0, -3.5), center, true)
	_spawn("chicken", center + Vector3(-3.2, 0.0, -4.0), center, true)

func _process(delta: float) -> void:
	if world == null or player == null or not is_instance_valid(player):
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = 3.2

	var ppos: Vector3 = player.global_position
	_cleanup_distant_mobs(ppos)

	var is_night: bool = sky.is_night() if sky != null else false

	# Animales pasivos en chunks sólidos cargados
	var passive_cnt: int = get_tree().get_nodes_in_group("passive_mob").size()
	if passive_cnt < MAX_PASSIVE:
		var to_add: int = mini(2, MAX_PASSIVE - passive_cnt)
		for _i in range(to_add):
			var mtype: String = PASSIVE_POOL[randi() % PASSIVE_POOL.size()]
			var pos: Vector3 = _find_solid_surface_near(ppos, 10.0, 26.0, false)
			if pos != Vector3.ZERO:
				_spawn(mtype, pos, pos, false)

	# Control estricto de enemigos originales de Terralum (máx 4 activos, >= 15 bloques, lejos de antorchas)
	if not GameState.creative_mode:
		var hostile_cnt: int = get_tree().get_nodes_in_group("hostile_mob").size()
		if hostile_cnt < MAX_HOSTILE:
			if ppos.y <= 16.0:
				# Cuevas profundas / Lava: Gólem de Escoria (Cinderkin)
				var cpos: Vector3 = _find_cave_spot_near(ppos, MIN_HOSTILE_DIST, 24.0)
				if cpos != Vector3.ZERO:
					_spawn("cinderkin", cpos, cpos, false, true)
			elif is_night:
				# Noche ("Los Resonantes"): Centinela de Cuarzo domina Zona 3 (Nieve/Montañas)
				var hpos: Vector3 = _find_solid_surface_near(ppos, MIN_HOSTILE_DIST, 27.0, true)
				if hpos != Vector3.ZERO:
					var nb: int = world.get_biome_at(floori(hpos.x), floori(hpos.z))
					var htype: String = ("quartz_sentinel" if randf() < 0.72 else "umbrax") if nb == VoxelWorld.Biome.SNOW_PEAKS else NIGHT_HOSTILE_POOL[randi() % NIGHT_HOSTILE_POOL.size()]
					_spawn(htype, hpos, hpos, false)
			elif hostile_cnt < 2:
				# Día (territoriales por Zona): Zona 1 = Esporín, Zona 2 (Desierto/Cañones) y Zona 3 = Escarabajo de Mena
				var dpos: Vector3 = _find_solid_surface_near(ppos, MIN_HOSTILE_DIST, 28.0, true)
				if dpos != Vector3.ZERO:
					var b: int = world.get_biome_at(floori(dpos.x), floori(dpos.z))
					var dtype: String = "oreback" if (b == VoxelWorld.Biome.DESERT or b == VoxelWorld.Biome.SNOW_PEAKS or dpos.y >= 29.0) else "sporeling"
					_spawn(dtype, dpos, dpos, false)

	# Jefe Tvelkron: PROHIBIDO cerca del origen (0, 0). Solo aparece a > 120 bloques del origen.
	if not _boss_spawned and not GameState.creative_mode:
		var origin_dist: float = Vector2(ppos.x, ppos.z).length()
		if origin_dist > 120.0:
			var bpos: Vector3 = _find_solid_surface_near(ppos, 22.0, 32.0, false)
			if bpos != Vector3.ZERO and Vector2(bpos.x, bpos.z).length() > 120.0 and not world.is_near_any_village(bpos, 60.0):
				_boss_spawned = true
				_spawn("tvelkron_boss", bpos, bpos, false)

func _cleanup_distant_mobs(ppos: Vector3) -> void:
	for grp in ["passive_mob", "hostile_mob"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is VoxelMob:
				var m := n as VoxelMob
				if m.mob_type == "tvelkron_boss" or m.mob_type == "sylvarok_boss" or m.mob_type == "prism_guardian" or m.is_ally:
					continue
				if m.global_position.distance_to(ppos) > 46.0:
					m.queue_free()

func _find_solid_surface_near(center: Vector3, min_r: float, max_r: float, avoid_light: bool) -> Vector3:
	var safe_min: float = maxf(min_r, 10.0)
	var safe_max: float = maxf(max_r, safe_min + 4.0)
	for _attempt in range(14):
		var ang: float = randf_range(0.0, TAU)
		var dist: float = randf_range(safe_min, safe_max)
		var tx: float = center.x + cos(ang) * dist
		var tz: float = center.z + sin(ang) * dist
		var probe := Vector3(tx, center.y, tz)
		if not world.is_chunk_ready(probe):
			continue
		var gy: float = world.get_ground_y(tx, tz)
		if gy <= float(VoxelWorld.WATER_LEVEL) + 0.5:
			continue
		if world.is_water_at(Vector3(tx, gy - 0.3, tz)):
			continue
		var candidate := Vector3(tx, gy, tz)
		if avoid_light and world.has_fire_near(candidate, 11.0):
			continue
		var gx: int = floori(tx)
		var giy: int = floori(gy)
		var gz: int = floori(tz)
		var floor_b: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, giy - 1, gz)))
		var air1: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, giy, gz)))
		var air2: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, giy + 1, gz)))
		if floor_b == VoxelWorld.B.BED or floor_b == VoxelWorld.B.WATER or floor_b == VoxelWorld.B.AIR or floor_b == VoxelWorld.B.LAVA:
			continue
		if air1 != VoxelWorld.B.AIR or air2 != VoxelWorld.B.AIR:
			continue
		return candidate
	return Vector3.ZERO

func _find_cave_spot_near(center: Vector3, min_r: float, max_r: float) -> Vector3:
	for _attempt in range(14):
		var ang: float = randf_range(0.0, TAU)
		var dist: float = randf_range(min_r, max_r)
		var gx: int = floori(center.x + cos(ang) * dist)
		var gz: int = floori(center.z + sin(ang) * dist)
		var probe := Vector3(float(gx), center.y, float(gz))
		if not world.is_chunk_ready(probe):
			continue
		for gy in range(4, 16):
			var fb: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, gy - 1, gz)))
			var a1: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, gy, gz)))
			var a2: int = VoxelWorld.un_a(world.get_voxel(Vector3i(gx, gy + 1, gz)))
			if (fb == VoxelWorld.B.STONE or fb == VoxelWorld.B.BEDROCK) and a1 == VoxelWorld.B.AIR and a2 == VoxelWorld.B.AIR:
				var pos := Vector3(float(gx) + 0.5, float(gy), float(gz) + 0.5)
				if not world.has_fire_near(pos, 10.0):
					return pos
	return Vector3.ZERO

func spawn_village_villagers(center: Vector3) -> void:
	if world == null:
		return
	var key := Vector2i(int(center.x), int(center.z))
	if _populated_villages.has(key):
		return
	_populated_villages[key] = true
	var offsets: Array = [
		Vector3(3.0, 0.0, 2.5),
		Vector3(-3.5, 0.0, 2.0),
		Vector3(2.5, 0.0, -4.0),
		Vector3(-3.0, 0.0, -3.5)
	]
	for off_raw in offsets:
		var off: Vector3 = off_raw
		_spawn("villager", center + off, center, true)

func _spawn(mtype: String, pos_in: Vector3, anchor: Vector3, force_spawn: bool = false, exact_y: bool = false) -> void:
	if world == null:
		return
	if not force_spawn and not world.is_chunk_ready(pos_in):
		return
	var gy: float = pos_in.y if exact_y else world.get_ground_y(pos_in.x, pos_in.z)
	if not exact_y and gy <= float(VoxelWorld.WATER_LEVEL):
		if not force_spawn:
			return
		gy = float(VoxelWorld.WATER_LEVEL + 1)
	var mob := VoxelMob.new()
	mob.mob_type = mtype
	mob.world_ref = world
	mob.sky_ref = sky
	mob.player_ref = player
	mob.herd_anchor = anchor
	add_child(mob)
	mob.global_position = Vector3(pos_in.x, gy + (0.2 if exact_y else 1.0), pos_in.z)

func spawn_prism_guardian(center: Vector3) -> void:
	if world == null:
		return
	var key := Vector2i(int(center.x), int(center.z))
	if _populated_dungeons.has(key):
		return
	_populated_dungeons[key] = true
	var mob := VoxelMob.new()
	mob.mob_type = "prism_guardian"
	mob.world_ref = world
	mob.sky_ref = sky
	mob.player_ref = player
	mob.herd_anchor = center
	add_child(mob)
	mob.global_position = Vector3(center.x, 9.5, center.z)

func spawn_crypt_resonants(center: Vector3) -> void:
	if world == null or GameState.creative_mode:
		return
	var key := Vector2i(int(center.x), int(center.z))
	if _populated_dungeons.has(key):
		return
	_populated_dungeons[key] = true
	var offsets: Array[Vector3] = [Vector3(-2.5, 0.0, 0.0), Vector3(2.5, 0.0, 1.5)]
	var types: Array[String] = ["umbrax", "quartz_sentinel"]
	for i in range(offsets.size()):
		var mob := VoxelMob.new()
		mob.mob_type = types[i]
		mob.world_ref = world
		mob.sky_ref = sky
		mob.player_ref = player
		mob.herd_anchor = center
		add_child(mob)
		mob.global_position = Vector3(center.x + offsets[i].x, 9.6, center.z + offsets[i].z)

func spawn_tvelkron_sanctuary_boss(center: Vector3) -> void:
	if world == null or GameState.creative_mode:
		return
	if Vector2(center.x, center.z).length() <= 120.0 or world.is_near_any_village(center, 60.0):
		return
	var key := Vector2i(int(center.x), int(center.z))
	if _populated_dungeons.has(key):
		return
	_populated_dungeons[key] = true
	_boss_spawned = true
	var mob := VoxelMob.new()
	mob.mob_type = "tvelkron_boss"
	mob.world_ref = world
	mob.sky_ref = sky
	mob.player_ref = player
	mob.herd_anchor = center
	add_child(mob)
	mob.global_position = Vector3(center.x, center.y + 1.2, center.z)
