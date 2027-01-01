extends Node3D
class_name SkyController

var world_env: WorldEnvironment = null
var sky_mat: ProceduralSkyMaterial = null
var env_res: Environment = null
var sun_light: DirectionalLight3D = null
var sun_mesh: MeshInstance3D = null
var moon_mesh: MeshInstance3D = null
var ambient_motes: CPUParticles3D = null
var rain_particles: CPUParticles3D = null
var stars_particles: CPUParticles3D = null
var _motes_mat: StandardMaterial3D = null
var _rain_mat: StandardMaterial3D = null
var _cloud_root: Node3D = null
var _cloud_mat: StandardMaterial3D = null
var _cloud_nodes: Array[MeshInstance3D] = []
var _cloud_offsets: Array[Vector3] = []
var _cloud_drift: float = 0.0

var follow_target: Node3D = null
var world_ref: VoxelWorld = null

var is_raining: bool = false
var day_factor: float = 1.0
var horizon_color: Color = Color("#9AD2F5")
var rain_intensity: float = 0.0
var _weather_timer: float = 95.0 # Primera lluvia suave tras ~1.5 min de juego
var _was_night_cycle: bool = false
var _cave_dim: float = 0.0

func _ready() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#2C6CC4")
	sky_mat.sky_horizon_color = Color("#9AD2F5")
	sky_mat.ground_bottom_color = Color("#4A6482")
	sky_mat.ground_horizon_color = Color("#9AD2F5")
	sky_mat.sun_angle_max = 10.0

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	# Atmósfera Hytale v2.8.4: sol dorado cálido + sombras frescas azul cielo (#6B8BB8)
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env_res.ambient_light_color = Color("#6B8BB8")
	env_res.ambient_light_sky_contribution = 0.72
	env_res.ambient_light_energy = 0.78
	# Tonemap ACES + Ajuste suave de contraste/saturación + Glow selectivo (solo emisivos)
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.05
	env_res.tonemap_white = 1.25
	env_res.adjustment_enabled = true
	env_res.adjustment_contrast = 1.06
	env_res.adjustment_saturation = 0.95
	env_res.glow_enabled = true
	env_res.glow_hdr_threshold = 1.18
	env_res.glow_bloom = 0.08
	env_res.glow_intensity = 0.45
	# Niebla de profundidad suave (55% a 94% de la distancia de renderizado)
	env_res.fog_enabled = true
	env_res.fog_mode = Environment.FOG_MODE_DEPTH
	RenderingServer.directional_shadow_atlas_set_size(1024, true)
	var init_max: float = maxf(32.0, float(GameState.view_distance_chunks) * float(VoxelWorld.CS))
	env_res.fog_depth_begin = maxf(14.0, init_max * 0.45)
	env_res.fog_depth_end = maxf(env_res.fog_depth_begin + 10.0, init_max * 0.94)
	env_res.fog_sky_affect = 0.88
	world_env.environment = env_res
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color("#FFF3D6")
	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.shadow_blur = 1.5
	sun_light.shadow_opacity = 0.48
	sun_light.directional_shadow_max_distance = 36.0
	add_child(sun_light)

	sun_mesh = _make_celestial(Vector3(4.2, 4.2, 4.2), Color("#FFE48F"))
	moon_mesh = _make_celestial(Vector3(3.0, 3.0, 3.0), Color("#D8ECFF"))
	add_child(sun_mesh)
	add_child(moon_mesh)

	# Capa ligera de nubes estilizadas en movimiento (1 solo material compartido, 0 sombras)
	_build_stylized_clouds()

	# Único emisor ligero de partículas ambientales (máx. 20 motas doradas de día / luciérnagas de noche)
	ambient_motes = _make_ambient_motes()
	add_child(ambient_motes)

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

