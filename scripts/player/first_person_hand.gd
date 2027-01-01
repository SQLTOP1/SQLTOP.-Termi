extends Node3D
class_name FirstPersonHand

var pivot: Node3D
var pickaxe_mesh: Node3D
var torch_mesh: Node3D
var block_mesh: MeshInstance3D
var block_mat: StandardMaterial3D
var hand_light: OmniLight3D
var torch_particles: CPUParticles3D

var bob_phase: float = 0.0
var swing_t: float = 0.0
var active_light_range: float = 0.0
var _base_pos := Vector3(0.42, -0.34, -0.58)
var _time: float = 0.0

func _ready() -> void:
	pivot = Node3D.new()
	pivot.position = _base_pos
	add_child(pivot)

	# 1. Pico 3D
	pickaxe_mesh = Node3D.new()
	_add_box(pickaxe_mesh, Vector3(0.05, 0.42, 0.05), Vector3(0, 0.05, 0), Color("#7A462B"))
	_add_box(pickaxe_mesh, Vector3(0.32, 0.06, 0.06), Vector3(0, 0.24, 0), Color("#7B8CA6"))
	_add_box(pickaxe_mesh, Vector3(0.06, 0.10, 0.06), Vector3(-0.15, 0.20, 0), Color("#63748C"))
	_add_box(pickaxe_mesh, Vector3(0.06, 0.10, 0.06), Vector3(0.15, 0.20, 0), Color("#63748C"))
	pickaxe_mesh.rotation_degrees = Vector3(-18, -22, 8)
	pivot.add_child(pickaxe_mesh)

	# 2. Antorcha / Linterna 3D + Particulas + OmniLight3D real
	torch_mesh = Node3D.new()
	_add_box(torch_mesh, Vector3(0.065, 0.36, 0.065), Vector3(0, 0.02, 0), Color("#7A462B"))
	var flame := _add_box(torch_mesh, Vector3(0.085, 0.10, 0.085), Vector3(0, 0.23, 0), Color("#F4B942"), true)
	flame.name = "FlameMesh"
	torch_mesh.rotation_degrees = Vector3(-12, -10, 10)
	pivot.add_child(torch_mesh)

	torch_particles = CPUParticles3D.new()
	torch_particles.position = Vector3(0, 0.28, 0)
	torch_particles.amount = 10
	torch_particles.lifetime = 0.55
	torch_particles.direction = Vector3(0, 1, 0)
	torch_particles.spread = 22.0
	torch_particles.initial_velocity_min = 0.35
	torch_particles.initial_velocity_max = 0.7
	torch_particles.gravity = Vector3(0, 0.2, 0)
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.025, 0.025, 0.025)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color("#FFD466")
	pmesh.material = pmat
	torch_particles.mesh = pmesh
	torch_mesh.add_child(torch_particles)

	hand_light = OmniLight3D.new()
	hand_light.position = Vector3(0, 0.3, -0.1)
	hand_light.shadow_enabled = false # 60 FPS garantizados en Android
	hand_light.omni_attenuation = 1.4
	pivot.add_child(hand_light)

	# 3. Bloque 3D en mano
	block_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.22, 0.22)
	block_mesh.mesh = bm
	block_mat = StandardMaterial3D.new()
	block_mat.roughness = 0.85
	block_mesh.material_override = block_mat
	block_mesh.rotation_degrees = Vector3(12, 28, -8)
	pivot.add_child(block_mesh)

	set_held_item("pickaxe", Color("#7B8CA6"))

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, unshaded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func set_held_item(kind: String, col: Color) -> void:
	pickaxe_mesh.visible = (kind == "pickaxe")
	torch_mesh.visible = (kind == "torch" or kind == "lantern")
	block_mesh.visible = (kind == "block" or kind == "food")

	if kind == "torch":
		hand_light.visible = true
		hand_light.light_color = Color("#F4B942")
		hand_light.omni_range = 12.0
		hand_light.light_energy = 1.9
		active_light_range = 12.0
		torch_particles.emitting = true
	elif kind == "lantern":
		hand_light.visible = true
		hand_light.light_color = Color("#2EC4B6")
		hand_light.omni_range = 16.0
		hand_light.light_energy = 2.2
		active_light_range = 16.0
		torch_particles.emitting = true
	else:
		hand_light.visible = false
		active_light_range = 0.0
		torch_particles.emitting = false

	if kind == "block":
		block_mesh.scale = Vector3.ONE
		block_mat.albedo_color = col
	elif kind == "food":
		block_mesh.scale = Vector3(0.75, 0.55, 0.75)
		block_mat.albedo_color = col

func trigger_swing() -> void:
	swing_t = 1.0

func update_hand(delta: float, move_speed: float, on_floor: bool) -> void:
	_time += delta
	if on_floor and move_speed > 0.3:
		bob_phase += delta * move_speed * 2.1
	swing_t = maxf(0.0, swing_t - delta * 5.2)

	var bob_x := cos(bob_phase) * 0.025
	var bob_y := absf(sin(bob_phase)) * 0.032
	var swing_sin := sin(swing_t * PI)

	pivot.position = _base_pos + Vector3(bob_x, -bob_y - swing_sin * 0.08, -swing_sin * 0.14)
	pivot.rotation_degrees = Vector3(-swing_sin * 42.0, swing_sin * 16.0, 0.0)

	if hand_light.visible and active_light_range < 14.0:
		hand_light.light_energy = 1.9 + sin(_time * 11.0) * 0.14 + cos(_time * 17.0) * 0.06
