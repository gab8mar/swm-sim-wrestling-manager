class_name SeedGenerator
extends RefCounted
## Generador del universo ficticio v3: 10 empresas (1★-5★), rosters escalados, reparto multi-show y salarios por tier.

const TERRITORY_NAMES := {
	"Chile": {
		"first": ["Matías", "Benjamín", "Tomás", "Cristóbal", "Ignacio", "Felipe", "Joaquín", "Nicolás", "Vicente", "Sebastián"],
		"last": ["Soto", "Rojas", "Araya", "Contreras", "Fuenzalida", "Valdés", "Munoz", "Sepúlveda", "Paredes", "Tapia"],
		"gimmicks": ["Cóndor Austral", "Furia del Bio-Bío", "Estrella Mapuche", "Guerrero de Valparaíso", "Rayo Andino", "Sombra de Atacama", "Toro Patagón", "Halcón de Santiago", "Centella del Sur", "Titán del Pacífico", "Lobo de Chiloé", "Gladiador Austral"],
		"styles": {"High-Flyer": 35, "Técnico": 30, "Brawler": 18, "Showman": 10, "Strong Style": 5, "Powerhouse": 2},
		"role_heel_prob": 0.40,
	},
	"Argentina": {
		"first": ["Lucas", "Santiago", "Mateo", "Lautaro", "Facundo", "Martín", "Agustín", "Franco", "Valentín", "Ezequiel"],
		"last": ["Gómez", "Fernández", "Romero", "Pereyra", "Acosta", "Medina", "Benítez", "Sosa", "Álvarez", "Molina"],
		"gimmicks": ["El Porteño Bravo", "Gaucho de Acero", "Tango Letal", "León del Obelisco", "Ciclón Pampeano", "El Pibe Dinamita", "Coloso del Plata", "Fiera de Avellaneda", "Relámpago Sur", "Machete Criollo", "Sombra del Abasto", "Patrón del Ring"],
		"styles": {"Brawler": 32, "Técnico": 28, "Showman": 20, "Powerhouse": 10, "High-Flyer": 8, "Strong Style": 2},
		"role_heel_prob": 0.45,
	},
	"México": {
		"first": ["Mateo", "Diego", "Alejandro", "Javier", "Carlos", "Luis", "Héctor", "Raúl", "Emilio", "Sebastián"],
		"last": ["Vargas", "Mendoza", "Morales", "Reyes", "Castillo", "Salazar", "Delgado", "Cortés", "Ibarra", "Fuentes"],
		"gimmicks": ["El Halcón Dorado", "Relámpago Azul", "Furia Azteca", "Águila Nocturna", "Sombra Plateada", "Dragón del Sol", "Tigre de Barrio", "Ciclón Rojo", "Espectro Maya", "Estrella Fugaz", "Jaguar Blanco", "Cometa Sur"],
		"styles": {"High-Flyer": 52, "Técnico": 26, "Showman": 10, "Brawler": 6, "Powerhouse": 4, "Strong Style": 2},
		"role_heel_prob": 0.36,
	},
	"Europa": {
		"first": ["Lukas", "Henrik", "Viktor", "Matteo", "Bastian", "Arthur", "Soren", "Nikolai", "Kilian", "Marcel"],
		"last": ["Vogel", "Lindqvist", "Kowalski", "Moretti", "Weber", "Mercier", "Novak", "Richter", "Bauer", "Albrecht"],
		"gimmicks": ["Barón del Rin", "El Coloso Nórdico", "Comandante Acero", "Sir Kensington", "Gladiador Alpino", "Torre de Praga", "Duque Sombrío", "El Verdugo Franco", "Lobo Báltico", "Centurión Gris", "Maestro Técnico", "Titán de Hierro"],
		"styles": {"Powerhouse": 32, "Técnico": 35, "Brawler": 16, "Strong Style": 12, "Showman": 3, "High-Flyer": 2},
		"role_heel_prob": 0.58,
	},
	"EE. UU.": {
		"first": ["Logan", "Mason", "Tyler", "Brandon", "Cody", "Hunter", "Derrick", "Austin", "Trevor", "Shane"],
		"last": ["Mercer", "Vance", "Calloway", "Stryker", "Boone", "Miller", "Sterling", "Hayes", "Brooks", "Steele"],
		"gimmicks": ["El Forajido", "Dinero Puro", "Rayo de Texas", "Furia Urbana", "El Showstopper", "Martillo Jack", "Icono Dorado", "Rebelde 77", "Máquina Alpha", "Estrella Hollywood", "Toro Salvaje", "Señor Impacto"],
		"styles": {"Brawler": 34, "Showman": 32, "Powerhouse": 16, "Técnico": 10, "High-Flyer": 6, "Strong Style": 2},
		"role_heel_prob": 0.45,
	},
	"Japón": {
		"first": ["Kenji", "Hiroshi", "Takeshi", "Daiki", "Shinji", "Ryo", "Kaito", "Tatsuya", "Satoshi", "Masaru"],
		"last": ["Takahashi", "Kobayashi", "Nakamura", "Watanabe", "Fujimoto", "Saito", "Ishikawa", "Morita", "Aoki", "Kurosawa"],
		"gimmicks": ["León de Tokio", "Espíritu de Acero", "Sable Carmesí", "Dragón del Norte", "Samurái Gris", "Fuerza Budoka", "Tormenta Kaze", "Relámpago Kyokushin", "Ogro Dorado", "Lanza Imperial", "Maestro Shido", "Alma Invicta"],
		"styles": {"Strong Style": 55, "Técnico": 25, "High-Flyer": 10, "Powerhouse": 6, "Brawler": 3, "Showman": 1},
		"role_heel_prob": 0.30,
	},
	"Mundial": {
		"first": ["Marcus", "Dante", "Axel", "Roman", "Kael", "Vikram", "Soren", "Rafael", "Kaito", "Liam"],
		"last": ["Vance", "Valkyrie", "Sterling", "Blackwood", "Morales", "Kurosawa", "Richter", "Cross", "Mercer", "Dragunov"],
		"gimmicks": ["El Emperador", "Apex Mundial", "Rey del Main Event", "Fénix Supremo", "Coloso Titan", "Sombra Global", "Huracán Prime", "El Soberano", "Tempestad", "Icono Invicto", "Guerrero Omega", "Leyenda Viva"],
		"styles": {"Showman": 25, "Powerhouse": 22, "Técnico": 20, "High-Flyer": 15, "Brawler": 12, "Strong Style": 6},
		"role_heel_prob": 0.45,
	},
}

