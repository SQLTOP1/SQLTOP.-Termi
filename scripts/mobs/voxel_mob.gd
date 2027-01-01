extends CharacterBody3D
class_name VoxelMob

enum FSM { IDLE, PATROL, ALERT, CHASE, ATTACK, FLEE }

@export var mob_type: String = "deer" # deer, sheep, bird, fox, orange_cat, ashstalker, sylvarok_boss
var sky_ref: SkyController
var player_ref: PlayerController

var hp: float = 50.0
var max_hp: float = 50.0
var move_speed: float = 2.4
var is_hostile: bool = false
var is_ally: bool = false

var state: FSM = FSM.IDLE
var _timer: float = 2.0
var _walk_phase: float = 0.0
var _hurt_t: float = 0.0
var _atk_cd: float = 0.0
var _wander_angle: float = 0.0

var visual_root: Node3D
var head_node: Node3D
var limbs: Array[Node3D] = []
var body_mats: Array[StandardMaterial3D] = []
var base_colors: Array[Color] = []

const GRAVITY := 24.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	if mob_type == "sylvarok_boss":
		cap.radius = 0.72; cap.height = 3.2
		max_hp = 260.0; move_speed = 2.8; is_hostile = true
	elif mob_type == "ashstalker":
		cap.radius = 0.36; cap.height = 1.85
		max_hp = 90.0; move_speed = 3.6; is_hostile = true
	elif mob_type == "orange_cat":
		cap.radius = 0.28; cap.height = 0.72
		max_hp = 80.0; move_speed = 4.2; is_ally = true
	elif mob_type == "bird":
		cap.radius = 0.22; cap.height = 0.55
		max_hp = 24.0; move_speed = 2.2
	elif mob_type == "fox":
		cap.radius = 0.30; cap.height = 0.75
		max_hp = 40.0; move_speed = 3.8
	elif mob_type == "sheep":
		cap.radius = 0.40; cap.height = 1.05
		max_hp = 50.0; move_speed = 1.9
	else: # deer
		cap.radius = 0.42; cap.height = 1.35
		max_hp = 60.0; move_speed = 2.6

	hp = max_hp
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)

	visual_root = Node3D.new()
	add_child(visual_root)

	# Sombra de contacto suave bajo el mob
	var shadow := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = cap.radius * 1.05
	cyl.bottom_radius = cap.radius * 1.05
	cyl.height = 0.02
	shadow.mesh = cyl
	shadow.position = Vector3(0, 0.02, 0)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.05, 0.06, 0.1, 0.36)
	shadow.material_override = smat
	add_child(shadow)

	# Carga automática de modelo .glb de Blockbench si existe en res://assets/models/
	var glb_path := "res://assets/models/%s.glb" % mob_type
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed:
			visual_root.add_child(packed.instantiate())
			return

	_build_articulated_voxel_rig()

func _part(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, top_pivot: bool = false) -> Node3D:
	var piv := Node3D.new()
	piv.position = pos + (Vector3(0, sz.y * 0.5, 0) if top_pivot else Vector3.ZERO)
	parent.add_child(piv)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = Vector3(0, -sz.y * 0.5, 0) if top_pivot else Vector3.ZERO
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.85
	mi.material_override = mat
	piv.add_child(mi)
	body_mats.append(mat)
	base_colors.append(col)
	return piv

