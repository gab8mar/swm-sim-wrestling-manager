class_name DramaManager
extends RefCounted
## Progresión por edad/decadencia, lesiones, rivalidades variables, egos/favoritismos y promesas.


static func apply_weekly_aging_and_decay(db: Node, week: int, rng: RandomNumberGenerator = null) -> Array:
	if db == null or not db.is_open():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var events: Array = []
	var active: Array = db.query("SELECT * FROM wrestlers WHERE status != 'RETIRED';")
	var birthday_tick: bool = (week > 0 and week % 52 == 0)
	var decay_tick: bool = (week > 0 and week % 4 == 0)

	for w in active:
		var w_id: int = int(w["id"])
		var age: int = int(w["age"])
		var retire_age: int = int(w["retirement_age"])

		if birthday_tick:
			age += 1
			if age >= retire_age:
				db.update_row("wrestlers", w_id, {"age": age, "status": "RETIRED", "salary": 0})
				db.execute("UPDATE titles SET current_holder_id = NULL WHERE current_holder_id = ?;", [w_id])
				db.execute("DELETE FROM wrestler_brands WHERE wrestler_id = ?;", [w_id])
				events.append("Retiro oficial: %s se retira a los %d años (disponible como futuro regen)." % [str(w["gimmick_name"]), age])
				continue
			db.update_row("wrestlers", w_id, {"age": age})

		if decay_tick and age >= retire_age - 5:
			var new_str: int = maxi(15, int(w["strength"]) - rng.randi_range(1, 2))
			var new_spd: int = maxi(15, int(w["speed"]) - rng.randi_range(1, 2))
			db.update_row("wrestlers", w_id, {"strength": new_str, "speed": new_spd})

	return events


static func advance_injuries(db: Node, company_id: int, doctor_skill: float) -> Array:
	if db == null or not db.is_open():
		return []
	var injured: Array = db.query(
		"SELECT DISTINCT w.* FROM wrestlers w "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND w.status = 'INJURED';",
		[company_id]
	)
	var events: Array = []
	var heal_step: int = 2 if doctor_skill >= 14.0 else 1
	for w in injured:
		var w_id: int = int(w["id"])
		var rem: int = maxi(0, int(w["injury_weeks"]) - heal_step)
		if rem == 0:
			db.update_row("wrestlers", w_id, {"injury_weeks": 0, "status": "MIDCARD"})
			events.append("Alta médica: %s está recuperado y listo para volver al ring." % str(w["gimmick_name"]))
		else:
			db.update_row("wrestlers", w_id, {"injury_weeks": rem})
	return events


static func advance_rivalries(db: Node, company_id: int, rng: RandomNumberGenerator = null) -> Array:
	if db == null or not db.is_open():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var rivs: Array = StaffOffice.get_active_rivalries(db, company_id)
	var events: Array = []
	for r in rivs:
		var r_id: int = int(r["id"])
		var elapsed: int = int(r["weeks_elapsed"]) + 1
		var duration: int = int(r["duration_weeks"])
		var heat: int = int(r["heat"])

		var booker_skill: int = 10
		if r.get("assigned_booker_id") != null:
			var bk: Dictionary = db.get_by_id("staff", int(r["assigned_booker_id"]))
			if not bk.is_empty():
				booker_skill = int(bk.get("skill_level", 10))
		else:
			booker_skill = 12 # El jugador lleva el control directo

		var heat_delta: int = rng.randi_range(2, 7) if booker_skill >= 10 else rng.randi_range(-2, 4)
		heat = clampi(heat + heat_delta, 10, 100)

		if elapsed >= duration:
			db.update_row("rivalries", r_id, {
				"weeks_elapsed": elapsed,
				"heat": heat,
				"is_active": 0,
			})
			events.append("Rivalidad concluida: %s vs %s cerró con Heat %d." % [str(r["name_a"]), str(r["name_b"]), heat])
		else:
			db.update_row("rivalries", r_id, {
				"weeks_elapsed": elapsed,
				"heat": heat,
			})
	return events