const COMPANY_PRESETS: Array[Dictionary] = [
	# 1★ (LOCAL): Chile y Argentina, 10-14 luchadores, $50-$250
	{
		"name": "Lucha Libre Austral",
		"country": "Chile",
		"tier": "LOCAL",
		"stars": 1,
		"budget": 18000,
		"prestige": 16,
		"gym_status": "RENTED",
		"gym_monthly_cost": 900,
		"roster_size": 12,
		"shows": [
			{"name": "Batalla del Sur", "day": "Domingo", "category": "MAIN", "color": "#FFE600", "matches": 4},
		],
	},
	{
		"name": "Federación Porteña de Catch",
		"country": "Argentina",
		"tier": "LOCAL",
		"stars": 1,
		"budget": 19500,
		"prestige": 18,
		"gym_status": "RENTED",
		"gym_monthly_cost": 950,
		"roster_size": 12,
		"shows": [
			{"name": "Noche de Catch", "day": "Sábado", "category": "MAIN", "color": "#38BDF8", "matches": 4},
		],
	},
	# 2★ (PROVINCIAL): Indies EE. UU. y Europa, 16-22 luchadores, $300-$900
	{
		"name": "Midwest Pro Underground",
		"country": "EE. UU.",
		"tier": "PROVINCIAL",
		"stars": 2,
		"budget": 85000,
		"prestige": 34,
		"gym_status": "RENTED",
		"gym_monthly_cost": 2200,
		"roster_size": 19,
		"shows": [
			{"name": "Underground Brawl", "day": "Viernes", "category": "MAIN", "color": "#EF4444", "matches": 4},
		],
	},
	{
		"name": "Britania Independent Wrestling",
		"country": "Europa",
		"tier": "PROVINCIAL",
		"stars": 2,
		"budget": 90000,
		"prestige": 36,
		"gym_status": "RENTED",
		"gym_monthly_cost": 2400,
		"roster_size": 19,
		"shows": [
			{"name": "Crown & Mat", "day": "Sábado", "category": "MAIN", "color": "#F97316", "matches": 4},
		],
	},
	# 3★ (NATIONAL): AAA (México), TNA (EE. UU.), Europa Top (Europa max 3★), 26-34 luchadores, $1,200-$4,500
	{
		"name": "Caravana Estelar Lucha Libre",
		"country": "México",
		"tier": "NATIONAL",
		"stars": 3,
		"budget": 460000,
		"prestige": 60,
		"gym_status": "RENTED",
		"gym_monthly_cost": 5500,
		"roster_size": 30,
		"shows": [
			{"name": "Caravana Estelar", "day": "Viernes", "category": "MAIN", "color": "#FFE600", "matches": 5},
			{"name": "Furia en el Ring", "day": "Miércoles", "category": "SECONDARY", "color": "#22C55E", "matches": 4},
		],
	},
	{
		"name": "Impacto Total Pro",
		"country": "EE. UU.",
		"tier": "NATIONAL",
		"stars": 3,
		"budget": 430000,
		"prestige": 57,
		"gym_status": "RENTED",
		"gym_monthly_cost": 5200,
		"roster_size": 28,
		"shows": [
			{"name": "Zona de Impacto", "day": "Jueves", "category": "MAIN", "color": "#38BDF8", "matches": 5},
		],
	},
	{
		"name": "EuroCatch Championship",
		"country": "Europa",
		"tier": "NATIONAL",
		"stars": 3,
		"budget": 480000,
		"prestige": 62,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"roster_size": 30,
		"shows": [
			{"name": "EuroCatch Prime", "day": "Viernes", "category": "MAIN", "color": "#A855F7", "matches": 5},
			{"name": "Copa Continental", "day": "Martes", "category": "SECONDARY", "color": "#F97316", "matches": 4},
		],
	},
	# 4★ (INTERNATIONAL): CMLL (México), AEW (EE. UU.), 38-48 luchadores, $5,000-$18,000
	{
		"name": "Consejo Nacional de Lucha",
		"country": "México",
		"tier": "INTERNATIONAL",
		"stars": 4,
		"budget": 2400000,
		"prestige": 79,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"roster_size": 42,
		"shows": [
			{"name": "Viernes de Arena", "day": "Viernes", "category": "MAIN", "color": "#FFE600", "matches": 6},
			{"name": "Martes de Coliseo", "day": "Martes", "category": "SECONDARY", "color": "#EF4444", "matches": 5},
		],
	},
	{
		"name": "Élite Mundial Pro",
		"country": "EE. UU.",
		"tier": "INTERNATIONAL",
		"stars": 4,
		"budget": 2800000,
		"prestige": 82,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"roster_size": 44,
		"shows": [
			{"name": "Dinamita Estelar", "day": "Miércoles", "category": "MAIN", "color": "#FFE600", "matches": 6},
			{"name": "Choque de Élites", "day": "Sábado", "category": "SECONDARY", "color": "#38BDF8", "matches": 5},
		],
	},
	# 5★ (WORLD): WWE (Mundial), 3 shows (2 principales + 1 filial), 60-72 luchadores, $20,000-$120,000+
	{
		"name": "World Wrestling Titans",
		"country": "Mundial",
		"tier": "WORLD",
		"stars": 5,
		"budget": 12000000,
		"prestige": 95,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"roster_size": 66,
		"shows": [
			{"name": "Titans RAW", "day": "Lunes", "category": "MAIN", "color": "#EF4444", "matches": 6},
			{"name": "Titans Smack", "day": "Viernes", "category": "MAIN", "color": "#38BDF8", "matches": 6},
			{"name": "Titans Academia", "day": "Martes", "category": "DEVELOPMENTAL", "color": "#FFE600", "matches": 4},
		],
	},
]


