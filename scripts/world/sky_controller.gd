extends Node3D
class_name SkyController

var world_env: WorldEnvironment = null
var sky_mat: ProceduralSkyMaterial = null
var env_res: Environment = null
var sun_light: DirectionalLight3D = null
var sun_mesh: MeshInstance3D = null
var moon_mesh: MeshInstance3D = null
var follow_target: Node3D = null

func _ready() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3A7BD5")
	sky_mat.sky_horizon_color = Color("#A8D5E5")
	sky_mat.ground_bottom_color = Color("#2C3545")
	sky_mat.ground_horizon_color = Color("#87AFC2")
	sky_mat.sun_angle_max = 12.0

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 0.65
	env_res.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_res.fog_enabled = true
	env_res.fog_density = 0.012
	env_res.fog_sky_affect = 0.75
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 1.6
	sun_light.directional_shadow_max_distance = 52.0
	add_child(sun_light)

	sun_mesh = _make_celestial(Vector3(4.5, 4.5, 4.5), Color("#FFE27A"))
	moon_mesh = _make_celestial(Vector3(3.2, 3.2, 3.2), Color("#DCEEFF"))
	add_child(sun_mesh)
	add_child(moon_mesh)

func _make_celestial(sz: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mi.material_override = mat
	return mi

func is_night() -> bool:
	return GameState.time_of_day > 0.74 or GameState.time_of_day < 0.21

func _process(delta: float) -> void:
	if sun_light == null or sky_mat == null or env_res == null:
		return
	# Ciclo natural de día y noche (~8 minutos por día completo)
	GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.0021, 1.0)
	var ang: float = GameState.time_of_day * TAU
	var sun_y: float = sin(ang)
	var day_f: float = clampf((sun_y + 0.16) * 1.5, 0.0, 1.0)
	var sunset_f: float = clampf(1.0 - absf(sun_y) * 4.2, 0.0, 1.0)

	sun_light.rotation = Vector3(-ang, 0.45, 0.0)
	sun_light.light_energy = lerpf(0.16, 1.25, day_f)
	sun_light.light_color = Color("#FFAE66").lerp(Color("#FFF7E6"), clampf(day_f * 1.2 - sunset_f * 0.5, 0.0, 1.0))

	var top_col: Color = Color("#0B1026").lerp(Color("#3672C9"), day_f)
	var hor_col: Color = Color("#17203A").lerp(Color("#A8D5E5"), day_f).lerp(Color("#E68B55"), sunset_f * 0.65)
	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col * 0.85

	env_res.fog_light_color = hor_col
	env_res.fog_density = 0.018 if GameState.view_distance_chunks <= 2 else (0.012 if GameState.view_distance_chunks == 3 else 0.008)
	env_res.ambient_light_energy = lerpf(0.28, 0.72, day_f)

	var center: Vector3 = follow_target.global_position if (follow_target != null and is_instance_valid(follow_target)) else Vector3.ZERO
	var sun_dir: Vector3 = Vector3(cos(ang), sin(ang), 0.25).normalized()
	if sun_mesh != null:
		sun_mesh.global_position = center + sun_dir * 64.0
	if moon_mesh != null:
		moon_mesh.global_position = center - sun_dir * 64.0