func _build_articulated_voxel_rig() -> void:
	match mob_type:
		"deer":
			var fur := Color("#B0764C"); var dark := Color("#6E442A"); var antler := Color("#DCD0B8")
			_part(visual_root, Vector3(0.54, 0.46, 0.92), Vector3(0, 0.72, 0), fur)
			head_node = _part(visual_root, Vector3(0.36, 0.34, 0.42), Vector3(0, 1.05, 0.48), fur)
			_part(head_node, Vector3(0.20, 0.16, 0.18), Vector3(0, -0.05, 0.24), Color("#D8B898"))
			_part(head_node, Vector3(0.06, 0.06, 0.05), Vector3(-0.14, 0.05, 0.19), Color("#14182E"))
			_part(head_node, Vector3(0.06, 0.06, 0.05), Vector3( 0.14, 0.05, 0.19), Color("#14182E"))
			_part(head_node, Vector3(0.06, 0.24, 0.06), Vector3(-0.12, 0.24, -0.02), antler)
			_part(head_node, Vector3(0.06, 0.24, 0.06), Vector3( 0.12, 0.24, -0.02), antler)
			_part(visual_root, Vector3(0.14, 0.14, 0.18), Vector3(0, 0.82, -0.50), Color("#F2E9DC"))
			limbs.append(_part(visual_root, Vector3(0.14, 0.56, 0.14), Vector3(-0.18, 0.28,  0.30), dark, true))
			limbs.append(_part(visual_root, Vector3(0.14, 0.56, 0.14), Vector3( 0.18, 0.28,  0.30), dark, true))
			limbs.append(_part(visual_root, Vector3(0.14, 0.56, 0.14), Vector3(-0.18, 0.28, -0.30), dark, true))
			limbs.append(_part(visual_root, Vector3(0.14, 0.56, 0.14), Vector3( 0.18, 0.28, -0.30), dark, true))
		"sheep":
			var wool := Color("#F0ECE1"); var face := Color("#C9B29B")
			_part(visual_root, Vector3(0.68, 0.54, 0.86), Vector3(0, 0.58, 0), wool)
			head_node = _part(visual_root, Vector3(0.36, 0.34, 0.38), Vector3(0, 0.76, 0.48), face)
			_part(head_node, Vector3(0.38, 0.14, 0.34), Vector3(0, 0.18, -0.02), wool)
			_part(head_node, Vector3(0.06, 0.06, 0.04), Vector3(-0.12, 0.03, 0.19), Color("#14182E"))
			_part(head_node, Vector3(0.06, 0.06, 0.04), Vector3( 0.12, 0.03, 0.19), Color("#14182E"))
			limbs.append(_part(visual_root, Vector3(0.15, 0.36, 0.15), Vector3(-0.20, 0.18,  0.26), face, true))
			limbs.append(_part(visual_root, Vector3(0.15, 0.36, 0.15), Vector3( 0.20, 0.18,  0.26), face, true))
			limbs.append(_part(visual_root, Vector3(0.15, 0.36, 0.15), Vector3(-0.20, 0.18, -0.26), face, true))
			limbs.append(_part(visual_root, Vector3(0.15, 0.36, 0.15), Vector3( 0.20, 0.18, -0.26), face, true))
		"bird":
			var feather := Color("#F4EFE6"); var beak := Color("#F4B942")
			_part(visual_root, Vector3(0.34, 0.28, 0.44), Vector3(0, 0.30, 0), feather)
			head_node = _part(visual_root, Vector3(0.22, 0.24, 0.22), Vector3(0, 0.48, 0.22), feather)
			_part(head_node, Vector3(0.10, 0.07, 0.12), Vector3(0, -0.02, 0.15), beak)
			_part(head_node, Vector3(0.05, 0.09, 0.14), Vector3(0, 0.14, 0.02), Color("#D64550"))
			limbs.append(_part(visual_root, Vector3(0.06, 0.20, 0.28), Vector3(-0.20, 0.32, 0), Color("#E2D9C8"), true))
			limbs.append(_part(visual_root, Vector3(0.06, 0.20, 0.28), Vector3( 0.20, 0.32, 0), Color("#E2D9C8"), true))
			limbs.append(_part(visual_root, Vector3(0.06, 0.18, 0.06), Vector3(-0.08, 0.09, 0), beak, true))
			limbs.append(_part(visual_root, Vector3(0.06, 0.18, 0.06), Vector3( 0.08, 0.09, 0), beak, true))
		"fox":
			var orange := Color("#D96B2B"); var tip := Color("#F4EFE6")
			_part(visual_root, Vector3(0.40, 0.32, 0.72), Vector3(0, 0.40, 0), orange)
			head_node = _part(visual_root, Vector3(0.34, 0.28, 0.34), Vector3(0, 0.50, 0.42), orange)
			_part(head_node, Vector3(0.16, 0.12, 0.18), Vector3(0, -0.06, 0.22), tip)
			_part(head_node, Vector3(0.08, 0.14, 0.06), Vector3(-0.12, 0.18, -0.04), Color("#3A241A"))
			_part(head_node, Vector3(0.08, 0.14, 0.06), Vector3( 0.12, 0.18, -0.04), Color("#3A241A"))
			_part(visual_root, Vector3(0.20, 0.18, 0.44), Vector3(0, 0.38, -0.52), orange)
			_part(visual_root, Vector3(0.18, 0.16, 0.16), Vector3(0, 0.38, -0.74), tip)
			limbs.append(_part(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(-0.13, 0.14,  0.24), Color("#3A241A"), true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.28, 0.10), Vector3( 0.13, 0.14,  0.24), Color("#3A241A"), true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.28, 0.10), Vector3(-0.13, 0.14, -0.24), Color("#3A241A"), true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.28, 0.10), Vector3( 0.13, 0.14, -0.24), Color("#3A241A"), true))
		"orange_cat":
			# Compañero aliado: Gato naranja voxel articulado
			var cat := Color("#E88B38"); var cream := Color("#F7DEC0")
			_part(visual_root, Vector3(0.36, 0.28, 0.64), Vector3(0, 0.34, 0), cat)
			head_node = _part(visual_root, Vector3(0.32, 0.28, 0.30), Vector3(0, 0.46, 0.36), cat)
			_part(head_node, Vector3(0.16, 0.10, 0.08), Vector3(0, -0.05, 0.16), cream)
			_part(head_node, Vector3(0.08, 0.11, 0.06), Vector3(-0.11, 0.17, 0.0), cat)
			_part(head_node, Vector3(0.08, 0.11, 0.06), Vector3( 0.11, 0.17, 0.0), cat)
			_part(head_node, Vector3(0.06, 0.06, 0.04), Vector3(-0.09, 0.02, 0.15), Color("#2EC4B6"))
			_part(head_node, Vector3(0.06, 0.06, 0.04), Vector3( 0.09, 0.02, 0.15), Color("#2EC4B6"))
			_part(visual_root, Vector3(0.08, 0.34, 0.08), Vector3(0, 0.50, -0.34), cat)
			limbs.append(_part(visual_root, Vector3(0.10, 0.24, 0.10), Vector3(-0.12, 0.12,  0.22), cream, true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.24, 0.10), Vector3( 0.12, 0.12,  0.22), cream, true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.24, 0.10), Vector3(-0.12, 0.12, -0.22), cream, true))
			limbs.append(_part(visual_root, Vector3(0.10, 0.24, 0.10), Vector3( 0.12, 0.12, -0.22), cream, true))
		"sylvarok_boss":
			var bark := Color("#4B3629"); var moss := Color("#4E8E46"); var core := Color("#F4B942")
			_part(visual_root, Vector3(1.25, 1.35, 0.85), Vector3(0, 1.75, 0), bark)
			_part(visual_root, Vector3(0.42, 0.48, 0.12), Vector3(0, 1.78, 0.44), core)
			_part(visual_root, Vector3(1.35, 0.34, 0.92), Vector3(0, 2.48, 0), moss)
			head_node = _part(visual_root, Vector3(0.74, 0.66, 0.72), Vector3(0, 2.86, 0.12), bark)
			_part(head_node, Vector3(0.16, 0.10, 0.06), Vector3(-0.18, 0.06, 0.37), core)
			_part(head_node, Vector3(0.16, 0.10, 0.06), Vector3( 0.18, 0.06, 0.37), core)
			limbs.append(_part(visual_root, Vector3(0.36, 1.20, 0.38), Vector3(-0.36, 0.60, 0), bark, true))
			limbs.append(_part(visual_root, Vector3(0.36, 1.20, 0.38), Vector3( 0.36, 0.60, 0), bark, true))
			limbs.append(_part(visual_root, Vector3(0.34, 1.35, 0.34), Vector3(-0.82, 1.72, 0), bark, true))
			limbs.append(_part(visual_root, Vector3(0.34, 1.35, 0.34), Vector3( 0.82, 1.72, 0), bark, true))
		_: # ashstalker (hostil nocturno sólido y amenazante)
			var basalt := Color("#262B3A"); var ember := Color("#F48C28")
			_part(visual_root, Vector3(0.56, 0.68, 0.34), Vector3(0, 1.08, 0), basalt)
			_part(visual_root, Vector3(0.20, 0.28, 0.06), Vector3(0, 1.10, 0.18), ember)
			head_node = _part(visual_root, Vector3(0.42, 0.40, 0.42), Vector3(0, 1.62, 0.04), basalt)
			_part(head_node, Vector3(0.10, 0.07, 0.05), Vector3(-0.11, 0.04, 0.21), Color("#FFD04A"))
			_part(head_node, Vector3(0.10, 0.07, 0.05), Vector3( 0.11, 0.04, 0.21), Color("#FFD04A"))
			limbs.append(_part(visual_root, Vector3(0.20, 0.74, 0.22), Vector3(-0.16, 0.37, 0), basalt, true))
			limbs.append(_part(visual_root, Vector3(0.20, 0.74, 0.22), Vector3( 0.16, 0.37, 0), basalt, true))
			limbs.append(_part(visual_root, Vector3(0.18, 0.72, 0.18), Vector3(-0.38, 1.04, 0), basalt, true))
			limbs.append(_part(visual_root, Vector3(0.18, 0.72, 0.18), Vector3( 0.38, 1.04, 0), basalt, true))

