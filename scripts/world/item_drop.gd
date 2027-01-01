extends Node3D
class_name ItemDrop

var item_id: int = 3
var item_qty: int = 1
var world: VoxelWorld = null
var player: PlayerController = null

var _vel: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _visual: MeshInstance3D = null
var _grounded_y: float = 2.0

func _ready() -> void:
	add_to_group("item_drop")

func setup(p_id: int, p_qty: int, p_world: VoxelWorld, p_player: PlayerController, spawn_pos: Vector3) -> void:
	item_id = p_id
	item_qty = p_qty
	world = p_world
	player = p_player
	global_position = spawn_pos
	var ang: float = randf_range(0.0, TAU)
	var spd: float = randf_range(1.1, 2.2)
	_vel = Vector3(cos(ang) * spd, randf_range(3.4, 4.8), sin(ang) * spd)
	_build_visual()

func _item_to_atlas_block(iid: int) -> int:
	if iid >= 1 and iid <= 11 and iid != 8:
		return iid
	if iid == 53: return VoxelWorld.B.GLASS
	if iid == 90: return VoxelWorld.B.CRAFT_TABLE
	if iid == 91: return VoxelWorld.B.FURNACE
	if iid == 92: return VoxelWorld.B.CHEST
	if iid == 93: return VoxelWorld.B.BED
	if iid == 94: return VoxelWorld.B.LANTERN_BLK
	if iid == 95: return VoxelWorld.B.CHAIR
	if iid == 96: return VoxelWorld.B.TABLE
	if iid == 109: return VoxelWorld.B.BOOKSHELF
	return 0

func _build_visual() -> void:
	_visual = MeshInstance3D.new()
	var atlas_bid: int = _item_to_atlas_block(item_id)

	if atlas_bid > 0:
		# Minicubo 3D visible (escala 0.38) con recorte UV exacto de la textura real del bloque
		_visual.mesh = TexFactory.get_drop_block_mesh(atlas_bid)
		_visual.material_override = TexFactory.get_shared_atlas_material()
		_visual.scale = Vector3(1.42, 1.42, 1.42)
	elif (item_id >= 30 and item_id <= 40) or item_id == 8:
		# Pepita / mineral crudo 3D reconocible con brillo metálico/cristal
		_visual.mesh = TexFactory.get_drop_nugget_mesh()
		_visual.material_override = TexFactory.get_drop_nugget_mat(item_id)
		_visual.scale = Vector3(1.38, 1.38, 1.38)
	else:
		# Ítems planos 3D (escala 0.38 bien visible en pantalla móvil)
		var qm := BoxMesh.new()
		qm.size = Vector3(0.38, 0.38, 0.065)
		_visual.mesh = qm
		_visual.material_override = TexFactory.get_drop_flat_mat(item_id)

	add_child(_visual)

func _process(delta: float) -> void:
	_age += delta
	if _age > 75.0:
		queue_free()
		return

	if _visual != null:
		_visual.rotate_y(delta * 2.8)
		_visual.position.y = 0.28 + sin(_age * 4.2) * 0.08

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController

	# Recolección magnética por jugador (< 2.4 bloques) o Tomate (< 3.2 bloques)
	if player != null and is_instance_valid(player) and _age > 0.26:
		var target: Vector3 = player.global_position + Vector3(0.0, 0.85, 0.0)
		var diff: Vector3 = target - global_position
		var dist: float = diff.length()
		var cat_pull: bool = false
		var cat_node: Node3D = get_tree().get_first_node_in_group("companion_cat") as Node3D
		if cat_node != null and is_instance_valid(cat_node):
			if cat_node.global_position.distance_to(global_position) < 3.2:
				cat_pull = true

		if dist < 2.8 or cat_pull:
			var pull: float = lerpf(13.5, 6.8, clampf(dist / 3.4, 0.0, 1.0))
			global_position += diff.normalized() * pull * delta
			if dist < 0.70 or (cat_pull and dist < 2.5):
				player.add_item(item_id, item_qty)
				GameState.play_sfx("pop")
				queue_free()
				return

	_vel.y -= 16.0 * delta
	global_position += _vel * delta
	_vel.x = lerpf(_vel.x, 0.0, minf(1.0, delta * 3.8))
	_vel.z = lerpf(_vel.z, 0.0, minf(1.0, delta * 3.8))

	_grounded_y = maxf(2.0, world.get_ground_y(global_position.x, global_position.z) if world != null else 2.0)
	if global_position.y < _grounded_y:
		global_position.y = _grounded_y
		if absf(_vel.y) > 1.2:
			_vel.y = -_vel.y * 0.36
		else:
			_vel.y = 0.0
