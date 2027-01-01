extends RefCounted
class_name TexFactory

static var _mob_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}

static func _hash(x: int, y: int, seed_v: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((n ^ (n >> 16)) & 0xFFFF) / 65535.0

static func _jitter(c: Color, amt: float, x: int, y: int, s: int) -> Color:
	var d: float = (_hash(x, y, s) - 0.5) * 2.0 * amt
	return Color(clampf(c.r + d, 0.0, 1.0), clampf(c.g + d, 0.0, 1.0), clampf(c.b + d, 0.0, 1.0), c.a)

static func get_item_name(id: int) -> String:
	match id:
		1: return "Césped"
		2: return "Tierra"
		3: return "Piedra"
		4: return "Tronco"
		5: return "Tablones"
		6: return "Hojas"
		7: return "Arena"
		8: return "Cristal Prisma"
		9: return "Ladrillo"
		10: return "Nieve"
		20: return "Pico Piedra"
		21: return "Antorcha"
		22: return "Linterna Prisma"
		23: return "Carne Cruda"
		24: return "Palos"
		25: return "Espada Piedra"
		26: return "Carne Asada"
		27: return "Lana"
		28: return "Cuero"
		29: return "Fogata"
		_: return "Ítem"

static func get_item_color(id: int) -> Color:
	match id:
		1: return Color("#5A8E44")
		2: return Color("#785438")
		3: return Color("#747B85")
		4: return Color("#6C4A30")
		5: return Color("#AA7A4B")
		6: return Color("#447A38")
		7: return Color("#CCBA8A")
		8: return Color("#34CFC6")
		9: return Color("#7E8694")
		10: return Color("#DCE8F2")
		20: return Color("#8C9AB0")
		21: return Color("#F4B942")
		22: return Color("#2EC4B6")
		23: return Color("#C94A52")
		24: return Color("#9E6B40")
		25: return Color("#9AA8BE")
		26: return Color("#8C4828")
		27: return Color("#ECE6D8")
		28: return Color("#9E5B34")
		29: return Color("#F2882A")
		_: return Color("#8892A2")

static func get_mob_texture(key: String) -> ImageTexture:
	if _mob_cache.has(key):
		return _mob_cache[key] as ImageTexture
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var c: Color = Color.WHITE
			match key:
				"sheep_wool":
					var curl: bool = ((x + y * 2) % 4 == 0)
					c = _jitter(Color("#EAE4D6") if not curl else Color("#D4CBB8"), 0.05, x, y, 11)
				"sheep_face":
					c = _jitter(Color("#C9B097"), 0.04, x, y, 12)
					if y < 4:
						c = _jitter(Color("#EAE4D6"), 0.04, x, y, 13)
					if y >= 11 and x >= 5 and x <= 10:
						c = Color("#B08C76")
				"deer_fur":
					c = _jitter(Color("#9E6B42"), 0.06, x, y, 21)
					if ((x == 4 or x == 11) and (y == 4 or y == 10)) or (x == 8 and y == 7):
						c = Color("#E8D6BC")
				"deer_dark":
					c = _jitter(Color("#5C3A22"), 0.05, x, y, 22)
				"fox_fur":
					c = _jitter(Color("#D46224"), 0.06, x, y, 31)
					if y > 12:
						c = _jitter(Color("#EFE6D6"), 0.04, x, y, 32)
				"fox_cream":
					c = _jitter(Color("#F0E8DA"), 0.04, x, y, 33)
				"bird_feather":
					var stripe: bool = (y % 3 == 0 and x % 2 == 0)
					c = _jitter(Color("#EFEAE0") if not stripe else Color("#D2C7B4"), 0.05, x, y, 41)
				"cat_orange":
					var tabby: bool = (y % 4 == 0 or (x % 5 == 0 and y % 2 == 0))
					c = _jitter(Color("#E68632") if not tabby else Color("#BA5B1A"), 0.05, x, y, 51)
				"cat_cream":
					c = _jitter(Color("#F6DFC2"), 0.04, x, y, 52)
				"ash_armor":
					c = _jitter(Color("#242A3A"), 0.05, x, y, 61)
					if x == 7 or x == 8 or y == 7:
						if (x + y) % 2 == 0:
							c = Color("#2EC4B6")
					if y == 0 or y == 15:
						c = Color("#3A445C")
				"ash_face":
					c = _jitter(Color("#1C202E"), 0.04, x, y, 62)
					if (y == 6 or y == 7) and ((x >= 3 and x <= 5) or (x >= 10 and x <= 12)):
						c = Color("#FFB833")
					elif y == 11 and x >= 5 and x <= 10:
						c = Color("#2EC4B6")
				"boss_bark":
					c = _jitter(Color("#463226") if x % 3 != 0 else Color("#332219"), 0.05, x, y, 71)
					if (x == 7 or x == 8) and y >= 4 and y <= 11:
						c = Color("#F4B942")
				"boss_moss":
					c = _jitter(Color("#447E3E"), 0.07, x, y, 72)
				_:
					c = _jitter(Color("#8892A0"), 0.05, x, y, 99)
			img.set_pixel(x, y, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_mob_cache[key] = tex
	return tex

static func make_mob_mat(tex_key: String, tint: Color = Color.WHITE, unshaded: bool = false, emit_col: Color = Color.BLACK) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_mob_texture(tex_key)
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.88
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emit_col != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emit_col
		mat.emission_energy_multiplier = 1.2
	return mat

static func get_item_icon(id: int) -> ImageTexture:
	if _icon_cache.has(id):
		return _icon_cache[id] as ImageTexture
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	if id >= 1 and id <= 10:
		# Ícono de bloque isométrico 16x16 pixel-art
		var base: Color = get_item_color(id)
		var top_c: Color = base.lightened(0.16)
		var side_c: Color = base.darkened(0.18)
		if id == 1:
			top_c = Color("#5A8E44")
			side_c = Color("#785438")
		for y in range(2, 14):
			for x in range(2, 14):
				var is_border: bool = (x == 2 or x == 13 or y == 2 or y == 13)
				var c: Color = side_c if y >= 6 else top_c
				if id == 1 and y == 5 and (x % 2 == 0):
					c = Color("#4A7838")
				elif id == 8 and ((x >= 5 and x <= 7 and y >= 5 and y <= 7) or (x >= 9 and x <= 11 and y >= 8 and y <= 11)):
					c = Color("#7AF8F0")
				elif id == 5 and (y == 6 or y == 10):
					c = base.darkened(0.32)
				elif id == 9 and (y == 7 or x == 8):
					c = Color("#4A505C")
				if is_border:
					c = c.darkened(0.45)
				img.set_pixel(x, y, _jitter(c, 0.04, x, y, id * 7))
	elif id == 20:
		# Pico de Piedra
		for i in range(4, 14):
			img.set_pixel(i, 15 - i, Color("#7A4E2D"))
			if i + 1 < 15:
				img.set_pixel(i + 1, 15 - i, Color("#5C3920"))
		for x in range(3, 12):
			img.set_pixel(x, 3, Color("#98A4B8"))
			img.set_pixel(x, 4, Color("#6E798A"))
		for y in range(4, 10):
			img.set_pixel(11, y, Color("#98A4B8"))
			img.set_pixel(12, y, Color("#6E798A"))
	elif id == 21:
		# Antorcha
		for y in range(6, 15):
			img.set_pixel(7, y, Color("#7A4E2D"))
			img.set_pixel(8, y, Color("#5E3A20"))
		for y in range(2, 6):
			for x in range(6, 10):
				img.set_pixel(x, y, Color("#FFE066") if (y <= 3 and (x == 7 or x == 8)) else Color("#F28828"))
	elif id == 22:
		# Linterna Prisma
		for y in range(3, 14):
			for x in range(4, 12):
				if x == 4 or x == 11 or y == 3 or y == 13:
					img.set_pixel(x, y, Color("#3E495C"))
				else:
					img.set_pixel(x, y, Color("#7AF8F0") if (x >= 6 and x <= 9 and y >= 6 and y <= 10) else Color("#2EC4B6"))
	elif id == 23 or id == 26:
		# Carne Cruda (23) / Carne Asada (26)
		var meat: Color = Color("#C94A52") if id == 23 else Color("#8C4828")
		var hi: Color = Color("#E88C90") if id == 23 else Color("#C47242")
		for y in range(4, 13):
			for x in range(3, 13):
				if abs(x - 7.5) + abs(y - 8.0) < 6.2:
					var c: Color = hi if (x >= 6 and x <= 9 and y >= 6 and y <= 8) else meat
					img.set_pixel(x, y, _jitter(c, 0.04, x, y, id))
	elif id == 24:
		# Palos
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#9E6B40"))
			img.set_pixel(i, 14 - i, Color("#784E2C"))
	elif id == 25:
		# Espada de Piedra
		for i in range(5, 14):
			img.set_pixel(i, 15 - i, Color("#A8B6CC"))
			img.set_pixel(i - 1, 15 - i, Color("#7A8699"))
		img.set_pixel(4, 11, Color("#5C3920")); img.set_pixel(3, 12, Color("#5C3920")); img.set_pixel(2, 13, Color("#402614"))
		img.set_pixel(4, 10, Color("#F4B942")); img.set_pixel(5, 11, Color("#F4B942")); img.set_pixel(6, 12, Color("#F4B942"))
	elif id == 27:
		# Lana
		for y in range(3, 13):
			for x in range(3, 13):
				img.set_pixel(x, y, _jitter(Color("#ECE6D8"), 0.06, x, y, 27))
	elif id == 28:
		# Cuero
		for y in range(3, 13):
			for x in range(4, 12):
				img.set_pixel(x, y, _jitter(Color("#9E5B34"), 0.06, x, y, 28))
	elif id == 29:
		# Fogata
		for x in range(2, 14):
			img.set_pixel(x, 12, Color("#6E482C"))
			img.set_pixel(x, 13, Color("#4E321E"))
		for y in range(5, 12):
			for x in range(5, 11):
				if abs(x - 7.5) + (11 - y) * 0.6 < 4.5:
					img.set_pixel(x, y, Color("#FFE26A") if y >= 8 else Color("#F26C22"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache[id] = tex
	return tex
