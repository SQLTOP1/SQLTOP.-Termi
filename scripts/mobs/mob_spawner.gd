extends Node3D
class_name MobSpawner

var world: VoxelWorld = null
var sky: SkyController = null
var player: PlayerController = null
var _populated_villages: Dictionary = {}

func spawn_initial_ecosystem(center: Vector3) -> void:
	if world == null:
		return
	# Fiel gato naranja compañero al lado del jugador
	_spawn("orange_cat", center + Vector3(2.6, 0.0, 2.6), center)

	# Manadas naturales de animales pixel-art pastando en grupos
	var deer_anchor: Vector3 = center + Vector3(11.0, 0.0, 8.0)
	for i in range(4):
		_spawn("deer", deer_anchor + Vector3(randf_range(-3.5, 3.5), 0.0, randf_range(-3.5, 3.5)), deer_anchor)

	var sheep_anchor: Vector3 = center + Vector3(-11.0, 0.0, 9.0)
	for i in range(4):
		_spawn("sheep", sheep_anchor + Vector3(randf_range(-3.5, 3.5), 0.0, randf_range(-3.5, 3.5)), sheep_anchor)

	var fox_anchor: Vector3 = center + Vector3(9.0, 0.0, -12.0)
	for i in range(3):
		_spawn("fox", fox_anchor + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)), fox_anchor)

	var bird_anchor: Vector3 = center + Vector3(-8.0, 0.0, -10.0)
	for i in range(3):
		_spawn("bird", bird_anchor + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)), bird_anchor)

	# Enemigos nocturnos y Jefe de Bioma
	_spawn("ashstalker", center + Vector3(24.0, 0.0, 16.0), center + Vector3(24.0, 0.0, 16.0))
	_spawn("ashstalker", center + Vector3(-22.0, 0.0, -18.0), center + Vector3(-22.0, 0.0, -18.0))
	_spawn("sylvarok_boss", center + Vector3(30.0, 0.0, -24.0), center + Vector3(30.0, 0.0, -24.0))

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
		_spawn("villager", center + off, center)

func _spawn(mtype: String, xz_pos: Vector3, anchor: Vector3) -> void:
	if world == null:
		return
	var mob := VoxelMob.new()
	mob.mob_type = mtype
	mob.world_ref = world
	mob.sky_ref = sky
	mob.player_ref = player
	mob.herd_anchor = anchor
	var gy: float = world.get_ground_y(xz_pos.x, xz_pos.z)
	if gy <= float(VoxelWorld.WATER_LEVEL + 1):
		gy = float(VoxelWorld.WATER_LEVEL + 2)
	add_child(mob)
	mob.global_position = Vector3(xz_pos.x, gy + 0.3, xz_pos.z)
