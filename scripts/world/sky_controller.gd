extends Node3D
class_name SkyController

var world_env: WorldEnvironment = null
var sky_mat: ProceduralSkyMaterial = null
var env_res: Environment = null
var sun_light: DirectionalLight3D = null
var sun_mesh: MeshInstance3D = null
var moon_mesh: MeshInstance3D = null
var fireflies: CPUParticles3D = null
var falling_leaves: CPUParticles3D = null
var follow_target: Node3D = null

func _ready() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#346BB8")
	sky_mat.sky_horizon_color = Color("#9AC4D8")
	sky_mat.ground_bottom_color = Color("#263040")
	sky_mat.ground_horizon_color = Color("#7EA6BC")
	sky_mat.sun_angle_max = 10.0

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_energy = 0.44
	# ACES suave calibrado para evitar pasto blanco/quemado al mediodía
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 0.88
	env_res.tonemap_white = 1.2
	env_res.fog_enabled = true
	env_res.fog_density = 0.015
	env_res.fog_sky_affect = 0.82
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.shadow_blur = 1.5
	sun_light.directional_shadow_max_distance = 48.0
	add_child(sun_light)

	sun_mesh = _make_celestial(Vector3(4.2, 4.2, 4.2), Color("#FFE288"))
	moon_mesh = _make_celestial(Vector3(3.0, 3.0, 3.0), Color("#D8ECFF"))
	add_child(sun_mesh)
	add_child(moon_mesh)

	# Luciérnagas ambientales al atardecer y noche
	fireflies = _make_ambient_particles(18, 3.8, Color("#FFE870"), Vector3(0.0, 0.25, 0.0), Vector3(0.08, 0.08, 0.08), true)
	add_child(fireflies)

	# Hojas cayendo suavemente de día
	falling_leaves = _make_ambient_particles(14, 4.6, Color("#5A9446"), Vector3(0.35, -0.85, 0.2), Vector3(0.11, 0.03, 0.11), false)
	add_child(falling_leaves)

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

func _make_ambient_particles(amt: int, life: float, col: Color, grav: Vector3, sz: Vector3, unshaded: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amt
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(14.0, 4.5, 14.0)
	p.direction = Vector3(0.0, 0.5, 0.0)
	p.spread = 180.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = grav
	var bm := BoxMesh.new()
	bm.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	p.mesh = bm
	return p

func is_night() -> bool:
	return GameState.time_of_day > 0.72 or GameState.time_of_day < 0.22

func _process(delta: float) -> void:
	if sun_light == null or sky_mat == null or env_res == null:
		return
	GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.0020, 1.0)
	var ang: float = GameState.time_of_day * TAU
	var sun_y: float = sin(ang)
	var day_f: float = clampf((sun_y + 0.18) * 1.4, 0.0, 1.0)
	var sunset_f: float = clampf(1.0 - absf(sun_y) * 4.0, 0.0, 1.0)

	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.rotation = Vector3(-ang, 0.45, 0.0)
	# Intensidad natural calibrada (máx 0.85, nunca quema el pasto)
	sun_light.light_energy = lerpf(0.15, 0.85, day_f)
	sun_light.light_color = Color("#FFAE68").lerp(Color("#FFF4DE"), clampf(day_f * 1.15 - sunset_f * 0.45, 0.0, 1.0))

	var top_col: Color = Color("#0B1126").lerp(Color("#346BB8"), day_f)
	var hor_col: Color = Color("#162038").lerp(Color("#9AC4D8"), day_f).lerp(Color("#E08852"), sunset_f * 0.62)
	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col * 0.82

	# Niebla dinámica sincronizada al color del cielo y distancia de visión
	env_res.fog_light_color = hor_col
	if GameState.view_distance_chunks <= 2:
		env_res.fog_density = 0.022
	elif GameState.view_distance_chunks == 3:
		env_res.fog_density = 0.015
	else:
		env_res.fog_density = 0.010
	env_res.ambient_light_energy = lerpf(0.24, 0.50, day_f)

	var center: Vector3 = follow_target.global_position if (follow_target != null and is_instance_valid(follow_target)) else Vector3.ZERO
	var sun_dir: Vector3 = Vector3(cos(ang), sin(ang), 0.25).normalized()
	if sun_mesh != null:
		sun_mesh.global_position = center + sun_dir * 64.0
	if moon_mesh != null:
		moon_mesh.global_position = center - sun_dir * 64.0

	if fireflies != null:
		fireflies.global_position = center + Vector3(0.0, 2.0, 0.0)
		fireflies.emitting = (day_f < 0.45)
	if falling_leaves != null:
		falling_leaves.global_position = center + Vector3(0.0, 5.5, 0.0)
		falling_leaves.emitting = (day_f >= 0.45)
