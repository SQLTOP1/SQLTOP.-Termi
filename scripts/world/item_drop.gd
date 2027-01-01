extends Node3D
class_name ItemDrop

var item_id: int = 3
var item_qty: int = 1
var world: VoxelWorld = null
var player: PlayerController = null

var _vel: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _visual: MeshInstance3D = null
var _grounded_y: float = 0.0

func setup(p_id: int, p_qty: int, p_world: VoxelWorld, p_player: PlayerController, spawn_pos: Vector3) -> void:
	item_id = p_id
	item_qty = p_qty
	world = p_world
	player = p_player
	global_position = spawn_pos
	var ang: float = randf_range(0.0, TAU)
	var spd: float = randf_range(1.2, 2.4)
	_vel = Vector3(cos(ang) * spd, randf_range(3.6, 5.0), sin(ang) * spd)
	_build_visual()

func _build_visual() -> void:
	_visual = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TexFactory.get_item_icon(item_id)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.78

	if (item_id >= 1 and item_id <= 22) or (item_id >= 90 and item_id <= 96):
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.28, 0.28)
		_visual.mesh = bm
	else:
		var qm := BoxMesh.new()
		qm.size = Vector3(0.32, 0.32, 0.07)
		_visual.mesh = qm
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	if item_id == 8 or item_id == 55 or item_id == 56 or item_id == 29 or item_id == 94:
		mat.emission_enabled = true
		mat.emission = TexFactory.get_item_color(item_id)
		mat.emission_energy_multiplier = 0.45

	_visual.material_override = mat
	add_child(_visual)

func _process(delta: float) -> void:
	_age += delta
	if _age > 80.0:
		queue_free()
		return

	if _visual != null:
		_visual.rotate_y(delta * 2.4)
		_visual.position.y = 0.22 + sin(_age * 3.8) * 0.06

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController

	# Recolección magnética por jugador (< 2.2 bloques) o Gato Naranja Compañero (< 3.0 bloques)
	if player != null and is_instance_valid(player) and _age > 0.28:
		var target: Vector3 = player.global_position + Vector3(0.0, 0.85, 0.0)
		var diff: Vector3 = target - global_position
		var dist: float = diff.length()
		var cat_pull: bool = false
		var cat_node: Node3D = get_tree().get_first_node_in_group("companion_cat") as Node3D
		if cat_node != null and is_instance_valid(cat_node):
			if cat_node.global_position.distance_to(global_position) < 3.0:
				cat_pull = true

		if dist < 2.2 or cat_pull:
			var pull: float = lerpf(11.5, 6.0, clampf(dist / 3.0, 0.0, 1.0))
			global_position += diff.normalized() * pull * delta
			if dist < 0.65 or (cat_pull and dist < 2.4):
				player.add_item(item_id, item_qty)
				GameState.play_sfx("pop")
				queue_free()
				return

	_vel.y -= 16.0 * delta
	global_position += _vel * delta
	_vel.x = lerpf(_vel.x, 0.0, minf(1.0, delta * 3.8))
	_vel.z = lerpf(_vel.z, 0.0, minf(1.0, delta * 3.8))

	_grounded_y = world.get_ground_y(global_position.x, global_position.z) if world != null else 4.0
	if global_position.y < _grounded_y:
		global_position.y = _grounded_y
		if absf(_vel.y) > 1.2:
			_vel.y = -_vel.y * 0.36
		else:
			_vel.y = 0.0