func _build_stylized_clouds() -> void:
	_cloud_root = Node3D.new()
	add_child(_cloud_root)
	_cloud_mat = StandardMaterial3D.new()
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.albedo_color = Color(1.0, 0.985, 0.955, 0.72)
	var specs: Array = [
		[Vector3(-42.0, 56.0, -34.0), Vector3(16.0, 1.8, 9.0)],
		[Vector3(-14.0, 59.0, -48.0), Vector3(20.0, 2.0, 10.0)],
		[Vector3(24.0, 57.0, -28.0), Vector3(15.0, 1.7, 8.5)],
		[Vector3(46.0, 60.0, -6.0), Vector3(18.0, 1.9, 9.5)],
		[Vector3(-36.0, 58.0, 14.0), Vector3(19.0, 1.9, 10.0)],
		[Vector3(6.0, 61.0, 22.0), Vector3(22.0, 2.1, 11.0)],
		[Vector3(38.0, 57.0, 36.0), Vector3(16.0, 1.8, 8.5)],
		[Vector3(-20.0, 60.0, 44.0), Vector3(18.0, 1.9, 9.0)],
		[Vector3(14.0, 58.0, -6.0), Vector3(14.0, 1.6, 8.0)],
		[Vector3(-48.0, 61.0, -8.0), Vector3(17.0, 1.8, 9.0)]
	]
	for sp_v in specs:
		var sp: Array = sp_v as Array
		var off: Vector3 = sp[0] as Vector3
		var sz: Vector3 = sp[1] as Vector3
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = _cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = off
		_cloud_root.add_child(mi)
		_cloud_nodes.append(mi)
		_cloud_offsets.append(off)

