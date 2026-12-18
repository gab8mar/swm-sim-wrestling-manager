class_name SeedGenerator
extends RefCounted
## Generador del universo ficticio base con 4 territorios temáticos y empresas IA en 5 tiers.

const TERRITORY_NAMES := {
	"México": {
		"first": ["Mateo", "Diego", "Alejandro", "Javier", "Carlos", "Luis", "Héctor", "Raúl", "Emilio", "Sebastián"],
		"last": ["Vargas", "Mendoza", "Morales", "Reyes", "Castillo", "Salazar", "Delgado", "Cortés", "Ibarra", "Fuentes"],
		"gimmicks": ["El Halcón Dorado", "Relámpago Azul", "Furia Azteca", "Águila Nocturna", "Sombra Plateada", "Dragón del Sol", "Tigre de Barrio", "Ciclón Rojo", "Espectro Maya", "Estrella Fugaz", "Jaguar Blanco", "Cometa Sur"],
		"styles": {"High-Flyer": 55, "Técnico": 25, "Showman": 10, "Brawler": 5, "Powerhouse": 3, "Strong Style": 2},
		"role_heel_prob": 0.35,
	},
	"Europa": {
		"first": ["Lukas", "Henrik", "Viktor", "Matteo", "Bastian", "Arthur", "Soren", "Nikolai", "Kilian", "Marcel"],
		"last": ["Vogel", "Lindqvist", "Kowalski", "Moretti", "Weber", "Mercier", "Novak", "Richter", "Bauer", "Albrecht"],
		"gimmicks": ["Barón del Rin", "El Coloso Nórdico", "Comandante Acero", "Sir Kensington", "Gladiador Alpino", "Torre de Praga", "Duque Sombrío", "El Verdugo Franco", "Lobo Báltico", "Centurión Gris", "Maestro Técnico", "Titán de Hierro"],
		"styles": {"Powerhouse": 35, "Técnico": 35, "Brawler": 15, "Strong Style": 10, "Showman": 3, "High-Flyer": 2},
		"role_heel_prob": 0.62,
	},
	"EE. UU.": {
		"first": ["Logan", "Mason", "Tyler", "Brandon", "Cody", "Hunter", "Derrick", "Austin", "Trevor", "Shane"],
		"last": ["Mercer", "Vance", "Calloway", "Stryker", "Boone", "Miller", "Sterling", "Hayes", "Brooks", "Steele"],
		"gimmicks": ["El Forajido", "Dinero Puro", "Rayo de Texas", "Furia Urbana", "El Showstopper", "Martillo Jack", "Icono Dorado", "Rebelde 77", "Máquina Alpha", "Estrella Hollywood", "Toro Salvaje", "Señor Impacto"],
		"styles": {"Brawler": 38, "Showman": 32, "Powerhouse": 15, "Técnico": 8, "High-Flyer": 5, "Strong Style": 2},
		"role_heel_prob": 0.45,
	},
	"Japón": {
		"first": ["Kenji", "Hiroshi", "Takeshi", "Daiki", "Shinji", "Ryo", "Kaito", "Tatsuya", "Satoshi", "Masaru"],
		"last": ["Takahashi", "Kobayashi", "Nakamura", "Watanabe", "Fujimoto", "Saito", "Ishikawa", "Morita", "Aoki", "Kurosawa"],
		"gimmicks": ["León de Tokio", "Espíritu de Acero", "Sable Carmesí", "Dragón del Norte", "Samurái Gris", "Fuerza Budoka", "Tormenta Kaze", "Relámpago Kyokushin", "Ogro Dorado", "Lanza Imperial", "Maestro Shido", "Alma Invicta"],
		"styles": {"Strong Style": 55, "Técnico": 25, "High-Flyer": 10, "Powerhouse": 6, "Brawler": 3, "Showman": 1},
		"role_heel_prob": 0.30,
	},
}

