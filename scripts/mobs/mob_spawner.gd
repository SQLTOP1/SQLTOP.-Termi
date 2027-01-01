extends Node3D
class_name MobSpawner

var world: VoxelWorld = null
var sky: SkyController = null
var player: PlayerController = null

func spawn_initial_ecosystem(center: Vector3) -> void:
	if world == null:
		return
	# Garantizar 16+ animales vivos alrededor del jugador desde el primer segundo
	_spawn("orange_cat", center + Vector3(2.5, 0.0, 2.5)) # Tu fiel gato naranja aliado al lado
	var herd: Array[String] = [
		"deer", "deer", "deer", "deer", "deer",
		"sheep", "sheep", "sheep", "sheep",
		"bird", "bird", "bird", "bird",
		"fox", "fox", "fox"
	]
	for i in range(herd.size()):
		var ang: float = (float(i) / float(herd.size())) * TAU + randf_range(-0.2, 0.2)
		var r: float = randf_range(7.0, 22.0)
		var pos: Vector3 = center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		_spawn(herd[i], pos)

	# 2 Acechadores nocturnos a media distancia + 1 Jefe de Bioma en su claro
	_spawn("ashstalker", center + Vector3(26.0, 0.0, 18.0))
	_spawn("ashstalker", center + Vector3(-24.0, 0.0, -20.0))
	_spawn("sylvarok_boss", center + Vector3(32.0, 0.0, -26.0))

func _spawn(mtype: String, xz_pos: Vector3) -> void:
	if world == null:
		return
	var mob := VoxelMob.new()
	mob.mob_type = mtype
	mob.sky_ref = sky
	mob.player_ref = player
	var gy: float = world.get_ground_y(xz_pos.x, xz_pos.z)
	if gy <= float(VoxelWorld.WATER_LEVEL + 1):
		gy = float(VoxelWorld.WATER_LEVEL + 2)
	add_child(mob)
	mob.global_position = Vector3(xz_pos.x, gy + 0.3, xz_pos.z)
