extends Node

const LEGACY_SAVE_PATH := "user://save_world.dat"
const WORLDS_INDEX_PATH := "user://worlds_index.dat"
const WORLDS_DIR := "user://worlds"

var touch_sensitivity: float = 0.0048
var view_distance_chunks: int = 2 # 2 = Fluido móvil, 3 = Medio, 4 = Alto
var shadows_enabled: bool = false
var music_volume: float = 0.72
var sfx_volume: float = 0.85
var creative_mode: bool = false
var load_existing_save: bool = false
var time_of_day: float = 0.28 # 0.0 = medianoche, 0.25 = amanecer, 0.5 = mediodía, 0.75 = atardecer
var day_count: int = 1
var bestiary_kills: Dictionary = {} # mob_type -> int

const BESTIARY_DB := [
	{ "id": "sporeling", "name": "Esporín (Sporeling)", "tier": "Día · Pradera/Bosque", "lore": "Hongo-slime territorial nacido de la humedad fértil. Pacífico hasta que lo golpeas.", "drops": "Tintes Rojo/Amarillo/Cian" },
	{ "id": "oreback", "name": "Escarabajo de Mena (Oreback)", "tier": "Día · Montañas/Cuevas", "lore": "Coleóptero acorazado cuyo caparazón mineraliza vetas reales de cobre o hierro.", "drops": "Pepitas de Cobre o Hierro" },
	{ "id": "umbrax", "name": "Acechador de Obsidiana (Umbrax)", "tier": "Noche · Los Resonantes", "lore": "Sombra fracturada de obsidiana con grietas violeta. Embiste velozmente desde la oscuridad.", "drops": "Fragmento de Prisma, Carbón" },
	{ "id": "quartz_sentinel", "name": "Centinela de Cuarzo", "tier": "Noche · Los Resonantes", "lore": "Entidad flotante de cristales rotando que dispara agujas de luz pura.", "drops": "Fragmentos de Prisma" },
	{ "id": "cinderkin", "name": "Gólem de Escoria (Cinderkin)", "tier": "Cuevas Profundas / Lava", "lore": "Tanque lento de roca volcánica con venas de magma vivo junto a la lava profunda.", "drops": "Lingote de Hierro, Azufre, Carbón" },
	{ "id": "tvelkron_boss", "name": "Tvelkron · Coloso de Corteza", "tier": "Jefe · >120 bloques", "lore": "Guardián ancestral de dos fases que ruge al caer bajo el 50% de vida.", "drops": "Núcleo de Prisma, Titanio, Antorchas Prisma" },
	{ "id": "prism_guardian", "name": "Guardián de Prisma", "tier": "Jefe · Mazmorra Subterránea", "lore": "Señor cristalino sellado bajo los templos antiguos de la Fractura del Prisma.", "drops": "Núcleos de Prisma x2, Aleación Titanio" }
]

var active_world_id: String = "world_default"
var active_world_name: String = "Valle de Terralum"
var world_seed: int = 42026

var sound: SoundManager = null

func _ready() -> void:
	sound = SoundManager.new()
	add_child(sound)
	_ensure_worlds_dir()
	_migrate_legacy_save_if_needed()