static func seed_universe(db: Node, seed_value: int = 2026, force: bool = false) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "DB cerrada"}

	if not force and db.count("companies") > 0:
		return {
			"ok": true,
			"skipped": true,
			"companies": db.count("companies"),
			"brands": db.count("brands"),
			"wrestlers": db.count("wrestlers"),
			"titles": db.count("titles"),
		}

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	if force:
		_clear_all_tables(db)

	if not db.begin_transaction():
		return {"ok": false, "reason": "No se pudo iniciar transacción"}

	var companies_created := 0
	var brands_created := 0
	var titles_created := 0
	var wrestlers_created := 0

	for preset in COMPANY_PRESETS:
		var tier_code: String = str(preset["tier"])
		var stars: int = int(preset["stars"])
		var company_id: int = db.insert_row("companies", {
			"name": preset["name"],
			"country": preset["country"],
			"tier": tier_code,
			"budget": preset["budget"],
			"prestige": preset["prestige"],
			"gym_status": preset["gym_status"],
			"gym_monthly_cost": preset["gym_monthly_cost"],
			"is_player": 0,
		})
		if company_id <= 0:
			db.rollback()
			return {"ok": false, "reason": "Fallo al insertar empresa"}
		companies_created += 1

		var shows: Array = preset["shows"]
		var brand_ids: Array[int] = []
		var brand_rosters: Dictionary = {}
		for sh in shows:
			var cat: String = str(sh.get("category", "MAIN"))
			var b_id: int = db.insert_row("brands", {
				"company_id": company_id,
				"name": sh["name"],
				"show_day": sh["day"],
				"is_developmental": 1 if cat == "DEVELOPMENTAL" else 0,
				"category": cat,
				"color_hex": sh.get("color", "#FFE600"),
				"logo_key": "ring",
				"match_count": int(sh.get("matches", 4)),
			})
			if b_id <= 0:
				db.rollback()
				return {"ok": false, "reason": "Fallo al insertar marca"}
			brand_ids.append(b_id)
			brand_rosters[b_id] = []
			brands_created += 1

		# Staff inicial acorde al tier
		db.insert_row("staff", {
			"company_id": company_id,
			"name": _random_person_name(preset["country"], rng),
			"role": "BOOKER",
			"skill_level": clampi(6 + stars * 2 + rng.randi_range(0, 3), 5, 20),
			"salary": 250 * stars,
		})
		db.insert_row("staff", {
			"company_id": company_id,
			"name": _random_person_name(preset["country"], rng),
			"role": "TRAINER",
			"skill_level": clampi(5 + stars * 2 + rng.randi_range(0, 3), 5, 20),
			"salary": 200 * stars,
		})

		# Generar roster del tamaño exacto y repartirlo entre todas las marcas de la empresa
		var roster_size: int = int(preset["roster_size"])
		var num_brands: int = brand_ids.size()
		for idx in range(roster_size):
			var target_brand_idx: int = idx % num_brands
			var target_brand_id: int = brand_ids[target_brand_idx]
			var is_dev_brand: bool = str(shows[target_brand_idx].get("category", "MAIN")) == "DEVELOPMENTAL"

			var w_status := "LOWCARD"
			if is_dev_brand:
				w_status = "LOWCARD" if idx % 3 != 0 else "MIDCARD"
			else:
				var ratio := float(idx) / maxf(float(roster_size), 1.0)
				if ratio < 0.22:
					w_status = "MAIN_EVENT"
				elif ratio < 0.62:
					w_status = "MIDCARD"
				else:
					w_status = "LOWCARD"

			var w_country: String = str(preset["country"])
			if w_country == "Mundial":
				var global_pool := ["EE. UU.", "México", "Europa", "Japón", "Chile", "Argentina"]
				w_country = global_pool[(idx + companies_created) % global_pool.size()]

			var w_dict := _build_wrestler_dict(w_country, tier_code, stars, w_status, rng, idx + companies_created * 100)
			var w_id: int = db.insert_row("wrestlers", w_dict)
			if w_id <= 0:
				db.rollback()
				return {"ok": false, "reason": "Fallo al insertar luchador"}
			db.execute("INSERT INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);", [w_id, target_brand_id])
			brand_rosters[target_brand_id].append(w_id)
			wrestlers_created += 1

		# Títulos por marca principal y secundaria
		for bi in range(brand_ids.size()):
			var b_id: int = brand_ids[bi]
			var b_info: Dictionary = shows[bi]
			var b_roster: Array = brand_rosters[b_id]
			if b_roster.size() < 3:
				continue
			if str(b_info.get("category", "MAIN")) == "DEVELOPMENTAL":
				var dev_t: int = _insert_title_with_reign(db, company_id, b_id, "Campeonato %s" % str(b_info["name"]), "LOWCARD", int(b_roster[0]))
				if dev_t > 0:
					titles_created += 1
			else:
				var wt: int = _insert_title_with_reign(db, company_id, b_id, "Campeonato Mundial %s" % str(b_info["name"]), "WORLD", int(b_roster[0]))
				var mt: int = _insert_title_with_reign(db, company_id, b_id, "Campeonato Midcard %s" % str(b_info["name"]), "MIDCARD", int(b_roster[1]))
				if wt > 0:
					titles_created += 1
				if mt > 0:
					titles_created += 1
				if stars >= 3 and b_roster.size() > 4:
					var lt: int = _insert_title_with_reign(db, company_id, b_id, "Campeonato Jr. %s" % str(b_info["name"]), "LOWCARD", int(b_roster[4]))
					if lt > 0:
						titles_created += 1

	# 12 agentes libres variados
	var fa_countries := ["Chile", "Argentina", "México", "EE. UU.", "Europa", "Japón"]
	for c_idx in range(fa_countries.size()):
		for f_idx in range(2):
			var fa := _build_wrestler_dict(fa_countries[c_idx], "PROVINCIAL", 2, "MIDCARD" if f_idx == 0 else "LOWCARD", rng, 7000 + c_idx * 10 + f_idx)
			fa["wants_change"] = 1
			if db.insert_row("wrestlers", fa) > 0:
				wrestlers_created += 1

	# 6 leyendas retiradas para regens
	for r_idx in range(fa_countries.size()):
		var legend := _build_wrestler_dict(fa_countries[r_idx], "WORLD", 5, "RETIRED", rng, 9000 + r_idx)
		legend["age"] = rng.randi_range(47, 56)
		legend["retirement_age"] = legend["age"] - 1
		legend["popularity"] = rng.randi_range(78, 95)
		legend["salary"] = 0
		if db.insert_row("wrestlers", legend) > 0:
			wrestlers_created += 1

	db.set_db_meta("current_week", "1")
	db.set_db_meta("universe_version", "3")

	if not db.commit():
		db.rollback()
		return {"ok": false, "reason": "Fallo al confirmar transacción de semillas"}

	return {
		"ok": true,
		"skipped": false,
		"companies": companies_created,
		"brands": brands_created,
		"titles": titles_created,
		"wrestlers": wrestlers_created,
	}


