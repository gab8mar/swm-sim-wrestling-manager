class_name RequestManager
extends RefCounted
## Sistema de solicitudes sin diálogos: se responden únicamente con acciones de booking.

const REQUEST_TEMPLATES := {
	"BOOK_IN_SHOW": "%s solicita entrar en la cartelera del próximo show.",
	"TITLE_MATCH": "%s exige una oportunidad por un campeonato pronto.",
	"MAIN_EVENT": "%s cree merecer el combate estelar (Main Event).",
	"TV_TIME": "%s pide más exposición y minutos en televisión.",
}


static func generate_weekly_requests(db: Node, company_id: int, week: int, rng: RandomNumberGenerator = null) -> Array:
	if db == null or not db.is_open():
		return []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var open_cnt: int = count_open_requests(db, company_id)
	if open_cnt >= 3:
		return []

	var roster: Array = BrandManager.get_company_wrestlers(db, company_id)
	var created: Array = []
	for w in roster:
		if open_cnt + created.size() >= 3:
			break
		var w_id: int = int(w["id"])
		var status: String = str(w.get("status", "MIDCARD"))
		if status in ["RETIRED", "INJURED", "TRYOUT"]:
			continue
		var existing: Array = db.query("SELECT id FROM requests WHERE wrestler_id = ? AND status = 'OPEN' LIMIT 1;", [w_id])
		if not existing.is_empty():
			continue
		if rng.randf() > 0.22:
			continue

		var req_type := "BOOK_IN_SHOW"
		if status == "MAIN_EVENT" and rng.randf() < 0.45:
			req_type = "MAIN_EVENT"
		elif int(w.get("popularity", 30)) >= 55 and rng.randf() < 0.35:
			req_type = "TITLE_MATCH"
		elif rng.randf() < 0.30:
			req_type = "TV_TIME"

		var msg: String = str(REQUEST_TEMPLATES[req_type]) % str(w["gimmick_name"])
		var req_id: int = db.insert_row("requests", {
			"company_id": company_id,
			"wrestler_id": w_id,
			"type": req_type,
			"message": msg,
			"created_week": week,
			"deadline_week": week + rng.randi_range(2, 3),
			"status": "OPEN",
		})
		if req_id > 0:
			created.append(msg)
	return created


static func evaluate_requests(db: Node, company_id: int, week: int, booked_ids: Array, main_event_ids: Array, title_match_ids: Array) -> Array:
	if db == null or not db.is_open():
		return []
	var booked_set := _to_set(booked_ids)
	var me_set := _to_set(main_event_ids)
	var title_set := _to_set(title_match_ids)

	var open_reqs: Array = get_open_requests(db, company_id)
	var events: Array = []

	for r in open_reqs:
		var r_id: int = int(r["id"])
		var w_id: int = int(r["wrestler_id"])
		var req_type: String = str(r["type"])
		var g_name: String = str(r.get("gimmick_name", "Luchador"))
		var fulfilled := false

		match req_type:
			"BOOK_IN_SHOW", "TV_TIME":
				fulfilled = booked_set.has(w_id)
			"MAIN_EVENT":
				fulfilled = me_set.has(w_id)
			"TITLE_MATCH":
				fulfilled = title_set.has(w_id)

		if fulfilled:
			db.update_row("requests", r_id, {"status": "FULFILLED"})
			var w: Dictionary = db.get_by_id("wrestlers", w_id)
			if not w.is_empty():
				db.update_row("wrestlers", w_id, {
					"loyalty": clampi(int(w.get("loyalty", 50)) + 8, 0, 100),
					"happiness": clampi(int(w.get("happiness", 75)) + 6, 0, 100),
				})
			events.append("Solicitud cumplida por acción (%s): %s gana +8 Lealtad y +6 Felicidad." % [req_type, g_name])
		elif week >= int(r.get("deadline_week", week + 1)):
			db.update_row("requests", r_id, {"status": "IGNORED"})
			var w2: Dictionary = db.get_by_id("wrestlers", w_id)
			if not w2.is_empty():
				db.update_row("wrestlers", w_id, {
					"loyalty": clampi(int(w2.get("loyalty", 50)) - 10, 0, 100),
					"happiness": clampi(int(w2.get("happiness", 75)) - 12, 0, 100),
					"enemity": clampi(int(w2.get("enemity", 0)) + 15, 0, 100),
				})
			events.append("Solicitud ignorada (%s): %s se resiente (-12 Felicidad, +15 Enemistad)." % [req_type, g_name])

	return events


static func get_open_requests(db: Node, company_id: int) -> Array:
	if db == null or not db.is_open():
		return []
	return db.query(
		"SELECT r.*, w.gimmick_name, w.loyalty, w.happiness, w.enemity FROM requests r "
		+ "INNER JOIN wrestlers w ON w.id = r.wrestler_id "
		+ "WHERE r.company_id = ? AND r.status = 'OPEN' ORDER BY r.deadline_week ASC, r.id ASC;",
		[company_id]
	)


static func count_open_requests(db: Node, company_id: int) -> int:
	if db == null or not db.is_open():
		return 0
	var rows: Array = db.query("SELECT COUNT(*) AS c FROM requests WHERE company_id = ? AND status = 'OPEN';", [company_id])
	return int(rows[0]["c"]) if not rows.is_empty() else 0


static func _to_set(arr: Array) -> Dictionary:
	var d := {}
	for v in arr:
		d[int(v)] = true
	return d
