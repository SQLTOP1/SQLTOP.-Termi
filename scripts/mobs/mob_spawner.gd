extends Node3D
class_name MobSpawner

var world: VoxelWorld = null
var sky: SkyController = null
var player: PlayerController = null
var _populated_villages: Dictionary = {}
var _populated_dungeons: Dictionary = {}
var _spawn_timer: float = 1.6
var _boss_spawned: bool = false

const PASSIVE_POOL: Array[String] = ["sheep", "cow", "pig", "chicken", "deer", "fox"]
const HOSTILE_POOL: Array[String] = ["ashstalker", "skeleton"]
const MAX_PASSIVE := 14
const MAX_HOSTILE := 5

func spawn_initial_ecosystem(center: Vector3) -> void:
	if world == null:
		return
	# Fiel gato naranja compañero Tomate justo al lado del jugador (chunk ya cargado)
	_spawn("orange_cat", center + Vector3(2.2, 0.0, 2.2), center, true)

	# Primeros animales visibles inmediatamente en el chunk inicial cargado
	_spawn("sheep", center + Vector3(-4.2, 0.0, 3.6), center, true)
	_spawn("cow", center + Vector3(4.8, 0.0, -3.5), center, true)
	_spawn("chicken", center + Vector3(-3.2, 0.0, -4.0), center, true)

func _process(delta: float) -> void:
	if world == null or player == null or not is_instance_valid(player):
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = 2.6

	var ppos: Vector3 = player.global_position
	_cleanup_distant_mobs(ppos)

	var is_night: bool = sky.is_night() if sky != null else false

	# Mantener abundantes animales pasivos visibles en chunks sólidos cargados
	var passive_cnt: int = get_tree().get_nodes_in_group("passive_mob").size()
	if passive_cnt < MAX_PASSIVE:
		var to_add: int = mini(3, MAX_PASSIVE - passive_cnt)
		for _i in range(to_add):
			var mtype: String = PASSIVE_POOL[randi() % PASSIVE_POOL.size()]
			var pos: Vector3 = _find_solid_surface_near(ppos, 8.0, 25.0)
			if pos != Vector3.ZERO:
				_spawn(mtype, pos, pos, false)

	# Enemigos nocturnos 100% visibles SOLO sobre suelo sólido cargado
	if is_night and not GameState.creative_mode:
		var hostile_cnt: int = get_tree().get_nodes_in_group("hostile_mob").size()
		if hostile_cnt < MAX_HOSTILE:
			var htype: String = HOSTILE_POOL[randi() % HOSTILE_POOL.size()]
			var hpos: Vector3 = _find_solid_surface_near(ppos, 13.0, 24.0)
			if hpos != Vector3.ZERO:
				_spawn(htype, hpos, hpos, false)

	# Jefe Sylvarok una vez que exista terreno cargado a media distancia
	if not _boss_spawned and not GameState.creative_mode:
		var bpos: Vector3 = _find_solid_surface_near(ppos, 22.0, 32.0)
		if bpos != Vector3.ZERO:
			_boss_spawned = true
			_spawn("sylvarok_boss", bpos, bpos, false)

func _cleanup_distant_mobs(ppos: Vector3) -> void:
	for grp in ["passive_mob", "hostile_mob"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is VoxelMob:
				var m := n as VoxelMob
				if m.mob_type == "sylvarok_boss" or m.mob_type == "prism_guardian" or m.is_ally:
					continue
				if m.global_position.distance_to(ppos) > 48.0:
					m.queue_free()

func _find_solid_surface_near(center: Vector3, min_r: float, max_r: float) -> Vector3:
	for _attempt in range(10):
		var ang: float = randf_range(0.0, TAU)
		var dist: float = randf_range(min_r, max_r)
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
		return Vector3(tx, gy, tz)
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

func _spawn(mtype: String, xz_pos: Vector3, anchor: Vector3, force_spawn: bool = false) -> void:
	if world == null:
		return
	if not force_spawn and not world.is_chunk_ready(xz_pos):
		return
	var gy: float = world.get_ground_y(xz_pos.x, xz_pos.z)
	if gy <= float(VoxelWorld.WATER_LEVEL):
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
	mob.global_position = Vector3(xz_pos.x, gy + 1.0, xz_pos.z)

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
