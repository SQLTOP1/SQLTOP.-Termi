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
		11: return "Fogata"
		12: return "Mena Carbón (C)"
		13: return "Mena Hierro (Fe)"
		14: return "Mena Cobre (Cu)"
		15: return "Mena Estaño (Sn)"
		16: return "Mena Oro (Au)"
		17: return "Mena Plata (Ag)"
		18: return "Mena Silicio (Si)"
		19: return "Mena Azufre (S)"
		20: return "Mena Aluminio (Al)"
		21: return "Mena Titanio (Ti)"
		22: return "Mena Litio (Li)"
		23: return "Carne Cruda"
		24: return "Palos"
		26: return "Carne Asada"
		27: return "Lana"
		28: return "Cuero"
		29: return "Fogata"
		30: return "Carbón (C)"
		31: return "Hierro Bruto (Fe)"
		32: return "Cobre Bruto (Cu)"
		33: return "Estaño Bruto (Sn)"
		34: return "Oro Bruto (Au)"
		35: return "Plata Bruta (Ag)"
		36: return "Silicio Bruto (Si)"
		37: return "Azufre (S)"
		38: return "Aluminio Bruto (Al)"
		39: return "Titanio Bruto (Ti)"
		40: return "Litio Bruto (Li)"
		41: return "Lingote Hierro (Fe)"
		42: return "Lingote Cobre (Cu)"
		43: return "Lingote Estaño (Sn)"
		44: return "Lingote Oro (Au)"
		45: return "Lingote Plata (Ag)"
		46: return "Cristal Silicio (Si)"
		47: return "Lingote Aluminio (Al)"
		48: return "Lingote Titanio (Ti)"
		49: return "Celda Litio (Li)"
		50: return "Lingote Bronce"
		51: return "Lingote Acero"
		52: return "Aleación Titanio"
		53: return "Cristal Reforzado"
		54: return "Pólvora (S+C)"
		55: return "Antorcha"
		56: return "Linterna Prisma"
		60: return "Espada Madera"
		61: return "Espada Piedra"
		62: return "Espada Cobre"
		63: return "Espada Bronce"
		64: return "Espada Hierro"
		65: return "Espada Acero"
		66: return "Espada Titanio"
		70: return "Pico Madera"
		71: return "Pico Piedra"
		72: return "Pico Cobre"
		73: return "Pico Bronce"
		74: return "Pico Hierro"
		75: return "Pico Acero"
		76: return "Pico Titanio"
		80: return "Hacha Madera"
		81: return "Hacha Piedra"
		82: return "Hacha Cobre"
		83: return "Hacha Bronce"
		84: return "Hacha Hierro"
		85: return "Hacha Acero"
		86: return "Hacha Titanio"
		88: return "Escudo"
		90: return "Mesa de Crafteo"
		91: return "Horno Fundición"
		92: return "Cofre"
		93: return "Cama"
		94: return "Farol Luminoso"
		95: return "Silla Madera"
		96: return "Mesa Madera"
		_: return "Ítem"