static func _insert_title_with_reign(db: Node, company_id: int, brand_id: int, title_name: String, tier: String, holder_id: int) -> int:
	var t_id: int = db.insert_row("titles", {
		"brand_id": brand_id,
		"name": title_name,
		"tier": tier,
		"current_holder_id": holder_id,
	})
	if t_id > 0:
		db.execute("INSERT OR IGNORE INTO title_brands (title_id, brand_id) VALUES (?, ?);", [t_id, brand_id])
		if holder_id > 0:
			db.insert_row("title_reigns", {
				"title_id": t_id,
				"wrestler_id": holder_id,
				"company_id": company_id,
				"start_week": 1,
				"end_week": null,
				"defenses": 0,
			})
	return t_id


static func _clear_all_tables(db: Node) -> void:
	db.execute("PRAGMA foreign_keys = OFF;")
	var tables := [
		"shows_history", "lawsuits", "tryouts", "promises", "rivalries",
		"requests", "allies", "team_members", "teams", "title_reigns",
		"title_brands", "staff", "wrestler_brands", "titles", "wrestlers",
		"brands", "companies"
	]
	for t in tables:
		db.execute("DELETE FROM \"%s\";" % t)
	db.execute("DELETE FROM sqlite_sequence;")
	db.execute("PRAGMA foreign_keys = ON;")


