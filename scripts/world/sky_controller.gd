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
var rain_particles: CPUParticles3D = null
var stars_particles: CPUParticles3D = null
var _leaves_mat: StandardMaterial3D = null
var _rain_mat: StandardMaterial3D = null

var follow_target: Node3D = null
var world_ref: VoxelWorld = null

var is_raining: bool = false
var day_factor: float = 1.0
var horizon_color: Color = Color("#9AC4D8")
var rain_intensity: float = 0.0
var _weather_timer: float = 95.0 # Primera lluvia suave tras ~1.5 min de juego
var _was_night_cycle: bool = false

func _ready() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#2D68BE")
	sky_mat.sky_horizon_color = Color("#9ACCE2")
	sky_mat.ground_bottom_color = Color("#4E6884")
	sky_mat.ground_horizon_color = Color("#9ACCE2")
	sky_mat.sun_angle_max = 10.0

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	# Atmósfera Hytale: sombras frescas azul cielo (nunca negro puro #000000)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_color = Color("#82B8EE")
	env_res.ambient_light_sky_contribution = 0.80
	env_res.ambient_light_energy = 0.78
	# Tonemap ACES equilibrado + Glow sutil (solo antorchas, lava, ojos y Prisma)
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.05
	env_res.tonemap_white = 1.25
	env_res.glow_enabled = true
	env_res.glow_intensity = 0.35
	env_res.glow_hdr_threshold = 1.05
	env_res.glow_bloom = 0.12
	# Niebla de profundidad sincronizada al horizonte (0 cortes negros)
	env_res.fog_enabled = true
	env_res.fog_mode = Environment.FOG_MODE_DEPTH
	env_res.fog_depth_begin = 16.0
	env_res.fog_depth_end = 30.0
	env_res.fog_sky_affect = 0.90
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color(1.0, 0.94, 0.82)
	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.shadow_blur = 2.0
	sun_light.shadow_opacity = 0.52
	sun_light.directional_shadow_max_distance = 48.0
	add_child(sun_light)

	sun_mesh = _make_celestial(Vector3(4.2, 4.2, 4.2), Color("#FFE288"))
	moon_mesh = _make_celestial(Vector3(3.0, 3.0, 3.0), Color("#D8ECFF"))
	add_child(sun_mesh)
	add_child(moon_mesh)

	# Luciérnagas ambientales al atardecer y noche
	fireflies = _make_ambient_particles(16, 3.8, Color("#FFE870"), Vector3(0.0, 0.25, 0.0), Vector3(0.08, 0.08, 0.08), true)
	add_child(fireflies)

	# Hojas cayendo suavemente de día (se tiñen de dorado/naranja en Bosque Otoñal)
	falling_leaves = _make_ambient_particles(16, 4.4, Color("#5A9446"), Vector3(0.35, -0.85, 0.2), Vector3(0.12, 0.03, 0.12), false)
	var lbm := falling_leaves.mesh as BoxMesh
	if lbm != null:
		_leaves_mat = lbm.material as StandardMaterial3D
	add_child(falling_leaves)

	# Lluvia ligera dinámica (solo 52 partículas alrededor del jugador = 0 impacto en FPS)
	rain_particles = CPUParticles3D.new()
	rain_particles.amount = 52
	rain_particles.lifetime = 0.85
	rain_particles.emitting = false
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(11.0, 2.0, 11.0)
	rain_particles.direction = Vector3(0.0, -1.0, 0.0)
	rain_particles.spread = 4.0
	rain_particles.initial_velocity_min = 12.0
	rain_particles.initial_velocity_max = 15.0
	rain_particles.gravity = Vector3(0.0, -12.0, 0.0)
	var rbm := BoxMesh.new()
	rbm.size = Vector3(0.025, 0.42, 0.025)
	_rain_mat = StandardMaterial3D.new()
	_rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.albedo_color = Color(0.74, 0.86, 0.98, 0.55)
	rbm.material = _rain_mat
	rain_particles.mesh = rbm
	add_child(rain_particles)

	# Estrellas nocturnas sutiles en lo alto del cielo (solo activas de noche)
	stars_particles = CPUParticles3D.new()
	stars_particles.amount = 44
	stars_particles.lifetime = 6.0
	stars_particles.preprocess = 3.0
	stars_particles.emitting = false
	stars_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	stars_particles.emission_box_extents = Vector3(48.0, 6.0, 48.0)
	stars_particles.gravity = Vector3.ZERO
	stars_particles.initial_velocity_min = 0.0
	stars_particles.initial_velocity_max = 0.05
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.28, 0.28, 0.28)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#E8F3FF")
	sbm.material = smat
	stars_particles.mesh = sbm
	add_child(stars_particles)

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
	p.emission_box_extents = Vector3(13.0, 4.5, 13.0)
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

	# Ciclo ocasional de clima (lluvia suave ~55s cada 2.5-4.0 min)
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		is_raining = not is_raining
		_weather_timer = randf_range(50.0, 75.0) if is_raining else randf_range(140.0, 230.0)

	var center: Vector3 = follow_target.global_position if (follow_target != null and is_instance_valid(follow_target)) else Vector3.ZERO
	var biome: int = VoxelWorld.Biome.MEADOW
	if world_ref != null:
		biome = world_ref.get_biome_at(floori(center.x), floori(center.z))

	# En Desierto nunca llueve; en Montañas Nevadas cae nieve suave
	var target_rain: float = 1.0 if (is_raining and biome != VoxelWorld.Biome.DESERT) else 0.0
	rain_intensity = lerpf(rain_intensity, target_rain, minf(1.0, delta * 0.45))

	GameState.time_of_day = fmod(GameState.time_of_day + delta * 0.0020, 1.0)
	var now_night: bool = is_night()
	if now_night and not _was_night_cycle:
		GameState.day_count += 1
		if GameState.is_resonance_night() and follow_target != null and is_instance_valid(follow_target) and follow_target.has_signal("notify_corner"):
			follow_target.emit_signal("notify_corner", "¡NOCHE DE RESONANCIA! Aurora violeta · Doble Fragmento de Prisma")
	_was_night_cycle = now_night
	var ang: float = GameState.time_of_day * TAU
	var sun_y: float = sin(ang)
	var day_f: float = clampf((sun_y + 0.18) * 1.4, 0.0, 1.0)
	var sunset_f: float = clampf(1.0 - absf(sun_y) * 4.0, 0.0, 1.0)

	# Sol dorado cálido Hytale (Color(1.0, 0.94, 0.82)) vs luz ambiental fría azul cielo
	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.rotation = Vector3(-ang, 0.45, 0.0)
	var rain_dim: float = lerpf(1.0, 0.65, rain_intensity)
	sun_light.light_energy = lerpf(0.18, 0.92, day_f) * rain_dim
	sun_light.light_color = Color("#FFAE68").lerp(Color(1.0, 0.94, 0.82), clampf(day_f * 1.15 - sunset_f * 0.45, 0.0, 1.0))

	# Paleta de cielo y horizonte adaptada al bioma actual (sin cortes negros al horizonte)
	var day_top: Color = Color("#2D68BE")
	var day_hor: Color = Color("#9ACCE2")
	if biome == VoxelWorld.Biome.DESERT:
		day_top = Color("#3A78C2")
		day_hor = Color("#D8C9A6")
	elif biome == VoxelWorld.Biome.SNOW_PEAKS:
		day_top = Color("#3E76BE")
		day_hor = Color("#B8D8EE")
	elif biome == VoxelWorld.Biome.AUTUMN:
		day_top = Color("#346BB4")
		day_hor = Color("#C2C2B8")

	var res_night: bool = now_night and GameState.is_resonance_night()
	var night_top: Color = Color("#341868") if res_night else Color("#14224A")
	var night_hor: Color = Color("#622E9E") if res_night else Color("#243A6E")
	var top_col: Color = night_top.lerp(day_top, day_f).lerp(Color("#4E5B6E"), rain_intensity * 0.68)
	var hor_col: Color = night_hor.lerp(day_hor, day_f).lerp(Color("#E89258"), sunset_f * 0.58).lerp(Color("#6E7B8C"), rain_intensity * 0.72)
	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col
	sky_mat.ground_bottom_color = Color("#243658").lerp(Color("#5C7894"), day_f)

	day_factor = day_f
	horizon_color = hor_col
	env_res.fog_light_color = hor_col
	var vd_chunks: float = float(GameState.view_distance_chunks)
	var rain_pull: float = rain_intensity * 5.5
	env_res.fog_depth_begin = maxf(16.0, (vd_chunks - 1.5) * float(VoxelWorld.CS) - rain_pull)
	env_res.fog_depth_end = maxf(env_res.fog_depth_begin + 8.0, (vd_chunks - 0.15) * float(VoxelWorld.CS) - rain_pull)
	# Garantía Hytale: energía ambiental >= 0.72 de día y >= 0.28 índigo de noche
	env_res.ambient_light_color = Color("#2E4A8C").lerp(Color("#82B8EE"), day_f)
	env_res.ambient_light_energy = maxf(0.28, lerpf(0.30, 0.78, day_f) * lerpf(1.0, 0.93, rain_intensity))

	var sun_dir: Vector3 = Vector3(cos(ang), sin(ang), 0.25).normalized()
	if sun_mesh != null:
		sun_mesh.global_position = center + sun_dir * 64.0
		sun_mesh.visible = rain_intensity < 0.75
	if moon_mesh != null:
		moon_mesh.global_position = center - sun_dir * 64.0
		moon_mesh.visible = rain_intensity < 0.75

	if fireflies != null:
		fireflies.global_position = center + Vector3(0.0, 2.0, 0.0)
		fireflies.emitting = (day_f < 0.45 and rain_intensity < 0.35)

	if stars_particles != null:
		stars_particles.global_position = center + Vector3(0.0, 34.0, 0.0)
		stars_particles.emitting = (day_f < 0.35 and rain_intensity < 0.45)

	if falling_leaves != null:
		falling_leaves.global_position = center + Vector3(0.0, 5.5, 0.0)
		if biome == VoxelWorld.Biome.DESERT:
			falling_leaves.emitting = false
		else:
			falling_leaves.emitting = (day_f >= 0.40 and rain_intensity < 0.45)
			if _leaves_mat != null:
				if biome == VoxelWorld.Biome.AUTUMN:
					_leaves_mat.albedo_color = Color("#E88628")
				elif biome == VoxelWorld.Biome.SNOW_PEAKS:
					_leaves_mat.albedo_color = Color("#EEF6FF")
				else:
					_leaves_mat.albedo_color = Color("#5A9446")

	if rain_particles != null:
		rain_particles.global_position = center + Vector3(0.0, 9.5, 0.0)
		rain_particles.emitting = (rain_intensity > 0.25 and center.y > 19.0)
		if _rain_mat != null:
			if biome == VoxelWorld.Biome.SNOW_PEAKS:
				_rain_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.80)
				rain_particles.gravity = Vector3(0.4, -2.5, 0.2)
				rain_particles.initial_velocity_min = 2.0
				rain_particles.initial_velocity_max = 3.5
			else:
				_rain_mat.albedo_color = Color(0.74, 0.86, 0.98, 0.55)
				rain_particles.gravity = Vector3(0.0, -12.0, 0.0)
				rain_particles.initial_velocity_min = 12.0
				rain_particles.initial_velocity_max = 15.0