static func get_tier_color(tier: int) -> Color:
	match tier:
		0: return Color("#A87444") # Madera
		1: return Color("#8E98A8") # Piedra
		2: return Color("#D27842") # Cobre
		3: return Color("#C89B48") # Bronce
		4: return Color("#CFD8E4") # Hierro
		5: return Color("#6E7B90") # Acero
		_: return Color("#78D8F0") # Titanio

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
		11, 29: return Color("#F2882A")
		23: return Color("#C94A52")
		24: return Color("#9E6B40")
		26: return Color("#8C4828")
		27: return Color("#ECE6D8")
		28: return Color("#9E5B34")
		30, 12: return Color("#30343E")
		31, 13, 41: return Color("#C89D82")
		32, 14, 42: return Color("#D27842")
		33, 15, 43: return Color("#B4C0CA")
		34, 16, 44: return Color("#F0C236")
		35, 17, 45: return Color("#DCE6F2")
		36, 18, 46: return Color("#7CA4CE")
		37, 19: return Color("#E2D436")
		38, 20, 47: return Color("#C2CCD8")
		39, 21, 48: return Color("#7C90B2")
		40, 22, 49: return Color("#DF82BA")
		50: return Color("#C89B48")
		51: return Color("#687488")
		52: return Color("#78D8F0")
		53: return Color("#A8EEFA")
		54: return Color("#5A5E68")
		55: return Color("#F4B942")
		56: return Color("#2EC4B6")
		88: return Color("#8E643C")
		90: return Color("#B4804C")
		91: return Color("#6E7480")
		92: return Color("#A8703B")
		93: return Color("#C63E4A")
		94: return Color("#F8CF62")
		95, 96: return Color("#A06E42")
		_:
			if id >= 60 and id <= 66: return get_tier_color(id - 60)
			if id >= 70 and id <= 76: return get_tier_color(id - 70)
			if id >= 80 and id <= 86: return get_tier_color(id - 80)
			return Color("#8892A2")

