class_name TryoutManager
extends RefCounted
## Sistema de Tryouts configurables (1-20 prospectos, duración escalable) y regens de retirados.


static func calculate_tryout_cost(prospect_count: int, duration_months: int) -> int:
	var count: int = clampi(prospect_count, 1, 20)
	var months: int = clampi(duration_months, 1, 6)
	return 1200 + int(round(float(count) * 450.0 * float(months) / 3.0))


static func start_tryout(db: Node, company_id: int, brand_id: int, prospect_count: int, duration_months: int = 3, rng: RandomNumberGenerator = null) -> Dictionary:
	if db == null or not db.is_open():
		return {"ok": false, "reason": "Base de datos cerrada."}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var count: int = clampi(prospect_count, 1, 20)
	var months: int = clampi(duration_months, 1, 6)
	var cost: int = calculate_tryout_cost(count, months)

	var company: Dictionary = db.get_by_id("companies", company_id)
	var brand: Dictionary = db.get_by_id("brands", brand_id)
	if company.is_empty() or brand.is_empty():
		return {"ok": false, "reason": "Empresa o marca inválida."}
	if int(brand.get("company_id", 0)) != company_id:
		return {"ok": false, "reason": "La marca no pertenece a la empresa."}

	var budget: int = int(company.get("budget", 0))
	if budget < cost:
		return {"ok": false, "reason": "Presupuesto insuficiente ($%d requeridos)." % cost}

	var country: String = str(company.get("country", "EE. UU."))
	var retired_pool: Array = db.query("SELECT * FROM wrestlers WHERE status = 'RETIRED';")

	if not db.begin_transaction():
		return {"ok": false, "reason": "No se pudo iniciar transacción."}

	db.update_row("companies", company_id, {"budget": budget - cost})
	var weeks_total: int = months * 4
	var tryout_id: int = db.insert_row("tryouts", {
		"brand_id": brand_id,
		"prospect_count": count,
		"duration_months": months,
		"cost_paid": cost,
		"weeks_remaining": weeks_total,
	})
	if tryout_id <= 0:
		db.rollback()
		return {"ok": false, "reason": "Error al crear registro de tryout."}

	var created_ids: Array[int] = []
	for i in range(count):
		var make_regen: bool = (not retired_pool.is_empty()) and (rng.randf() < 0.25)
		var prospect_dict: Dictionary
		if make_regen:
			var legend: Dictionary = retired_pool[rng.randi_range(0, retired_pool.size() - 1)]
			prospect_dict = _build_regen_prospect(legend, country, rng)
		else:
			prospect_dict = _build_new_prospect(country, rng, i + tryout_id * 31)

		var w_id: int = db.insert_row("wrestlers", prospect_dict)
		if w_id <= 0:
			db.rollback()
			return {"ok": false, "reason": "Error al generar prospecto."}
		db.execute("INSERT OR IGNORE INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);", [w_id, brand_id])
		created_ids.append(w_id)

	if not db.commit():
		db.rollback()
		return {"ok": false, "reason": "No se pudo confirmar tryout."}

	return {
		"ok": true,
		"tryout_id": tryout_id,
		"cost": cost,
		"weeks_remaining": weeks_total,
		"prospect_ids": created_ids,
	}