func take_damage(amt: float, push_dir: Vector3) -> void:
	hp -= amt
	_hurt_t = 0.26
	velocity.x = push_dir.x * 6.5
	velocity.z = push_dir.z * 6.5
	velocity.y = 4.6
	GameState.play_tone(145.0, 68.0, 0.12, 0.20)
	if not is_hostile and not is_ally:
		state = FSM.FLEE
		_timer = 4.5
	if hp <= 0.0:
		if player_ref:
			if mob_type in ["deer", "sheep", "bird"]:
				player_ref.add_item(23, 2) # Suelta carne/comida
			elif mob_type == "ashstalker":
				player_ref.add_item(VoxelWorld.B.PRISM, 2)
			elif mob_type == "sylvarok_boss":
				player_ref.add_item(22, 1) # Linterna Prisma
				player_ref.emit_signal("notify_corner", "¡Sylvarok derrotado! +Linterna Prisma")
		queue_free()

func _physics_process(delta: float) -> void:
	if player_ref == null:
		player_ref = get_tree().get_first_node_in_group("player") as PlayerController
		return

	_hurt_t = maxf(0.0, _hurt_t - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_timer -= delta

	# Destello rojo al recibir daño
	for i in range(body_mats.size()):
		body_mats[i].albedo_color = Color("#F04444") if _hurt_t > 0.0 else base_colors[i]

	var to_p := player_ref.global_position - global_position
	var flat_to_p := Vector3(to_p.x, 0.0, to_p.z)
	var dist := flat_to_p.length() + 0.0001
	var is_night := sky_ref.is_night() if sky_ref else false
	var light_r := player_ref.get_hand_light_range()

	var wish_dir := Vector3.ZERO
	var spd := 0.0

	if is_ally:
		# Gato naranja compañero: sigue al jugador y alerta de hostiles
		if dist > 3.6 and dist < 32.0:
			state = FSM.CHASE
			wish_dir = flat_to_p / dist
			spd = minf(move_speed, dist * 0.9)
		else:
			state = FSM.IDLE
	elif is_hostile:
		var feared_by_light := (mob_type == "ashstalker" and light_r > 1.0 and dist < light_r * 0.8)
		var atk_r := 3.0 if mob_type == "sylvarok_boss" else 2.1
		if feared_by_light:
			state = FSM.FLEE
			wish_dir = -flat_to_p / dist
			spd = move_speed * 1.2
		elif dist <= atk_r and (is_night or mob_type == "sylvarok_boss" or _hurt_t > 0.0):
			state = FSM.ATTACK
			if _atk_cd <= 0.0:
				_atk_cd = 1.4
				player_ref.take_player_damage(20.0 if mob_type == "sylvarok_boss" else 12.0, flat_to_p / dist)
		elif dist < 20.0 and (is_night or mob_type == "sylvarok_boss"):
			state = FSM.CHASE
			wish_dir = flat_to_p / dist
			spd = move_speed
		else:
			_tick_wander()
			if state == FSM.PATROL:
				wish_dir = Vector3(sin(_wander_angle), 0, cos(_wander_angle))
				spd = move_speed * 0.55
	else:
		if state == FSM.FLEE:
			wish_dir = -flat_to_p / dist
			spd = move_speed * 1.5
			if _timer <= 0.0:
				state = FSM.IDLE; _timer = 2.5
		else:
			_tick_wander()
			if state == FSM.PATROL:
				wish_dir = Vector3(sin(_wander_angle), 0, cos(_wander_angle))
				spd = move_speed * 0.72

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	velocity.x = lerpf(velocity.x, wish_dir.x * spd, minf(1.0, 9.0 * delta))
	velocity.z = lerpf(velocity.z, wish_dir.z * spd, minf(1.0, 9.0 * delta))
	move_and_slide()

	# Subir escalones de 1 bloque y rodear troncos (prohibido atravesar árboles o flotar)
	if is_on_floor() and is_on_wall() and wish_dir.length() > 0.2:
		velocity.y = 7.4
		_wander_angle += 1.2

	# Animación procedural de extremidades y cabeza
	var hspd := Vector2(velocity.x, velocity.z).length()
	if hspd > 0.25:
		_walk_phase += delta * hspd * 3.1
		var target_yaw := atan2(velocity.x, velocity.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, minf(1.0, delta * 7.0))

	var swing := sin(_walk_phase) * 0.58 if hspd > 0.25 else 0.0
	for i in range(limbs.size()):
		var sign_f := 1.0 if (i % 2 == 0) else -1.0
		limbs[i].rotation.x = swing * sign_f
	if head_node:
		head_node.rotation.x = 0.26 if (state == FSM.IDLE and not is_hostile) else 0.0

func _tick_wander() -> void:
	if _timer <= 0.0:
		state = FSM.PATROL if state == FSM.IDLE else FSM.IDLE
		_timer = randf_range(2.2, 4.8)
		_wander_angle = randf_range(0.0, TAU)