static func get_mob_texture(key: String) -> ImageTexture:
	if _mob_cache.has(key):
		return _mob_cache[key] as ImageTexture
	# Texturas pixel-art procedurales 32x32 con sombreado direccional y grano de pelaje/lana/plumas
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		var v_grad: float = float(y) / 31.0 # 0 arriba (más luz) -> 1 abajo (sombra suave)
		for x in range(32):
			var c: Color = Color.WHITE
			var fur_streak: float = (_hash(x, y / 2, 101) - 0.5) * 0.08
			match key:
				"sheep_wool":
					var cx: int = x % 6
					var cy: int = (y + (x / 6) * 3) % 6
					var curl_edge: bool = (cx == 0 or cy == 0)
					var curl_hi: bool = (cx == 2 and cy == 2) or (cx == 3 and cy == 2)
					var base_w: Color = Color("#F4EFE4") if not curl_edge else Color("#CFC4AE")
					if curl_hi:
						base_w = Color("#FFFBF2")
					c = _jitter(base_w, 0.04, x, y, 11).darkened(v_grad * 0.14)
				"sheep_face":
					c = _jitter(Color("#D4B89B"), 0.045, x, y, 12).darkened(v_grad * 0.12)
					if y < 7:
						var curl_top: bool = ((x + y * 2) % 5 == 0)
						c = _jitter(Color("#F4EFE4") if not curl_top else Color("#D4C8B4"), 0.04, x, y, 13)
					elif y >= 21 and x >= 10 and x <= 21:
						c = _jitter(Color("#AE826A"), 0.04, x, y, 14)
						if (y == 24 or y == 25) and (x == 12 or x == 13 or x == 18 or x == 19):
							c = Color("#5A3E30")
				"deer_fur":
					var base_d: Color = Color("#B07646").darkened(v_grad * 0.16)
					if y < 5:
						base_d = base_d.darkened(0.10) # Lomo más oscuro
					elif y > 24:
						base_d = Color("#E6D2B4") # Vientre crema
					var spot: bool = ((x >= 6 and x <= 9 and y >= 8 and y <= 11) or (x >= 21 and x <= 24 and y >= 9 and y <= 12) or (x >= 13 and x <= 16 and y >= 15 and y <= 18) or (x >= 7 and x <= 9 and y >= 19 and y <= 21) or (x >= 22 and x <= 24 and y >= 18 and y <= 20))
					if spot:
						base_d = Color("#F2E4CA")
					c = _jitter(base_d, 0.05, x, y, 21)
					c = Color(clampf(c.r + fur_streak, 0.0, 1.0), clampf(c.g + fur_streak, 0.0, 1.0), clampf(c.b + fur_streak, 0.0, 1.0), 1.0)
				"deer_dark":
					c = _jitter(Color("#52331E"), 0.045, x, y, 22).darkened(v_grad * 0.18)
					if y >= 25:
						c = _jitter(Color("#241812"), 0.03, x, y, 23) # Pezuña definida
				"fox_fur":
					var base_f: Color = Color("#E26A24").darkened(v_grad * 0.14)
					if y < 6:
						base_f = Color("#B84C16") # Sombreado dorsal
					elif y > 23:
						base_f = Color("#F6EFE4") # Pecho crema
					c = _jitter(base_f, 0.05, x, y, 31)
					c = Color(clampf(c.r + fur_streak, 0.0, 1.0), clampf(c.g + fur_streak, 0.0, 1.0), clampf(c.b + fur_streak, 0.0, 1.0), 1.0)
				"fox_cream":
					c = _jitter(Color("#F6EFE4"), 0.04, x, y, 33).darkened(v_grad * 0.09)
				"bird_feather":
					var row_f: int = y / 5
					var col_f: int = (x + (row_f % 2) * 3) % 6
					var is_rim: bool = (y % 5 == 4) or (col_f == 0)
					var base_b: Color = Color("#F4EFE6") if not is_rim else Color("#C8B99E")
					if y >= 10 and y <= 18 and x >= 6 and x <= 25:
						base_b = base_b.lerp(Color("#D8C29C"), 0.45)
					c = _jitter(base_b, 0.04, x, y, 41).darkened(v_grad * 0.12)
				"cat_orange":
					# Pelaje atigrado cálido realista para Tomate (rayas tabby + degradado + panza crema)
					var stripe_wave: int = int(sin(float(x) * 0.35) * 2.0)
					var is_tabby: bool = ((y + stripe_wave) % 7 == 0) or ((y + stripe_wave) % 7 == 1 and x % 2 == 0) or ((x % 9 == 0) and y < 22)
					var base_c: Color = Color("#F29238") if not is_tabby else Color("#B85816")
					if y < 5:
						base_c = base_c.lightened(0.06)
					elif y > 25:
						base_c = Color("#FAF0DF") # Barriga y bordes crema suave
					c = _jitter(base_c, 0.045, x, y, 51).darkened(v_grad * 0.10)
					c = Color(clampf(c.r + fur_streak, 0.0, 1.0), clampf(c.g + fur_streak, 0.0, 1.0), clampf(c.b + fur_streak, 0.0, 1.0), 1.0)
				"cat_cream":
					c = _jitter(Color("#FAF0DF"), 0.035, x, y, 52).darkened(v_grad * 0.08)
					if y >= 27:
						c = _jitter(Color("#FFF9EE"), 0.025, x, y, 54) # Patitas claras
				"cat_pink":
					c = _jitter(Color("#F2A6AE"), 0.04, x, y, 55).darkened(v_grad * 0.10)
				"ash_armor":
					c = _jitter(Color("#202636"), 0.045, x, y, 61).darkened(v_grad * 0.12)
					if x == 15 or x == 16 or y == 15:
						if (x + y) % 2 == 0:
							c = Color("#2EC4B6")
					if y <= 1 or y >= 30 or x <= 1 or x >= 30:
						c = Color("#3A4560")
				"ash_face":
					c = _jitter(Color("#1A1E2C"), 0.04, x, y, 62)
					if (y >= 12 and y <= 15) and ((x >= 6 and x <= 10) or (x >= 21 and x <= 25)):
						c = Color("#FFB833")
					elif y >= 22 and y <= 24 and x >= 10 and x <= 21:
						c = Color("#2EC4B6")
				"boss_bark":
					var groove: bool = (x % 5 == 0 or (x + y / 4) % 9 == 0)
					c = _jitter(Color("#4A3528") if not groove else Color("#2C1E14"), 0.05, x, y, 71).darkened(v_grad * 0.14)
					if (x >= 14 and x <= 17) and y >= 8 and y <= 23:
						c = Color("#F4B942")
				"boss_moss":
					c = _jitter(Color("#468640"), 0.07, x, y, 72).darkened(v_grad * 0.14)
				"villager_robe":
					var fold: bool = (x % 6 == 0)
					c = _jitter(Color("#3C727E") if not fold else Color("#2C5862"), 0.045, x, y, 81).darkened(v_grad * 0.12)
					if y >= 18 and y <= 21:
						c = _jitter(Color("#7A4E2C"), 0.04, x, y, 85) # Cinturón de cuero
					if y >= 18 and y <= 21 and x >= 14 and x <= 17:
						c = Color("#F4B942") # Hebilla dorada
				"villager_skin":
					c = _jitter(Color("#E4B690"), 0.035, x, y, 82).darkened(v_grad * 0.08)
					if y < 6:
						c = _jitter(Color("#6A4428"), 0.05, x, y, 83) # Cabello
				"villager_hat":
					var weave: bool = ((x + y) % 4 == 0)
					c = _jitter(Color("#CFA458") if not weave else Color("#B4883E"), 0.05, x, y, 84)
					if y >= 25:
						c = Color("#8E3C3C")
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
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col: Color = get_item_color(id)

	if (id >= 1 and id <= 22) or id == 53 or (id >= 90 and id <= 96):
		# Bloques, menas periódicas y muebles (cubo 16x16 con borde y detalle)
		var top_c: Color = col.lightened(0.16)
		var side_c: Color = col.darkened(0.18)
		if id == 1:
			top_c = Color("#5A8E44"); side_c = Color("#785438")
		elif id >= 12 and id <= 22:
			top_c = Color("#747B85"); side_c = Color("#626872")
		for y in range(2, 14):
			for x in range(2, 14):
				var is_b: bool = (x == 2 or x == 13 or y == 2 or y == 13)
				var c: Color = side_c if y >= 6 else top_c
				if id >= 12 and id <= 22 and ((x in [4, 5, 10, 11] and y in [4, 5, 9, 10]) or (x == 7 and y == 7)):
					c = col
				elif id == 8 and ((x >= 5 and x <= 7 and y >= 5 and y <= 7) or (x >= 9 and x <= 11 and y >= 8 and y <= 11)):
					c = Color("#7AF8F0")
				elif id == 91 and x >= 5 and x <= 10 and y >= 8 and y <= 12:
					c = Color("#F8962E") # Boca del horno
				elif id == 92 and x >= 7 and x <= 8 and y >= 6 and y <= 8:
					c = Color("#F4C442") # Cierre cofre
				elif id == 93 and y < 6:
					c = Color("#EFECE4") # Almohada cama
				elif id == 94 and x >= 5 and x <= 10 and y >= 5 and y <= 10:
					c = Color("#FFE478") # Farol
				if is_b:
					c = c.darkened(0.45)
				img.set_pixel(x, y, _jitter(c, 0.04, x, y, id * 7))
	elif id >= 30 and id <= 40:
		# Minerales brutos (pepita orgánica pixel-art)
		for y in range(4, 13):
			for x in range(4, 13):
				if abs(x - 7.5) + abs(y - 7.5) < 5.6:
					var c: Color = col.lightened(0.22) if (x < 8 and y < 8) else col.darkened(0.14)
					img.set_pixel(x, y, _jitter(c, 0.05, x, y, id))
	elif id >= 41 and id <= 52:
		# Lingotes / Aleaciones (barra trapezoidal brillante)
		for y in range(5, 12):
			var pad: int = 2 if y >= 8 else 3
			for x in range(pad, 16 - pad):
				var is_b: bool = (x == pad or x == 15 - pad or y == 5 or y == 11)
				var c: Color = col.lightened(0.25) if y <= 7 else col.darkened(0.12)
				if is_b: c = col.darkened(0.48)
				img.set_pixel(x, y, _jitter(c, 0.03, x, y, id))
	elif id == 54:
		# Pólvora
		for y in range(6, 13):
			for x in range(4, 12):
				if abs(x - 7.5) + (12 - y) < 5.5:
					img.set_pixel(x, y, _jitter(Color("#5A5E68"), 0.09, x, y, 54))
	elif id == 55:
		# Antorcha
		for y in range(6, 15):
			img.set_pixel(7, y, Color("#7A4E2D")); img.set_pixel(8, y, Color("#5E3A20"))
		for y in range(2, 6):
			for x in range(6, 10):
				img.set_pixel(x, y, Color("#FFE066") if y <= 3 else Color("#F28828"))
	elif id == 56:
		# Linterna Prisma
		for y in range(3, 14):
			for x in range(4, 12):
				if x == 4 or x == 11 or y == 3 or y == 13:
					img.set_pixel(x, y, Color("#3E495C"))
				else:
					img.set_pixel(x, y, Color("#7AF8F0") if (x >= 6 and x <= 9 and y >= 6 and y <= 10) else Color("#2EC4B6"))
	elif id >= 60 and id <= 66:
		# Espadas progresivas
		for i in range(5, 14):
			img.set_pixel(i, 15 - i, col.lightened(0.15))
			img.set_pixel(i - 1, 15 - i, col.darkened(0.15))
		img.set_pixel(4, 11, Color("#6A4024")); img.set_pixel(3, 12, Color("#5C3920")); img.set_pixel(2, 13, Color("#402614"))
		img.set_pixel(4, 10, Color("#F4B942")); img.set_pixel(5, 11, Color("#F4B942")); img.set_pixel(6, 12, Color("#F4B942"))
	elif id >= 70 and id <= 76:
		# Picos progresivos
		for i in range(4, 14):
			img.set_pixel(i, 15 - i, Color("#7A4E2D"))
		for x in range(3, 12):
			img.set_pixel(x, 3, col.lightened(0.12)); img.set_pixel(x, 4, col.darkened(0.18))
		for y in range(4, 10):
			img.set_pixel(11, y, col.lightened(0.12)); img.set_pixel(12, y, col.darkened(0.18))
	elif id >= 80 and id <= 86:
		# Hachas progresivas
		for i in range(4, 14):
			img.set_pixel(i, 15 - i, Color("#7A4E2D"))
		for y in range(3, 9):
			for x in range(7, 13):
				img.set_pixel(x, y, col.lightened(0.10) if x >= 10 else col.darkened(0.16))
	elif id == 88:
		# Escudo
		for y in range(2, 14):
			var w: int = 4 if y < 10 else (14 - y)
			for x in range(8 - w, 8 + w):
				var is_b: bool = (x == 8 - w or x == 7 + w or y == 2 or y == 13)
				img.set_pixel(x, y, Color("#C8D2DE") if is_b else Color("#8A5E36"))
	elif id == 23 or id == 26:
		var meat: Color = Color("#C94A52") if id == 23 else Color("#8C4828")
		var hi: Color = Color("#E88C90") if id == 23 else Color("#C47242")
		for y in range(4, 13):
			for x in range(3, 13):
				if abs(x - 7.5) + abs(y - 8.0) < 6.2:
					img.set_pixel(x, y, hi if (x >= 6 and x <= 9 and y >= 6 and y <= 8) else meat)
	elif id == 24:
		for i in range(3, 13):
			img.set_pixel(i, 15 - i, Color("#9E6B40"))
			img.set_pixel(i, 14 - i, Color("#784E2C"))
	elif id == 27 or id == 28:
		for y in range(3, 13):
			for x in range(3, 13):
				img.set_pixel(x, y, _jitter(col, 0.06, x, y, id))
	elif id == 29:
		for x in range(2, 14):
			img.set_pixel(x, 12, Color("#6E482C")); img.set_pixel(x, 13, Color("#4E321E"))
		for y in range(5, 12):
			for x in range(5, 11):
				if abs(x - 7.5) + (11 - y) * 0.6 < 4.5:
					img.set_pixel(x, y, Color("#FFE26A") if y >= 8 else Color("#F26C22"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache[id] = tex
	return tex