static func _random_person_name(country: String, rng: RandomNumberGenerator) -> String:
	var pool: Dictionary = TERRITORY_NAMES.get(country, TERRITORY_NAMES["EE. UU."])
	var firsts: Array = pool["first"]
	var lasts: Array = pool["last"]
	return "%s %s" % [firsts[rng.randi_range(0, firsts.size() - 1)], lasts[rng.randi_range(0, lasts.size() - 1)]]


static func _pick_weighted_style(country: String, rng: RandomNumberGenerator) -> String:
	var pool: Dictionary = TERRITORY_NAMES.get(country, TERRITORY_NAMES["EE. UU."])
	var weights: Dictionary = pool["styles"]
	var total := 0
	for k in weights.keys():
		total += int(weights[k])
	var roll := rng.randi_range(1, total)
	var acc := 0
	for k in weights.keys():
		acc += int(weights[k])
		if roll <= acc:
			return str(k)
	return "Técnico"


static func _build_wrestler_dict(country: String, company_tier: String, tier_stars: int, status: String, rng: RandomNumberGenerator, salt: int) -> Dictionary:
	var pool: Dictionary = TERRITORY_NAMES.get(country, TERRITORY_NAMES["EE. UU."])
	var real_name := _random_person_name(country, rng)
	var gimmicks: Array = pool["gimmicks"]
	var gimmick_base: String = gimmicks[salt % gimmicks.size()]
	var suffixes: Array[String] = ["", " II", " Jr.", " Prime", " X", " III"]
	var suffix: String = suffixes[(salt / gimmicks.size()) % suffixes.size()]
	var gimmick_name: String = gimmick_base + suffix
	var style := _pick_weighted_style(country, rng)
	var role := "HEEL" if rng.randf() < float(pool["role_heel_prob"]) else "BABYFACE"
	if rng.randf() < 0.12:
		role = "TWEENER"

	var tier_bonus := (tier_stars - 1) * 8
	var status_bonus := 0
	if status == "MAIN_EVENT":
		status_bonus = 14
	elif status == "MIDCARD":
		status_bonus = 6

	var base_stat := 34 + tier_bonus + status_bonus
	var strength := clampi(base_stat + rng.randi_range(-10, 14), 20, 99)
	var speed := clampi(base_stat + rng.randi_range(-10, 14), 20, 99)
	var charisma := clampi(base_stat + rng.randi_range(-10, 14), 20, 99)
	var in_ring := clampi(base_stat + rng.randi_range(-8, 14), 20, 99)
	var agility := clampi(base_stat + rng.randi_range(-10, 14), 20, 99)
	var jumping := clampi(base_stat + rng.randi_range(-12, 12), 20, 99)
	var weight := rng.randi_range(76, 124)

	match style:
		"High-Flyer":
			speed = clampi(speed + 12, 20, 99)
			agility = clampi(agility + 14, 20, 99)
			jumping = clampi(jumping + 16, 20, 99)
			weight = rng.randi_range(68, 88)
		"Powerhouse":
			strength = clampi(strength + 14, 20, 99)
			weight = rng.randi_range(108, 145)
		"Strong Style":
			in_ring = clampi(in_ring + 10, 20, 99)
			strength = clampi(strength + 8, 20, 99)
		"Showman":
			charisma = clampi(charisma + 14, 20, 99)
		"Técnico":
			in_ring = clampi(in_ring + 12, 20, 99)
			agility = clampi(agility + 6, 20, 99)
		"Brawler":
			strength = clampi(strength + 8, 20, 99)

	var popularity := clampi(14 + tier_bonus + status_bonus + rng.randi_range(-8, 14), 8, 98)
	var avg_stats := float(strength + speed + charisma + in_ring + agility + jumping) / 6.0
	var salary := GameCatalog.calculate_wrestler_salary(company_tier, popularity, avg_stats)
	var age := rng.randi_range(20, 38)
	var retirement_age := clampi(age + rng.randi_range(6, 18), 38, 52)
	var appearance := GameCatalog.random_appearance(country, rng, tier_stars)

	if style == "High-Flyer":
		appearance["body"] = "light"
	elif style == "Powerhouse":
		appearance["body"] = "giant" if rng.randf() < 0.6 else "heavy"

	var sig := GameCatalog.SIGNATURE_MOVES[rng.randi_range(0, GameCatalog.SIGNATURE_MOVES.size() - 1)]
	var fin := GameCatalog.FINISHER_MOVES[rng.randi_range(0, GameCatalog.FINISHER_MOVES.size() - 1)]

	return {
		"real_name": real_name,
		"gimmick_name": gimmick_name,
		"country": country,
		"age": age,
		"retirement_age": retirement_age,
		"role": role,
		"status": status,
		"is_regen": 0,
		"regen_of_id": null,
		"contract_type": "PER_APPEARANCE" if tier_stars <= 2 else "FIXED",
		"salary": salary,
		"happiness": rng.randi_range(65, 92),
		"popularity": popularity,
		"momentum": rng.randi_range(40, 75),
		"strength": strength,
		"speed": speed,
		"charisma": charisma,
		"in_ring": in_ring,
		"agility": agility,
		"jumping": jumping,
		"loyalty": rng.randi_range(40, 75),
		"enemity": 0,
		"wants_change": 1 if rng.randf() < 0.25 else 0,
		"has_rumble_shot": 0,
		"wins": rng.randi_range(0, 8),
		"losses": rng.randi_range(0, 6),
		"weight": weight,
		"fighting_style": style,
		"signature_move": sig,
		"finisher_move": fin,
		"appearance_json": JSON.stringify(appearance),
		"injury_weeks": 0,
	}