func _make_celestial(sz: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _make_ambient_motes() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 20
	p.lifetime = 4.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(12.0, 4.0, 12.0)
	p.direction = Vector3(0.2, 0.35, 0.1)
	p.spread = 180.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.38
	p.gravity = Vector3(0.06, 0.08, 0.04)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.075, 0.075, 0.075)
	_motes_mat = StandardMaterial3D.new()
	_motes_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_motes_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_motes_mat.albedo_color = Color(1.0, 0.95, 0.72, 0.56)
	_motes_mat.emission_enabled = true
	_motes_mat.emission = Color("#FFE67A")
	_motes_mat.emission_energy_multiplier = 0.45
	bm.material = _motes_mat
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

	# Detección de cueva / interior (Y < 24 o techo sólido encima) para ambiente oscuro donde las antorchas brillan
	var in_cave: bool = (center.y < 23.5)
	if not in_cave and world_ref != null and center.y < 36.0:
		in_cave = world_ref.is_under_roof(center)
	_cave_dim = lerpf(_cave_dim, 1.0 if in_cave else 0.0, minf(1.0, delta * 2.8))

	# Calibración móvil de Sombras ON (1024px, 36m, exposición 0.94) sin quemar el pasto ni hundir FPS
	sun_light.shadow_enabled = GameState.shadows_enabled
	sun_light.directional_shadow_max_distance = 36.0
	env_res.tonemap_exposure = 0.94 if GameState.shadows_enabled else 1.03
	sun_light.rotation = Vector3(-ang, 0.45, 0.0)
	var rain_dim: float = lerpf(1.0, 0.65, rain_intensity)
	var sh_energy_mult: float = 0.86 if GameState.shadows_enabled else 0.96
	var base_sun_e: float = lerpf(0.24, 0.92, day_f) * rain_dim * sh_energy_mult
	sun_light.light_energy = lerpf(base_sun_e, 0.04, _cave_dim)
	var day_sun_col: Color = Color("#FFB06A").lerp(Color("#FFF3D6"), clampf(day_f * 1.15 - sunset_f * 0.55, 0.0, 1.0))
	sun_light.light_color = Color("#94BCEB").lerp(day_sun_col, clampf(day_f * 1.35 + sunset_f * 0.55, 0.0, 1.0))

	# Paleta de cielo y horizonte Hytale adaptada al bioma actual
	var day_top: Color = Color("#2C6CC4")
	var day_hor: Color = Color("#9AD2F5")
	if biome == VoxelWorld.Biome.DESERT:
		day_top = Color("#397AC6")
		day_hor = Color("#D6CDA8")
	elif biome == VoxelWorld.Biome.SNOW_PEAKS:
		day_top = Color("#3A75C0")
		day_hor = Color("#B8DCF4")
	elif biome == VoxelWorld.Biome.AUTUMN:
		day_top = Color("#346BB8")
		day_hor = Color("#BBD2DE")

	var res_night: bool = now_night and GameState.is_resonance_night()
	var night_top: Color = Color("#341868") if res_night else Color("#16223D")
	var night_hor: Color = Color("#622E9E") if res_night else Color("#233763")
	var top_col: Color = night_top.lerp(day_top, day_f).lerp(Color("#4E5B6E"), rain_intensity * 0.65)
	var hor_col: Color = night_hor.lerp(day_hor, day_f).lerp(Color("#F29F6D"), sunset_f * 0.64).lerp(Color("#6E7B8C"), rain_intensity * 0.68)
	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	sky_mat.ground_horizon_color = hor_col
	sky_mat.ground_bottom_color = Color("#1F3154").lerp(Color("#547292"), day_f)

	day_factor = day_f
	horizon_color = hor_col
	env_res.fog_light_color = hor_col
	var max_dist: float = maxf(32.0, float(GameState.view_distance_chunks) * float(VoxelWorld.CS))
	var rain_pull: float = rain_intensity * 6.0
	env_res.fog_depth_begin = maxf(14.0, max_dist * 0.45 - rain_pull)
	env_res.fog_depth_end = maxf(env_res.fog_depth_begin + 10.0, max_dist * 0.94 - rain_pull)
	# Sombras frescas azuladas de día (#6B8BB8), índigo legible de noche y penumbra real en cuevas
	var surf_amb_col: Color = Color("#34508A").lerp(Color("#6B8BB8"), day_f)
	env_res.ambient_light_color = surf_amb_col.lerp(Color("#1A2438"), _cave_dim)
	var surf_amb_e: float = maxf(0.30, lerpf(0.32, 0.76, day_f) * lerpf(1.0, 0.93, rain_intensity))
	env_res.ambient_light_energy = lerpf(surf_amb_e, 0.11, _cave_dim)
	env_res.ambient_light_sky_contribution = lerpf(0.72, 0.12, _cave_dim)

	var sun_dir: Vector3 = Vector3(cos(ang), sin(ang), 0.25).normalized()
	if sun_mesh != null:
		sun_mesh.global_position = center + sun_dir * 64.0
		sun_mesh.visible = rain_intensity < 0.75
	if moon_mesh != null:
		moon_mesh.global_position = center - sun_dir * 64.0
		moon_mesh.visible = rain_intensity < 0.75

	# Actualizar nubes estilizadas en movimiento + tinte según hora del día
	if _cloud_root != null and _cloud_mat != null:
		_cloud_drift = fmod(_cloud_drift + delta * 1.15, 112.0)
		_cloud_root.global_position = Vector3(center.x, 0.0, center.z)
		var c_day: Color = Color(1.0, 0.985, 0.955, 0.72)
		var c_night: Color = Color(0.22, 0.30, 0.48, 0.46)
		var c_sunset: Color = Color(0.98, 0.72, 0.54, 0.76)
		var c_col: Color = c_night.lerp(c_day, day_f).lerp(c_sunset, sunset_f * 0.65).lerp(Color(0.52, 0.58, 0.66, 0.78), rain_intensity * 0.65)
		_cloud_mat.albedo_color = c_col
		for i in range(_cloud_nodes.size()):
			var base_off: Vector3 = _cloud_offsets[i]
			var cx: float = fposmod(base_off.x + _cloud_drift + 56.0, 112.0) - 56.0
			_cloud_nodes[i].position = Vector3(cx, base_off.y, base_off.z)

	# Único emisor ligero de partículas: motas doradas suaves de día -> luciérnagas cálidas al anochecer
	if ambient_motes != null:
		ambient_motes.global_position = center + Vector3(0.0, 2.6, 0.0)
		ambient_motes.emitting = (rain_intensity < 0.40)
		if _motes_mat != null:
			var is_dusk_or_night: bool = (day_f < 0.48)
			if is_dusk_or_night:
				_motes_mat.albedo_color = Color(1.0, 0.90, 0.42, 0.92)
				_motes_mat.emission = Color("#FFE46B")
				_motes_mat.emission_energy_multiplier = 1.45
				ambient_motes.gravity = Vector3(0.0, 0.16, 0.0)
			else:
				var mote_col: Color = Color(1.0, 0.95, 0.72, 0.52)
				if biome == VoxelWorld.Biome.AUTUMN:
					mote_col = Color(0.98, 0.72, 0.38, 0.62)
				elif biome == VoxelWorld.Biome.SNOW_PEAKS:
					mote_col = Color(0.92, 0.97, 1.0, 0.58)
				_motes_mat.albedo_color = mote_col
				_motes_mat.emission = mote_col
				_motes_mat.emission_energy_multiplier = 0.35
				ambient_motes.gravity = Vector3(0.06, 0.05, 0.04)

	if stars_particles != null:
		stars_particles.global_position = center + Vector3(0.0, 34.0, 0.0)
		stars_particles.emitting = (day_f < 0.35 and rain_intensity < 0.45)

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
