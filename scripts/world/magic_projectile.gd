extends Node3D
class_name MagicProjectile

var world_ref: VoxelWorld = null
var shooter_is_player: bool = true
var kind: String = "prism_bolt" # "arrow", "prism_bolt", "boss_orb"
var velocity: Vector3 = Vector3.ZERO
var damage: float = 20.0
var gravity: float = 0.0
var _age: float = 0.0
var _max_age: float = 3.6
var _hit_radius: float = 0.72
var _mesh_node: MeshInstance3D = null

func setup(p_kind: String, p_origin: Vector3, p_dir: Vector3, p_speed: float, p_damage: float, p_world: VoxelWorld, p_from_player: bool) -> void:
	kind = p_kind
	world_ref = p_world
	shooter_is_player = p_from_player
	damage = p_damage
	var dir_n: Vector3 = p_dir.normalized() if p_dir.length() > 0.001 else Vector3.FORWARD
	velocity = dir_n * p_speed
	global_position = p_origin
	if kind == "arrow":
		gravity = 13.5
		_hit_radius = 0.65
		_max_age = 4.2
	elif kind == "boss_orb":
		gravity = 0.0
		_hit_radius = 0.92
		_max_age = 4.5
	else:
		gravity = 0.0
		_hit_radius = 0.80
		_max_age = 3.2
	_build_visual()

func _build_visual() -> void:
	_mesh_node = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if kind == "arrow":
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.07, 0.62)
		_mesh_node.mesh = bm
		mat.albedo_color = Color("#C8A26A")
		mat.roughness = 0.75
	elif kind == "boss_orb":
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.48
		_mesh_node.mesh = sm
		mat.albedo_color = Color("#FFAA32")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var light := OmniLight3D.new()
		light.light_color = Color("#FF9924")
		light.light_energy = 2.2
		light.omni_range = 7.0
		light.shadow_enabled = false
		add_child(light)
	else:
		var sm2 := SphereMesh.new()
		sm2.radius = 0.16
		sm2.height = 0.32
		_mesh_node.mesh = sm2
		mat.albedo_color = Color("#58FFF6")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var light2 := OmniLight3D.new()
		light2.light_color = Color("#6CEEFF")
		light2.light_energy = 2.4
		light2.omni_range = 8.0
		light2.shadow_enabled = false
		add_child(light2)
	_mesh_node.material_override = mat
	add_child(_mesh_node)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _max_age:
		queue_free()
		return

	if gravity > 0.0:
		velocity.y -= gravity * delta

	var step: Vector3 = velocity * delta
	global_position += step

	if _mesh_node != null:
		if kind == "arrow" and velocity.length() > 0.2:
			look_at(global_position + velocity.normalized(), Vector3.UP)
		else:
			_mesh_node.rotate_y(delta * 8.0)
			_mesh_node.rotate_x(delta * 5.0)

	# Colisión con bloques sólidos del mundo
	if world_ref != null:
		var cell := Vector3i(floori(global_position.x), floori(global_position.y), floori(global_position.z))
		var bid: int = VoxelWorld.un_a(world_ref.get_voxel(cell))
		if bid != VoxelWorld.B.AIR and bid != VoxelWorld.B.WATER:
			var pcol: Color = Color("#FFAA32") if kind == "boss_orb" else (Color("#58FFF6") if kind == "prism_bolt" else Color("#D8C6A0"))
			world_ref.spawn_block_particles(global_position, pcol, 6)
			queue_free()
			return

	# Impacto contra mobs o jugador
	if shooter_is_player:
		var hit_groups: Array[String] = ["hostile_mob", "passive_mob"]
		for grp in hit_groups:
			for n in get_tree().get_nodes_in_group(grp):
				if n is VoxelMob:
					var m := n as VoxelMob
					if m.state == VoxelMob.FSM.DEAD or m.is_ally:
						continue
					var m_center: Vector3 = m.global_position + Vector3(0.0, 1.0, 0.0)
					if global_position.distance_to(m_center) <= _hit_radius + 0.55:
						var push: Vector3 = velocity.normalized()
						push.y = 0.0
						m.take_damage(damage, push)
						if world_ref != null:
							var pcol2: Color = Color("#58FFF6") if kind == "prism_bolt" else Color("#FFE288")
							world_ref.spawn_block_particles(global_position, pcol2, 10)
						queue_free()
						return
	else:
		var pnode: Node = get_tree().get_first_node_in_group("player")
		if pnode is PlayerController:
			var pc := pnode as PlayerController
			var p_center: Vector3 = pc.global_position + Vector3(0.0, 1.0, 0.0)
			if global_position.distance_to(p_center) <= _hit_radius + 0.45:
				var push2: Vector3 = velocity.normalized()
				push2.y = 0.0
				pc.take_player_damage(damage, push2)
				if world_ref != null:
					world_ref.spawn_block_particles(global_position, Color("#FF8828"), 12)
				queue_free()
				return