const COMPANY_PRESETS: Array[Dictionary] = [
	{
		"name": "Lucha Barrio Sur",
		"country": "México",
		"tier": "LOCAL",
		"budget": 18000,
		"prestige": 18,
		"gym_status": "RENTED",
		"gym_monthly_cost": 1000,
		"brand_name": "Domingos de Barrio",
		"show_day": "Domingo",
		"color_hex": "#FFE600",
		"has_dev": false,
	},
	{
		"name": "Dojo Kaze",
		"country": "Japón",
		"tier": "LOCAL",
		"budget": 16000,
		"prestige": 16,
		"gym_status": "RENTED",
		"gym_monthly_cost": 950,
		"brand_name": "Viento del Dojo",
		"show_day": "Domingo",
		"color_hex": "#38BDF8",
		"has_dev": false,
	},
	{
		"name": "Círculo de Hierro",
		"country": "Europa",
		"tier": "PROVINCIAL",
		"budget": 52000,
		"prestige": 34,
		"gym_status": "RENTED",
		"gym_monthly_cost": 2200,
		"brand_name": "Batalla Regional",
		"show_day": "Sábado",
		"color_hex": "#F97316",
		"has_dev": false,
	},
	{
		"name": "Heartland Ring",
		"country": "EE. UU.",
		"tier": "PROVINCIAL",
		"budget": 48000,
		"prestige": 32,
		"gym_status": "RENTED",
		"gym_monthly_cost": 2100,
		"brand_name": "Heartland Clash",
		"show_day": "Viernes",
		"color_hex": "#EF4444",
		"has_dev": false,
	},
	{
		"name": "Arena Azteca Libre",
		"country": "México",
		"tier": "NATIONAL",
		"budget": 210000,
		"prestige": 60,
		"gym_status": "RENTED",
		"gym_monthly_cost": 5000,
		"brand_name": "Noche Azteca",
		"show_day": "Viernes",
		"color_hex": "#22C55E",
		"has_dev": false,
	},
	{
		"name": "Imperio Continental Wrestling",
		"country": "Europa",
		"tier": "INTERNATIONAL",
		"budget": 600000,
		"prestige": 78,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"brand_name": "Corona Europea",
		"show_day": "Jueves",
		"color_hex": "#A855F7",
		"has_dev": true,
		"dev_name": "Academia Continental",
		"dev_day": "Martes",
	},
	{
		"name": "Shin-Budo Puroresu",
		"country": "Japón",
		"tier": "INTERNATIONAL",
		"budget": 580000,
		"prestige": 80,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"brand_name": "Camino del Budo",
		"show_day": "Sábado",
		"color_hex": "#EC4899",
		"has_dev": true,
		"dev_name": "Dojo Joven Budo",
		"dev_day": "Miércoles",
	},
	{
		"name": "Titan Pro Wrestling",
		"country": "EE. UU.",
		"tier": "WORLD",
		"budget": 1650000,
		"prestige": 94,
		"gym_status": "OWNED",
		"gym_monthly_cost": 0,
		"brand_name": "Titan Prime",
		"show_day": "Lunes",
		"color_hex": "#FFE600",
		"has_dev": true,
		"dev_name": "Titan NXT-Gen",
		"dev_day": "Miércoles",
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
		var company_id: int = db.insert_row("companies", {
			"name": preset["name"],
			"country": preset["country"],
			"tier": preset["tier"],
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

		var main_brand_id: int = db.insert_row("brands", {
			"company_id": company_id,
			"name": preset["brand_name"],
			"show_day": preset["show_day"],
			"is_developmental": 0,
			"category": "MAIN",
			"color_hex": preset.get("color_hex", "#FFE600"),
			"logo_key": "ring",
			"match_count": 4,
		})
		if main_brand_id <= 0:
			db.rollback()
			return {"ok": false, "reason": "Fallo al insertar marca principal"}
		brands_created += 1

		if preset.get("has_dev", false):
			var dev_id: int = db.insert_row("brands", {
				"company_id": company_id,
				"name": preset["dev_name"],
				"show_day": preset["dev_day"],
				"is_developmental": 1,
				"category": "DEVELOPMENTAL",
				"color_hex": "#38BDF8",
				"logo_key": "tryout",
				"match_count": 3,
			})
			if dev_id > 0:
				brands_created += 1

		db.insert_row("staff", {
			"company_id": company_id,
			"name": _random_person_name(preset["country"], rng),
			"role": "BOOKER",
			"skill_level": rng.randi_range(8, 17),
			"salary": 650,
		})
		db.insert_row("staff", {
			"company_id": company_id,
			"name": _random_person_name(preset["country"], rng),
			"role": "TRAINER",
			"skill_level": rng.randi_range(7, 16),
			"salary": 550,
		})

		var roster_ids: Array[int] = []
		var statuses := ["MAIN_EVENT", "MAIN_EVENT", "MIDCARD", "MIDCARD", "MIDCARD", "LOWCARD", "LOWCARD", "LOWCARD"]
		for idx in range(statuses.size()):
			var w_dict := _build_wrestler_dict(preset["country"], preset["tier"], statuses[idx], rng, idx + companies_created * 10)
			var w_id: int = db.insert_row("wrestlers", w_dict)
			if w_id <= 0:
				db.rollback()
				return {"ok": false, "reason": "Fallo al insertar luchador"}
			db.execute("INSERT INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);", [w_id, main_brand_id])
			roster_ids.append(w_id)
			wrestlers_created += 1

		var world_title_id: int = _insert_title_with_reign(
			db, company_id, main_brand_id,
			"Campeonato Mundial de %s" % preset["name"], "WORLD", roster_ids[0]
		)
		var mid_title_id: int = _insert_title_with_reign(
			db, company_id, main_brand_id,
			"Campeonato Nacional de %s" % preset["brand_name"], "MIDCARD", roster_ids[2]
		)
		if world_title_id > 0:
			titles_created += 1
		if mid_title_id > 0:
			titles_created += 1

		if preset["tier"] in ["NATIONAL", "INTERNATIONAL", "WORLD"]:
			var low_title_id: int = _insert_title_with_reign(
				db, company_id, main_brand_id,
				"Campeonato Jr. de %s" % preset["brand_name"], "LOWCARD", roster_ids[5]
			)
			if low_title_id > 0:
				titles_created += 1

	# 8 agentes libres (2 por territorio)
	for c_idx in range(GameCatalog.COUNTRIES.size()):
		var country: String = GameCatalog.COUNTRIES[c_idx]
		for f_idx in range(2):
			var free_w := _build_wrestler_dict(country, "LOCAL", "MIDCARD" if f_idx == 0 else "LOWCARD", rng, 500 + c_idx * 10 + f_idx)
			free_w["popularity"] = rng.randi_range(28, 52)
			free_w["wants_change"] = 1
			if db.insert_row("wrestlers", free_w) > 0:
				wrestlers_created += 1

	# 4 leyendas retiradas (1 por territorio) listas para futuros regens
	for r_idx in range(GameCatalog.COUNTRIES.size()):
		var country: String = GameCatalog.COUNTRIES[r_idx]
		var legend := _build_wrestler_dict(country, "WORLD", "RETIRED", rng, 900 + r_idx)
		legend["age"] = rng.randi_range(46, 56)
		legend["retirement_age"] = legend["age"] - 1
		legend["popularity"] = rng.randi_range(75, 92)
		legend["salary"] = 0
		if db.insert_row("wrestlers", legend) > 0:
			wrestlers_created += 1

	db.set_db_meta("current_week", "1")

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


static func _build_wrestler_dict(country: String, company_tier: String, status: String, rng: RandomNumberGenerator, salt: int) -> Dictionary:
	var pool: Dictionary = TERRITORY_NAMES.get(country, TERRITORY_NAMES["EE. UU."])
	var real_name := _random_person_name(country, rng)
	var gimmicks: Array = pool["gimmicks"]
	var gimmick_base: String = gimmicks[rng.randi_range(0, gimmicks.size() - 1)]
	var gimmick_name := gimmick_base if salt % 3 != 0 else "%s %s" % [gimmick_base, ["II", "Jr.", "Prime"][salt % 3]]
	var style := _pick_weighted_style(country, rng)
	var role := "HEEL" if rng.randf() < float(pool["role_heel_prob"]) else "BABYFACE"
	if rng.randf() < 0.12:
		role = "TWEENER"

	var tier_bonus := 0
	match company_tier:
		"PROVINCIAL":
			tier_bonus = 6
		"NATIONAL":
			tier_bonus = 14
		"INTERNATIONAL":
			tier_bonus = 22
		"WORLD":
			tier_bonus = 28

	var status_bonus := 0
	if status == "MAIN_EVENT":
		status_bonus = 14
	elif status == "MIDCARD":
		status_bonus = 6

	var base_stat := 36 + tier_bonus + status_bonus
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
			weight = rng.randi_range(108, 142)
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

	var popularity := clampi(18 + tier_bonus + status_bonus + rng.randi_range(-6, 12), 10, 98)
	var salary := 150 + popularity * 14 + status_bonus * 20
	var age := rng.randi_range(20, 38)
	var retirement_age := clampi(age + rng.randi_range(6, 18), 38, 52)
	var appearance := GameCatalog.random_appearance(country, rng)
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
		"contract_type": "PER_APPEARANCE" if company_tier in ["LOCAL", "PROVINCIAL"] else "FIXED",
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