func _ensure_worlds_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(WORLDS_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.make_dir_recursive_absolute(abs_dir)

func _migrate_legacy_save_if_needed() -> void:
	if FileAccess.file_exists(WORLDS_INDEX_PATH):
		return
	if not FileAccess.file_exists(LEGACY_SAVE_PATH):
		return
	var f := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d: Variant = f.get_var(false)
	f.close()
	if not (d is Dictionary):
		return
	var legacy_dict: Dictionary = d as Dictionary
	var wid: String = "world_legacy"
	var entry: Dictionary = {
		"id": wid,
		"name": "Mundo Guardado",
		"seed": 42026,
		"creative": bool(legacy_dict.get("creative", false)),
		"date": _now_date_str(),
		"level": int(legacy_dict.get("rpg_level", 1)),
		"updated_at": int(Time.get_unix_time_from_system())
	}
	var wf := FileAccess.open(_world_file_path(wid), FileAccess.WRITE)
	if wf != null:
		wf.store_var(legacy_dict, false)
		wf.close()
	_save_worlds_index([entry])

func _world_file_path(wid: String) -> String:
	return "%s/%s.dat" % [WORLDS_DIR, wid]

func _now_date_str() -> String:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	return "%02d/%02d/%04d %02d:%02d" % [
		int(dt.get("day", 1)),
		int(dt.get("month", 1)),
		int(dt.get("year", 2026)),
		int(dt.get("hour", 12)),
		int(dt.get("minute", 0))
	]

func _load_worlds_index() -> Array:
	if not FileAccess.file_exists(WORLDS_INDEX_PATH):
		return []
	var f := FileAccess.open(WORLDS_INDEX_PATH, FileAccess.READ)
	if f == null:
		return []
	var raw: Variant = f.get_var(false)
	f.close()
	if raw is Array:
		return raw as Array
	return []

func _save_worlds_index(arr: Array) -> void:
	var f := FileAccess.open(WORLDS_INDEX_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_var(arr, false)
	f.close()

func list_worlds() -> Array:
	var arr: Array = _load_worlds_index()
	arr.sort_custom(func(a: Variant, b: Variant) -> bool:
		var da: Dictionary = a as Dictionary if a is Dictionary else {}
		var db: Dictionary = b as Dictionary if b is Dictionary else {}
		return int(da.get("updated_at", 0)) > int(db.get("updated_at", 0))
	)
	return arr

func has_saved_world() -> bool:
	return list_worlds().size() > 0 or FileAccess.file_exists(LEGACY_SAVE_PATH)

func create_new_world(wname: String, is_creative: bool, seed_text: String) -> String:
	_ensure_worlds_dir()
	var clean_name: String = wname.strip_edges()
	if clean_name.is_empty():
		clean_name = "Mundo %d" % (list_worlds().size() + 1)
	var clean_seed: String = seed_text.strip_edges()
	var parsed_seed: int = 0
	if clean_seed.is_empty():
		parsed_seed = randi_range(100000, 999999)
	elif clean_seed.is_valid_int():
		parsed_seed = absi(clean_seed.to_int())
	else:
		parsed_seed = absi(clean_seed.hash()) % 9999999
	if parsed_seed == 0:
		parsed_seed = 42026

	var wid: String = "w_%d_%d" % [int(Time.get_unix_time_from_system()), randi_range(100, 999)]
	var entry: Dictionary = {
		"id": wid,
		"name": clean_name,
		"seed": parsed_seed,
		"creative": is_creative,
		"date": _now_date_str(),
		"level": 1,
		"updated_at": int(Time.get_unix_time_from_system())
	}
	var arr: Array = _load_worlds_index()
	arr.append(entry)
	_save_worlds_index(arr)

	active_world_id = wid
	active_world_name = clean_name
	world_seed = parsed_seed
	creative_mode = is_creative
	load_existing_save = false
	time_of_day = 0.28
	day_count = 1
	bestiary_kills = {}
	return wid

func select_world(wid: String) -> bool:
	var arr: Array = _load_worlds_index()
	for raw_e in arr:
		if raw_e is Dictionary:
			var e: Dictionary = raw_e as Dictionary
			if String(e.get("id", "")) == wid:
				active_world_id = wid
				active_world_name = String(e.get("name", "Mundo"))
				world_seed = int(e.get("seed", 42026))
				creative_mode = bool(e.get("creative", false))
				load_existing_save = FileAccess.file_exists(_world_file_path(wid))
				return true
	return false

func delete_world(wid: String) -> void:
	var arr: Array = _load_worlds_index()
	var kept: Array = []
	for raw_e in arr:
		if raw_e is Dictionary:
			var e: Dictionary = raw_e as Dictionary
			if String(e.get("id", "")) != wid:
				kept.append(e)
	_save_worlds_index(kept)
	var path: String = _world_file_path(wid)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func save_world_data(data: Dictionary) -> bool:
	_ensure_worlds_dir()
	if active_world_id.is_empty():
		create_new_world("Valle de Terralum", creative_mode, str(world_seed))
	data["world_id"] = active_world_id
	data["world_name"] = active_world_name
	data["world_seed"] = world_seed
	data["creative"] = creative_mode

	var path: String = _world_file_path(active_world_id)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(data, false)
	f.close()

	# Actualizar metadatos en el índice de mundos
	var arr: Array = _load_worlds_index()
	var found: bool = false
	for i in range(arr.size()):
		if arr[i] is Dictionary:
			var e: Dictionary = arr[i] as Dictionary
			if String(e.get("id", "")) == active_world_id:
				e["date"] = _now_date_str()
				e["updated_at"] = int(Time.get_unix_time_from_system())
				e["creative"] = creative_mode
				e["level"] = int(data.get("rpg_level", 1))
				arr[i] = e
				found = true
				break
	if not found:
		arr.append({
			"id": active_world_id,
			"name": active_world_name,
			"seed": world_seed,
			"creative": creative_mode,
			"date": _now_date_str(),
			"level": int(data.get("rpg_level", 1)),
			"updated_at": int(Time.get_unix_time_from_system())
		})
	_save_worlds_index(arr)
	return true

func load_world_data() -> Dictionary:
	if active_world_id.is_empty():
		return {}
	var path: String = _world_file_path(active_world_id)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var(false)
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	var src_d: Dictionary = d as Dictionary
	var safe_d: Dictionary = src_d.duplicate(true)
	if not safe_d.has("pos") or typeof(safe_d["pos"]) != TYPE_VECTOR3:
		safe_d["pos"] = Vector3(8.5, 34.0, 8.5)
	else:
		var pv: Vector3 = safe_d["pos"]
		if is_nan(pv.x) or is_nan(pv.y) or is_nan(pv.z) or is_inf(pv.x) or is_inf(pv.y) or is_inf(pv.z) or pv.y < 2.0 or pv.y > 62.0:
			safe_d["pos"] = Vector3(8.5, 34.0, 8.5)
	if not safe_d.has("respawn") or typeof(safe_d["respawn"]) != TYPE_VECTOR3:
		safe_d["respawn"] = safe_d["pos"]
	else:
		var rv: Vector3 = safe_d["respawn"]
		if is_nan(rv.x) or is_nan(rv.y) or is_nan(rv.z) or is_inf(rv.x) or is_inf(rv.y) or is_inf(rv.z) or rv.y < 2.0 or rv.y > 62.0:
			safe_d["respawn"] = safe_d["pos"]
	if not safe_d.has("hp") or (typeof(safe_d["hp"]) != TYPE_FLOAT and typeof(safe_d["hp"]) != TYPE_INT):
		safe_d["hp"] = 100.0
	if not safe_d.has("hunger") or (typeof(safe_d["hunger"]) != TYPE_FLOAT and typeof(safe_d["hunger"]) != TYPE_INT):
		safe_d["hunger"] = 100.0
	if not safe_d.has("edits") or typeof(safe_d["edits"]) != TYPE_DICTIONARY:
		safe_d["edits"] = {}
	if not safe_d.has("chests") or typeof(safe_d["chests"]) != TYPE_DICTIONARY:
		safe_d["chests"] = {}
	if not safe_d.has("inv") or typeof(safe_d["inv"]) != TYPE_ARRAY:
		safe_d["inv"] = []
	return safe_d

func delete_saved_world() -> void:
	delete_world(active_world_id)

func play_sfx(kind: String) -> void:
	if sound != null:
		sound.play_sfx(kind)

func set_ambient_audio(is_night: bool, rain_intensity: float, near_fire: bool) -> void:
	if sound != null:
		sound.set_environment_state(is_night, rain_intensity, near_fire)

func is_resonance_night() -> bool:
	return (day_count % 5 == 0)

func record_bestiary_kill(mtype: String) -> void:
	var key: String = "tvelkron_boss" if mtype == "sylvarok_boss" else mtype
	bestiary_kills[key] = int(bestiary_kills.get(key, 0)) + 1

func play_tone(_f1: float, _f2: float = 0.0, _dur: float = 0.1, _vol: float = 0.15) -> void:
	play_sfx("pop")