static func advance_tryouts_week(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	var rows: Array = db.query(
		"SELECT t.*, b.name AS brand_name FROM tryouts t "
		+ "INNER JOIN brands b ON b.id = t.brand_id "
		+ "WHERE b.company_id = ? AND t.weeks_remaining > 0 ORDER BY t.id ASC;",
		[company_id]
	)
	var events: Array = []
	for t in rows:
		var t_id: int = int(t["id"])
		var rem: int = maxi(0, int(t["weeks_remaining"]) - 1)
		db.update_row("tryouts", t_id, {"weeks_remaining": rem})
		if rem == 0:
			events.append("Tryout #%d en '%s' finalizado: decide contratar o liberar a los prospectos." % [t_id, str(t["brand_name"])])
	return events


static func hire_prospect(db: Node, wrestler_id: int, target_brand_id: int, status: String = "LOWCARD", salary: int = 200) -> bool:
	if db == null or not db.is_open():
		return false
	if not db.begin_transaction():
		return false
	var ok_up: bool = db.update_row("wrestlers", wrestler_id, {
		"status": status,
		"salary": maxi(120, salary),
	})
	var ok_brand: bool = db.execute("INSERT OR IGNORE INTO wrestler_brands (wrestler_id, brand_id) VALUES (?, ?);", [wrestler_id, target_brand_id])
	if not ok_up or not ok_brand:
		db.rollback()
		return false
	return db.commit()


static func release_prospect(db: Node, wrestler_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	if not db.begin_transaction():
		return false
	db.execute("DELETE FROM wrestler_brands WHERE wrestler_id = ?;", [wrestler_id])
	var ok: bool = db.update_row("wrestlers", wrestler_id, {"status": "LOWCARD"})
	if not ok:
		db.rollback()
		return false
	return db.commit()


static func get_active_tryouts(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT t.*, b.name AS brand_name FROM tryouts t "
		+ "INNER JOIN brands b ON b.id = t.brand_id "
		+ "WHERE b.company_id = ? ORDER BY t.weeks_remaining DESC, t.id DESC;",
		[company_id]
	)


static func get_company_prospects(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT DISTINCT w.*, b.name AS brand_name FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND w.status = 'TRYOUT' ORDER BY w.id DESC;",
		[company_id]
	)


static func _build_new_prospect(country: String, rng: RandomNumberGenerator, salt: int) -> Dictionary:
	var pool: Dictionary = SeedGenerator.TERRITORY_NAMES.get(country, SeedGenerator.TERRITORY_NAMES["EE. UU."])
	var firsts: Array = pool["first"]
	var lasts: Array = pool["last"]
	var gimmicks: Array = pool["gimmicks"]
	var real_name := "%s %s" % [firsts[rng.randi_range(0, firsts.size() - 1)], lasts[rng.randi_range(0, lasts.size() - 1)]]
	var gimmick_name := "%s Novato #%d" % [str(gimmicks[rng.randi_range(0, gimmicks.size() - 1)]), (salt % 89) + 10]
	var style: String = GameCatalog.FIGHTING_STYLES[rng.randi_range(0, GameCatalog.FIGHTING_STYLES.size() - 1)]
	var age: int = rng.randi_range(18, 23)
	return {
		"real_name": real_name,
		"gimmick_name": gimmick_name,
		"country": country,
		"age": age,
		"retirement_age": rng.randi_range(38, 46),
		"role": "BABYFACE" if rng.randf() < 0.6 else "HEEL",
		"status": "TRYOUT",
		"is_regen": 0,
		"regen_of_id": null,
		"contract_type": "PER_APPEARANCE",
		"salary": 100,
		"happiness": 85,
		"popularity": rng.randi_range(10, 25),
		"momentum": 45,
		"strength": rng.randi_range(32, 66),
		"speed": rng.randi_range(38, 72),
		"charisma": rng.randi_range(30, 68),
		"in_ring": rng.randi_range(34, 65),
		"weight": rng.randi_range(74, 118),
		"fighting_style": style,
		"signature_move": GameCatalog.SIGNATURE_MOVES[rng.randi_range(0, GameCatalog.SIGNATURE_MOVES.size() - 1)],
		"finisher_move": GameCatalog.FINISHER_MOVES[rng.randi_range(0, GameCatalog.FINISHER_MOVES.size() - 1)],
		"appearance_json": JSON.stringify(GameCatalog.random_appearance(country, rng)),
		"injury_weeks": 0,
	}


static func _build_regen_prospect(legend: Dictionary, fallback_country: String, rng: RandomNumberGenerator) -> Dictionary:
	var country: String = str(legend.get("country", fallback_country))
	var pool: Dictionary = SeedGenerator.TERRITORY_NAMES.get(country, SeedGenerator.TERRITORY_NAMES["EE. UU."])
	var firsts: Array = pool["first"]
	var lasts: Array = pool["last"]
	var real_name := "%s %s" % [firsts[rng.randi_range(0, firsts.size() - 1)], lasts[rng.randi_range(0, lasts.size() - 1)]]
	var age: int = rng.randi_range(19, 22)
	return {
		"real_name": real_name,
		"gimmick_name": "Heredero de %s" % str(legend.get("gimmick_name", "Leyenda")),
		"country": country,
		"age": age,
		"retirement_age": rng.randi_range(40, 48),
		"role": str(legend.get("role", "BABYFACE")),
		"status": "TRYOUT",
		"is_regen": 1,
		"regen_of_id": int(legend["id"]),
		"contract_type": "PER_APPEARANCE",
		"salary": 100,
		"happiness": 88,
		"popularity": rng.randi_range(22, 38),
		"momentum": 55,
		"strength": clampi(int(legend.get("strength", 60)) - rng.randi_range(12, 22), 35, 80),
		"speed": clampi(int(legend.get("speed", 60)) - rng.randi_range(8, 18), 35, 82),
		"charisma": clampi(int(legend.get("charisma", 60)) - rng.randi_range(10, 20), 35, 80),
		"in_ring": clampi(int(legend.get("in_ring", 60)) - rng.randi_range(12, 22), 35, 80),
		"weight": int(legend.get("weight", 90)),
		"fighting_style": str(legend.get("fighting_style", "Técnico")),
		"signature_move": str(legend.get("signature_move", GameCatalog.SIGNATURE_MOVES[0])),
		"finisher_move": str(legend.get("finisher_move", GameCatalog.FINISHER_MOVES[0])),
		"appearance_json": JSON.stringify(GameCatalog.random_appearance(country, rng)),
		"injury_weeks": 0,
	}