static func evaluate_locker_room(db: Node, company_id: int, booked_wrestler_ids: Array, cleaning_skill: float) -> Array:
	if db == null or not db.is_open():
		return []
	var booked_set := {}
	for wid in booked_wrestler_ids:
		booked_set[int(wid)] = true

	var roster: Array = BrandManager.get_company_wrestlers(db, company_id)
	var events: Array = []
	var clean_bonus: int = 1 if cleaning_skill >= 12.0 else 0

	# Promedio de popularidad del elenco activo para detectar favoritismos/injusticias
	for w in roster:
		var w_id: int = int(w["id"])
		var status: String = str(w["status"])
		if status in ["RETIRED", "TRYOUT", "INJURED"]:
			continue
		var happiness: int = int(w["happiness"]) + clean_bonus
		var pop: int = int(w["popularity"])
		var loyalty: int = int(w.get("loyalty", 50))
		var was_booked: bool = booked_set.has(w_id)

		# Alta lealtad (>= 75) tolera quedar en perfil bajo mientras se impulsa a otros
		if not was_booked and loyalty < 75:
			if status == "MAIN_EVENT":
				happiness -= 5
				events.append("Ego en vestuario: %s (Main Event) molesto por quedar fuera de la cartelera." % str(w["gimmick_name"]))
			elif pop >= 55:
				happiness -= 4
				events.append("Injusticia percibida: %s (Pop %d) siente favoritismo al no ser convocado." % [str(w["gimmick_name"]), pop])
			else:
				happiness -= 1

		happiness = clampi(happiness, 0, 100)
		db.update_row("wrestlers", w_id, {"happiness": happiness})

	return events


static func create_promise(db: Node, wrestler_id: int, promise_type: String, deadline_weeks: int = 8) -> int:
	if db == null or not db.is_open():
		return -1
	return db.insert_row("promises", {
		"wrestler_id": wrestler_id,
		"type": promise_type,
		"deadline_weeks": clampi(deadline_weeks, 2, 24),
		"status": "PENDING",
	})


static func fulfill_promise(db: Node, promise_id: int) -> bool:
	if db == null or not db.is_open():
		return false
	var p: Dictionary = db.get_by_id("promises", promise_id)
	if p.is_empty() or str(p["status"]) != "PENDING":
		return false
	db.update_row("promises", promise_id, {"status": "KEPT"})
	var w: Dictionary = db.get_by_id("wrestlers", int(p["wrestler_id"]))
	if not w.is_empty():
		db.update_row("wrestlers", int(p["wrestler_id"]), {"happiness": clampi(int(w["happiness"]) + 12, 0, 100)})
	return true


static func advance_promises(db: Node, company_id: int, main_event_ids: Array) -> Array:
	if db == null or not db.is_open():
		return []
	var me_set := {}
	for mid in main_event_ids:
		me_set[int(mid)] = true

	var pending: Array = db.query(
		"SELECT DISTINCT p.*, w.gimmick_name, w.happiness FROM promises p "
		+ "INNER JOIN wrestlers w ON w.id = p.wrestler_id "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? AND p.status = 'PENDING';",
		[company_id]
	)
	var events: Array = []
	for p in pending:
		var p_id: int = int(p["id"])
		var w_id: int = int(p["wrestler_id"])
		var p_type: String = str(p["type"])
		var kept := false

		if p_type == "MAIN_EVENT" and me_set.has(w_id):
			kept = true
		elif p_type == "TITLE_PUSH":
			var held: Array = db.query("SELECT id FROM titles WHERE current_holder_id = ? LIMIT 1;", [w_id])
			if not held.is_empty():
				kept = true

		if kept:
			fulfill_promise(db, p_id)
			events.append("Promesa cumplida (%s) con %s (+12 moral)." % [p_type, str(p["gimmick_name"])])
			continue

		var rem: int = int(p["deadline_weeks"]) - 1
		if rem <= 0:
			db.update_row("promises", p_id, {"deadline_weeks": 0, "status": "BROKEN"})
			db.update_row("wrestlers", w_id, {"happiness": clampi(int(p["happiness"]) - 18, 0, 100)})
			events.append("¡Promesa rota! %s perdió confianza (-18 moral) por incumplir '%s'." % [str(p["gimmick_name"]), p_type])
		else:
			db.update_row("promises", p_id, {"deadline_weeks": rem})
	return events


static func get_company_promises(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT DISTINCT p.*, w.gimmick_name FROM promises p "
		+ "INNER JOIN wrestlers w ON w.id = p.wrestler_id "
		+ "INNER JOIN wrestler_brands wb ON wb.wrestler_id = w.id "
		+ "INNER JOIN brands b ON b.id = wb.brand_id "
		+ "WHERE b.company_id = ? ORDER BY p.status DESC, p.deadline_weeks ASC;",
		[company_id]
	)
